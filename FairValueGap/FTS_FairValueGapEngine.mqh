//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_FairValueGapEngine.mqh                              |
//+------------------------------------------------------------------+
#ifndef FTS_FAIR_VALUE_GAP_ENGINE_MQH
#define FTS_FAIR_VALUE_GAP_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>

#define FTS_FVG_ENGINE_VERSION                 "2.00-P27.5-FVG-CP1"
#define FTS_FVG_MAX_ZONES                      512
#define FTS_FVG_MAX_EVENTS                    1024
#define FTS_FVG_MIN_HISTORY_BARS                 3
#define FTS_FVG_MAX_HISTORY_BARS              5000
#define FTS_FVG_DEFAULT_HISTORY_BARS           500
#define FTS_FVG_DEFAULT_MAX_AGE_BARS           500
#define FTS_FVG_DEFAULT_THRESHOLD_LOOKBACK     100
#define FTS_FVG_DEFAULT_MIN_GAP_POINTS           1
#define FTS_FVG_EPSILON                 0.00000001

enum ENUM_FTS_FVG_ENGINE_STATE
  {
   FTS_FVG_ENGINE_UNCONFIGURED=0,
   FTS_FVG_ENGINE_CONFIGURED,
   FTS_FVG_ENGINE_INITIALIZED,
   FTS_FVG_ENGINE_RUNNING,
   FTS_FVG_ENGINE_STOPPED,
   FTS_FVG_ENGINE_FAILED,
   FTS_FVG_ENGINE_SHUTDOWN
  };

enum ENUM_FTS_FVG_DIRECTION
  {
   FTS_FVG_DIRECTION_NONE=0,
   FTS_FVG_BULLISH,
   FTS_FVG_BEARISH
  };

enum ENUM_FTS_FVG_STATE
  {
   FTS_FVG_STATE_UNINITIALIZED=0,
   FTS_FVG_STATE_ACTIVE,
   FTS_FVG_STATE_PARTIALLY_FILLED,
   FTS_FVG_STATE_FILLED,
   FTS_FVG_STATE_INVALIDATED,
   FTS_FVG_STATE_EXPIRED,
   FTS_FVG_STATE_ARCHIVED
  };

enum ENUM_FTS_FVG_EVENT_TYPE
  {
   FTS_FVG_EVENT_NONE=0,
   FTS_FVG_EVENT_CREATED,
   FTS_FVG_EVENT_FIRST_TOUCH,
   FTS_FVG_EVENT_PARTIAL_FILL,
   FTS_FVG_EVENT_FULL_FILL,
   FTS_FVG_EVENT_INVALIDATED,
   FTS_FVG_EVENT_EXPIRED,
   FTS_FVG_EVENT_ARCHIVED
  };

enum ENUM_FTS_FVG_FILL_MODE
  {
   FTS_FVG_FILL_BY_WICK=0,
   FTS_FVG_FILL_BY_CLOSE
  };

// Phase 27.5 Part 2A.1 — institutional detection geometry policy.
enum ENUM_FTS_FVG_GEOMETRY_MODE
  {
   FTS_FVG_GEOMETRY_WICK_TO_WICK=0,
   FTS_FVG_GEOMETRY_BODY_TO_BODY,
   FTS_FVG_GEOMETRY_HYBRID
  };

// Phase 27.5 Part 2A.1 — overlap governance policy.
enum ENUM_FTS_FVG_OVERLAP_POLICY
  {
   FTS_FVG_OVERLAP_ALLOW=0,
   FTS_FVG_OVERLAP_REJECT_NESTED,
   FTS_FVG_OVERLAP_REJECT_ANY,
   FTS_FVG_OVERLAP_KEEP_WIDER,
   FTS_FVG_OVERLAP_KEEP_NEWER
  };

// Phase 27.5 Part 2A.1 — observed relationship to existing zones.
enum ENUM_FTS_FVG_OVERLAP_CLASS
  {
   FTS_FVG_OVERLAP_CLASS_NONE=0,
   FTS_FVG_OVERLAP_CLASS_PARTIAL,
   FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE,
   FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING,
   FTS_FVG_OVERLAP_CLASS_EXACT
  };

// Phase 27.5 Part 2A.1 — deterministic institutional quality class.
enum ENUM_FTS_FVG_QUALITY_CLASS
  {
   FTS_FVG_QUALITY_UNCLASSIFIED=0,
   FTS_FVG_QUALITY_BASIC,
   FTS_FVG_QUALITY_INSTITUTIONAL,
   FTS_FVG_QUALITY_PREMIUM
  };

// Phase 27.5 Part 2A.4 — institutional candidate rejection taxonomy.
enum ENUM_FTS_FVG_REJECTION_CATEGORY
  {
   FTS_FVG_REJECTION_NONE=0,
   FTS_FVG_REJECTION_SOURCE_INVALID,
   FTS_FVG_REJECTION_GEOMETRY,
   FTS_FVG_REJECTION_GAP_SIZE,
   FTS_FVG_REJECTION_DISPLACEMENT_INVALID,
   FTS_FVG_REJECTION_DISPLACEMENT_QUALITY,
   FTS_FVG_REJECTION_DIRECTION,
   FTS_FVG_REJECTION_OVERLAP,
   FTS_FVG_REJECTION_QUALITY,
   FTS_FVG_REJECTION_ASSESSMENT_CONTRACT,
   FTS_FVG_REJECTION_MUTATION,
   FTS_FVG_REJECTION_DUPLICATE,
   FTS_FVG_REJECTION_UNKNOWN
  };

// Phase 27.5 Part 2A.4 — runtime integrity audit domains.
enum ENUM_FTS_FVG_INTEGRITY_DOMAIN
  {
   FTS_FVG_INTEGRITY_NONE=0,
   FTS_FVG_INTEGRITY_PROVENANCE,
   FTS_FVG_INTEGRITY_ZONE_COLLECTION,
   FTS_FVG_INTEGRITY_EVENT_COLLECTION,
   FTS_FVG_INTEGRITY_STATISTICS,
   FTS_FVG_INTEGRITY_SNAPSHOT,
   FTS_FVG_INTEGRITY_PUBLICATION,
   FTS_FVG_INTEGRITY_TRANSACTION,
   FTS_FVG_INTEGRITY_MIGRATION
  };

// Phase 27.5 Part 2A.4 — deterministic audit outcome.
enum ENUM_FTS_FVG_AUDIT_RESULT
  {
   FTS_FVG_AUDIT_NOT_RUN=0,
   FTS_FVG_AUDIT_PASSED,
   FTS_FVG_AUDIT_PASSED_WITH_WARNING,
   FTS_FVG_AUDIT_FAILED
  };


// Phase 27.5 Part 2A.2A — deterministic institutional candidate audit.
struct SFTSFVGInstitutionalAssessment
  {
   bool accepted;
   ENUM_FTS_FVG_DIRECTION direction;
   ENUM_FTS_FVG_GEOMETRY_MODE geometry_mode;
   ENUM_FTS_FVG_OVERLAP_CLASS overlap_class;
   ENUM_FTS_FVG_QUALITY_CLASS quality_class;
   double zone_low;
   double zone_high;
   double gap_points;
   double gap_percent;
   double displacement_percent;
   double threshold_percent;
   double middle_body_ratio;
   double directional_efficiency;
   double quality_score;
   int overlapping_zone_index;
   string validation_code;
   string validation_reason;

   void Reset()
     {
      accepted=false;
      direction=FTS_FVG_DIRECTION_NONE;
      geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
      overlap_class=FTS_FVG_OVERLAP_CLASS_NONE;
      quality_class=FTS_FVG_QUALITY_UNCLASSIFIED;
      zone_low=0.0;
      zone_high=0.0;
      gap_points=0.0;
      gap_percent=0.0;
      displacement_percent=0.0;
      threshold_percent=0.0;
      middle_body_ratio=0.0;
      directional_efficiency=0.0;
      quality_score=0.0;
      overlapping_zone_index=-1;
      validation_code="UNASSESSED";
      validation_reason="Institutional candidate assessment has not executed.";
     }
  };


// Phase 27.5 Part 2A.4 — cumulative institutional rejection counters.
struct SFTSFVGRejectionStatistics
  {
   ulong source_invalid;
   ulong geometry_rejected;
   ulong gap_size_rejected;
   ulong displacement_invalid;
   ulong displacement_rejected;
   ulong direction_rejected;
   ulong overlap_rejected;
   ulong quality_rejected;
   ulong assessment_contract_rejected;
   ulong mutation_rejected;
   ulong duplicate_rejected;
   ulong unknown_rejected;

   void Reset()
     {
      source_invalid=0;
      geometry_rejected=0;
      gap_size_rejected=0;
      displacement_invalid=0;
      displacement_rejected=0;
      direction_rejected=0;
      overlap_rejected=0;
      quality_rejected=0;
      assessment_contract_rejected=0;
      mutation_rejected=0;
      duplicate_rejected=0;
      unknown_rejected=0;
     }

   ulong Total() const
     {
      return(source_invalid+
             geometry_rejected+
             gap_size_rejected+
             displacement_invalid+
             displacement_rejected+
             direction_rejected+
             overlap_rejected+
             quality_rejected+
             assessment_contract_rejected+
             mutation_rejected+
             duplicate_rejected+
             unknown_rejected);
     }
  };

// Phase 27.5 Part 2A.4 — institutional acceptance distribution.
struct SFTSFVGAcceptanceStatistics
  {
   ulong candidates_evaluated;
   ulong candidates_accepted;
   ulong candidates_rejected;
   ulong bullish_evaluated;
   ulong bearish_evaluated;
   ulong bullish_accepted;
   ulong bearish_accepted;
   ulong bullish_rejected;
   ulong bearish_rejected;
   ulong wick_geometry_accepted;
   ulong body_geometry_accepted;
   ulong hybrid_geometry_accepted;
   ulong basic_quality_accepted;
   ulong institutional_quality_accepted;
   ulong premium_quality_accepted;
   ulong overlap_none_accepted;
   ulong overlap_partial_accepted;
   ulong overlap_nested_accepted;
   ulong overlap_contains_accepted;

   void Reset()
     {
      candidates_evaluated=0;
      candidates_accepted=0;
      candidates_rejected=0;
      bullish_evaluated=0;
      bearish_evaluated=0;
      bullish_accepted=0;
      bearish_accepted=0;
      bullish_rejected=0;
      bearish_rejected=0;
      wick_geometry_accepted=0;
      body_geometry_accepted=0;
      hybrid_geometry_accepted=0;
      basic_quality_accepted=0;
      institutional_quality_accepted=0;
      premium_quality_accepted=0;
      overlap_none_accepted=0;
      overlap_partial_accepted=0;
      overlap_nested_accepted=0;
      overlap_contains_accepted=0;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(candidates_accepted+candidates_rejected!=
         candidates_evaluated)
        {
         error_message=
            "FVG acceptance totals do not equal evaluated candidates.";
         return(false);
        }

      if(bullish_accepted+bullish_rejected!=bullish_evaluated ||
         bearish_accepted+bearish_rejected!=bearish_evaluated)
        {
         error_message=
            "FVG directional acceptance totals are inconsistent.";
         return(false);
        }

      if(bullish_evaluated+bearish_evaluated!=
         candidates_evaluated)
        {
         error_message=
            "FVG directional evaluations do not equal total evaluations.";
         return(false);
        }

      if(bullish_accepted+bearish_accepted!=
         candidates_accepted)
        {
         error_message=
            "FVG directional acceptances do not equal total acceptances.";
         return(false);
        }

      if(bullish_rejected+bearish_rejected!=
         candidates_rejected)
        {
         error_message=
            "FVG directional rejections do not equal total rejections.";
         return(false);
        }

      return(true);
     }
  };

// Phase 27.5 Part 2A.4 — single runtime integrity finding.
struct SFTSFVGIntegrityFinding
  {
   ENUM_FTS_FVG_INTEGRITY_DOMAIN domain;
   bool passed;
   bool warning;
   string code;
   string message;

   void Reset()
     {
      domain=FTS_FVG_INTEGRITY_NONE;
      passed=false;
      warning=false;
      code="";
      message="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(domain==FTS_FVG_INTEGRITY_NONE ||
         StringLen(code)==0 ||
         StringLen(message)==0 ||
         (!passed && warning))
        {
         error_message="FVG integrity finding contract is invalid.";
         return(false);
        }

      return(true);
     }
  };

// Phase 27.5 Part 2A.4 — immutable per-cycle institutional audit report.
struct SFTSFVGCycleAudit
  {
   ulong audit_id;
   ulong analysis_cycle_id;
   ulong source_snapshot_generation;
   datetime closed_bar_time;
   datetime generated_time;
   ENUM_FTS_FVG_AUDIT_RESULT result;
   ulong evaluated_candidates;
   ulong accepted_candidates;
   ulong rejected_candidates;
   ulong bullish_accepted;
   ulong bearish_accepted;
   ulong institutional_zone_count;
   ulong actionable_zone_count;
   ulong lifecycle_event_count;
   ulong integrity_checks;
   ulong integrity_failures;
   ulong integrity_warnings;
   string fingerprint;
   string summary;
   string error_message;
   bool committed;
   bool valid;

   void Reset()
     {
      audit_id=0;
      analysis_cycle_id=0;
      source_snapshot_generation=0;
      closed_bar_time=0;
      generated_time=0;
      result=FTS_FVG_AUDIT_NOT_RUN;
      evaluated_candidates=0;
      accepted_candidates=0;
      rejected_candidates=0;
      bullish_accepted=0;
      bearish_accepted=0;
      institutional_zone_count=0;
      actionable_zone_count=0;
      lifecycle_event_count=0;
      integrity_checks=0;
      integrity_failures=0;
      integrity_warnings=0;
      fingerprint="";
      summary="";
      error_message="";
      committed=false;
      valid=false;
     }

   bool ValidateContract(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         audit_id==0 ||
         analysis_cycle_id==0 ||
         source_snapshot_generation==0 ||
         closed_bar_time<=0 ||
         generated_time<=0 ||
         result==FTS_FVG_AUDIT_NOT_RUN ||
         accepted_candidates+rejected_candidates!=
            evaluated_candidates ||
         bullish_accepted+bearish_accepted>
            accepted_candidates ||
         integrity_failures+integrity_warnings>
            integrity_checks ||
         StringLen(fingerprint)==0 ||
         StringLen(summary)==0)
        {
         validation_error="FVG cycle-audit contract is invalid.";
         return(false);
        }

      if(result==FTS_FVG_AUDIT_PASSED &&
         (integrity_failures>0 || integrity_warnings>0))
        {
         validation_error=
            "Passed FVG audit cannot contain failures or warnings.";
         return(false);
        }

      if(result==FTS_FVG_AUDIT_PASSED_WITH_WARNING &&
         (integrity_failures>0 || integrity_warnings==0))
        {
         validation_error=
            "Warning FVG audit has inconsistent finding totals.";
         return(false);
        }

      if(result==FTS_FVG_AUDIT_FAILED &&
         integrity_failures==0)
        {
         validation_error=
            "Failed FVG audit must contain an integrity failure.";
         return(false);
        }

      return(true);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!ValidateContract(validation_error))
         return(false);

      if(!committed)
        {
         validation_error="FVG cycle-audit report is not committed.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSFairValueGapConfig
  {
   bool enabled;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   int history_bars;
   int threshold_lookback_bars;
   int maximum_age_bars;
   int minimum_gap_points;
   bool detect_bullish;
   bool detect_bearish;
   bool use_automatic_threshold;
   bool require_middle_candle_displacement;
   bool invalidate_on_full_fill;
   bool expire_old_zones;
   bool preserve_terminal_zones;
   bool publish_events;
   ENUM_FTS_FVG_FILL_MODE fill_mode;

   // Phase 27.5 Part 2A.1 — institutional detection configuration.
   ENUM_FTS_FVG_GEOMETRY_MODE geometry_mode;
   ENUM_FTS_FVG_OVERLAP_POLICY overlap_policy;
   double minimum_middle_body_ratio;
   double minimum_displacement_percent;
   double minimum_quality_score;
   bool require_directional_close;
   bool allow_nested_zones;
   bool normalize_geometry_to_symbol_precision;

   void SetDefaults()
     {
      enabled=true;
      symbol=_Symbol;
      timeframe=(ENUM_TIMEFRAMES)_Period;
      history_bars=FTS_FVG_DEFAULT_HISTORY_BARS;
      threshold_lookback_bars=FTS_FVG_DEFAULT_THRESHOLD_LOOKBACK;
      maximum_age_bars=FTS_FVG_DEFAULT_MAX_AGE_BARS;
      minimum_gap_points=FTS_FVG_DEFAULT_MIN_GAP_POINTS;
      detect_bullish=true;
      detect_bearish=true;
      use_automatic_threshold=true;
      require_middle_candle_displacement=true;
      invalidate_on_full_fill=true;
      expire_old_zones=true;
      preserve_terminal_zones=true;
      publish_events=true;
      fill_mode=FTS_FVG_FILL_BY_WICK;

      // Compatibility-safe defaults: Part 2A.1 introduces the contract
      // without tightening the existing detector before Parts 2A.2-2A.3.
      geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
      overlap_policy=FTS_FVG_OVERLAP_ALLOW;
      minimum_middle_body_ratio=0.0;
      minimum_displacement_percent=0.0;
      minimum_quality_score=0.0;
      require_directional_close=true;
      allow_nested_zones=true;
      normalize_geometry_to_symbol_precision=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(StringLen(symbol)==0)
        {
         error_message="FVG symbol cannot be empty.";
         return(false);
        }
      if(timeframe==PERIOD_CURRENT || PeriodSeconds(timeframe)<=0)
        {
         error_message="FVG timeframe must be explicit and valid.";
         return(false);
        }
      if(history_bars<FTS_FVG_MIN_HISTORY_BARS ||
         history_bars>FTS_FVG_MAX_HISTORY_BARS)
        {
         error_message="FVG history-bars value is invalid.";
         return(false);
        }
      if(threshold_lookback_bars<1 ||
         threshold_lookback_bars>FTS_FVG_MAX_HISTORY_BARS)
        {
         error_message="FVG threshold lookback is invalid.";
         return(false);
        }
      if(maximum_age_bars<1 ||
         maximum_age_bars>FTS_FVG_MAX_HISTORY_BARS)
        {
         error_message="FVG maximum age is invalid.";
         return(false);
        }
      if(minimum_gap_points<0)
        {
         error_message="FVG minimum gap points cannot be negative.";
         return(false);
        }
      if(!detect_bullish && !detect_bearish)
        {
         error_message="At least one FVG direction must be enabled.";
         return(false);
        }
      if(fill_mode!=FTS_FVG_FILL_BY_WICK &&
         fill_mode!=FTS_FVG_FILL_BY_CLOSE)
        {
         error_message="FVG fill mode is invalid.";
         return(false);
        }
      if(geometry_mode!=FTS_FVG_GEOMETRY_WICK_TO_WICK &&
         geometry_mode!=FTS_FVG_GEOMETRY_BODY_TO_BODY &&
         geometry_mode!=FTS_FVG_GEOMETRY_HYBRID)
        {
         error_message="FVG institutional geometry mode is invalid.";
         return(false);
        }
      if(overlap_policy!=FTS_FVG_OVERLAP_ALLOW &&
         overlap_policy!=FTS_FVG_OVERLAP_REJECT_NESTED &&
         overlap_policy!=FTS_FVG_OVERLAP_REJECT_ANY &&
         overlap_policy!=FTS_FVG_OVERLAP_KEEP_WIDER &&
         overlap_policy!=FTS_FVG_OVERLAP_KEEP_NEWER)
        {
         error_message="FVG overlap policy is invalid.";
         return(false);
        }
      if(!MathIsValidNumber(minimum_middle_body_ratio) ||
         minimum_middle_body_ratio<0.0 ||
         minimum_middle_body_ratio>1.0)
        {
         error_message=
            "FVG minimum middle-candle body ratio must be between 0 and 1.";
         return(false);
        }
      if(!MathIsValidNumber(minimum_displacement_percent) ||
         minimum_displacement_percent<0.0 ||
         minimum_displacement_percent>100.0)
        {
         error_message=
            "FVG minimum displacement percent must be between 0 and 100.";
         return(false);
        }
      if(!MathIsValidNumber(minimum_quality_score) ||
         minimum_quality_score<0.0 ||
         minimum_quality_score>100.0)
        {
         error_message=
            "FVG minimum quality score must be between 0 and 100.";
         return(false);
        }
      if(overlap_policy==FTS_FVG_OVERLAP_REJECT_NESTED &&
         allow_nested_zones)
        {
         error_message=
            "FVG overlap policy rejects nested zones while nested zones are enabled.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSFairValueGapSource
  {
   datetime older_time;
   datetime middle_time;
   datetime newer_time;
   double older_open;
   double older_high;
   double older_low;
   double older_close;
   double middle_open;
   double middle_high;
   double middle_low;
   double middle_close;
   double newer_open;
   double newer_high;
   double newer_low;
   double newer_close;
   bool valid;

   void Reset()
     {
      older_time=0;
      middle_time=0;
      newer_time=0;
      older_open=0.0;
      older_high=0.0;
      older_low=0.0;
      older_close=0.0;
      middle_open=0.0;
      middle_high=0.0;
      middle_low=0.0;
      middle_close=0.0;
      newer_open=0.0;
      newer_high=0.0;
      newer_low=0.0;
      newer_close=0.0;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || older_time<=0 || middle_time<=0 || newer_time<=0 ||
         !(older_time<middle_time && middle_time<newer_time))
        {
         error_message="FVG source timestamps are invalid.";
         return(false);
        }
      if(!MathIsValidNumber(older_open) ||
         !MathIsValidNumber(older_high) ||
         !MathIsValidNumber(older_low) ||
         !MathIsValidNumber(older_close) ||
         !MathIsValidNumber(middle_open) ||
         !MathIsValidNumber(middle_high) ||
         !MathIsValidNumber(middle_low) ||
         !MathIsValidNumber(middle_close) ||
         !MathIsValidNumber(newer_open) ||
         !MathIsValidNumber(newer_high) ||
         !MathIsValidNumber(newer_low) ||
         !MathIsValidNumber(newer_close))
        {
         error_message="FVG source contains non-finite prices.";
         return(false);
        }
      if(older_high<older_low || middle_high<middle_low ||
         newer_high<newer_low)
        {
         error_message="FVG source OHLC geometry is invalid.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSFairValueGap
  {
   ulong fvg_id;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ulong analysis_cycle_id;
   ulong source_snapshot_generation;
   datetime provenance_closed_bar_time;
   ulong structure_event_id;
   string structure_fingerprint;
   ulong liquidity_event_id;
   string liquidity_fingerprint;
   ENUM_FTS_FVG_DIRECTION direction;
   ENUM_FTS_FVG_STATE state;
   SFTSFairValueGapSource source;
   datetime creation_time;
   datetime first_touch_time;
   datetime partial_fill_time;
   datetime full_fill_time;
   datetime invalidation_time;
   datetime expiry_time;
   datetime last_update_time;
   double zone_low;
   double zone_high;
   double midpoint;
   double initial_width;
   double remaining_low;
   double remaining_high;
   double remaining_width;
   double fill_percent;
   double displacement_percent;
   double threshold_percent;

   // Phase 27.5 Part 2A.1 — institutional detection audit metadata.
   ENUM_FTS_FVG_GEOMETRY_MODE geometry_mode;
   ENUM_FTS_FVG_OVERLAP_CLASS overlap_class;
   ENUM_FTS_FVG_QUALITY_CLASS quality_class;
   double gap_points;
   double gap_percent;
   double middle_body_ratio;
   double directional_efficiency;
   double quality_score;
   bool institutional_validated;
   string validation_code;
   string validation_reason;

   int age_bars;
   int touch_count;
   bool first_touch;
   bool partially_filled;
   bool fully_filled;
   bool invalidated;
   bool expired;
   bool active;
   bool valid;
   string fingerprint;
   string terminal_reason;
   string error_message;

   void Reset()
     {
      fvg_id=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      analysis_cycle_id=0;
      source_snapshot_generation=0;
      provenance_closed_bar_time=0;
      structure_event_id=0;
      structure_fingerprint="";
      liquidity_event_id=0;
      liquidity_fingerprint="";
      direction=FTS_FVG_DIRECTION_NONE;
      state=FTS_FVG_STATE_UNINITIALIZED;
      source.Reset();
      creation_time=0;
      first_touch_time=0;
      partial_fill_time=0;
      full_fill_time=0;
      invalidation_time=0;
      expiry_time=0;
      last_update_time=0;
      zone_low=0.0;
      zone_high=0.0;
      midpoint=0.0;
      initial_width=0.0;
      remaining_low=0.0;
      remaining_high=0.0;
      remaining_width=0.0;
      fill_percent=0.0;
      displacement_percent=0.0;
      threshold_percent=0.0;
      geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
      overlap_class=FTS_FVG_OVERLAP_CLASS_NONE;
      quality_class=FTS_FVG_QUALITY_UNCLASSIFIED;
      gap_points=0.0;
      gap_percent=0.0;
      middle_body_ratio=0.0;
      directional_efficiency=0.0;
      quality_score=0.0;
      institutional_validated=false;
      validation_code="UNVALIDATED";
      validation_reason="Institutional acceptance gate has not executed.";
      age_bars=0;
      touch_count=0;
      first_touch=false;
      partially_filled=false;
      fully_filled=false;
      invalidated=false;
      expired=false;
      active=false;
      valid=false;
      fingerprint="";
      terminal_reason="";
      error_message="";
     }

   bool IsTerminal() const
     {
      return(state==FTS_FVG_STATE_FILLED ||
             state==FTS_FVG_STATE_INVALIDATED ||
             state==FTS_FVG_STATE_EXPIRED ||
             state==FTS_FVG_STATE_ARCHIVED ||
             fully_filled || invalidated || expired);
     }

   bool IsActionable() const
     {
      return(valid && active && !IsTerminal() &&
             remaining_high>remaining_low);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      string source_error="";
      if(!source.Validate(source_error))
        {
         validation_error="Invalid FVG source: "+source_error;
         return(false);
        }
      if(!valid || fvg_id==0 || StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         analysis_cycle_id==0 ||
         source_snapshot_generation==0 ||
         provenance_closed_bar_time<=0 ||
         structure_event_id==0 ||
         StringLen(structure_fingerprint)==0 ||
         liquidity_event_id==0 ||
         StringLen(liquidity_fingerprint)==0 ||
         direction==FTS_FVG_DIRECTION_NONE ||
         creation_time<=0 ||
         !MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         !MathIsValidNumber(midpoint) ||
         !MathIsValidNumber(initial_width) ||
         !MathIsValidNumber(remaining_low) ||
         !MathIsValidNumber(remaining_high) ||
         !MathIsValidNumber(remaining_width) ||
         !MathIsValidNumber(fill_percent) ||
         !MathIsValidNumber(displacement_percent) ||
         !MathIsValidNumber(threshold_percent) ||
         !MathIsValidNumber(gap_points) ||
         !MathIsValidNumber(gap_percent) ||
         !MathIsValidNumber(middle_body_ratio) ||
         !MathIsValidNumber(directional_efficiency) ||
         !MathIsValidNumber(quality_score) ||
         zone_low<=0.0 || zone_high<=zone_low ||
         initial_width<=0.0 ||
         midpoint<zone_low || midpoint>zone_high ||
         remaining_low<zone_low-FTS_FVG_EPSILON ||
         remaining_high>zone_high+FTS_FVG_EPSILON ||
         remaining_high<remaining_low ||
         fill_percent<0.0 || fill_percent>100.0 ||
         gap_points<0.0 || gap_percent<0.0 ||
         middle_body_ratio<0.0 || middle_body_ratio>1.0 ||
         directional_efficiency<0.0 || directional_efficiency>1.0 ||
         quality_score<0.0 || quality_score>100.0 ||
         age_bars<0 || touch_count<0 ||
         StringLen(fingerprint)==0 ||
         StringLen(validation_code)==0 ||
         StringLen(validation_reason)==0)
        {
         validation_error="FVG zone contract is invalid.";
         return(false);
        }
      if(geometry_mode!=FTS_FVG_GEOMETRY_WICK_TO_WICK &&
         geometry_mode!=FTS_FVG_GEOMETRY_BODY_TO_BODY &&
         geometry_mode!=FTS_FVG_GEOMETRY_HYBRID)
        {
         validation_error="FVG zone geometry mode is invalid.";
         return(false);
        }
      if(overlap_class!=FTS_FVG_OVERLAP_CLASS_NONE &&
         overlap_class!=FTS_FVG_OVERLAP_CLASS_PARTIAL &&
         overlap_class!=FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE &&
         overlap_class!=FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING &&
         overlap_class!=FTS_FVG_OVERLAP_CLASS_EXACT)
        {
         validation_error="FVG zone overlap classification is invalid.";
         return(false);
        }
      if(quality_class!=FTS_FVG_QUALITY_UNCLASSIFIED &&
         quality_class!=FTS_FVG_QUALITY_BASIC &&
         quality_class!=FTS_FVG_QUALITY_INSTITUTIONAL &&
         quality_class!=FTS_FVG_QUALITY_PREMIUM)
        {
         validation_error="FVG zone quality classification is invalid.";
         return(false);
        }
      if(!institutional_validated)
        {
         validation_error=
            "Committed FVG zone lacks institutional validation.";
         return(false);
        }
      if(quality_class==FTS_FVG_QUALITY_UNCLASSIFIED)
        {
         validation_error=
            "Institutionally validated FVG cannot remain unclassified.";
         return(false);
        }
      if(active && IsTerminal())
        {
         validation_error="Terminal FVG cannot remain active.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSFairValueGapEvent
  {
   ulong event_id;
   ulong fvg_id;
   ENUM_FTS_FVG_EVENT_TYPE event_type;
   ENUM_FTS_FVG_STATE previous_state;
   ENUM_FTS_FVG_STATE resulting_state;
   datetime event_time;
   double event_price;
   double fill_percent;
   bool terminal;
   bool valid;
   string fingerprint;
   string reason;

   void Reset()
     {
      event_id=0;
      fvg_id=0;
      event_type=FTS_FVG_EVENT_NONE;
      previous_state=FTS_FVG_STATE_UNINITIALIZED;
      resulting_state=FTS_FVG_STATE_UNINITIALIZED;
      event_time=0;
      event_price=0.0;
      fill_percent=0.0;
      terminal=false;
      valid=false;
      fingerprint="";
      reason="";
     }
  };

struct SFTSFairValueGapStatistics
  {
   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;
   ulong bullish_created;
   ulong bearish_created;
   ulong first_touches;
   ulong partial_fills;
   ulong full_fills;
   ulong invalidations;
   ulong expirations;
   ulong duplicate_detections;
   ulong lifecycle_events;

   // Phase 27.5 Part 2A.4 — institutional audit statistics.
   ulong audit_runs;
   ulong successful_audits;
   ulong warning_audits;
   ulong failed_audits;
   ulong migration_audits;
   ulong migration_failures;
   ulong runtime_integrity_checks;
   ulong runtime_integrity_failures;
   ulong runtime_integrity_warnings;
   SFTSFVGAcceptanceStatistics acceptance;
   SFTSFVGRejectionStatistics rejections;

   datetime last_refresh_time;
   datetime last_success_time;
   datetime last_failure_time;
   datetime last_audit_time;
   string last_audit_summary;
   string last_error;

   void Reset()
     {
      refresh_attempts=0;
      successful_refreshes=0;
      failed_refreshes=0;
      bullish_created=0;
      bearish_created=0;
      first_touches=0;
      partial_fills=0;
      full_fills=0;
      invalidations=0;
      expirations=0;
      duplicate_detections=0;
      lifecycle_events=0;
      audit_runs=0;
      successful_audits=0;
      warning_audits=0;
      failed_audits=0;
      migration_audits=0;
      migration_failures=0;
      runtime_integrity_checks=0;
      runtime_integrity_failures=0;
      runtime_integrity_warnings=0;
      acceptance.Reset();
      rejections.Reset();
      last_refresh_time=0;
      last_success_time=0;
      last_failure_time=0;
      last_audit_time=0;
      last_audit_summary="";
      last_error="";
     }

   bool ValidateAuditAccounting(string &error_message) const
     {
      error_message="";

      string acceptance_error="";
      if(!acceptance.Validate(acceptance_error))
        {
         error_message=acceptance_error;
         return(false);
        }

      if(acceptance.candidates_rejected!=rejections.Total())
        {
         error_message=
            "FVG rejection counters do not equal total rejected candidates.";
         return(false);
        }

      if(successful_audits+warning_audits+failed_audits!=
         audit_runs)
        {
         error_message=
            "FVG audit result counters do not equal audit runs.";
         return(false);
        }

      if(runtime_integrity_failures+
         runtime_integrity_warnings>
         runtime_integrity_checks)
        {
         error_message=
            "FVG runtime integrity totals are inconsistent.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSFairValueGapSnapshot
  {
   ulong snapshot_id;
   ulong snapshot_generation;
   string snapshot_fingerprint;
   ulong publication_sequence;
   datetime published_time;
   bool publication_authorized;
   ulong analysis_cycle_id;
   ulong source_snapshot_generation;
   ulong structure_event_id;
   string structure_fingerprint;
   ulong liquidity_event_id;
   string liquidity_fingerprint;
   bool committed;
   bool current;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   datetime generated_time;
   int total_count;
   int active_count;
   int bullish_active_count;
   int bearish_active_count;
   int partially_filled_count;
   int filled_count;
   int invalidated_count;
   int expired_count;
   ulong latest_fvg_id;
   string latest_fingerprint;
   bool synchronized;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      snapshot_id=0;
      snapshot_generation=0;
      snapshot_fingerprint="";
      publication_sequence=0;
      published_time=0;
      publication_authorized=false;
      analysis_cycle_id=0;
      source_snapshot_generation=0;
      structure_event_id=0;
      structure_fingerprint="";
      liquidity_event_id=0;
      liquidity_fingerprint="";
      committed=false;
      current=false;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      generated_time=0;
      total_count=0;
      active_count=0;
      bullish_active_count=0;
      bearish_active_count=0;
      partially_filled_count=0;
      filled_count=0;
      invalidated_count=0;
      expired_count=0;
      latest_fvg_id=0;
      latest_fingerprint="";
      synchronized=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid || snapshot_id==0 || snapshot_generation==0 ||
         StringLen(snapshot_fingerprint)==0 ||
         analysis_cycle_id==0 ||
         source_snapshot_generation==0 ||
         structure_event_id==0 ||
         StringLen(structure_fingerprint)==0 ||
         liquidity_event_id==0 ||
         StringLen(liquidity_fingerprint)==0 ||
         !committed || !current ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT || closed_bar_time<=0 ||
         generated_time<=0 || total_count<0 || active_count<0 ||
         bullish_active_count<0 || bearish_active_count<0 ||
         partially_filled_count<0 || filled_count<0 ||
         invalidated_count<0 || expired_count<0 ||
         active_count>total_count ||
         bullish_active_count+bearish_active_count>active_count ||
         !synchronized)
        {
         validation_error="FVG snapshot is invalid.";
         return(false);
        }
      if(publication_authorized &&
         (publication_sequence==0 || published_time<=0))
        {
         validation_error=
            "Published FVG snapshot lacks publication audit metadata.";
         return(false);
        }

      if(total_count>0 &&
         (latest_fvg_id==0 || StringLen(latest_fingerprint)==0))
        {
         validation_error="FVG snapshot lacks latest-zone provenance.";
         return(false);
        }
      return(true);
     }
  };

string FTSBuildFVGSnapshotFingerprint(
   const ulong snapshot_id,
   const ulong snapshot_generation,
   const ulong analysis_cycle_id,
   const ulong source_snapshot_generation,
   const ulong structure_event_id,
   const string structure_fingerprint,
   const ulong liquidity_event_id,
   const string liquidity_fingerprint,
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const datetime closed_bar_time,
   const int total_count,
   const int active_count,
   const int bullish_active_count,
   const int bearish_active_count,
   const ulong latest_fvg_id,
   const string latest_fingerprint)
  {
   return(StringFormat(
      "FVG_SNAPSHOT|%I64u|%I64u|%I64u|%I64u|%I64u|%s|%I64u|%s|%s|%d|%I64d|%d|%d|%d|%d|%I64u|%s",
      snapshot_id,
      snapshot_generation,
      analysis_cycle_id,
      source_snapshot_generation,
      structure_event_id,
      structure_fingerprint,
      liquidity_event_id,
      liquidity_fingerprint,
      symbol,
      (int)timeframe,
      (long)closed_bar_time,
      total_count,
      active_count,
      bullish_active_count,
      bearish_active_count,
      latest_fvg_id,
      latest_fingerprint));
  }

string FTSFVGDirectionToString(const ENUM_FTS_FVG_DIRECTION direction)
  {
   if(direction==FTS_FVG_BULLISH)
      return("BULLISH");
   if(direction==FTS_FVG_BEARISH)
      return("BEARISH");
   return("NONE");
  }

string FTSFVGStateToString(const ENUM_FTS_FVG_STATE state)
  {
   switch(state)
     {
      case FTS_FVG_STATE_ACTIVE:           return("ACTIVE");
      case FTS_FVG_STATE_PARTIALLY_FILLED: return("PARTIALLY_FILLED");
      case FTS_FVG_STATE_FILLED:           return("FILLED");
      case FTS_FVG_STATE_INVALIDATED:      return("INVALIDATED");
      case FTS_FVG_STATE_EXPIRED:          return("EXPIRED");
      case FTS_FVG_STATE_ARCHIVED:         return("ARCHIVED");
      default:                             return("UNINITIALIZED");
     }
  }

string FTSBuildFVGFingerprint(const string symbol,
                              const ENUM_TIMEFRAMES timeframe,
                              const ENUM_FTS_FVG_DIRECTION direction,
                              const datetime older_time,
                              const datetime newer_time,
                              const double zone_low,
                              const double zone_high)
  {
   return(StringFormat("%s|%d|%d|%I64d|%I64d|%.10f|%.10f",
                       symbol,
                       (int)timeframe,
                       (int)direction,
                       (long)older_time,
                       (long)newer_time,
                       zone_low,
                       zone_high));
  }

string FTSBuildFVGEventFingerprint(const ulong fvg_id,
                                   const ENUM_FTS_FVG_EVENT_TYPE event_type,
                                   const datetime event_time,
                                   const double fill_percent)
  {
   return(StringFormat("%I64u|%d|%I64d|%.4f",
                       fvg_id,
                       (int)event_type,
                       (long)event_time,
                       fill_percent));
  }

class CFTSFairValueGapEngine
  {
private:
   SFTSFairValueGapConfig      m_config;
   ENUM_FTS_FVG_ENGINE_STATE   m_state;
   SFTSFairValueGap            m_zones[];
   SFTSFairValueGapEvent       m_events[];
   SFTSFairValueGapStatistics  m_statistics;
   SFTSFairValueGapSnapshot    m_snapshot;
   SFTSFairValueGapSnapshot    m_published_snapshot;
   ulong                       m_publication_sequence;
   ulong                       m_last_published_cycle_id;
   ulong                       m_last_published_source_generation;
   string                      m_last_published_fingerprint;
   ulong                       m_next_fvg_id;
   ulong                       m_next_event_id;
   ulong                       m_next_snapshot_id;
   datetime                    m_last_processed_closed_bar;
   double                      m_point;
   int                         m_digits;
   CFTSEventBus                *m_event_bus;

   // Phase 27.5 Part 2A.4 — institutional audit state.
   SFTSFVGCycleAudit           m_cycle_audit;
   SFTSFVGIntegrityFinding     m_integrity_findings[];
   ulong                       m_next_audit_id;

   // Phase 27.5 Correction Pass #1 — durable last-attempt diagnostics.
   // This state intentionally remains outside analytical rollback ownership.
   SFTSFVGCycleAudit           m_last_attempt_audit;
   SFTSFVGIntegrityFinding     m_last_attempt_integrity_findings[];
   bool                        m_last_attempt_audit_available;

   // Phase 27.5 Part 1A.1 — immutable analytical provenance state.
   ulong                       m_bound_analysis_cycle_id;
   ulong                       m_bound_snapshot_generation;
   datetime                    m_bound_closed_bar_time;
   ulong                       m_bound_structure_event_id;
   string                      m_bound_structure_fingerprint;
   ulong                       m_bound_liquidity_event_id;
   string                      m_bound_liquidity_fingerprint;

   // Phase 27.5 Part 1B — rollback-safe transaction backup state.
   bool                         m_transaction_active;
   SFTSFairValueGap             m_transaction_zones_backup[];
   SFTSFairValueGapEvent        m_transaction_events_backup[];
   SFTSFairValueGapStatistics   m_transaction_statistics_backup;
   SFTSFairValueGapSnapshot     m_transaction_snapshot_backup;
   SFTSFairValueGapSnapshot     m_transaction_published_snapshot_backup;
   ulong                        m_transaction_publication_sequence_backup;
   ulong                        m_transaction_last_published_cycle_id_backup;
   ulong                        m_transaction_last_published_source_generation_backup;
   string                       m_transaction_last_published_fingerprint_backup;
   ulong                        m_transaction_next_fvg_id_backup;
   ulong                        m_transaction_next_event_id_backup;
   ulong                        m_transaction_next_snapshot_id_backup;
   datetime                     m_transaction_last_processed_bar_backup;

   // D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): BindClosedBarCycle() commits the new
   // m_bound_* authority *before* Refresh()/WarmUp() ever calls BeginTransaction(), so the ordinary
   // transaction backup above -- captured at BeginTransaction() time -- always holds the *new*,
   // already-applied binding rather than the previous cycle's committed one. Without a separate
   // pre-bind backup, a Refresh()/WarmUp() failure after a successful Bind() permanently orphans
   // m_bound_closed_bar_time at the failed bar: RollbackTransaction() restores everything else, but
   // has nothing to restore the binding to, and every future Bind() attempt then fails forever with
   // "Previous FVG analytical authority has not been committed." These fields are populated by
   // BindClosedBarCycle() itself (the only place that knows the pre-overwrite values) and consumed by
   // RollbackTransaction() so a failed cycle's binding is undone along with the rest of its state.
   ulong                        m_transaction_bound_analysis_cycle_id_backup;
   ulong                        m_transaction_bound_snapshot_generation_backup;
   datetime                     m_transaction_bound_closed_bar_time_backup;
   ulong                        m_transaction_bound_structure_event_id_backup;
   string                       m_transaction_bound_structure_fingerprint_backup;
   ulong                        m_transaction_bound_liquidity_event_id_backup;
   string                       m_transaction_bound_liquidity_fingerprint_backup;

   // Phase 27.5 Part 2A.4 — rollback-safe audit backup state.
   SFTSFVGCycleAudit            m_transaction_cycle_audit_backup;
   SFTSFVGIntegrityFinding      m_transaction_integrity_findings_backup[];
   ulong                        m_transaction_next_audit_id_backup;

   bool IsOperational() const
     {
      return(m_state==FTS_FVG_ENGINE_INITIALIZED ||
             m_state==FTS_FVG_ENGINE_RUNNING ||
             m_state==FTS_FVG_ENGINE_STOPPED);
     }

   double NormalizePrice(const double price) const
     {
      return(NormalizeDouble(price,m_digits));
     }

   // Phase 27.5 Part 1A.2 — validate locally bound Market Structure provenance.
   bool ValidateBoundStructureProvenance(string &error_message) const
     {
      error_message="";

      const bool has_id=(m_bound_structure_event_id!=0);
      const bool has_fingerprint=
         (StringLen(m_bound_structure_fingerprint)>0);

      if(has_id!=has_fingerprint)
        {
         error_message=
            "Market Structure provenance is only partially bound.";
         return(false);
        }

      return(true);
     }

   // Phase 27.5 Part 1A.2 — validate locally bound Liquidity provenance.
   bool ValidateBoundLiquidityProvenance(string &error_message) const
     {
      error_message="";

      const bool has_id=(m_bound_liquidity_event_id!=0);
      const bool has_fingerprint=
         (StringLen(m_bound_liquidity_fingerprint)>0);

      if(has_id!=has_fingerprint)
        {
         error_message=
            "Liquidity provenance is only partially bound.";
         return(false);
        }

      return(true);
     }

   // Phase 27.5 Part 1A.2 — reject zero or regressing snapshot generations.
   bool ValidateSnapshotGenerationCurrent(
      const ulong snapshot_generation,
      string &error_message) const
     {
      error_message="";

      if(snapshot_generation==0)
        {
         error_message="Snapshot generation cannot be zero.";
         return(false);
        }

      if(m_bound_snapshot_generation!=0 &&
         snapshot_generation<m_bound_snapshot_generation)
        {
         error_message="Snapshot generation regression detected.";
         return(false);
        }

      return(true);
     }

   // Phase 27.5 Part 1A.2 — reject invalid or regressing cycle ownership.
   bool ValidateBoundClosedBarCycle(
      const ulong analysis_cycle_id,
      const datetime closed_bar_time,
      string &error_message) const
     {
      error_message="";

      if(analysis_cycle_id==0)
        {
         error_message="Analysis cycle identifier is invalid.";
         return(false);
        }

      if(closed_bar_time<=0)
        {
         error_message="Closed-bar timestamp is invalid.";
         return(false);
        }

      if(m_bound_analysis_cycle_id!=0 &&
         analysis_cycle_id<m_bound_analysis_cycle_id)
        {
         error_message="Analysis cycle regression detected.";
         return(false);
        }

      if(m_bound_closed_bar_time!=0 &&
         closed_bar_time<m_bound_closed_bar_time)
        {
         error_message="Closed-bar timestamp regression detected.";
         return(false);
        }

      return(true);
     }

   // Phase 27.5 Part 1A.4 — validate the complete bound authority
   // for a specific closed-bar execution context.
   bool ValidateIntegratedProvenance(
      const datetime closed_bar_time,
      string &error_message) const
     {
      error_message="";

      if(m_bound_analysis_cycle_id==0)
        {
         error_message="FVG analytical cycle provenance is not bound.";
         return(false);
        }

      if(m_bound_snapshot_generation==0)
        {
         error_message="FVG source snapshot generation is not bound.";
         return(false);
        }

      if(m_bound_closed_bar_time<=0)
        {
         error_message="FVG closed-bar provenance is not bound.";
         return(false);
        }

      if(closed_bar_time<=0 ||
         closed_bar_time!=m_bound_closed_bar_time)
        {
         error_message=StringFormat(
            "FVG closed-bar provenance mismatch. Bound=%I64d requested=%I64d.",
            (long)m_bound_closed_bar_time,
            (long)closed_bar_time);
         return(false);
        }

      string validation_error="";
      if(!ValidateBoundStructureProvenance(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(m_bound_structure_event_id==0 ||
         StringLen(m_bound_structure_fingerprint)==0)
        {
         error_message="Market Structure provenance is required.";
         return(false);
        }

      if(!ValidateBoundLiquidityProvenance(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(m_bound_liquidity_event_id==0 ||
         StringLen(m_bound_liquidity_fingerprint)==0)
        {
         error_message="Liquidity provenance is required.";
         return(false);
        }

      if(!ValidateSnapshotGenerationCurrent(
            m_bound_snapshot_generation,
            validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   bool ValidateSnapshotFingerprint(
      const SFTSFairValueGapSnapshot &snapshot,
      string &error_message) const
     {
      error_message="";

      const string expected=
         FTSBuildFVGSnapshotFingerprint(
            snapshot.snapshot_id,
            snapshot.snapshot_generation,
            snapshot.analysis_cycle_id,
            snapshot.source_snapshot_generation,
            snapshot.structure_event_id,
            snapshot.structure_fingerprint,
            snapshot.liquidity_event_id,
            snapshot.liquidity_fingerprint,
            snapshot.symbol,
            snapshot.timeframe,
            snapshot.closed_bar_time,
            snapshot.total_count,
            snapshot.active_count,
            snapshot.bullish_active_count,
            snapshot.bearish_active_count,
            snapshot.latest_fvg_id,
            snapshot.latest_fingerprint);

      if(snapshot.snapshot_fingerprint!=expected)
        {
         error_message="FVG snapshot fingerprint verification failed.";
         return(false);
        }

      return(true);
     }

   bool ValidateSnapshotCurrency(
      const SFTSFairValueGapSnapshot &snapshot,
      string &error_message) const
     {
      error_message="";

      if(snapshot.analysis_cycle_id!=m_bound_analysis_cycle_id ||
         snapshot.source_snapshot_generation!=
            m_bound_snapshot_generation ||
         snapshot.closed_bar_time!=m_bound_closed_bar_time ||
         snapshot.structure_event_id!=m_bound_structure_event_id ||
         snapshot.structure_fingerprint!=
            m_bound_structure_fingerprint ||
         snapshot.liquidity_event_id!=m_bound_liquidity_event_id ||
         snapshot.liquidity_fingerprint!=
            m_bound_liquidity_fingerprint)
        {
         error_message=
            "FVG snapshot is stale relative to current bound authority.";
         return(false);
        }

      return(true);
     }

   bool ValidatePublicationAuthority(
      const SFTSFairValueGapSnapshot &candidate,
      string &error_message) const
     {
      error_message="";

      if(!m_transaction_active)
        {
         error_message=
            "FVG snapshot publication requires an active transaction.";
         return(false);
        }

      string validation_error="";
      if(!candidate.Validate(validation_error))
        {
         error_message=
            "FVG candidate snapshot is invalid: "+validation_error;
         return(false);
        }

      if(!ValidateSnapshotFingerprint(candidate,validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(!ValidateSnapshotCurrency(candidate,validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(candidate.snapshot_generation==0 ||
         candidate.analysis_cycle_id==0 ||
         candidate.closed_bar_time<=0)
        {
         error_message="FVG publication authority is incomplete.";
         return(false);
        }

      // The audit report is the final analytical publication gate.
      if(!m_cycle_audit.valid ||
         !m_cycle_audit.committed)
        {
         error_message=
            "FVG publication requires a committed institutional cycle audit.";
         return(false);
        }

      if(m_cycle_audit.analysis_cycle_id!=
            candidate.analysis_cycle_id ||
         m_cycle_audit.source_snapshot_generation!=
            candidate.source_snapshot_generation ||
         m_cycle_audit.closed_bar_time!=
            candidate.closed_bar_time)
        {
         error_message=
            "FVG publication snapshot and cycle-audit authority do not match.";
         return(false);
        }

      if(m_cycle_audit.result==FTS_FVG_AUDIT_FAILED ||
         m_cycle_audit.integrity_failures>0)
        {
         error_message=
            "FVG publication vetoed by failed institutional cycle audit.";
         return(false);
        }

      if(m_cycle_audit.result!=FTS_FVG_AUDIT_PASSED &&
         m_cycle_audit.result!=FTS_FVG_AUDIT_PASSED_WITH_WARNING)
        {
         error_message=
            "FVG publication audit result is not publishable.";
         return(false);
        }

      if(m_published_snapshot.valid)
        {
         if(candidate.analysis_cycle_id<
            m_last_published_cycle_id)
           {
            error_message="FVG publication cycle regression detected.";
            return(false);
           }

         if(candidate.source_snapshot_generation<
            m_last_published_source_generation)
           {
            error_message=
               "FVG publication source-generation regression detected.";
            return(false);
           }

         const bool same_cycle=
            (candidate.analysis_cycle_id==
             m_last_published_cycle_id);
         const bool same_generation=
            (candidate.source_snapshot_generation==
             m_last_published_source_generation);

         if(same_cycle!=same_generation)
           {
            error_message=
               "FVG publication cycle and generation are inconsistent.";
            return(false);
           }

         if(same_cycle &&
            candidate.snapshot_fingerprint!=
               m_last_published_fingerprint)
           {
            error_message=
               "Conflicting FVG publication detected for the same cycle.";
            return(false);
           }
        }

      return(true);
     }

   bool PublishCommittedSnapshot(string &error_message)
     {
      error_message="";

      string authority_error="";
      if(!ValidatePublicationAuthority(m_snapshot,authority_error))
        {
         error_message=authority_error;
         return(false);
        }

      // An identical publication request for the same cycle is idempotent.
      if(m_published_snapshot.valid &&
         m_snapshot.analysis_cycle_id==
            m_last_published_cycle_id &&
         m_snapshot.source_snapshot_generation==
            m_last_published_source_generation &&
         m_snapshot.snapshot_fingerprint==
            m_last_published_fingerprint)
        {
         return(true);
        }

      SFTSFairValueGapSnapshot published=m_snapshot;
      published.publication_sequence=m_publication_sequence+1;
      published.published_time=TimeCurrent();
      published.publication_authorized=true;
      published.committed=true;
      published.current=true;
      published.synchronized=true;
      published.valid=true;
      published.message=
         "Authoritative Fair Value Gap snapshot published after institutional audit commitment.";

      string validation_error="";
      if(!published.Validate(validation_error))
        {
         error_message=
            "Published FVG snapshot validation failed: "+
            validation_error;
         return(false);
        }

      if(!ValidateSnapshotFingerprint(published,validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(!ValidateSnapshotCurrency(published,validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      // Atomic publication swap. No consumer can observe the candidate
      // until all snapshot and audit authority checks have succeeded.
      m_published_snapshot=published;
      m_publication_sequence=published.publication_sequence;
      m_last_published_cycle_id=published.analysis_cycle_id;
      m_last_published_source_generation=
         published.source_snapshot_generation;
      m_last_published_fingerprint=
         published.snapshot_fingerprint;

      return(true);
     }

   // Publishes granular per-zone EventBus notifications for zones whose
   // creation, full-fill, or invalidation transition belongs to the cycle
   // just finalized by PublishCommittedSnapshot(). Called only after the
   // aggregate snapshot publication above has already succeeded, mirroring
   // the commit-then-publish pattern already used by PublishCommittedSnapshot
   // itself: the EventBus is told about a transition only once this engine
   // has already accepted it as authoritative for the current cycle.
   bool PublishCommittedZoneEvents(
      const datetime closed_bar_time,
      string &error_message)
     {
      error_message="";

      if(!m_config.publish_events || m_event_bus==NULL)
         return(true);

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap zone=m_zones[index];

         if(zone.creation_time==closed_bar_time)
           {
            if(!PublishZoneEvent(zone,FTS_EVENT_FVG_COMMITTED,error_message))
               return(false);
           }

         if(zone.fully_filled &&
            zone.full_fill_time==closed_bar_time)
           {
            if(!PublishZoneEvent(zone,FTS_EVENT_FVG_FILLED,error_message))
               return(false);
           }

         if(zone.invalidated &&
            zone.invalidation_time==closed_bar_time)
           {
            if(!PublishZoneEvent(zone,FTS_EVENT_FVG_INVALIDATED,error_message))
               return(false);
           }
        }

      return(true);
     }

   bool PublishZoneEvent(
      const SFTSFairValueGap &zone,
      const ENUM_FTS_EVENT_TYPE event_type,
      string &error_message)
     {
      error_message="";

      SFTSEvent bus_event;
      bus_event.Reset();
      bus_event.source="FairValueGapEngine";
      bus_event.symbol=zone.symbol;
      bus_event.timeframe=zone.timeframe;
      bus_event.integer_value_1=(long)zone.fvg_id;
      bus_event.integer_value_2=(long)zone.direction;
      bus_event.double_value_1=zone.zone_low;
      bus_event.double_value_2=zone.zone_high;
      bus_event.datetime_value_1=zone.last_update_time;
      bus_event.text_value_1=zone.fingerprint;
      bus_event.text_value_2=zone.validation_reason;

      // PublishCommittedContextEvent() suppresses duplicates by fingerprint
      // string alone, not by (fingerprint, event_type). A zone's own
      // fingerprint is built from its immutable geometry and stays the same
      // across its whole lifecycle, so passing zone.fingerprint unmodified
      // for FILLED/INVALIDATED would be silently swallowed as a "duplicate"
      // of the COMMITTED publish that already consumed that fingerprint.
      // Combining the zone fingerprint with the event type gives each
      // transition its own dedup key while still deterministically
      // suppressing a genuine re-publish of the same transition.
      const string transition_fingerprint=
         StringFormat("%s|%d",zone.fingerprint,(int)event_type);

      bool duplicate_suppressed=false;
      string publish_error="";

      if(!m_event_bus.PublishCommittedContextEvent(
            transition_fingerprint,
            event_type,
            bus_event,
            duplicate_suppressed,
            publish_error))
        {
         error_message=
            "FVG committed zone-event publication failed: "+publish_error;
         return(false);
        }

      return(true);
     }

   bool CopyZonesExplicit(
      const SFTSFairValueGap &source[],
      SFTSFairValueGap &destination[],
      string &error_message) const
     {
      error_message="";
      ArrayFree(destination);

      const int count=ArraySize(source);
      if(count<=0)
         return(true);

      if(ArrayResize(destination,count)!=count)
        {
         error_message="Unable to allocate FVG zone transaction storage.";
         ArrayFree(destination);
         return(false);
        }

      for(int index=0;index<count;index++)
         destination[index]=source[index];

      return(true);
     }

   bool CopyEventsExplicit(
      const SFTSFairValueGapEvent &source[],
      SFTSFairValueGapEvent &destination[],
      string &error_message) const
     {
      error_message="";
      ArrayFree(destination);

      const int count=ArraySize(source);
      if(count<=0)
         return(true);

      if(ArrayResize(destination,count)!=count)
        {
         error_message="Unable to allocate FVG event transaction storage.";
         ArrayFree(destination);
         return(false);
        }

      for(int index=0;index<count;index++)
         destination[index]=source[index];

      return(true);
     }

   bool CopyIntegrityFindingsExplicit(
      const SFTSFVGIntegrityFinding &source[],
      SFTSFVGIntegrityFinding &destination[],
      string &error_message) const
     {
      error_message="";
      ArrayFree(destination);

      const int count=ArraySize(source);
      if(count<=0)
         return(true);

      if(ArrayResize(destination,count)!=count)
        {
         error_message=
            "Unable to allocate FVG integrity-finding transaction storage.";
         ArrayFree(destination);
         return(false);
        }

      for(int index=0;index<count;index++)
         destination[index]=source[index];

      return(true);
     }


   bool PreserveLastAttemptAudit(string &error_message)
     {
      error_message="";

      if(!m_cycle_audit.valid)
        {
         error_message=
            "Cannot preserve an unavailable FVG cycle-audit report.";
         return(false);
        }

      string copy_error="";
      if(!CopyIntegrityFindingsExplicit(
            m_integrity_findings,
            m_last_attempt_integrity_findings,
            copy_error))
        {
         error_message=copy_error;
         return(false);
        }

      SFTSFVGCycleAudit durable=m_cycle_audit;
      durable.committed=true;

      string validation_error="";
      if(!durable.Validate(validation_error))
        {
         ArrayFree(m_last_attempt_integrity_findings);
         error_message=
            "Durable FVG diagnostic audit validation failed: "+
            validation_error;
         return(false);
        }

      m_last_attempt_audit=durable;
      m_last_attempt_audit_available=true;
      return(true);
     }


   bool BeginTransaction(string &error_message)
     {
      error_message="";

      if(m_transaction_active)
        {
         error_message="An FVG state transaction is already active.";
         return(false);
        }

      string copy_error="";
      if(!CopyZonesExplicit(m_zones,
                            m_transaction_zones_backup,
                            copy_error))
        {
         error_message=copy_error;
         return(false);
        }

      if(!CopyEventsExplicit(m_events,
                             m_transaction_events_backup,
                             copy_error))
        {
         ArrayFree(m_transaction_zones_backup);
         error_message=copy_error;
         return(false);
        }

      m_transaction_statistics_backup=m_statistics;
      m_transaction_snapshot_backup=m_snapshot;
      m_transaction_published_snapshot_backup=m_published_snapshot;
      m_transaction_publication_sequence_backup=
         m_publication_sequence;
      m_transaction_last_published_cycle_id_backup=
         m_last_published_cycle_id;
      m_transaction_last_published_source_generation_backup=
         m_last_published_source_generation;
      m_transaction_last_published_fingerprint_backup=
         m_last_published_fingerprint;
      m_transaction_next_fvg_id_backup=m_next_fvg_id;
      m_transaction_next_event_id_backup=m_next_event_id;
      m_transaction_next_snapshot_id_backup=m_next_snapshot_id;
      m_transaction_last_processed_bar_backup=
         m_last_processed_closed_bar;
      m_transaction_cycle_audit_backup=m_cycle_audit;
      if(!CopyIntegrityFindingsExplicit(
            m_integrity_findings,
            m_transaction_integrity_findings_backup,
            copy_error))
        {
         ArrayFree(m_transaction_zones_backup);
         ArrayFree(m_transaction_events_backup);
         error_message=copy_error;
         return(false);
        }
      m_transaction_next_audit_id_backup=m_next_audit_id;
      m_transaction_active=true;
      return(true);
     }

   bool RollbackTransaction(string &error_message)
     {
      error_message="";

      if(!m_transaction_active)
         return(true);

      string restore_error="";
      if(!CopyZonesExplicit(m_transaction_zones_backup,
                            m_zones,
                            restore_error))
        {
         error_message=
            "Critical FVG rollback failure while restoring zones: "+
            restore_error;
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      if(!CopyEventsExplicit(m_transaction_events_backup,
                             m_events,
                             restore_error))
        {
         error_message=
            "Critical FVG rollback failure while restoring events: "+
            restore_error;
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      m_statistics=m_transaction_statistics_backup;
      m_snapshot=m_transaction_snapshot_backup;
      m_published_snapshot=
         m_transaction_published_snapshot_backup;
      m_publication_sequence=
         m_transaction_publication_sequence_backup;
      m_last_published_cycle_id=
         m_transaction_last_published_cycle_id_backup;
      m_last_published_source_generation=
         m_transaction_last_published_source_generation_backup;
      m_last_published_fingerprint=
         m_transaction_last_published_fingerprint_backup;
      m_next_fvg_id=m_transaction_next_fvg_id_backup;
      m_next_event_id=m_transaction_next_event_id_backup;
      m_next_snapshot_id=m_transaction_next_snapshot_id_backup;
      m_last_processed_closed_bar=
         m_transaction_last_processed_bar_backup;
      // D12: undo BindClosedBarCycle()'s pre-transaction authority claim along with everything else --
      // see the m_transaction_bound_*_backup field declarations for why this is required.
      m_bound_analysis_cycle_id=
         m_transaction_bound_analysis_cycle_id_backup;
      m_bound_snapshot_generation=
         m_transaction_bound_snapshot_generation_backup;
      m_bound_closed_bar_time=
         m_transaction_bound_closed_bar_time_backup;
      m_bound_structure_event_id=
         m_transaction_bound_structure_event_id_backup;
      m_bound_structure_fingerprint=
         m_transaction_bound_structure_fingerprint_backup;
      m_bound_liquidity_event_id=
         m_transaction_bound_liquidity_event_id_backup;
      m_bound_liquidity_fingerprint=
         m_transaction_bound_liquidity_fingerprint_backup;
      m_cycle_audit=m_transaction_cycle_audit_backup;
      if(!CopyIntegrityFindingsExplicit(
            m_transaction_integrity_findings_backup,
            m_integrity_findings,
            restore_error))
        {
         error_message=
            "Critical FVG rollback failure while restoring integrity findings: "+
            restore_error;
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }
      // Preserve audit-ID monotonicity when a durable failed audit was
      // generated during the rolled-back analytical transaction.
      if(m_next_audit_id<m_transaction_next_audit_id_backup)
         m_next_audit_id=m_transaction_next_audit_id_backup;

      ArrayFree(m_transaction_zones_backup);
      ArrayFree(m_transaction_events_backup);
      ArrayFree(m_transaction_integrity_findings_backup);
      m_transaction_cycle_audit_backup.Reset();
      m_transaction_next_audit_id_backup=0;
      m_transaction_active=false;
      return(true);
     }

   void CommitTransaction()
     {
      ArrayFree(m_transaction_zones_backup);
      ArrayFree(m_transaction_events_backup);
      m_transaction_snapshot_backup.Reset();
      m_transaction_published_snapshot_backup.Reset();
      m_transaction_publication_sequence_backup=0;
      m_transaction_last_published_cycle_id_backup=0;
      m_transaction_last_published_source_generation_backup=0;
      m_transaction_last_published_fingerprint_backup="";
      m_transaction_cycle_audit_backup.Reset();
      ArrayFree(m_transaction_integrity_findings_backup);
      m_transaction_next_audit_id_backup=0;
      m_transaction_active=false;
     }

   bool ValidateEventContract(
      const SFTSFairValueGapEvent &event,
      string &error_message) const
     {
      error_message="";

      if(!event.valid ||
         event.event_id==0 ||
         event.fvg_id==0 ||
         event.event_type==FTS_FVG_EVENT_NONE ||
         event.event_time<=0 ||
         !MathIsValidNumber(event.event_price) ||
         !MathIsValidNumber(event.fill_percent) ||
         event.fill_percent<0.0 ||
         event.fill_percent>100.0 ||
         StringLen(event.fingerprint)==0)
        {
         error_message="FVG lifecycle event contract is invalid.";
         return(false);
        }

      return(true);
     }

   // Discovery Item D12 (docs/institutional-roadmap/D12-pipeline-invariant-audit.md): this function is
   // called twice per WarmUp()/Refresh() pass -- once before this cycle's own PublishCommittedSnapshot()
   // and once after. Before that publish, m_published_snapshot legitimately still holds the *previous*
   // cycle's data (that is correct, not stale); only after this cycle's own publish should it match the
   // current m_bound_* identity. require_current_publication distinguishes the two calls so the
   // pre-publish call does not incorrectly demand a match that cannot exist yet -- proven root cause of
   // the "FVG snapshot is stale relative to current bound authority" failure, confirmed by direct
   // diagnostic instrumentation showing the mismatch was always exactly one cycle behind (bound = this
   // cycle, snapshot = the prior successfully published cycle).
   bool ValidateTransactionState(
      const datetime closed_bar_time,
      const bool require_current_publication,
      string &error_message) const
     {
      error_message="";

      if(!m_transaction_active)
        {
         error_message="FVG transaction validation requires an active transaction.";
         return(false);
        }

      string provenance_error="";
      if(!ValidateIntegratedProvenance(closed_bar_time,
                                       provenance_error))
        {
         error_message=provenance_error;
         return(false);
        }

      string collection_error="";
      if(!ValidateInstitutionalZoneCollection(collection_error))
        {
         error_message=collection_error;
         return(false);
        }

      ulong maximum_zone_id=0;
      for(int index=0;index<ArraySize(m_zones);index++)
        {
         string zone_error="";
         if(!m_zones[index].Validate(zone_error))
           {
            error_message=StringFormat(
               "FVG transaction zone %d is invalid: %s",
               index,
               zone_error);
            return(false);
           }

         if(m_zones[index].analysis_cycle_id==0 ||
            m_zones[index].source_snapshot_generation==0 ||
            m_zones[index].provenance_closed_bar_time<=0 ||
            m_zones[index].structure_event_id==0 ||
            StringLen(m_zones[index].structure_fingerprint)==0 ||
            m_zones[index].liquidity_event_id==0 ||
            StringLen(m_zones[index].liquidity_fingerprint)==0)
           {
            error_message=StringFormat(
               "FVG transaction zone %d lacks authoritative provenance.",
               index);
            return(false);
           }

         for(int duplicate=index+1;
             duplicate<ArraySize(m_zones);
             duplicate++)
           {
            if(m_zones[index].fingerprint==
               m_zones[duplicate].fingerprint)
              {
               error_message=
                  "Duplicate FVG zone fingerprint detected in transaction.";
               return(false);
              }
           }

         if(m_zones[index].fvg_id>maximum_zone_id)
            maximum_zone_id=m_zones[index].fvg_id;
        }

      if(m_next_fvg_id<=maximum_zone_id)
        {
         error_message="FVG next-zone identifier is not monotonic.";
         return(false);
        }

      ulong maximum_event_id=0;
      for(int index=0;index<ArraySize(m_events);index++)
        {
         string event_error="";
         if(!ValidateEventContract(m_events[index],event_error))
           {
            error_message=StringFormat(
               "FVG transaction event %d is invalid: %s",
               index,
               event_error);
            return(false);
           }

         // Historical lifecycle events are immutable evidence and remain
         // valid after the originating zone leaves the live collection.

         for(int duplicate=index+1;
             duplicate<ArraySize(m_events);
             duplicate++)
           {
            if(m_events[index].fingerprint==
               m_events[duplicate].fingerprint)
              {
               error_message=
                  "Duplicate FVG lifecycle-event fingerprint detected.";
               return(false);
              }
           }

         if(m_events[index].event_id>maximum_event_id)
            maximum_event_id=m_events[index].event_id;
        }

      if(m_next_event_id<=maximum_event_id)
        {
         error_message="FVG next-event identifier is not monotonic.";
         return(false);
        }

      if(m_statistics.lifecycle_events<
         (ulong)ArraySize(m_events))
        {
         error_message=
            "FVG lifecycle-event statistics are inconsistent.";
         return(false);
        }

      string snapshot_error="";
      if(!m_snapshot.Validate(snapshot_error))
        {
         error_message=
            "FVG transaction snapshot is invalid: "+snapshot_error;
         return(false);
        }

      if(m_snapshot.closed_bar_time!=closed_bar_time ||
         m_snapshot.analysis_cycle_id!=m_bound_analysis_cycle_id ||
         m_snapshot.source_snapshot_generation!=
            m_bound_snapshot_generation ||
         m_snapshot.structure_event_id!=m_bound_structure_event_id ||
         m_snapshot.structure_fingerprint!=
            m_bound_structure_fingerprint ||
         m_snapshot.liquidity_event_id!=m_bound_liquidity_event_id ||
         m_snapshot.liquidity_fingerprint!=
            m_bound_liquidity_fingerprint ||
         m_snapshot.total_count!=ArraySize(m_zones))
        {
         error_message=
            "FVG transaction snapshot does not match committed state.";
         return(false);
        }

      if(m_next_snapshot_id<=m_snapshot.snapshot_id)
        {
         error_message="FVG next-snapshot identifier is not monotonic.";
         return(false);
        }

      if(m_published_snapshot.valid)
        {
         string published_error="";
         if(!m_published_snapshot.Validate(published_error))
           {
            error_message=
               "FVG published snapshot is invalid: "+published_error;
            return(false);
           }

         if(!ValidateSnapshotFingerprint(
               m_published_snapshot,
               published_error))
           {
            error_message=published_error;
            return(false);
           }

         // D12: only meaningful once this cycle's own publish has happened -- see this function's
         // header comment. Pre-publish, m_published_snapshot is expected to be one cycle behind.
         if(require_current_publication &&
            !ValidateSnapshotCurrency(
               m_published_snapshot,
               published_error))
           {
            error_message=published_error;
            return(false);
           }

         if(!m_published_snapshot.publication_authorized ||
            m_published_snapshot.publication_sequence==0 ||
            m_published_snapshot.publication_sequence!=
               m_publication_sequence ||
            m_published_snapshot.analysis_cycle_id!=
               m_last_published_cycle_id ||
            m_published_snapshot.source_snapshot_generation!=
               m_last_published_source_generation ||
            m_published_snapshot.snapshot_fingerprint!=
               m_last_published_fingerprint)
           {
            error_message=
               "FVG publication audit state is inconsistent.";
            return(false);
           }
        }

      return(true);
     }

   bool AbortTransaction(
      const string primary_error,
      string &error_message)
     {
      string rollback_error="";
      if(!RollbackTransaction(rollback_error))
        {
         error_message=primary_error+" "+rollback_error;
         return(false);
        }

      error_message=primary_error;
      return(false);
     }

   void RecordRefreshFailure(const string error_message)
     {
      m_statistics.failed_refreshes++;
      m_statistics.last_failure_time=TimeCurrent();
      m_statistics.last_error=error_message;
     }

   ENUM_FTS_FVG_REJECTION_CATEGORY ResolveRejectionCategory(
      const string validation_code) const
     {
      if(validation_code=="SOURCE_INVALID")
         return(FTS_FVG_REJECTION_SOURCE_INVALID);
      if(validation_code=="GEOMETRY_REJECTED")
         return(FTS_FVG_REJECTION_GEOMETRY);
      if(validation_code=="GAP_SIZE_REJECTED")
         return(FTS_FVG_REJECTION_GAP_SIZE);
      if(validation_code=="DISPLACEMENT_INVALID")
         return(FTS_FVG_REJECTION_DISPLACEMENT_INVALID);
      if(validation_code=="DISPLACEMENT_REJECTED")
         return(FTS_FVG_REJECTION_DISPLACEMENT_QUALITY);
      if(validation_code=="DIRECTION_REJECTED")
         return(FTS_FVG_REJECTION_DIRECTION);
      if(validation_code=="OVERLAP_REJECTED")
         return(FTS_FVG_REJECTION_OVERLAP);
      if(validation_code=="QUALITY_REJECTED")
         return(FTS_FVG_REJECTION_QUALITY);
      if(validation_code=="ASSESSMENT_CONTRACT_REJECTED")
         return(FTS_FVG_REJECTION_ASSESSMENT_CONTRACT);
      if(validation_code=="MUTATION_REJECTED")
         return(FTS_FVG_REJECTION_MUTATION);
      if(validation_code=="DUPLICATE_REJECTED")
         return(FTS_FVG_REJECTION_DUPLICATE);
      return(FTS_FVG_REJECTION_UNKNOWN);
     }

   void IncrementRejectionCategory(
      const ENUM_FTS_FVG_REJECTION_CATEGORY category)
     {
      switch(category)
        {
         case FTS_FVG_REJECTION_SOURCE_INVALID:
            m_statistics.rejections.source_invalid++;
            break;
         case FTS_FVG_REJECTION_GEOMETRY:
            m_statistics.rejections.geometry_rejected++;
            break;
         case FTS_FVG_REJECTION_GAP_SIZE:
            m_statistics.rejections.gap_size_rejected++;
            break;
         case FTS_FVG_REJECTION_DISPLACEMENT_INVALID:
            m_statistics.rejections.displacement_invalid++;
            break;
         case FTS_FVG_REJECTION_DISPLACEMENT_QUALITY:
            m_statistics.rejections.displacement_rejected++;
            break;
         case FTS_FVG_REJECTION_DIRECTION:
            m_statistics.rejections.direction_rejected++;
            break;
         case FTS_FVG_REJECTION_OVERLAP:
            m_statistics.rejections.overlap_rejected++;
            break;
         case FTS_FVG_REJECTION_QUALITY:
            m_statistics.rejections.quality_rejected++;
            break;
         case FTS_FVG_REJECTION_ASSESSMENT_CONTRACT:
            m_statistics.rejections.assessment_contract_rejected++;
            break;
         case FTS_FVG_REJECTION_MUTATION:
            m_statistics.rejections.mutation_rejected++;
            break;
         case FTS_FVG_REJECTION_DUPLICATE:
            m_statistics.rejections.duplicate_rejected++;
            break;
         default:
            m_statistics.rejections.unknown_rejected++;
            break;
        }
     }

   void RecordCandidateEvaluated(
      const ENUM_FTS_FVG_DIRECTION direction)
     {
      m_statistics.acceptance.candidates_evaluated++;

      if(direction==FTS_FVG_BULLISH)
         m_statistics.acceptance.bullish_evaluated++;
      else if(direction==FTS_FVG_BEARISH)
         m_statistics.acceptance.bearish_evaluated++;
     }

   void RecordCandidateRejected(
      const ENUM_FTS_FVG_DIRECTION direction,
      const string validation_code)
     {
      m_statistics.acceptance.candidates_rejected++;

      if(direction==FTS_FVG_BULLISH)
         m_statistics.acceptance.bullish_rejected++;
      else if(direction==FTS_FVG_BEARISH)
         m_statistics.acceptance.bearish_rejected++;

      IncrementRejectionCategory(
         ResolveRejectionCategory(validation_code));
     }

   void RecordCandidateAccepted(
      const SFTSFVGInstitutionalAssessment &assessment)
     {
      m_statistics.acceptance.candidates_accepted++;

      if(assessment.direction==FTS_FVG_BULLISH)
         m_statistics.acceptance.bullish_accepted++;
      else if(assessment.direction==FTS_FVG_BEARISH)
         m_statistics.acceptance.bearish_accepted++;

      if(assessment.geometry_mode==FTS_FVG_GEOMETRY_WICK_TO_WICK)
         m_statistics.acceptance.wick_geometry_accepted++;
      else if(assessment.geometry_mode==FTS_FVG_GEOMETRY_BODY_TO_BODY)
         m_statistics.acceptance.body_geometry_accepted++;
      else if(assessment.geometry_mode==FTS_FVG_GEOMETRY_HYBRID)
         m_statistics.acceptance.hybrid_geometry_accepted++;

      if(assessment.quality_class==FTS_FVG_QUALITY_BASIC)
         m_statistics.acceptance.basic_quality_accepted++;
      else if(assessment.quality_class==
              FTS_FVG_QUALITY_INSTITUTIONAL)
         m_statistics.acceptance.institutional_quality_accepted++;
      else if(assessment.quality_class==FTS_FVG_QUALITY_PREMIUM)
         m_statistics.acceptance.premium_quality_accepted++;

      if(assessment.overlap_class==FTS_FVG_OVERLAP_CLASS_NONE)
         m_statistics.acceptance.overlap_none_accepted++;
      else if(assessment.overlap_class==
              FTS_FVG_OVERLAP_CLASS_PARTIAL)
         m_statistics.acceptance.overlap_partial_accepted++;
      else if(assessment.overlap_class==
              FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE)
         m_statistics.acceptance.overlap_nested_accepted++;
      else if(assessment.overlap_class==
              FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING)
         m_statistics.acceptance.overlap_contains_accepted++;
     }

   bool AddIntegrityFinding(
      const ENUM_FTS_FVG_INTEGRITY_DOMAIN domain,
      const bool passed,
      const bool warning,
      const string code,
      const string message,
      string &error_message)
     {
      error_message="";

      SFTSFVGIntegrityFinding finding;
      finding.Reset();
      finding.domain=domain;
      finding.passed=passed;
      finding.warning=warning;
      finding.code=code;
      finding.message=message;

      string validation_error="";
      if(!finding.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      const int new_size=ArraySize(m_integrity_findings)+1;
      if(ArrayResize(m_integrity_findings,new_size)!=new_size)
        {
         error_message="Unable to allocate FVG integrity-finding storage.";
         return(false);
        }

      m_integrity_findings[new_size-1]=finding;
      m_statistics.runtime_integrity_checks++;

      if(!passed)
         m_statistics.runtime_integrity_failures++;
      else if(warning)
         m_statistics.runtime_integrity_warnings++;

      return(true);
     }

   void ResetCycleAuditWorkingState()
     {
      m_cycle_audit.Reset();
      ArrayFree(m_integrity_findings);
     }

   string BuildCycleAuditFingerprint(
      const SFTSFVGCycleAudit &audit) const
     {
      return(StringFormat(
         "FVG_AUDIT|%I64u|%I64u|%I64u|%I64d|%I64d|%d|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u|%I64u",
         audit.audit_id,
         audit.analysis_cycle_id,
         audit.source_snapshot_generation,
         (long)audit.closed_bar_time,
         (long)audit.generated_time,
         (int)audit.result,
         audit.evaluated_candidates,
         audit.accepted_candidates,
         audit.rejected_candidates,
         audit.bullish_accepted,
         audit.bearish_accepted,
         audit.institutional_zone_count,
         audit.actionable_zone_count,
         audit.lifecycle_event_count,
         audit.integrity_checks,
         audit.integrity_failures,
         audit.integrity_warnings));
     }

   bool AuditInstitutionalMigration(
      string &error_message)
     {
      error_message="";
      m_statistics.migration_audits++;

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap zone=m_zones[index];

         string zone_error="";
         if(!zone.Validate(zone_error))
           {
            m_statistics.migration_failures++;
            error_message=StringFormat(
               "FVG migration audit failed for zone %d: %s",
               index,
               zone_error);
            return(false);
           }

         if(!zone.institutional_validated ||
            zone.validation_code!="INSTITUTIONAL_ACCEPTED" ||
            zone.quality_class==FTS_FVG_QUALITY_UNCLASSIFIED)
           {
            m_statistics.migration_failures++;
            error_message=StringFormat(
               "FVG migration audit found a non-institutional zone at index %d.",
               index);
            return(false);
           }

         if(zone.geometry_mode!=m_config.geometry_mode)
           {
            m_statistics.migration_failures++;
            error_message=StringFormat(
               "FVG migration audit found geometry-policy drift at zone %d.",
               index);
            return(false);
           }

         const string expected_fingerprint=
            FTSBuildFVGFingerprint(
               zone.symbol,
               zone.timeframe,
               zone.direction,
               zone.source.older_time,
               zone.source.newer_time,
               zone.zone_low,
               zone.zone_high);

         if(zone.fingerprint!=expected_fingerprint)
           {
            m_statistics.migration_failures++;
            error_message=StringFormat(
               "FVG migration audit fingerprint mismatch at zone %d.",
               index);
            return(false);
           }
        }

      return(true);
     }

   bool ValidateEventCollectionIntegrity(
      string &error_message) const
     {
      error_message="";

      for(int index=0;index<ArraySize(m_events);index++)
        {
         string event_error="";
         if(!ValidateEventContract(m_events[index],event_error))
           {
            error_message=StringFormat(
               "FVG event integrity failure at index %d: %s",
               index,
               event_error);
            return(false);
           }

         for(int duplicate=index+1;
             duplicate<ArraySize(m_events);
             duplicate++)
           {
            if(m_events[index].event_id==
               m_events[duplicate].event_id ||
               m_events[index].fingerprint==
               m_events[duplicate].fingerprint)
              {
               error_message=
                  "Duplicate FVG lifecycle event detected by runtime audit.";
               return(false);
              }
           }
        }

      return(true);
     }

   bool ValidateSnapshotCollectionAgreement(
      const SFTSFairValueGapSnapshot &snapshot,
      string &error_message) const
     {
      error_message="";

      int active_count=0;
      int bullish_active_count=0;
      int bearish_active_count=0;
      int partially_filled_count=0;
      int filled_count=0;
      int invalidated_count=0;
      int expired_count=0;
      ulong latest_fvg_id=0;
      string latest_fingerprint="";

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap zone=m_zones[index];

         if(zone.IsActionable())
           {
            active_count++;
            if(zone.direction==FTS_FVG_BULLISH)
               bullish_active_count++;
            else if(zone.direction==FTS_FVG_BEARISH)
               bearish_active_count++;
           }

         if(zone.state==FTS_FVG_STATE_PARTIALLY_FILLED)
            partially_filled_count++;
         else if(zone.state==FTS_FVG_STATE_FILLED)
            filled_count++;
         else if(zone.state==FTS_FVG_STATE_INVALIDATED)
            invalidated_count++;
         else if(zone.state==FTS_FVG_STATE_EXPIRED)
            expired_count++;

         if(zone.fvg_id>=latest_fvg_id)
           {
            latest_fvg_id=zone.fvg_id;
            latest_fingerprint=zone.fingerprint;
           }
        }

      if(snapshot.total_count!=ArraySize(m_zones) ||
         snapshot.active_count!=active_count ||
         snapshot.bullish_active_count!=bullish_active_count ||
         snapshot.bearish_active_count!=bearish_active_count ||
         snapshot.partially_filled_count!=partially_filled_count ||
         snapshot.filled_count!=filled_count ||
         snapshot.invalidated_count!=invalidated_count ||
         snapshot.expired_count!=expired_count ||
         snapshot.latest_fvg_id!=latest_fvg_id ||
         snapshot.latest_fingerprint!=latest_fingerprint)
        {
         error_message=
            "FVG snapshot counters do not agree with institutional collection.";
         return(false);
        }

      return(true);
     }

   // D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): called twice per WarmUp()/Refresh() pass --
   // once before this cycle's own PublishCommittedSnapshot() and once after -- exactly like
   // ValidateTransactionState() (see that function's header comment for the full rationale). The
   // PUBLICATION check below is the only one of the 7 integrity checks that reads m_published_snapshot,
   // so it is the only one sensitive to this distinction: pre-publish, m_published_snapshot legitimately
   // still holds the *previous* cycle's data, and require_current_publication must be false so that is
   // not mistaken for staleness. The other 6 checks examine current working state, not the published
   // snapshot, and are unaffected by this parameter.
   bool ValidateRuntimeIntegrity(
      const datetime closed_bar_time,
      const bool require_current_publication,
      string &error_message)
     {
      error_message="";
      ArrayFree(m_integrity_findings);

      string validation_error="";
      bool overall_pass=true;

      const bool provenance_ok=
         ValidateIntegratedProvenance(closed_bar_time,
                                      validation_error);
      string finding_error="";
      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_PROVENANCE,
            provenance_ok,
            false,
            (provenance_ok ? "PROVENANCE_OK" : "PROVENANCE_FAILED"),
            (provenance_ok
             ? "Bound analytical provenance is complete and current."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!provenance_ok)
         overall_pass=false;

      validation_error="";
      const bool migration_ok=
         AuditInstitutionalMigration(validation_error);
      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_MIGRATION,
            migration_ok,
            false,
            (migration_ok ? "MIGRATION_OK" : "MIGRATION_FAILED"),
            (migration_ok
             ? "All persisted FVG zones satisfy the institutional migration contract."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!migration_ok)
         overall_pass=false;

      validation_error="";
      const bool zones_ok=
         ValidateInstitutionalZoneCollection(validation_error);
      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_ZONE_COLLECTION,
            zones_ok,
            false,
            (zones_ok ? "ZONE_COLLECTION_OK" : "ZONE_COLLECTION_FAILED"),
            (zones_ok
             ? "Institutional FVG zone collection is internally consistent."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!zones_ok)
         overall_pass=false;

      validation_error="";
      const bool events_ok=
         ValidateEventCollectionIntegrity(validation_error);
      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_EVENT_COLLECTION,
            events_ok,
            false,
            (events_ok ? "EVENT_COLLECTION_OK" : "EVENT_COLLECTION_FAILED"),
            (events_ok
             ? "FVG lifecycle-event collection is internally consistent."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!events_ok)
         overall_pass=false;

      validation_error="";
      const bool statistics_ok=
         m_statistics.ValidateAuditAccounting(validation_error);
      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_STATISTICS,
            statistics_ok,
            false,
            (statistics_ok ? "STATISTICS_OK" : "STATISTICS_FAILED"),
            (statistics_ok
             ? "Institutional FVG audit accounting is balanced."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!statistics_ok)
         overall_pass=false;

      validation_error="";
      bool snapshot_ok=m_snapshot.Validate(validation_error);
      if(snapshot_ok)
         snapshot_ok=ValidateSnapshotFingerprint(
            m_snapshot,
            validation_error);
      if(snapshot_ok)
         snapshot_ok=ValidateSnapshotCurrency(
            m_snapshot,
            validation_error);
      if(snapshot_ok)
         snapshot_ok=ValidateSnapshotCollectionAgreement(
            m_snapshot,
            validation_error);

      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_SNAPSHOT,
            snapshot_ok,
            false,
            (snapshot_ok ? "SNAPSHOT_OK" : "SNAPSHOT_FAILED"),
            (snapshot_ok
             ? "Committed FVG snapshot agrees with institutional state."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!snapshot_ok)
         overall_pass=false;

      validation_error="";
      bool publication_ok=true;
      if(m_published_snapshot.valid)
        {
         publication_ok=
            m_published_snapshot.Validate(validation_error);
         if(publication_ok)
            publication_ok=ValidateSnapshotFingerprint(
               m_published_snapshot,
               validation_error);
         // D12: only meaningful once this cycle's own publish has happened -- see this function's
         // header comment. Pre-publish, m_published_snapshot is expected to be one cycle behind
         // m_bound_* (the previous cycle's data, not stale).
         if(publication_ok && require_current_publication)
            publication_ok=ValidateSnapshotCurrency(
               m_published_snapshot,
               validation_error);
         if(publication_ok &&
            (!m_published_snapshot.publication_authorized ||
             m_published_snapshot.publication_sequence!=
                m_publication_sequence ||
             m_published_snapshot.analysis_cycle_id!=
                m_last_published_cycle_id ||
             m_published_snapshot.source_snapshot_generation!=
                m_last_published_source_generation ||
             m_published_snapshot.snapshot_fingerprint!=
                m_last_published_fingerprint))
           {
            publication_ok=false;
            validation_error=
               "Published FVG snapshot audit metadata is inconsistent.";
           }
        }

      if(!AddIntegrityFinding(
            FTS_FVG_INTEGRITY_PUBLICATION,
            publication_ok,
            false,
            (publication_ok ? "PUBLICATION_OK" : "PUBLICATION_FAILED"),
            (publication_ok
             ? "FVG publication state is internally consistent."
             : validation_error),
            finding_error))
        {
         error_message=finding_error;
         return(false);
        }
      if(!publication_ok)
         overall_pass=false;

      if(!overall_pass)
        {
         // Integrity failures are valid audit outcomes. Preserve the
         // findings so a failed audit can be generated before rollback.
         error_message=
            "Institutional FVG runtime integrity checks completed with one or more failures.";
        }

      return(true);
     }

   bool GenerateCycleAuditReport(
      const datetime closed_bar_time,
      string &error_message)
     {
      error_message="";

      if(!m_transaction_active)
        {
         error_message=
            "FVG cycle-audit generation requires an active transaction.";
         return(false);
        }

      if(closed_bar_time<=0 ||
         closed_bar_time!=m_bound_closed_bar_time)
        {
         error_message=
            "FVG cycle-audit closed-bar authority is invalid.";
         return(false);
        }

      const SFTSFVGAcceptanceStatistics current=
         m_statistics.acceptance;
      const SFTSFVGAcceptanceStatistics baseline=
         m_transaction_statistics_backup.acceptance;

      SFTSFVGCycleAudit candidate;
      candidate.Reset();
      candidate.audit_id=m_next_audit_id;
      candidate.analysis_cycle_id=m_bound_analysis_cycle_id;
      candidate.source_snapshot_generation=
         m_bound_snapshot_generation;
      candidate.closed_bar_time=closed_bar_time;
      candidate.generated_time=TimeCurrent();
      candidate.evaluated_candidates=
         current.candidates_evaluated-
         baseline.candidates_evaluated;
      candidate.accepted_candidates=
         current.candidates_accepted-
         baseline.candidates_accepted;
      candidate.rejected_candidates=
         current.candidates_rejected-
         baseline.candidates_rejected;
      candidate.bullish_accepted=
         current.bullish_accepted-
         baseline.bullish_accepted;
      candidate.bearish_accepted=
         current.bearish_accepted-
         baseline.bearish_accepted;
      candidate.institutional_zone_count=
         (ulong)ArraySize(m_zones);
      candidate.lifecycle_event_count=
         (ulong)ArraySize(m_events);

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         if(m_zones[index].IsActionable())
            candidate.actionable_zone_count++;
        }

      candidate.integrity_checks=
         (ulong)ArraySize(m_integrity_findings);

      for(int index=0;
          index<ArraySize(m_integrity_findings);
          index++)
        {
         if(!m_integrity_findings[index].passed)
            candidate.integrity_failures++;
         else if(m_integrity_findings[index].warning)
            candidate.integrity_warnings++;
        }

      if(candidate.integrity_failures>0)
         candidate.result=FTS_FVG_AUDIT_FAILED;
      else if(candidate.integrity_warnings>0)
         candidate.result=FTS_FVG_AUDIT_PASSED_WITH_WARNING;
      else
         candidate.result=FTS_FVG_AUDIT_PASSED;

      candidate.summary=StringFormat(
         "FVG institutional audit cycle=%I64u evaluated=%I64u accepted=%I64u rejected=%I64u zones=%I64u actionable=%I64u checks=%I64u failures=%I64u warnings=%I64u.",
         candidate.analysis_cycle_id,
         candidate.evaluated_candidates,
         candidate.accepted_candidates,
         candidate.rejected_candidates,
         candidate.institutional_zone_count,
         candidate.actionable_zone_count,
         candidate.integrity_checks,
         candidate.integrity_failures,
         candidate.integrity_warnings);

      if(candidate.result==FTS_FVG_AUDIT_FAILED)
         candidate.error_message=
            "One or more institutional runtime integrity checks failed.";

      candidate.fingerprint=BuildCycleAuditFingerprint(candidate);
      candidate.committed=false;
      candidate.valid=true;

      string validation_error="";
      if(!candidate.ValidateContract(validation_error))
        {
         error_message=
            "FVG cycle-audit report validation failed: "+
            validation_error;
         return(false);
        }

      m_cycle_audit=candidate;

      string preservation_error="";
      if(!PreserveLastAttemptAudit(preservation_error))
        {
         error_message=preservation_error;
         return(false);
        }

      m_next_audit_id++;
      m_statistics.audit_runs++;
      m_statistics.last_audit_time=candidate.generated_time;
      m_statistics.last_audit_summary=candidate.summary;

      if(candidate.result==FTS_FVG_AUDIT_PASSED)
         m_statistics.successful_audits++;
      else if(candidate.result==
              FTS_FVG_AUDIT_PASSED_WITH_WARNING)
         m_statistics.warning_audits++;
      else
         m_statistics.failed_audits++;

      return(true);
     }

   bool CommitCycleAuditReport(string &error_message)
     {
      error_message="";

      if(!m_transaction_active)
        {
         error_message=
            "FVG cycle-audit commit requires an active transaction.";
         return(false);
        }

      if(!m_cycle_audit.valid || m_cycle_audit.committed)
        {
         error_message=
            "FVG cycle-audit working report is unavailable or already committed.";
         return(false);
        }

      m_cycle_audit.committed=true;

      string validation_error="";
      if(!m_cycle_audit.Validate(validation_error))
        {
         m_cycle_audit.committed=false;
         error_message=
            "FVG cycle-audit commit validation failed: "+
            validation_error;
         return(false);
        }

      return(true);
     }

   double ClampValue(const double value,
                     const double minimum_value,
                     const double maximum_value) const
     {
      if(value<minimum_value)
         return(minimum_value);
      if(value>maximum_value)
         return(maximum_value);
      return(value);
     }

   bool ValidateCandidateBar(const MqlRates &bar,
                             const string label,
                             string &error_message) const
     {
      error_message="";

      if(bar.time<=0 ||
         !MathIsValidNumber(bar.open) ||
         !MathIsValidNumber(bar.high) ||
         !MathIsValidNumber(bar.low) ||
         !MathIsValidNumber(bar.close) ||
         bar.open<=0.0 || bar.high<=0.0 ||
         bar.low<=0.0 || bar.close<=0.0 ||
         bar.high<bar.low ||
         bar.open>bar.high+FTS_FVG_EPSILON ||
         bar.open<bar.low-FTS_FVG_EPSILON ||
         bar.close>bar.high+FTS_FVG_EPSILON ||
         bar.close<bar.low-FTS_FVG_EPSILON)
        {
         error_message=label+" FVG source bar has invalid OHLC geometry.";
         return(false);
        }

      return(true);
     }

   bool ValidateThreeCandleSource(const MqlRates &older_bar,
                                  const MqlRates &middle_bar,
                                  const MqlRates &newer_bar,
                                  string &error_message) const
     {
      error_message="";

      string bar_error="";
      if(!ValidateCandidateBar(older_bar,"Older",bar_error))
        {
         error_message=bar_error;
         return(false);
        }
      if(!ValidateCandidateBar(middle_bar,"Middle",bar_error))
        {
         error_message=bar_error;
         return(false);
        }
      if(!ValidateCandidateBar(newer_bar,"Newer",bar_error))
        {
         error_message=bar_error;
         return(false);
        }

      if(!(older_bar.time<middle_bar.time &&
           middle_bar.time<newer_bar.time))
        {
         error_message="FVG three-candle source timestamps are not monotonic.";
         return(false);
        }

      if(newer_bar.time>m_bound_closed_bar_time)
        {
         error_message=
            "FVG three-candle source exceeds bound closed-bar authority.";
         return(false);
        }

      return(true);
     }

   void ResolveBarBodyBounds(const MqlRates &bar,
                             double &body_low,
                             double &body_high) const
     {
      body_low=MathMin(bar.open,bar.close);
      body_high=MathMax(bar.open,bar.close);
      if(m_config.normalize_geometry_to_symbol_precision)
        {
         body_low=NormalizePrice(body_low);
         body_high=NormalizePrice(body_high);
        }
     }

   bool ResolveCandidateGeometry(
      const ENUM_FTS_FVG_DIRECTION direction,
      const MqlRates &older_bar,
      const MqlRates &newer_bar,
      double &zone_low,
      double &zone_high,
      string &error_message) const
     {
      error_message="";
      zone_low=0.0;
      zone_high=0.0;

      if(direction!=FTS_FVG_BULLISH &&
         direction!=FTS_FVG_BEARISH)
        {
         error_message="FVG candidate direction is invalid.";
         return(false);
        }

      double older_body_low=0.0;
      double older_body_high=0.0;
      double newer_body_low=0.0;
      double newer_body_high=0.0;
      ResolveBarBodyBounds(older_bar,older_body_low,older_body_high);
      ResolveBarBodyBounds(newer_bar,newer_body_low,newer_body_high);

      if(direction==FTS_FVG_BULLISH)
        {
         if(m_config.geometry_mode==FTS_FVG_GEOMETRY_WICK_TO_WICK)
           {
            zone_low=older_bar.high;
            zone_high=newer_bar.low;
           }
         else if(m_config.geometry_mode==FTS_FVG_GEOMETRY_BODY_TO_BODY)
           {
            zone_low=older_body_high;
            zone_high=newer_body_low;
           }
         else
           {
            zone_low=MathMax(older_bar.high,older_body_high);
            zone_high=MathMin(newer_bar.low,newer_body_low);
           }
        }
      else
        {
         if(m_config.geometry_mode==FTS_FVG_GEOMETRY_WICK_TO_WICK)
           {
            zone_low=newer_bar.high;
            zone_high=older_bar.low;
           }
         else if(m_config.geometry_mode==FTS_FVG_GEOMETRY_BODY_TO_BODY)
           {
            zone_low=newer_body_high;
            zone_high=older_body_low;
           }
         else
           {
            zone_low=MathMax(newer_bar.high,newer_body_high);
            zone_high=MathMin(older_bar.low,older_body_low);
           }
        }

      if(m_config.normalize_geometry_to_symbol_precision)
        {
         zone_low=NormalizePrice(zone_low);
         zone_high=NormalizePrice(zone_high);
        }

      if(!MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         zone_low<=0.0 || zone_high<=zone_low)
        {
         error_message=
            "FVG candidate does not satisfy configured three-candle geometry.";
         return(false);
        }

      return(true);
     }

   bool ValidateGapSize(const double zone_low,
                        const double zone_high,
                        double &gap_points,
                        double &gap_percent,
                        string &error_message) const
     {
      error_message="";
      gap_points=0.0;
      gap_percent=0.0;

      if(!MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         zone_low<=0.0 || zone_high<=zone_low ||
         !MathIsValidNumber(m_point) || m_point<=0.0)
        {
         error_message="FVG gap-size arguments are invalid.";
         return(false);
        }

      const double width=zone_high-zone_low;
      gap_points=width/m_point;
      const double reference_price=(zone_low+zone_high)*0.5;
      if(reference_price>0.0)
         gap_percent=width/reference_price*100.0;

      if(!MathIsValidNumber(gap_points) ||
         !MathIsValidNumber(gap_percent) ||
         gap_points<=FTS_FVG_EPSILON ||
         gap_percent<0.0)
        {
         error_message="FVG gap-size calculation is invalid.";
         return(false);
        }

      if(gap_points+FTS_FVG_EPSILON<
         (double)m_config.minimum_gap_points)
        {
         error_message=StringFormat(
            "FVG gap %.2f points is below configured minimum %d.",
            gap_points,
            m_config.minimum_gap_points);
         return(false);
        }

      return(true);
     }

   bool CalculateDisplacementMetrics(
      const MqlRates &middle_bar,
      double &displacement_percent,
      double &middle_body_ratio,
      double &directional_efficiency,
      string &error_message) const
     {
      error_message="";
      displacement_percent=0.0;
      middle_body_ratio=0.0;
      directional_efficiency=0.0;

      // Delegates the deterministic measurement to the shared Displacement
      // Measurement Framework (Program 7 / Discovery Item D7). FVG's own
      // qualification thresholds remain entirely in ValidateDisplacementQuality()
      // below; only the raw candle math moved. See
      // docs/displacement-consolidation/architecture-design.md.
      SFTSDisplacementCandleMetrics metrics;
      string measurement_error="";
      if(!FTSMeasureCandleDisplacement(middle_bar,0.0,metrics,measurement_error))
        {
         error_message="FVG middle candle has no measurable displacement range.";
         return(false);
        }

      displacement_percent=metrics.percent_of_open;
      middle_body_ratio=metrics.body_ratio;
      directional_efficiency=metrics.directional_efficiency;

      if(!MathIsValidNumber(displacement_percent) ||
         !MathIsValidNumber(middle_body_ratio) ||
         !MathIsValidNumber(directional_efficiency))
        {
         error_message="FVG displacement metrics are non-finite.";
         return(false);
        }

      return(true);
     }

   bool ValidateDisplacementQuality(
      const double displacement_percent,
      const double threshold_percent,
      const double middle_body_ratio,
      string &error_message) const
     {
      error_message="";

      if(!MathIsValidNumber(displacement_percent) ||
         !MathIsValidNumber(threshold_percent) ||
         !MathIsValidNumber(middle_body_ratio) ||
         displacement_percent<0.0 ||
         threshold_percent<0.0 ||
         middle_body_ratio<0.0 || middle_body_ratio>1.0)
        {
         error_message="FVG displacement-quality inputs are invalid.";
         return(false);
        }

      if(middle_body_ratio+FTS_FVG_EPSILON<
         m_config.minimum_middle_body_ratio)
        {
         error_message=StringFormat(
            "FVG middle-body ratio %.4f is below minimum %.4f.",
            middle_body_ratio,
            m_config.minimum_middle_body_ratio);
         return(false);
        }

      if(displacement_percent+FTS_FVG_EPSILON<
         m_config.minimum_displacement_percent)
        {
         error_message=StringFormat(
            "FVG displacement %.6f%% is below minimum %.6f%%.",
            displacement_percent,
            m_config.minimum_displacement_percent);
         return(false);
        }

      if(m_config.require_middle_candle_displacement &&
         displacement_percent+FTS_FVG_EPSILON<threshold_percent)
        {
         error_message=StringFormat(
            "FVG displacement %.6f%% is below automatic threshold %.6f%%.",
            displacement_percent,
            threshold_percent);
         return(false);
        }

      return(true);
     }

   bool ValidateDirectionalCommitment(
      const ENUM_FTS_FVG_DIRECTION direction,
      const MqlRates &middle_bar,
      string &error_message) const
     {
      error_message="";

      if(!m_config.require_directional_close)
         return(true);

      if(direction==FTS_FVG_BULLISH)
        {
         if(middle_bar.close<=middle_bar.open+FTS_FVG_EPSILON)
           {
            error_message=
               "Bullish FVG requires a bullish middle-candle close.";
            return(false);
           }
         return(true);
        }

      if(direction==FTS_FVG_BEARISH)
        {
         if(middle_bar.close>=middle_bar.open-FTS_FVG_EPSILON)
           {
            error_message=
               "Bearish FVG requires a bearish middle-candle close.";
            return(false);
           }
         return(true);
        }

      error_message="FVG directional-commitment direction is invalid.";
      return(false);
     }

   ENUM_FTS_FVG_OVERLAP_CLASS ClassifyOverlap(
      const ENUM_FTS_FVG_DIRECTION direction,
      const double zone_low,
      const double zone_high,
      int &overlapping_zone_index) const
     {
      overlapping_zone_index=-1;
      ENUM_FTS_FVG_OVERLAP_CLASS strongest=
         FTS_FVG_OVERLAP_CLASS_NONE;

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap existing=m_zones[index];
         if(!existing.valid || existing.IsTerminal() ||
            existing.direction!=direction)
            continue;

         const double overlap_low=MathMax(zone_low,existing.zone_low);
         const double overlap_high=MathMin(zone_high,existing.zone_high);
         if(overlap_high<=overlap_low+FTS_FVG_EPSILON)
            continue;

         ENUM_FTS_FVG_OVERLAP_CLASS current=
            FTS_FVG_OVERLAP_CLASS_PARTIAL;

         const bool same_low=
            (MathAbs(zone_low-existing.zone_low)<=FTS_FVG_EPSILON);
         const bool same_high=
            (MathAbs(zone_high-existing.zone_high)<=FTS_FVG_EPSILON);

         if(same_low && same_high)
            current=FTS_FVG_OVERLAP_CLASS_EXACT;
         else if(zone_low>=existing.zone_low-FTS_FVG_EPSILON &&
                 zone_high<=existing.zone_high+FTS_FVG_EPSILON)
            current=FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE;
         else if(zone_low<=existing.zone_low+FTS_FVG_EPSILON &&
                 zone_high>=existing.zone_high-FTS_FVG_EPSILON)
            current=FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING;

         if((int)current>(int)strongest)
           {
            strongest=current;
            overlapping_zone_index=index;
           }
        }

      return(strongest);
     }

   bool ValidateOverlapPolicy(
      const ENUM_FTS_FVG_OVERLAP_CLASS overlap_class,
      const double candidate_width,
      const int overlapping_zone_index,
      string &error_message) const
     {
      error_message="";

      if(overlap_class==FTS_FVG_OVERLAP_CLASS_NONE)
         return(true);

      if(overlap_class==FTS_FVG_OVERLAP_CLASS_EXACT)
        {
         error_message="Exact duplicate FVG geometry is not admissible.";
         return(false);
        }

      if(overlap_class==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE &&
         !m_config.allow_nested_zones)
        {
         error_message="Nested FVG zones are disabled by configuration.";
         return(false);
        }

      if(m_config.overlap_policy==FTS_FVG_OVERLAP_ALLOW)
         return(true);

      if(m_config.overlap_policy==FTS_FVG_OVERLAP_REJECT_ANY)
        {
         error_message="Overlapping FVG rejected by overlap policy.";
         return(false);
        }

      if(m_config.overlap_policy==FTS_FVG_OVERLAP_REJECT_NESTED &&
         (overlap_class==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE ||
          overlap_class==FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING))
        {
         error_message="Nested FVG relationship rejected by overlap policy.";
         return(false);
        }

      if(m_config.overlap_policy==FTS_FVG_OVERLAP_KEEP_WIDER)
        {
         if(overlapping_zone_index<0 ||
            overlapping_zone_index>=ArraySize(m_zones))
           {
            error_message="Overlap comparison zone is unavailable.";
            return(false);
           }

         const double existing_width=
            m_zones[overlapping_zone_index].zone_high-
            m_zones[overlapping_zone_index].zone_low;
         if(candidate_width<=existing_width+FTS_FVG_EPSILON)
           {
            error_message=
               "Overlapping FVG is not wider than the retained zone.";
            return(false);
           }
        }

      // KEEP_NEWER accepts the candidate. Removal of an older overlapping
      // zone is deliberately deferred to the Part 2A.2B mutation layer.
      return(true);
     }

   ENUM_FTS_FVG_QUALITY_CLASS ResolveQualityClass(
      const double quality_score) const
     {
      if(quality_score>=85.0)
         return(FTS_FVG_QUALITY_PREMIUM);
      if(quality_score>=65.0)
         return(FTS_FVG_QUALITY_INSTITUTIONAL);
      if(quality_score>=0.0)
         return(FTS_FVG_QUALITY_BASIC);
      return(FTS_FVG_QUALITY_UNCLASSIFIED);
     }

   double ComputeInstitutionalQualityScore(
      const double gap_points,
      const double displacement_percent,
      const double threshold_percent,
      const double middle_body_ratio,
      const double directional_efficiency,
      const ENUM_FTS_FVG_OVERLAP_CLASS overlap_class) const
     {
      const double minimum_points=
         MathMax(1.0,(double)m_config.minimum_gap_points);
      const double gap_component=ClampValue(
         (gap_points/minimum_points)*20.0,0.0,20.0);

      double displacement_reference=
         MathMax(m_config.minimum_displacement_percent,
                 threshold_percent);
      if(displacement_reference<=FTS_FVG_EPSILON)
         displacement_reference=displacement_percent;
      double displacement_component=20.0;
      if(displacement_reference>FTS_FVG_EPSILON)
         displacement_component=ClampValue(
            displacement_percent/displacement_reference*20.0,
            0.0,
            20.0);

      const double body_component=
         ClampValue(middle_body_ratio*25.0,0.0,25.0);
      const double efficiency_component=
         ClampValue(directional_efficiency*25.0,0.0,25.0);

      double overlap_component=10.0;
      if(overlap_class==FTS_FVG_OVERLAP_CLASS_PARTIAL)
         overlap_component=7.0;
      else if(overlap_class==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE)
         overlap_component=5.0;
      else if(overlap_class==FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING)
         overlap_component=6.0;
      else if(overlap_class==FTS_FVG_OVERLAP_CLASS_EXACT)
         overlap_component=0.0;

      return(ClampValue(gap_component+
                        displacement_component+
                        body_component+
                        efficiency_component+
                        overlap_component,
                        0.0,
                        100.0));
     }

   bool EvaluateInstitutionalAcceptance(
      const ENUM_FTS_FVG_DIRECTION direction,
      const MqlRates &older_bar,
      const MqlRates &middle_bar,
      const MqlRates &newer_bar,
      const double threshold_percent,
      SFTSFVGInstitutionalAssessment &assessment,
      string &error_message) const
     {
      assessment.Reset();
      error_message="";
      assessment.direction=direction;
      assessment.geometry_mode=m_config.geometry_mode;
      assessment.threshold_percent=threshold_percent;

      string validation_error="";
      if(!ValidateThreeCandleSource(older_bar,
                                    middle_bar,
                                    newer_bar,
                                    validation_error))
        {
         assessment.validation_code="SOURCE_INVALID";
         assessment.validation_reason=validation_error;
         error_message=validation_error;
         return(false);
        }

      if(!ResolveCandidateGeometry(direction,
                                   older_bar,
                                   newer_bar,
                                   assessment.zone_low,
                                   assessment.zone_high,
                                   validation_error))
        {
         assessment.validation_code="GEOMETRY_REJECTED";
         assessment.validation_reason=validation_error;
         return(true);
        }

      if(!ValidateGapSize(assessment.zone_low,
                          assessment.zone_high,
                          assessment.gap_points,
                          assessment.gap_percent,
                          validation_error))
        {
         assessment.validation_code="GAP_SIZE_REJECTED";
         assessment.validation_reason=validation_error;
         return(true);
        }

      if(!CalculateDisplacementMetrics(middle_bar,
                                       assessment.displacement_percent,
                                       assessment.middle_body_ratio,
                                       assessment.directional_efficiency,
                                       validation_error))
        {
         assessment.validation_code="DISPLACEMENT_INVALID";
         assessment.validation_reason=validation_error;
         error_message=validation_error;
         return(false);
        }

      if(!ValidateDisplacementQuality(
            assessment.displacement_percent,
            threshold_percent,
            assessment.middle_body_ratio,
            validation_error))
        {
         assessment.validation_code="DISPLACEMENT_REJECTED";
         assessment.validation_reason=validation_error;
         return(true);
        }

      if(!ValidateDirectionalCommitment(direction,
                                        middle_bar,
                                        validation_error))
        {
         assessment.validation_code="DIRECTION_REJECTED";
         assessment.validation_reason=validation_error;
         return(true);
        }

      assessment.overlap_class=ClassifyOverlap(
         direction,
         assessment.zone_low,
         assessment.zone_high,
         assessment.overlapping_zone_index);

      const double candidate_width=
         assessment.zone_high-assessment.zone_low;
      if(!ValidateOverlapPolicy(assessment.overlap_class,
                                candidate_width,
                                assessment.overlapping_zone_index,
                                validation_error))
        {
         assessment.validation_code="OVERLAP_REJECTED";
         assessment.validation_reason=validation_error;
         return(true);
        }

      assessment.quality_score=ComputeInstitutionalQualityScore(
         assessment.gap_points,
         assessment.displacement_percent,
         threshold_percent,
         assessment.middle_body_ratio,
         assessment.directional_efficiency,
         assessment.overlap_class);
      assessment.quality_class=
         ResolveQualityClass(assessment.quality_score);

      if(assessment.quality_score+FTS_FVG_EPSILON<
         m_config.minimum_quality_score)
        {
         assessment.validation_code="QUALITY_REJECTED";
         assessment.validation_reason=StringFormat(
            "FVG quality score %.2f is below minimum %.2f.",
            assessment.quality_score,
            m_config.minimum_quality_score);
         return(true);
        }

      assessment.accepted=true;
      assessment.validation_code="INSTITUTIONAL_ACCEPTED";
      assessment.validation_reason=
         "Candidate passed geometry, gap, displacement, direction, overlap, and quality validation.";
      return(true);
     }

   bool LoadClosedRates(const int requested_bars,
                        MqlRates &rates[],
                        string &error_message) const
     {
      error_message="";
      ArrayFree(rates);

      int count=requested_bars;
      if(count<FTS_FVG_MIN_HISTORY_BARS)
         count=FTS_FVG_MIN_HISTORY_BARS;
      if(count>FTS_FVG_MAX_HISTORY_BARS)
         count=FTS_FVG_MAX_HISTORY_BARS;

      ResetLastError();
      const int copied=CopyRates(m_config.symbol,
                                 m_config.timeframe,
                                 1,
                                 count,
                                 rates);
      if(copied<FTS_FVG_MIN_HISTORY_BARS)
        {
         error_message=StringFormat(
            "CopyRates returned %d closed bars; at least %d are required. Error=%d",
            copied,
            FTS_FVG_MIN_HISTORY_BARS,
            GetLastError());
         ArrayFree(rates);
         return(false);
        }

      ArraySetAsSeries(rates,true);
      return(true);
     }

   double CalculateAutomaticThreshold(const MqlRates &rates[],
                                      const int newer_shift) const
     {
      // Whether/how to use this rolling average stays FVG's own qualification
      // policy (the use_automatic_threshold gate below); only the underlying
      // statistic is shared. See Program 7 / Discovery Item D7.
      if(!m_config.use_automatic_threshold)
         return(0.0);

      const int total=ArraySize(rates);
      if(total<=0)
         return(0.0);

      return(FTSComputeRollingAveragePercentOfOpen(
                rates,total,newer_shift,m_config.threshold_lookback_bars));
     }

   bool HasFingerprint(const string fingerprint) const
     {
      for(int index=0;index<ArraySize(m_zones);index++)
        {
         if(m_zones[index].valid &&
            m_zones[index].fingerprint==fingerprint)
            return(true);
        }
      return(false);
     }

   bool AddEvent(const ulong fvg_id,
                 const ENUM_FTS_FVG_EVENT_TYPE event_type,
                 const ENUM_FTS_FVG_STATE previous_state,
                 const ENUM_FTS_FVG_STATE resulting_state,
                 const datetime event_time,
                 const double event_price,
                 const double fill_percent,
                 const bool terminal,
                 const string reason,
                 string &error_message)
     {
      error_message="";

      if(fvg_id==0 || event_type==FTS_FVG_EVENT_NONE ||
         event_time<=0 || !MathIsValidNumber(event_price) ||
         !MathIsValidNumber(fill_percent))
        {
         error_message="FVG lifecycle event arguments are invalid.";
         return(false);
        }

      const string fingerprint=
         FTSBuildFVGEventFingerprint(fvg_id,
                                     event_type,
                                     event_time,
                                     fill_percent);

      for(int index=0;index<ArraySize(m_events);index++)
        {
         if(m_events[index].fingerprint==fingerprint)
            return(true);
        }

      if(ArraySize(m_events)>=FTS_FVG_MAX_EVENTS)
        {
         for(int index=1;index<ArraySize(m_events);index++)
            m_events[index-1]=m_events[index];
         ArrayResize(m_events,FTS_FVG_MAX_EVENTS-1);
        }

      const int new_size=ArraySize(m_events)+1;
      if(ArrayResize(m_events,new_size)!=new_size)
        {
         error_message="Unable to allocate FVG lifecycle event storage.";
         return(false);
        }

      SFTSFairValueGapEvent event;
      event.Reset();
      event.event_id=m_next_event_id++;
      event.fvg_id=fvg_id;
      event.event_type=event_type;
      event.previous_state=previous_state;
      event.resulting_state=resulting_state;
      event.event_time=event_time;
      event.event_price=event_price;
      event.fill_percent=fill_percent;
      event.terminal=terminal;
      event.valid=true;
      event.fingerprint=fingerprint;
      event.reason=reason;
      m_events[new_size-1]=event;
      m_statistics.lifecycle_events++;
      return(true);
     }

   bool RemoveEventsForZone(const ulong fvg_id,
                            string &error_message)
     {
      error_message="";

      if(fvg_id==0)
        {
         error_message=
            "Cannot preserve FVG events for a zero zone identifier.";
         return(false);
        }

      // Lifecycle events are immutable historical evidence. Zone removal
      // must never erase previously committed creation, touch, fill,
      // invalidation, or expiry events.
      return(true);
     }

   bool RemoveZoneAtIndex(const int zone_index,
                          string &error_message)
     {
      error_message="";

      if(zone_index<0 || zone_index>=ArraySize(m_zones))
        {
         error_message="FVG replacement zone index is invalid.";
         return(false);
        }

      const ulong removed_zone_id=m_zones[zone_index].fvg_id;
      if(!RemoveEventsForZone(removed_zone_id,error_message))
         return(false);

      for(int move=zone_index+1;move<ArraySize(m_zones);move++)
         m_zones[move-1]=m_zones[move];

      if(ArrayResize(m_zones,ArraySize(m_zones)-1)<0)
        {
         error_message=
            "Unable to resize FVG zone storage during replacement.";
         return(false);
        }

      return(true);
     }

   bool ValidateInstitutionalAssessment(
      const SFTSFVGInstitutionalAssessment &assessment,
      string &error_message) const
     {
      error_message="";

      if(!assessment.accepted ||
         (assessment.direction!=FTS_FVG_BULLISH &&
          assessment.direction!=FTS_FVG_BEARISH) ||
         (assessment.geometry_mode!=FTS_FVG_GEOMETRY_WICK_TO_WICK &&
          assessment.geometry_mode!=FTS_FVG_GEOMETRY_BODY_TO_BODY &&
          assessment.geometry_mode!=FTS_FVG_GEOMETRY_HYBRID) ||
         assessment.quality_class==FTS_FVG_QUALITY_UNCLASSIFIED ||
         !MathIsValidNumber(assessment.zone_low) ||
         !MathIsValidNumber(assessment.zone_high) ||
         !MathIsValidNumber(assessment.gap_points) ||
         !MathIsValidNumber(assessment.gap_percent) ||
         !MathIsValidNumber(assessment.displacement_percent) ||
         !MathIsValidNumber(assessment.threshold_percent) ||
         !MathIsValidNumber(assessment.middle_body_ratio) ||
         !MathIsValidNumber(assessment.directional_efficiency) ||
         !MathIsValidNumber(assessment.quality_score) ||
         assessment.zone_low<=0.0 ||
         assessment.zone_high<=assessment.zone_low ||
         assessment.gap_points<=0.0 ||
         assessment.gap_percent<0.0 ||
         assessment.displacement_percent<0.0 ||
         assessment.threshold_percent<0.0 ||
         assessment.middle_body_ratio<0.0 ||
         assessment.middle_body_ratio>1.0 ||
         assessment.directional_efficiency<0.0 ||
         assessment.directional_efficiency>1.0 ||
         assessment.quality_score<0.0 ||
         assessment.quality_score>100.0 ||
         assessment.quality_score+FTS_FVG_EPSILON<
            m_config.minimum_quality_score ||
         StringLen(assessment.validation_code)==0 ||
         StringLen(assessment.validation_reason)==0)
        {
         error_message="Institutional FVG assessment contract is invalid.";
         return(false);
        }

      if(assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_NONE &&
         assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_PARTIAL &&
         assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE &&
         assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING &&
         assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_EXACT)
        {
         error_message="Institutional FVG overlap classification is invalid.";
         return(false);
        }

      if(assessment.overlap_class==FTS_FVG_OVERLAP_CLASS_EXACT)
        {
         error_message="Exact institutional FVG overlap cannot be committed.";
         return(false);
        }

      if(assessment.overlap_class==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE &&
         !m_config.allow_nested_zones)
        {
         error_message="Nested institutional FVG is disabled.";
         return(false);
        }

      return(true);
     }

   bool ValidateInstitutionalZoneCollection(
      string &error_message) const
     {
      error_message="";

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap zone=m_zones[index];

         if(!zone.institutional_validated ||
            zone.quality_class==FTS_FVG_QUALITY_UNCLASSIFIED ||
            !MathIsValidNumber(zone.quality_score) ||
            zone.quality_score+FTS_FVG_EPSILON<
               m_config.minimum_quality_score ||
            StringLen(zone.validation_code)==0 ||
            StringLen(zone.validation_reason)==0)
           {
            error_message=StringFormat(
               "FVG zone %d violates the institutional collection contract.",
               index);
            return(false);
           }

         for(int duplicate=index+1;
             duplicate<ArraySize(m_zones);
             duplicate++)
           {
            if(zone.fvg_id==m_zones[duplicate].fvg_id)
              {
               error_message=
                  "Duplicate FVG zone identifier detected in institutional collection.";
               return(false);
              }

            if(zone.fingerprint==m_zones[duplicate].fingerprint)
              {
               error_message=
                  "Duplicate FVG fingerprint detected in institutional collection.";
               return(false);
              }
           }
        }

      return(true);
     }

   bool AddZone(
      const SFTSFVGInstitutionalAssessment &assessment,
      const MqlRates &older_bar,
      const MqlRates &middle_bar,
      const MqlRates &newer_bar,
      string &error_message)
     {
      error_message="";

      if(!m_transaction_active)
        {
         error_message=
            "Institutional FVG mutation requires an active transaction.";
         return(false);
        }

      string provenance_error="";
      if(!ValidateIntegratedProvenance(m_bound_closed_bar_time,
                                       provenance_error))
        {
         error_message="FVG zone creation rejected: "+provenance_error;
         return(false);
        }

      string assessment_error="";
      if(!ValidateInstitutionalAssessment(assessment,
                                          assessment_error))
        {
         error_message=assessment_error;
         return(false);
        }

      string source_error="";
      if(!ValidateThreeCandleSource(older_bar,
                                    middle_bar,
                                    newer_bar,
                                    source_error))
        {
         error_message=source_error;
         return(false);
        }

      const double zone_low=
         (m_config.normalize_geometry_to_symbol_precision
          ? NormalizePrice(assessment.zone_low)
          : assessment.zone_low);
      const double zone_high=
         (m_config.normalize_geometry_to_symbol_precision
          ? NormalizePrice(assessment.zone_high)
          : assessment.zone_high);

      const string fingerprint=
         FTSBuildFVGFingerprint(m_config.symbol,
                                m_config.timeframe,
                                assessment.direction,
                                older_bar.time,
                                newer_bar.time,
                                zone_low,
                                zone_high);

      if(HasFingerprint(fingerprint))
        {
         m_statistics.duplicate_detections++;
         return(true);
        }

      int replacement_index=-1;
      if(assessment.overlap_class!=FTS_FVG_OVERLAP_CLASS_NONE)
        {
         // REM-P8-001 fix: this must mirror ValidateOverlapPolicy()'s own
         // REJECT_NESTED rule exactly (only NESTED_INSIDE/CONTAINS_EXISTING are
         // rejected; PARTIAL is allowed through). The previous unconditional
         // "REJECT_ANY || REJECT_NESTED" check here hard-rejected a candidate
         // that ValidateOverlapPolicy() had already accepted moments earlier,
         // causing AddZone() to return false -- a mutation failure, not a soft
         // rejection -- which aborted the entire WarmUp()/Refresh() transaction
         // the instant a real PARTIAL overlap occurred under REJECT_NESTED.
         if(m_config.overlap_policy==FTS_FVG_OVERLAP_REJECT_ANY)
           {
            error_message=
               "Institutional FVG mutation rejected by overlap policy.";
            return(false);
           }

         if(m_config.overlap_policy==FTS_FVG_OVERLAP_REJECT_NESTED &&
            (assessment.overlap_class==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE ||
             assessment.overlap_class==FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING))
           {
            error_message=
               "Institutional FVG mutation rejected by overlap policy.";
            return(false);
           }

         if(m_config.overlap_policy==FTS_FVG_OVERLAP_KEEP_NEWER ||
            m_config.overlap_policy==FTS_FVG_OVERLAP_KEEP_WIDER)
           {
            replacement_index=assessment.overlapping_zone_index;
            if(replacement_index<0 ||
               replacement_index>=ArraySize(m_zones))
              {
               error_message=
                  "Institutional FVG replacement target is unavailable.";
               return(false);
              }

            if(m_config.overlap_policy==FTS_FVG_OVERLAP_KEEP_WIDER)
              {
               const double candidate_width=zone_high-zone_low;
               const double existing_width=
                  m_zones[replacement_index].zone_high-
                  m_zones[replacement_index].zone_low;
               if(candidate_width<=existing_width+FTS_FVG_EPSILON)
                 {
                  error_message=
                     "Institutional FVG replacement is not wider than retained zone.";
                  return(false);
                 }
              }
           }
        }

      if(replacement_index>=0)
        {
         string removal_error="";
         if(!RemoveZoneAtIndex(replacement_index,removal_error))
           {
            error_message=removal_error;
            return(false);
           }
        }

      if(ArraySize(m_zones)>=FTS_FVG_MAX_ZONES)
        {
         int removal_index=-1;
         for(int index=0;index<ArraySize(m_zones);index++)
           {
            if(m_zones[index].IsTerminal())
              {
               removal_index=index;
               break;
              }
           }

         if(removal_index<0)
            removal_index=0;

         string removal_error="";
         if(!RemoveZoneAtIndex(removal_index,removal_error))
           {
            error_message=removal_error;
            return(false);
           }
        }

      const int new_size=ArraySize(m_zones)+1;
      if(ArrayResize(m_zones,new_size)!=new_size)
        {
         error_message="Unable to allocate FVG zone storage.";
         return(false);
        }

      SFTSFairValueGap zone;
      zone.Reset();
      zone.fvg_id=m_next_fvg_id++;
      zone.symbol=m_config.symbol;
      zone.timeframe=m_config.timeframe;
      zone.analysis_cycle_id=m_bound_analysis_cycle_id;
      zone.source_snapshot_generation=m_bound_snapshot_generation;
      zone.provenance_closed_bar_time=m_bound_closed_bar_time;
      zone.structure_event_id=m_bound_structure_event_id;
      zone.structure_fingerprint=m_bound_structure_fingerprint;
      zone.liquidity_event_id=m_bound_liquidity_event_id;
      zone.liquidity_fingerprint=m_bound_liquidity_fingerprint;
      zone.direction=assessment.direction;
      zone.state=FTS_FVG_STATE_ACTIVE;
      zone.source.older_time=older_bar.time;
      zone.source.middle_time=middle_bar.time;
      zone.source.newer_time=newer_bar.time;
      zone.source.older_open=older_bar.open;
      zone.source.older_high=older_bar.high;
      zone.source.older_low=older_bar.low;
      zone.source.older_close=older_bar.close;
      zone.source.middle_open=middle_bar.open;
      zone.source.middle_high=middle_bar.high;
      zone.source.middle_low=middle_bar.low;
      zone.source.middle_close=middle_bar.close;
      zone.source.newer_open=newer_bar.open;
      zone.source.newer_high=newer_bar.high;
      zone.source.newer_low=newer_bar.low;
      zone.source.newer_close=newer_bar.close;
      zone.source.valid=true;
      zone.creation_time=newer_bar.time;
      zone.last_update_time=newer_bar.time;
      zone.zone_low=zone_low;
      zone.zone_high=zone_high;
      zone.midpoint=NormalizePrice((zone.zone_low+zone.zone_high)*0.5);
      zone.initial_width=zone.zone_high-zone.zone_low;
      zone.remaining_low=zone.zone_low;
      zone.remaining_high=zone.zone_high;
      zone.remaining_width=zone.initial_width;
      zone.fill_percent=0.0;
      zone.displacement_percent=assessment.displacement_percent;
      zone.threshold_percent=assessment.threshold_percent;
      zone.geometry_mode=assessment.geometry_mode;
      zone.overlap_class=assessment.overlap_class;
      zone.quality_class=assessment.quality_class;
      zone.gap_points=assessment.gap_points;
      zone.gap_percent=assessment.gap_percent;
      zone.middle_body_ratio=assessment.middle_body_ratio;
      zone.directional_efficiency=assessment.directional_efficiency;
      zone.quality_score=assessment.quality_score;
      zone.institutional_validated=true;
      zone.validation_code=assessment.validation_code;
      zone.validation_reason=assessment.validation_reason;
      zone.age_bars=0;
      zone.touch_count=0;
      zone.first_touch=false;
      zone.partially_filled=false;
      zone.fully_filled=false;
      zone.invalidated=false;
      zone.expired=false;
      zone.active=true;
      zone.valid=true;
      zone.fingerprint=fingerprint;

      string validation_error="";
      if(!zone.Validate(validation_error))
        {
         error_message=validation_error;
         ArrayResize(m_zones,new_size-1);
         return(false);
        }

      m_zones[new_size-1]=zone;

      string event_error="";
      if(!AddEvent(zone.fvg_id,
                   FTS_FVG_EVENT_CREATED,
                   FTS_FVG_STATE_UNINITIALIZED,
                   FTS_FVG_STATE_ACTIVE,
                   newer_bar.time,
                   zone.midpoint,
                   0.0,
                   false,
                   "Institutionally validated Fair Value Gap committed.",
                   event_error))
        {
         error_message=event_error;
         ArrayResize(m_zones,new_size-1);
         return(false);
        }

      string collection_error="";
      if(!ValidateInstitutionalZoneCollection(collection_error))
        {
         error_message=collection_error;
         return(false);
        }

      if(assessment.direction==FTS_FVG_BULLISH)
         m_statistics.bullish_created++;
      else
         m_statistics.bearish_created++;

      return(true);
     }

   // Phase 27.5 Part 2A.3 — institutional assessment is the sole
   // analytical authority. This function only coordinates source selection,
   // assessment, and approved mutation.
   bool DetectAtShift(const MqlRates &rates[],
                      const int newer_shift,
                      string &error_message)
     {
      error_message="";

      const int total=ArraySize(rates);
      const int middle_shift=newer_shift+1;
      const int older_shift=newer_shift+2;

      if(newer_shift<0 || older_shift>=total)
        {
         error_message="FVG detection shift is outside the copied rate range.";
         return(false);
        }

      const MqlRates newer_bar=rates[newer_shift];
      const MqlRates middle_bar=rates[middle_shift];
      const MqlRates older_bar=rates[older_shift];

      const double threshold_percent=
         CalculateAutomaticThreshold(rates,newer_shift);

      if(!MathIsValidNumber(threshold_percent) ||
         threshold_percent<0.0)
        {
         error_message=
            "FVG automatic displacement threshold is invalid.";
         return(false);
        }

      if(m_config.detect_bullish)
        {
         RecordCandidateEvaluated(FTS_FVG_BULLISH);

         SFTSFVGInstitutionalAssessment bullish_assessment;
         bullish_assessment.Reset();

         string assessment_error="";
         if(!EvaluateInstitutionalAcceptance(
               FTS_FVG_BULLISH,
               older_bar,
               middle_bar,
               newer_bar,
               threshold_percent,
               bullish_assessment,
               assessment_error))
           {
            RecordCandidateRejected(
               FTS_FVG_BULLISH,
               "ASSESSMENT_CONTRACT_REJECTED");

            error_message=
               "Bullish institutional FVG assessment failed: "+
               assessment_error;
            return(false);
           }

         if(!bullish_assessment.accepted)
           {
            RecordCandidateRejected(
               FTS_FVG_BULLISH,
               bullish_assessment.validation_code);
           }
         else
           {
            string mutation_error="";
            if(!AddZone(bullish_assessment,
                        older_bar,
                        middle_bar,
                        newer_bar,
                        mutation_error))
              {
               RecordCandidateRejected(
                  FTS_FVG_BULLISH,
                  "MUTATION_REJECTED");

               error_message=
                  "Bullish institutional FVG mutation failed: "+
                  mutation_error;
               return(false);
              }

            RecordCandidateAccepted(bullish_assessment);
           }
        }

      if(m_config.detect_bearish)
        {
         RecordCandidateEvaluated(FTS_FVG_BEARISH);

         SFTSFVGInstitutionalAssessment bearish_assessment;
         bearish_assessment.Reset();

         string assessment_error="";
         if(!EvaluateInstitutionalAcceptance(
               FTS_FVG_BEARISH,
               older_bar,
               middle_bar,
               newer_bar,
               threshold_percent,
               bearish_assessment,
               assessment_error))
           {
            RecordCandidateRejected(
               FTS_FVG_BEARISH,
               "ASSESSMENT_CONTRACT_REJECTED");

            error_message=
               "Bearish institutional FVG assessment failed: "+
               assessment_error;
            return(false);
           }

         if(!bearish_assessment.accepted)
           {
            RecordCandidateRejected(
               FTS_FVG_BEARISH,
               bearish_assessment.validation_code);
           }
         else
           {
            string mutation_error="";
            if(!AddZone(bearish_assessment,
                        older_bar,
                        middle_bar,
                        newer_bar,
                        mutation_error))
              {
               RecordCandidateRejected(
                  FTS_FVG_BEARISH,
                  "MUTATION_REJECTED");

               error_message=
                  "Bearish institutional FVG mutation failed: "+
                  mutation_error;
               return(false);
              }

            RecordCandidateAccepted(bearish_assessment);
           }
        }

      return(true);
     }

   double ResolveFillPrice(const MqlRates &bar,
                           const ENUM_FTS_FVG_DIRECTION direction) const
     {
      if(m_config.fill_mode==FTS_FVG_FILL_BY_CLOSE)
         return(bar.close);

      if(direction==FTS_FVG_BULLISH)
         return(bar.low);

      return(bar.high);
     }

   bool UpdateZoneLifecycle(SFTSFairValueGap &zone,
                            const MqlRates &closed_bar,
                            string &error_message)
     {
      error_message="";

      if(!zone.valid || zone.IsTerminal())
         return(true);

      zone.age_bars++;
      zone.last_update_time=closed_bar.time;

      if(m_config.expire_old_zones &&
         zone.age_bars>m_config.maximum_age_bars)
        {
         const ENUM_FTS_FVG_STATE previous_state=zone.state;
         zone.state=FTS_FVG_STATE_EXPIRED;
         zone.expired=true;
         zone.active=false;
         zone.expiry_time=closed_bar.time;
         zone.terminal_reason="Maximum FVG age exceeded.";

         if(!AddEvent(zone.fvg_id,
                      FTS_FVG_EVENT_EXPIRED,
                      previous_state,
                      zone.state,
                      closed_bar.time,
                      closed_bar.close,
                      zone.fill_percent,
                      true,
                      zone.terminal_reason,
                      error_message))
            return(false);

         m_statistics.expirations++;
         return(true);
        }

      const bool intersects=
         closed_bar.high>=zone.zone_low &&
         closed_bar.low<=zone.zone_high;

      if(!intersects)
         return(true);

      zone.touch_count++;

      if(!zone.first_touch)
        {
         zone.first_touch=true;
         zone.first_touch_time=closed_bar.time;

         if(!AddEvent(zone.fvg_id,
                      FTS_FVG_EVENT_FIRST_TOUCH,
                      zone.state,
                      zone.state,
                      closed_bar.time,
                      closed_bar.close,
                      zone.fill_percent,
                      false,
                      "FVG received its first confirmed-bar touch.",
                      error_message))
            return(false);

         m_statistics.first_touches++;
        }

      const double fill_price=
         ResolveFillPrice(closed_bar,zone.direction);

      double filled_width=0.0;

      if(zone.direction==FTS_FVG_BULLISH)
        {
         if(fill_price<zone.remaining_high)
            zone.remaining_high=
               NormalizePrice(MathMax(fill_price,zone.zone_low));

         filled_width=zone.zone_high-zone.remaining_high;
        }
      else
        {
         if(fill_price>zone.remaining_low)
            zone.remaining_low=
               NormalizePrice(MathMin(fill_price,zone.zone_high));

         filled_width=zone.remaining_low-zone.zone_low;
        }

      if(filled_width<0.0)
         filled_width=0.0;
      if(filled_width>zone.initial_width)
         filled_width=zone.initial_width;

      zone.remaining_width=
         MathMax(0.0,zone.initial_width-filled_width);
      zone.fill_percent=
         MathMin(100.0,
                 MathMax(0.0,
                         filled_width/zone.initial_width*100.0));

      const bool full_fill=
         zone.remaining_width<=FTS_FVG_EPSILON ||
         zone.fill_percent>=100.0-FTS_FVG_EPSILON;

      if(full_fill)
        {
         const ENUM_FTS_FVG_STATE previous_state=zone.state;
         zone.state=FTS_FVG_STATE_FILLED;
         zone.fully_filled=true;
         zone.partially_filled=true;
         zone.active=false;
         zone.full_fill_time=closed_bar.time;
         zone.remaining_width=0.0;
         zone.fill_percent=100.0;

         if(!AddEvent(zone.fvg_id,
                      FTS_FVG_EVENT_FULL_FILL,
                      previous_state,
                      zone.state,
                      closed_bar.time,
                      fill_price,
                      zone.fill_percent,
                      true,
                      "FVG was fully filled by confirmed price data.",
                      error_message))
            return(false);

         m_statistics.full_fills++;

         if(m_config.invalidate_on_full_fill)
           {
            zone.invalidated=true;
            zone.invalidation_time=closed_bar.time;
            zone.terminal_reason="Full fill invalidated the FVG.";
           }

         return(true);
        }

      if(zone.fill_percent>0.0 &&
         !zone.partially_filled)
        {
         const ENUM_FTS_FVG_STATE previous_state=zone.state;
         zone.state=FTS_FVG_STATE_PARTIALLY_FILLED;
         zone.partially_filled=true;
         zone.partial_fill_time=closed_bar.time;

         if(!AddEvent(zone.fvg_id,
                      FTS_FVG_EVENT_PARTIAL_FILL,
                      previous_state,
                      zone.state,
                      closed_bar.time,
                      fill_price,
                      zone.fill_percent,
                      false,
                      "FVG was partially filled by confirmed price data.",
                      error_message))
            return(false);

         m_statistics.partial_fills++;
        }

      return(true);
     }

   bool RebuildSnapshot(const datetime closed_bar_time,
                        string &error_message)
     {
      error_message="";

      string provenance_error="";
      if(!ValidateIntegratedProvenance(closed_bar_time,
                                       provenance_error))
        {
         error_message=
            "FVG snapshot commitment rejected: "+provenance_error;
         return(false);
        }

      SFTSFairValueGapSnapshot candidate;
      candidate.Reset();
      candidate.snapshot_id=m_next_snapshot_id;
      candidate.snapshot_generation=m_bound_snapshot_generation;
      candidate.publication_sequence=0;
      candidate.published_time=0;
      candidate.publication_authorized=false;
      candidate.analysis_cycle_id=m_bound_analysis_cycle_id;
      candidate.source_snapshot_generation=m_bound_snapshot_generation;
      candidate.structure_event_id=m_bound_structure_event_id;
      candidate.structure_fingerprint=m_bound_structure_fingerprint;
      candidate.liquidity_event_id=m_bound_liquidity_event_id;
      candidate.liquidity_fingerprint=m_bound_liquidity_fingerprint;
      candidate.symbol=m_config.symbol;
      candidate.timeframe=m_config.timeframe;
      candidate.closed_bar_time=closed_bar_time;
      candidate.generated_time=TimeCurrent();
      candidate.total_count=ArraySize(m_zones);

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         const SFTSFairValueGap zone=m_zones[index];

         if(zone.IsActionable())
           {
            candidate.active_count++;
            if(zone.direction==FTS_FVG_BULLISH)
               candidate.bullish_active_count++;
            else if(zone.direction==FTS_FVG_BEARISH)
               candidate.bearish_active_count++;
           }

         if(zone.state==FTS_FVG_STATE_PARTIALLY_FILLED)
            candidate.partially_filled_count++;
         else if(zone.state==FTS_FVG_STATE_FILLED)
            candidate.filled_count++;
         else if(zone.state==FTS_FVG_STATE_INVALIDATED)
            candidate.invalidated_count++;
         else if(zone.state==FTS_FVG_STATE_EXPIRED)
            candidate.expired_count++;

         if(zone.fvg_id>=candidate.latest_fvg_id)
           {
            candidate.latest_fvg_id=zone.fvg_id;
            candidate.latest_fingerprint=zone.fingerprint;
           }
        }

      candidate.snapshot_fingerprint=
         FTSBuildFVGSnapshotFingerprint(
            candidate.snapshot_id,
            candidate.snapshot_generation,
            candidate.analysis_cycle_id,
            candidate.source_snapshot_generation,
            candidate.structure_event_id,
            candidate.structure_fingerprint,
            candidate.liquidity_event_id,
            candidate.liquidity_fingerprint,
            candidate.symbol,
            candidate.timeframe,
            candidate.closed_bar_time,
            candidate.total_count,
            candidate.active_count,
            candidate.bullish_active_count,
            candidate.bearish_active_count,
            candidate.latest_fvg_id,
            candidate.latest_fingerprint);

      candidate.committed=true;
      candidate.current=true;
      candidate.synchronized=true;
      candidate.valid=true;
      candidate.message=
         "Fair Value Gap snapshot committed from bound confirmed-bar provenance.";

      string validation_error="";
      if(!candidate.Validate(validation_error))
        {
         error_message=
            "FVG committed snapshot validation failed: "+validation_error;
         return(false);
        }

      m_snapshot=candidate;
      m_next_snapshot_id++;
      return(true);
     }

public:
   CFTSFairValueGapEngine()
     {
      m_config.SetDefaults();
      m_state=FTS_FVG_ENGINE_UNCONFIGURED;
      ArrayResize(m_zones,0);
      ArrayResize(m_events,0);
      m_statistics.Reset();
      m_snapshot.Reset();
      m_published_snapshot.Reset();
      m_publication_sequence=0;
      m_last_published_cycle_id=0;
      m_last_published_source_generation=0;
      m_last_published_fingerprint="";
      m_next_fvg_id=1;
      m_next_event_id=1;
      m_next_snapshot_id=1;
      m_last_processed_closed_bar=0;
      m_point=0.0;
      m_digits=0;
      m_event_bus=NULL;

      // Phase 27.5 Part 2A.4 — committed institutional audit state.
      m_cycle_audit.Reset();
      ArrayResize(m_integrity_findings,0);
      m_next_audit_id=1;

      // Correction Pass #1 — durable diagnostic state.
      m_last_attempt_audit.Reset();
      ArrayResize(m_last_attempt_integrity_findings,0);
      m_last_attempt_audit_available=false;

      // Phase 27.5 Part 1A.1 — immutable analytical provenance state.
      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_bound_structure_event_id=0;
      m_bound_structure_fingerprint="";
      m_bound_liquidity_event_id=0;
      m_bound_liquidity_fingerprint="";

      // Phase 27.5 Part 1B — rollback-safe transaction state.
      m_transaction_active=false;
      ArrayResize(m_transaction_zones_backup,0);
      ArrayResize(m_transaction_events_backup,0);
      m_transaction_statistics_backup.Reset();
      m_transaction_snapshot_backup.Reset();
      m_transaction_published_snapshot_backup.Reset();
      m_transaction_publication_sequence_backup=0;
      m_transaction_last_published_cycle_id_backup=0;
      m_transaction_last_published_source_generation_backup=0;
      m_transaction_last_published_fingerprint_backup="";
      m_transaction_next_fvg_id_backup=0;
      m_transaction_next_event_id_backup=0;
      m_transaction_next_snapshot_id_backup=0;
      m_transaction_last_processed_bar_backup=0;
      m_transaction_bound_analysis_cycle_id_backup=0;
      m_transaction_bound_snapshot_generation_backup=0;
      m_transaction_bound_closed_bar_time_backup=0;
      m_transaction_bound_structure_event_id_backup=0;
      m_transaction_bound_structure_fingerprint_backup="";
      m_transaction_bound_liquidity_event_id_backup=0;
      m_transaction_bound_liquidity_fingerprint_backup="";

      // Phase 27.5 Part 2A.4 — rollback-safe audit transaction state.
      m_transaction_cycle_audit_backup.Reset();
      ArrayResize(m_transaction_integrity_findings_backup,0);
      m_transaction_next_audit_id_backup=0;
     }

   ~CFTSFairValueGapEngine()
     {
      Shutdown();
     }

   bool Configure(const SFTSFairValueGapConfig &config,
                  string &error_message)
     {
      return(Configure(config,NULL,error_message));
     }

   bool Configure(const SFTSFairValueGapConfig &config,
                  CFTSEventBus *event_bus,
                  string &error_message)
     {
      error_message="";

      if(m_state==FTS_FVG_ENGINE_RUNNING)
        {
         error_message="Cannot configure the FVG Engine while it is running.";
         return(false);
        }

      string validation_error="";
      if(!config.Validate(validation_error))
        {
         error_message=validation_error;
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      m_config=config;
      m_event_bus=event_bus;
      m_state=FTS_FVG_ENGINE_CONFIGURED;
      return(true);
     }

   bool Initialize(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_FVG_ENGINE_CONFIGURED &&
         m_state!=FTS_FVG_ENGINE_STOPPED)
        {
         error_message="FVG Engine is not configured.";
         return(false);
        }

      if(!SymbolSelect(m_config.symbol,true))
        {
         error_message="Unable to select FVG symbol in Market Watch.";
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      m_point=SymbolInfoDouble(m_config.symbol,SYMBOL_POINT);
      m_digits=(int)SymbolInfoInteger(m_config.symbol,SYMBOL_DIGITS);

      if(!MathIsValidNumber(m_point) || m_point<=0.0 ||
         m_digits<0)
        {
         error_message="FVG symbol precision information is invalid.";
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      long synchronized=0;
      if(!SeriesInfoInteger(m_config.symbol,
                            m_config.timeframe,
                            SERIES_SYNCHRONIZED,
                            synchronized) ||
         synchronized==0)
        {
         error_message="FVG source timeseries is not synchronized.";
         m_state=FTS_FVG_ENGINE_FAILED;
         return(false);
        }

      m_state=FTS_FVG_ENGINE_INITIALIZED;
      return(true);
     }

   bool Start(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_FVG_ENGINE_INITIALIZED &&
         m_state!=FTS_FVG_ENGINE_STOPPED)
        {
         error_message="FVG Engine is not initialized.";
         return(false);
        }

      m_state=FTS_FVG_ENGINE_RUNNING;
      return(true);
     }

   bool Stop(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_FVG_ENGINE_RUNNING &&
         m_state!=FTS_FVG_ENGINE_INITIALIZED)
        {
         error_message="FVG Engine is not active.";
         return(false);
        }

      m_state=FTS_FVG_ENGINE_STOPPED;
      return(true);
     }

   void Shutdown()
     {
      ArrayFree(m_zones);
      ArrayFree(m_events);
      m_statistics.Reset();
      m_snapshot.Reset();
      m_published_snapshot.Reset();
      m_publication_sequence=0;
      m_last_published_cycle_id=0;
      m_last_published_source_generation=0;
      m_last_published_fingerprint="";
      m_next_fvg_id=1;
      m_next_event_id=1;
      m_next_snapshot_id=1;
      m_last_processed_closed_bar=0;
      m_point=0.0;
      m_digits=0;

      // Phase 27.5 Part 2A.4 — release committed audit state.
      m_cycle_audit.Reset();
      ArrayFree(m_integrity_findings);
      m_next_audit_id=1;

      // Clear immutable analytical provenance.
      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_bound_structure_event_id=0;
      m_bound_structure_fingerprint="";
      m_bound_liquidity_event_id=0;
      m_bound_liquidity_fingerprint="";

      // Release analytical transaction backups.
      ArrayFree(m_transaction_zones_backup);
      ArrayFree(m_transaction_events_backup);
      m_transaction_statistics_backup.Reset();
      m_transaction_snapshot_backup.Reset();
      m_transaction_published_snapshot_backup.Reset();
      m_transaction_publication_sequence_backup=0;
      m_transaction_last_published_cycle_id_backup=0;
      m_transaction_last_published_source_generation_backup=0;
      m_transaction_last_published_fingerprint_backup="";
      m_transaction_next_fvg_id_backup=0;
      m_transaction_next_event_id_backup=0;
      m_transaction_next_snapshot_id_backup=0;
      m_transaction_last_processed_bar_backup=0;
      m_transaction_bound_analysis_cycle_id_backup=0;
      m_transaction_bound_snapshot_generation_backup=0;
      m_transaction_bound_closed_bar_time_backup=0;
      m_transaction_bound_structure_event_id_backup=0;
      m_transaction_bound_structure_fingerprint_backup="";
      m_transaction_bound_liquidity_event_id_backup=0;
      m_transaction_bound_liquidity_fingerprint_backup="";

      // Phase 27.5 Part 2A.4 — release audit transaction backups.
      m_transaction_cycle_audit_backup.Reset();
      ArrayFree(m_transaction_integrity_findings_backup);
      m_transaction_next_audit_id_backup=0;
      m_transaction_active=false;

      m_state=FTS_FVG_ENGINE_SHUTDOWN;
     }

   bool WarmUp(string &error_message)
     {
      error_message="";

      if(!IsOperational())
        {
         error_message="FVG Engine is not initialized.";
         return(false);
        }

      if(!m_config.enabled)
        {
         error_message="FVG Engine is disabled by configuration.";
         return(false);
        }

      MqlRates rates[];
      if(!LoadClosedRates(m_config.history_bars,
                          rates,
                          error_message))
         return(false);

      const int total=ArraySize(rates);
      if(total<FTS_FVG_MIN_HISTORY_BARS)
        {
         error_message=
            "FVG warm-up returned insufficient confirmed-bar history.";
         return(false);
        }

      const datetime latest_closed_time=rates[0].time;
      if(latest_closed_time<=0)
        {
         error_message=
            "FVG warm-up latest confirmed-bar timestamp is invalid.";
         return(false);
        }

      string provenance_error="";
      if(!ValidateIntegratedProvenance(latest_closed_time,
                                       provenance_error))
        {
         error_message="FVG warm-up rejected: "+provenance_error;
         return(false);
        }

      string transaction_error="";
      if(!BeginTransaction(transaction_error))
        {
         error_message=transaction_error;
         return(false);
        }

      // The institutional audit for warm-up is rebuilt entirely under
      // the current transaction authority.
      m_cycle_audit.Reset();
      ArrayFree(m_integrity_findings);

      // Historical rates are stored as a series:
      // rates[0] is the newest closed bar and larger indexes are older.
      //
      // Processing from total-3 down to zero reconstructs the analytical
      // state chronologically. For every historical closed bar:
      //
      // 1. Advance all zones created on earlier historical bars.
      // 2. Detect FVGs created by the current three-candle window.
      // 3. Apply configured terminal-zone retention policy.
      //
      // Lifecycle processing deliberately occurs before detection so a
      // newly created zone is never aged, touched, filled, or expired by
      // its own creation candle.
      for(int newer_shift=total-3;
          newer_shift>=0;
          newer_shift--)
        {
         const MqlRates replay_bar=rates[newer_shift];

         if(replay_bar.time<=0)
           {
            return(AbortTransaction(
               StringFormat(
                  "FVG warm-up encountered an invalid historical bar timestamp at shift %d.",
                  newer_shift),
               error_message));
           }

         // Replay lifecycle transitions for every zone that existed before
         // the current historical bar was processed.
         for(int zone_index=0;
             zone_index<ArraySize(m_zones);
             zone_index++)
           {
            if(replay_bar.time <= m_zones[zone_index].creation_time)
               continue;
           
           
            string lifecycle_error="";
            if(!UpdateZoneLifecycle(m_zones[zone_index],
                                    replay_bar,
                                    lifecycle_error))
              {
               return(AbortTransaction(
                  StringFormat(
                     "FVG warm-up lifecycle replay failed at shift %d for zone index %d: %s",
                     newer_shift,
                     zone_index,
                     lifecycle_error),
                  error_message));
              }
           }

         // Detect new institutional FVGs after all pre-existing zones have
         // consumed the current confirmed historical bar.
         string detection_error="";
         if(!DetectAtShift(rates,
                           newer_shift,
                           detection_error))
           {
            return(AbortTransaction(
               StringFormat(
                  "FVG warm-up detection failed at shift %d: %s",
                  newer_shift,
                  detection_error),
               error_message));
           }

         // Match the live Refresh() retention policy during historical
         // reconstruction. Lifecycle events remain immutable evidence;
         // RemoveEventsForZone() therefore validates preservation rather
         // than deleting committed event history.
         if(!m_config.preserve_terminal_zones)
           {
            for(int zone_index=ArraySize(m_zones)-1;
                zone_index>=0;
                zone_index--)
              {
               if(!m_zones[zone_index].IsTerminal())
                  continue;

               const ulong terminal_zone_id=
                  m_zones[zone_index].fvg_id;

               string removal_error="";
               if(!RemoveEventsForZone(terminal_zone_id,
                                       removal_error))
                 {
                  return(AbortTransaction(
                     StringFormat(
                        "FVG warm-up terminal-zone event preservation failed at shift %d for zone %I64u: %s",
                        newer_shift,
                        terminal_zone_id,
                        removal_error),
                     error_message));
                 }

               for(int move=zone_index+1;
                   move<ArraySize(m_zones);
                   move++)
                  m_zones[move-1]=m_zones[move];

               if(ArrayResize(m_zones,
                              ArraySize(m_zones)-1)<0)
                 {
                  return(AbortTransaction(
                     StringFormat(
                        "FVG warm-up terminal-zone storage resize failed at shift %d.",
                        newer_shift),
                     error_message));
                 }
              }
           }
        }

      string snapshot_error="";
      if(!RebuildSnapshot(latest_closed_time,
                          snapshot_error))
        {
         return(AbortTransaction(
            "FVG warm-up snapshot rebuild failed: "+
            snapshot_error,
            error_message));
        }

      m_last_processed_closed_bar=latest_closed_time;

      string validation_error="";
      if(!ValidateTransactionState(latest_closed_time,
                                   false, // D12: pre-publish -- see ValidateTransactionState's header comment
                                   validation_error))
        {
         return(AbortTransaction(
            "FVG warm-up transaction validation failed: "+
            validation_error,
            error_message));
        }

      string integrity_error="";
      if(!ValidateRuntimeIntegrity(latest_closed_time,
                                   false, // D12: pre-publish -- see ValidateRuntimeIntegrity's header comment
                                   integrity_error))
        {
         return(AbortTransaction(
            "FVG warm-up runtime-integrity validator failed: "+
            integrity_error,
            error_message));
        }

      string audit_error="";
      if(!GenerateCycleAuditReport(latest_closed_time,
                                   audit_error))
        {
         return(AbortTransaction(
            "FVG warm-up cycle-audit generation failed: "+
            audit_error,
            error_message));
        }

      if(m_cycle_audit.result==FTS_FVG_AUDIT_FAILED)
        {
         return(AbortTransaction(
            "FVG warm-up publication vetoed by failed institutional audit: "+
            m_cycle_audit.summary,
            error_message));
        }

      if(!CommitCycleAuditReport(audit_error))
        {
         return(AbortTransaction(
            "FVG warm-up cycle-audit commitment failed: "+
            audit_error,
            error_message));
        }

      string publication_error="";
      if(!PublishCommittedSnapshot(publication_error))
        {
         return(AbortTransaction(
            "FVG warm-up publication failed: "+
            publication_error,
            error_message));
        }

      if(!ValidateTransactionState(latest_closed_time,
                                   true, // D12: post-publish -- see ValidateTransactionState's header comment
                                   validation_error))
        {
         return(AbortTransaction(
            "FVG warm-up post-publication validation failed: "+
            validation_error,
            error_message));
        }

      // Validate the final published state while the rollback boundary
      // remains active. Any failure restores zones, events, statistics,
      // identifiers, snapshots, publication state, and institutional audit.
      if(!ValidateRuntimeIntegrity(latest_closed_time,
                                   true, // D12: post-publish -- see ValidateRuntimeIntegrity's header comment
                                   integrity_error))
        {
         return(AbortTransaction(
            "FVG warm-up final integrity validation failed: "+
            integrity_error,
            error_message));
        }

      CommitTransaction();

      string zone_event_error="";
      if(!PublishCommittedZoneEvents(latest_closed_time,zone_event_error))
        {
         error_message=zone_event_error;
         return(false);
        }

      return(true);
     }
   bool Refresh(string &error_message)
     {
      error_message="";
      m_statistics.refresh_attempts++;
      m_statistics.last_refresh_time=TimeCurrent();

      if(m_state!=FTS_FVG_ENGINE_RUNNING)
        {
         error_message="FVG Engine is not running.";
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(!m_config.enabled)
        {
         error_message="FVG Engine is disabled by configuration.";
         RecordRefreshFailure(error_message);
         return(false);
        }

      MqlRates rates[];
      const int required=
         MathMax(FTS_FVG_MIN_HISTORY_BARS,
                 MathMin(m_config.history_bars,
                         m_config.threshold_lookback_bars+3));

      if(!LoadClosedRates(required,rates,error_message))
        {
         RecordRefreshFailure(error_message);
         return(false);
        }

      const datetime closed_bar_time=rates[0].time;
      if(closed_bar_time<=0)
        {
         error_message="Latest closed-bar time is invalid.";
         RecordRefreshFailure(error_message);
         return(false);
        }

      string provenance_error="";
      if(!ValidateIntegratedProvenance(closed_bar_time,
                                       provenance_error))
        {
         error_message="FVG refresh rejected: "+provenance_error;
         RecordRefreshFailure(error_message);
         return(false);
        }

      string transaction_error="";
      if(!BeginTransaction(transaction_error))
        {
         error_message=transaction_error;
         RecordRefreshFailure(error_message);
         return(false);
        }

      // The cycle audit is rebuilt under the current transaction authority.
      m_cycle_audit.Reset();
      ArrayFree(m_integrity_findings);

      if(closed_bar_time==m_last_processed_closed_bar)
        {
         // Genuine idempotency: do not rebuild, re-audit, or republish an
         // unchanged analytical cycle. Validate the existing publication
         // before returning success.
         if(!HasPublishedSnapshot())
           {
            error_message=
               "FVG same-bar refresh has no committed published snapshot.";
            RecordRefreshFailure(error_message);
            return(false);
           }

         string validation_error="";
         if(!m_published_snapshot.Validate(validation_error) ||
            !ValidateSnapshotFingerprint(
               m_published_snapshot,
               validation_error) ||
            !ValidateSnapshotCurrency(
               m_published_snapshot,
               validation_error))
           {
            error_message=
               "FVG same-bar published snapshot validation failed: "+
               validation_error;
            RecordRefreshFailure(error_message);
            return(false);
           }

         if(m_published_snapshot.closed_bar_time!=closed_bar_time ||
            m_published_snapshot.analysis_cycle_id!=
               m_bound_analysis_cycle_id ||
            m_published_snapshot.source_snapshot_generation!=
               m_bound_snapshot_generation)
           {
            error_message=
               "FVG same-bar published snapshot authority does not match the bound analytical cycle.";
            RecordRefreshFailure(error_message);
            return(false);
           }

         m_statistics.successful_refreshes++;
         m_statistics.last_success_time=TimeCurrent();
         m_statistics.last_error="";
         return(true);
        }

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         string lifecycle_error="";
         if(!UpdateZoneLifecycle(m_zones[index],
                                 rates[0],
                                 lifecycle_error))
           {
            AbortTransaction(
               "FVG lifecycle update failed: "+lifecycle_error,
               error_message);
            RecordRefreshFailure(error_message);
            return(false);
           }
        }

      string detection_error="";
      if(!DetectAtShift(rates,0,detection_error))
        {
         AbortTransaction(
            "FVG closed-bar detection failed: "+detection_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(!m_config.preserve_terminal_zones)
        {
         for(int index=ArraySize(m_zones)-1;index>=0;index--)
           {
            if(!m_zones[index].IsTerminal())
               continue;

            const ulong terminal_zone_id=m_zones[index].fvg_id;
            string removal_error="";
            if(!RemoveEventsForZone(terminal_zone_id,
                                    removal_error))
              {
               AbortTransaction(
                  "FVG terminal-zone event cleanup failed: "+
                  removal_error,
                  error_message);
               RecordRefreshFailure(error_message);
               return(false);
              }

            for(int move=index+1;
                move<ArraySize(m_zones);
                move++)
               m_zones[move-1]=m_zones[move];

            if(ArrayResize(m_zones,
                           ArraySize(m_zones)-1)<0)
              {
               AbortTransaction(
                  "FVG terminal-zone storage resize failed.",
                  error_message);
               RecordRefreshFailure(error_message);
               return(false);
              }
           }
        }

      string snapshot_error="";
      if(!RebuildSnapshot(closed_bar_time,snapshot_error))
        {
         AbortTransaction(snapshot_error,error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      m_last_processed_closed_bar=closed_bar_time;

      string validation_error="";
      if(!ValidateTransactionState(closed_bar_time,
                                   false, // D12: pre-publish -- see ValidateTransactionState's header comment
                                   validation_error))
        {
         AbortTransaction(
            "FVG refresh transaction validation failed: "+
            validation_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      string integrity_error="";
      if(!ValidateRuntimeIntegrity(closed_bar_time,
                                   false, // D12: pre-publish -- see ValidateRuntimeIntegrity's header comment
                                   integrity_error))
        {
         AbortTransaction(
            "FVG refresh runtime-integrity validator failed: "+
            integrity_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      string audit_error="";
      if(!GenerateCycleAuditReport(closed_bar_time,
                                   audit_error))
        {
         AbortTransaction(
            "FVG refresh cycle-audit generation failed: "+
            audit_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(m_cycle_audit.result==FTS_FVG_AUDIT_FAILED)
        {
         AbortTransaction(
            "FVG refresh publication vetoed by failed institutional audit: "+
            m_cycle_audit.summary,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(!CommitCycleAuditReport(audit_error))
        {
         AbortTransaction(
            "FVG refresh cycle-audit commitment failed: "+
            audit_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      string publication_error="";
      if(!PublishCommittedSnapshot(publication_error))
        {
         AbortTransaction(
            "FVG refresh publication failed: "+
            publication_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(!ValidateTransactionState(closed_bar_time,
                                   true, // D12: post-publish -- see ValidateTransactionState's header comment
                                   validation_error))
        {
         AbortTransaction(
            "FVG refresh post-publication validation failed: "+
            validation_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      if(!ValidateRuntimeIntegrity(closed_bar_time,
                                   true, // D12: post-publish -- see ValidateRuntimeIntegrity's header comment
                                   integrity_error))
        {
         AbortTransaction(
            "FVG refresh final integrity validation failed: "+
            integrity_error,
            error_message);
         RecordRefreshFailure(error_message);
         return(false);
        }

      m_statistics.successful_refreshes++;
      m_statistics.last_success_time=TimeCurrent();
      m_statistics.last_error="";
      CommitTransaction();

      string zone_event_error="";
      if(!PublishCommittedZoneEvents(closed_bar_time,zone_event_error))
        {
         error_message=zone_event_error;
         RecordRefreshFailure(error_message);
         return(false);
        }

      return(true);
     }

   bool BindClosedBarCycle(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      const datetime closed_bar_time,
      const ulong structure_event_id,
      const string structure_fingerprint,
      const ulong liquidity_event_id,
      const string liquidity_fingerprint,
      string &error_message)
     {
      error_message="";

      if(!IsOperational())
        {
         error_message=
            "FVG Engine must be initialized before provenance binding.";
         return(false);
        }

      if(m_transaction_active)
        {
         // Orphaned-transaction recovery (regression root cause, 2026-08-24):
         // Integration invokes bind strictly BEFORE this cycle's WarmUp()/
         // Refresh(), so a still-active transaction here can only be one
         // left behind by a previously failed cycle whose failure path
         // bypassed rollback. Hard-rejecting degraded the market-analysis
         // gate and closed trading for entire sessions. Restore last
         // consistent state via the standard rollback ceremony, then rebind.
         string orphan_rollback_error="";
         if(!RollbackTransaction(orphan_rollback_error))
           {
            error_message=
               "FVG orphaned transaction rollback failed: "+orphan_rollback_error;
            return(false);
           }
        }

      if(analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0)
        {
         error_message="FVG closed-bar binding arguments are invalid.";
         return(false);
        }

      const bool structure_has_id=(structure_event_id!=0);
      const bool structure_has_fingerprint=
         (StringLen(structure_fingerprint)>0);
      if(structure_has_id!=structure_has_fingerprint ||
         !structure_has_id)
        {
         error_message="Market Structure provenance is incomplete.";
         return(false);
        }

      const bool liquidity_has_id=(liquidity_event_id!=0);
      const bool liquidity_has_fingerprint=
         (StringLen(liquidity_fingerprint)>0);
      if(liquidity_has_id!=liquidity_has_fingerprint ||
         !liquidity_has_id)
        {
         error_message="Liquidity provenance is incomplete.";
         return(false);
        }

      // D12: back up the pre-overwrite binding so RollbackTransaction() can restore it if the
      // transaction this bind is about to authorize (Refresh()/WarmUp()) later fails -- see this
      // class's m_transaction_bound_*_backup field declarations for the full rationale. Captured
      // unconditionally here because every guard from this point on either returns early without
      // touching m_bound_* (no rollback needed) or falls through to one of the two overwrite blocks
      // below (rollback needed), so the pre-overwrite snapshot must be taken before either can run.
      m_transaction_bound_analysis_cycle_id_backup=m_bound_analysis_cycle_id;
      m_transaction_bound_snapshot_generation_backup=m_bound_snapshot_generation;
      m_transaction_bound_closed_bar_time_backup=m_bound_closed_bar_time;
      m_transaction_bound_structure_event_id_backup=m_bound_structure_event_id;
      m_transaction_bound_structure_fingerprint_backup=m_bound_structure_fingerprint;
      m_transaction_bound_liquidity_event_id_backup=m_bound_liquidity_event_id;
      m_transaction_bound_liquidity_fingerprint_backup=m_bound_liquidity_fingerprint;

      // First binding.
      if(m_bound_analysis_cycle_id==0)
        {
         m_bound_analysis_cycle_id=analysis_cycle_id;
         m_bound_snapshot_generation=snapshot_generation;
         m_bound_closed_bar_time=closed_bar_time;
         m_bound_structure_event_id=structure_event_id;
         m_bound_structure_fingerprint=structure_fingerprint;
         m_bound_liquidity_event_id=liquidity_event_id;
         m_bound_liquidity_fingerprint=liquidity_fingerprint;

         string validation_error="";
         if(!ValidateIntegratedProvenance(closed_bar_time,
                                          validation_error))
           {
            m_bound_analysis_cycle_id=0;
            m_bound_snapshot_generation=0;
            m_bound_closed_bar_time=0;
            m_bound_structure_event_id=0;
            m_bound_structure_fingerprint="";
            m_bound_liquidity_event_id=0;
            m_bound_liquidity_fingerprint="";
            error_message=validation_error;
            return(false);
           }

         return(true);
        }

      // Identical rebinding is idempotent.
      if(m_bound_analysis_cycle_id==analysis_cycle_id &&
         m_bound_snapshot_generation==snapshot_generation &&
         m_bound_closed_bar_time==closed_bar_time &&
         m_bound_structure_event_id==structure_event_id &&
         m_bound_structure_fingerprint==structure_fingerprint &&
         m_bound_liquidity_event_id==liquidity_event_id &&
         m_bound_liquidity_fingerprint==liquidity_fingerprint)
         return(true);

      // Amendment 41 (2026-08-22): a genuine retry of the CURRENTLY-bound closed bar -- same
      // closed_bar_time, a monotonically newer analysis_cycle_id -- is not a malformed/inconsistent
      // call, it is the expected shape of Integration's own closed-bar retry path. Integration only
      // advances its own m_last_processed_closed_bar_time after every downstream stage (Order
      // Blocks, Context, ...) succeeds; if FVG's bind (and even its own Refresh()/WarmUp() commit)
      // succeeds but a LATER stage in that same overall cycle fails, Integration retries the whole
      // pipeline for the identical bar with a fresh cycle_id, while this engine's own state for that
      // bar is already valid and committed. The pre-existing "partial overwrite forbidden" guard
      // below could not tell that case apart from a genuinely malformed call and rejected both
      // identically, observed as "FairValueGapBind: Partial FVG provenance overwrite" recurring on
      // effectively every affected bar for the rest of the run (see
      // docs/institutional-roadmap/00-MASTER-ROADMAP.md Amendment 41). Re-binding here -- rather
      // than silently treating it as already-idempotent above -- deliberately accepts freshly
      // re-resolved structure/liquidity provenance too, since a retry may legitimately see updated
      // upstream state versus the incomplete first attempt. Calls with an older-or-equal cycle_id for
      // this same bar (truly out-of-order/stale) still fall through to the guard below unchanged.
      if(closed_bar_time==m_bound_closed_bar_time &&
         analysis_cycle_id>m_bound_analysis_cycle_id)
        {
         m_bound_analysis_cycle_id=analysis_cycle_id;
         m_bound_snapshot_generation=snapshot_generation;
         m_bound_structure_event_id=structure_event_id;
         m_bound_structure_fingerprint=structure_fingerprint;
         m_bound_liquidity_event_id=liquidity_event_id;
         m_bound_liquidity_fingerprint=liquidity_fingerprint;

         string retry_validation_error="";
         if(!ValidateIntegratedProvenance(closed_bar_time,
                                          retry_validation_error))
           {
            m_bound_analysis_cycle_id=
               m_transaction_bound_analysis_cycle_id_backup;
            m_bound_snapshot_generation=
               m_transaction_bound_snapshot_generation_backup;
            m_bound_structure_event_id=
               m_transaction_bound_structure_event_id_backup;
            m_bound_structure_fingerprint=
               m_transaction_bound_structure_fingerprint_backup;
            m_bound_liquidity_event_id=
               m_transaction_bound_liquidity_event_id_backup;
            m_bound_liquidity_fingerprint=
               m_transaction_bound_liquidity_fingerprint_backup;
            error_message=retry_validation_error;
            return(false);
           }

         return(true);
        }

      // A partially changed binding for the same cycle is forbidden.
      if(analysis_cycle_id==m_bound_analysis_cycle_id ||
         snapshot_generation==m_bound_snapshot_generation ||
         closed_bar_time==m_bound_closed_bar_time)
        {
         error_message=
            "Partial FVG provenance overwrite for the bound cycle is forbidden.";
         return(false);
        }

      // The previous cycle must already have been committed before authority
      // can advance to the next closed-bar cycle.
      if(m_last_processed_closed_bar!=m_bound_closed_bar_time)
        {
         error_message=
            "Previous FVG analytical authority has not been committed.";
         return(false);
        }

      if(analysis_cycle_id<=m_bound_analysis_cycle_id)
        {
         error_message="FVG analysis cycle must advance monotonically.";
         return(false);
        }

      if(snapshot_generation<=m_bound_snapshot_generation)
        {
         error_message=
            "FVG source snapshot generation must advance monotonically.";
         return(false);
        }

      if(closed_bar_time<=m_bound_closed_bar_time)
        {
         error_message="FVG closed-bar time must advance monotonically.";
         return(false);
        }

      m_bound_analysis_cycle_id=analysis_cycle_id;
      m_bound_snapshot_generation=snapshot_generation;
      m_bound_closed_bar_time=closed_bar_time;
      m_bound_structure_event_id=structure_event_id;
      m_bound_structure_fingerprint=structure_fingerprint;
      m_bound_liquidity_event_id=liquidity_event_id;
      m_bound_liquidity_fingerprint=liquidity_fingerprint;

      string validation_error="";
      if(!ValidateIntegratedProvenance(closed_bar_time,
                                       validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   ENUM_FTS_FVG_ENGINE_STATE State() const
     {
      return(m_state);
     }

   bool IsRunning() const
     {
      return(m_state==FTS_FVG_ENGINE_RUNNING);
     }

   int ZoneCount() const
     {
      return(ArraySize(m_zones));
     }

   int EventCount() const
     {
      return(ArraySize(m_events));
     }

   bool GetZone(const int index,
                SFTSFairValueGap &zone,
                string &error_message) const
     {
      zone.Reset();
      error_message="";

      if(index<0 || index>=ArraySize(m_zones))
        {
         error_message="FVG zone index is invalid.";
         return(false);
        }

      zone=m_zones[index];
      return(true);
     }

   bool GetEvent(const int index,
                 SFTSFairValueGapEvent &event,
                 string &error_message) const
     {
      event.Reset();
      error_message="";

      if(index<0 || index>=ArraySize(m_events))
        {
         error_message="FVG event index is invalid.";
         return(false);
        }

      event=m_events[index];
      return(true);
     }

   bool GetSnapshot(SFTSFairValueGapSnapshot &snapshot,
                    string &error_message) const
     {
      snapshot.Reset();
      error_message="";

      if(!m_published_snapshot.valid ||
         !m_published_snapshot.committed ||
         !m_published_snapshot.current ||
         !m_published_snapshot.publication_authorized)
        {
         error_message=
            "Authoritative published FVG snapshot is not available.";
         return(false);
        }

      string validation_error="";
      if(!m_published_snapshot.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(!ValidateSnapshotFingerprint(
            m_published_snapshot,
            validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(!ValidateSnapshotCurrency(
            m_published_snapshot,
            validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      if(m_published_snapshot.publication_sequence!=
            m_publication_sequence ||
         m_published_snapshot.analysis_cycle_id!=
            m_last_published_cycle_id ||
         m_published_snapshot.source_snapshot_generation!=
            m_last_published_source_generation ||
         m_published_snapshot.snapshot_fingerprint!=
            m_last_published_fingerprint)
        {
         error_message=
            "Published FVG snapshot audit metadata is inconsistent.";
         return(false);
        }

      snapshot=m_published_snapshot;
      return(true);
     }

   ulong PublicationSequence() const
     {
      return(m_publication_sequence);
     }

   bool HasPublishedSnapshot() const
     {
      return(m_published_snapshot.valid &&
             m_published_snapshot.committed &&
             m_published_snapshot.current &&
             m_published_snapshot.publication_authorized);
     }

   bool FindZoneById(const ulong fvg_id,
                     SFTSFairValueGap &zone,
                     string &error_message) const
     {
      zone.Reset();
      error_message="";

      if(fvg_id==0)
        {
         error_message="FVG identifier cannot be zero.";
         return(false);
        }

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         if(m_zones[index].fvg_id==fvg_id)
           {
            zone=m_zones[index];
            return(true);
           }
        }

      error_message="Requested FVG identifier was not found.";
      return(false);
     }

   bool FindNearestActionable(const double price,
                              const ENUM_FTS_FVG_DIRECTION direction,
                              SFTSFairValueGap &zone,
                              string &error_message) const
     {
      zone.Reset();
      error_message="";

      if(!MathIsValidNumber(price) || price<=0.0)
        {
         error_message="Reference price is invalid.";
         return(false);
        }

      double best_distance=DBL_MAX;
      int best_index=-1;

      for(int index=0;index<ArraySize(m_zones);index++)
        {
         if(!m_zones[index].IsActionable())
            continue;

         if(direction!=FTS_FVG_DIRECTION_NONE &&
            m_zones[index].direction!=direction)
            continue;

         double distance=0.0;
         if(price<m_zones[index].zone_low)
            distance=m_zones[index].zone_low-price;
         else if(price>m_zones[index].zone_high)
            distance=price-m_zones[index].zone_high;

         if(distance<best_distance)
           {
            best_distance=distance;
            best_index=index;
           }
        }

      if(best_index<0)
        {
         error_message="No actionable FVG satisfies the query.";
         return(false);
        }

      zone=m_zones[best_index];
      return(true);
     }


   // Phase 27.5 Part 2A.4 — retrieve the immutable committed cycle audit.
   bool GetCycleAudit(SFTSFVGCycleAudit &audit,
                      string &error_message) const
     {
      audit.Reset();
      error_message="";

      if(!m_cycle_audit.valid || !m_cycle_audit.committed)
        {
         error_message=
            "Committed FVG institutional cycle audit is not available.";
         return(false);
        }

      string validation_error="";
      if(!m_cycle_audit.Validate(validation_error))
        {
         error_message=
            "Committed FVG cycle audit is invalid: "+validation_error;
         return(false);
        }

      audit=m_cycle_audit;
      return(true);
     }


   bool GetLastAttemptAudit(
      SFTSFVGCycleAudit &audit,
      string &error_message) const
     {
      audit.Reset();
      error_message="";

      if(!m_last_attempt_audit_available ||
         !m_last_attempt_audit.valid ||
         !m_last_attempt_audit.committed)
        {
         error_message=
            "Durable FVG last-attempt audit is not available.";
         return(false);
        }

      string validation_error="";
      if(!m_last_attempt_audit.Validate(validation_error))
        {
         error_message=
            "Durable FVG last-attempt audit is invalid: "+
            validation_error;
         return(false);
        }

      audit=m_last_attempt_audit;
      return(true);
     }

   int LastAttemptIntegrityFindingCount() const
     {
      return(ArraySize(m_last_attempt_integrity_findings));
     }

   bool GetLastAttemptIntegrityFinding(
      const int index,
      SFTSFVGIntegrityFinding &finding,
      string &error_message) const
     {
      finding.Reset();
      error_message="";

      if(index<0 ||
         index>=ArraySize(m_last_attempt_integrity_findings))
        {
         error_message=
            "Requested durable FVG integrity-finding index is out of range.";
         return(false);
        }

      string validation_error="";
      if(!m_last_attempt_integrity_findings[index].Validate(
            validation_error))
        {
         error_message=
            "Durable FVG integrity finding is invalid: "+
            validation_error;
         return(false);
        }

      finding=m_last_attempt_integrity_findings[index];
      return(true);
     }

   int IntegrityFindingCount() const
     {
      return(ArraySize(m_integrity_findings));
     }

   bool GetIntegrityFinding(const int index,
                            SFTSFVGIntegrityFinding &finding,
                            string &error_message) const
     {
      finding.Reset();
      error_message="";

      if(index<0 || index>=ArraySize(m_integrity_findings))
        {
         error_message="FVG integrity-finding index is invalid.";
         return(false);
        }

      string validation_error="";
      if(!m_integrity_findings[index].Validate(validation_error))
        {
         error_message=
            "FVG integrity finding is invalid: "+validation_error;
         return(false);
        }

      finding=m_integrity_findings[index];
      return(true);
     }

   bool HasCommittedAudit() const
     {
      if(!m_cycle_audit.valid || !m_cycle_audit.committed)
         return(false);

      string validation_error="";
      return(m_cycle_audit.Validate(validation_error));
     }

   bool LastAuditPassed() const
     {
      if(!HasCommittedAudit())
         return(false);

      return(m_cycle_audit.result==FTS_FVG_AUDIT_PASSED ||
             m_cycle_audit.result==FTS_FVG_AUDIT_PASSED_WITH_WARNING);
     }

   bool LastAuditHasWarnings() const
     {
      if(!HasCommittedAudit())
         return(false);

      return(m_cycle_audit.result==FTS_FVG_AUDIT_PASSED_WITH_WARNING ||
             m_cycle_audit.integrity_warnings>0);
     }

   ENUM_FTS_FVG_AUDIT_RESULT LastAuditResult() const
     {
      if(!HasCommittedAudit())
         return(FTS_FVG_AUDIT_NOT_RUN);

      return(m_cycle_audit.result);
     }

   ulong LastAuditId() const
     {
      if(!HasCommittedAudit())
         return(0);

      return(m_cycle_audit.audit_id);
     }

   string LastAuditFingerprint() const
     {
      if(!HasCommittedAudit())
         return("");

      return(m_cycle_audit.fingerprint);
     }

   ulong LastAuditIntegrityFailures() const
     {
      if(!HasCommittedAudit())
         return(0);

      return(m_cycle_audit.integrity_failures);
     }

   ulong LastAuditIntegrityWarnings() const
     {
      if(!HasCommittedAudit())
         return(0);

      return(m_cycle_audit.integrity_warnings);
     }

   SFTSFairValueGapStatistics Statistics() const
     {
      return(m_statistics);
     }

   datetime LastProcessedClosedBar() const
     {
      return(m_last_processed_closed_bar);
     }

   string Describe() const
     {
      const bool has_audit=HasCommittedAudit();
      const ENUM_FTS_FVG_AUDIT_RESULT audit_result=
         (has_audit ? m_cycle_audit.result : FTS_FVG_AUDIT_NOT_RUN);
      const ulong audit_id=
         (has_audit ? m_cycle_audit.audit_id : 0);
      const ulong audit_failures=
         (has_audit ? m_cycle_audit.integrity_failures : 0);
      const ulong audit_warnings=
         (has_audit ? m_cycle_audit.integrity_warnings : 0);

      return(StringFormat(
         "FVGEngine{version=%s,state=%d,symbol=%s,timeframe=%d,zones=%d,events=%d,last_bar=%s,published=%s,publication_sequence=%I64u,audit_committed=%s,audit_id=%I64u,audit_result=%d,audit_failures=%I64u,audit_warnings=%I64u,integrity_findings=%d,last_attempt_available=%s,last_attempt_result=%d,last_attempt_findings=%d}",
         FTS_FVG_ENGINE_VERSION,
         (int)m_state,
         m_config.symbol,
         (int)m_config.timeframe,
         ArraySize(m_zones),
         ArraySize(m_events),
         TimeToString(m_last_processed_closed_bar,
                      TIME_DATE|TIME_MINUTES),
         (HasPublishedSnapshot() ? "true" : "false"),
         m_publication_sequence,
         (has_audit ? "true" : "false"),
         audit_id,
         (int)audit_result,
         audit_failures,
         audit_warnings,
         ArraySize(m_integrity_findings),
         (m_last_attempt_audit_available ? "true" : "false"),
         (m_last_attempt_audit_available
          ? (int)m_last_attempt_audit.result
          : (int)FTS_FVG_AUDIT_NOT_RUN),
         ArraySize(m_last_attempt_integrity_findings)));
     }
  };

#endif
