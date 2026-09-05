//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_EntryCandidateRiskAdapter.mqh                       |
//| Phase:   26 - System Integration                                 |
//| Part:    4A - Entry Candidate to Risk Request Adapter            |
//+------------------------------------------------------------------+
#ifndef FTS_ENTRY_CANDIDATE_RISK_ADAPTER_MQH
#define FTS_ENTRY_CANDIDATE_RISK_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradingAuthorityGateCommitCoordinator.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_ENTRY_RISK_ADAPTER_VERSION_MAJOR                 1
#define FTS_ENTRY_RISK_ADAPTER_VERSION_MINOR                 0
#define FTS_ENTRY_RISK_ADAPTER_VERSION_PATCH                 0

#define FTS_ENTRY_RISK_ADAPTER_SCHEMA_VERSION            26041
#define FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS                   4
#define FTS_ENTRY_RISK_ADAPTER_MAX_TEXT_LENGTH             256
#define FTS_ENTRY_RISK_ALLOCATION_TOLERANCE              0.001
#define FTS_ENTRY_RISK_PRICE_EPSILON                    0.0000000001

//+------------------------------------------------------------------+
//| Direction normalized for the Risk boundary.                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_REQUEST_DIRECTION
  {
   FTS_RISK_REQUEST_DIRECTION_NONE = 0,
   FTS_RISK_REQUEST_DIRECTION_BUY,
   FTS_RISK_REQUEST_DIRECTION_SELL
  };

//+------------------------------------------------------------------+
//| Requested order style.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_REQUEST_ORDER_STYLE
  {
   FTS_RISK_REQUEST_ORDER_STYLE_NONE = 0,
   FTS_RISK_REQUEST_ORDER_STYLE_MARKET,
   FTS_RISK_REQUEST_ORDER_STYLE_LIMIT,
   FTS_RISK_REQUEST_ORDER_STYLE_STOP
  };

//+------------------------------------------------------------------+
//| Adapter state.                                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_RISK_ADAPTER_STATE
  {
   FTS_ENTRY_RISK_ADAPTER_STATE_CREATED = 0,
   FTS_ENTRY_RISK_ADAPTER_STATE_CONFIGURED,
   FTS_ENTRY_RISK_ADAPTER_STATE_CYCLE_ACTIVE,
   FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT,
   FTS_ENTRY_RISK_ADAPTER_STATE_INVALIDATED,
   FTS_ENTRY_RISK_ADAPTER_STATE_REJECTED,
   FTS_ENTRY_RISK_ADAPTER_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed adapter issue.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE
  {
   FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE = 0,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_NOT_CONFIGURED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_POLICY,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_STATE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CYCLE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_STALE_CYCLE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CYCLE_INVALIDATED,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_NOT_COMMITTED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_CLOSED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_NOT_ELIGIBLE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_UPSTREAM_AUTHORITY_LEAK,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CANDIDATE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_VALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_RISK_ELIGIBLE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CANCELLED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CONSUMED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_EXPIRED,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_STALE,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_DUPLICATE_CANDIDATE,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_SYMBOL_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_TIMEFRAME_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_DIRECTION_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_ORDER_STYLE_INVALID,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_PRICE_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_STOP_LOSS_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_RISK_GEOMETRY_INVALID,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_COUNT_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_GEOMETRY_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_ALLOCATION_INVALID,

   FTS_ENTRY_RISK_ADAPTER_ISSUE_SCORE_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_PROVENANCE_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_FINGERPRINT_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_BUILD_TIME_INVALID,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_ENTRY_RISK_ADAPTER_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| Text helpers.                                                    |
//+------------------------------------------------------------------+
string FTSEntryRiskAdapterStateToString(
   const ENUM_FTS_ENTRY_RISK_ADAPTER_STATE state)
  {
   switch(state)
     {
      case FTS_ENTRY_RISK_ADAPTER_STATE_CREATED:
         return("CREATED");
      case FTS_ENTRY_RISK_ADAPTER_STATE_CONFIGURED:
         return("CONFIGURED");
      case FTS_ENTRY_RISK_ADAPTER_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");
      case FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT:
         return("REQUEST_BUILT");
      case FTS_ENTRY_RISK_ADAPTER_STATE_INVALIDATED:
         return("INVALIDATED");
      case FTS_ENTRY_RISK_ADAPTER_STATE_REJECTED:
         return("REJECTED");
      case FTS_ENTRY_RISK_ADAPTER_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
string FTSEntryRiskAdapterIssueToString(
   const ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE:
         return("NONE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_STATE:
         return("INVALID_STATE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_NOT_COMMITTED:
         return("TRADING_GATE_NOT_COMMITTED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_CLOSED:
         return("TRADING_GATE_CLOSED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_NOT_ELIGIBLE:
         return("ENTRY_NOT_ELIGIBLE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_UPSTREAM_AUTHORITY_LEAK:
         return("UPSTREAM_AUTHORITY_LEAK");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CANDIDATE:
         return("INVALID_CANDIDATE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_VALID:
         return("CANDIDATE_NOT_VALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_RISK_ELIGIBLE:
         return("CANDIDATE_NOT_RISK_ELIGIBLE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CANCELLED:
         return("CANDIDATE_CANCELLED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CONSUMED:
         return("CANDIDATE_CONSUMED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_EXPIRED:
         return("CANDIDATE_EXPIRED");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_STALE:
         return("CANDIDATE_STALE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_DUPLICATE_CANDIDATE:
         return("DUPLICATE_CANDIDATE");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_SYMBOL_INVALID:
         return("SYMBOL_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TIMEFRAME_INVALID:
         return("TIMEFRAME_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_DIRECTION_INVALID:
         return("DIRECTION_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_ORDER_STYLE_INVALID:
         return("ORDER_STYLE_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_PRICE_INVALID:
         return("ENTRY_PRICE_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_STOP_LOSS_INVALID:
         return("STOP_LOSS_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_RISK_GEOMETRY_INVALID:
         return("RISK_GEOMETRY_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_COUNT_INVALID:
         return("TARGET_COUNT_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_INVALID:
         return("TARGET_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_GEOMETRY_INVALID:
         return("TARGET_GEOMETRY_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_ALLOCATION_INVALID:
         return("TARGET_ALLOCATION_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_SCORE_INVALID:
         return("SCORE_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_PROVENANCE_INVALID:
         return("PROVENANCE_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_FINGERPRINT_INVALID:
         return("FINGERPRINT_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_BUILD_TIME_INVALID:
         return("BUILD_TIME_INVALID");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");
      case FTS_ENTRY_RISK_ADAPTER_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
string FTSEntryRiskTrimText(
   const string value,
   const int maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Candidate target from Entry boundary.                            |
//+------------------------------------------------------------------+
struct SFTSEntryCandidateTarget
  {
   int target_number;
   double price;
   double allocation_percent;

   bool enabled;
   bool final_target;
   bool valid;

   string label;

   void Reset()
     {
      target_number=0;
      price=0.0;
      allocation_percent=0.0;

      enabled=false;
      final_target=false;
      valid=false;

      label="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid || !enabled)
        {
         error_message="Entry target is not valid and enabled.";
         return(false);
        }

      if(target_number<=0 ||
         target_number>FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS)
        {
         error_message="Entry target number is invalid.";
         return(false);
        }

      if(!MathIsValidNumber(price) || price<=0.0)
        {
         error_message="Entry target price is invalid.";
         return(false);
        }

      if(!MathIsValidNumber(allocation_percent) ||
         allocation_percent<=0.0 ||
         allocation_percent>100.0)
        {
         error_message="Entry target allocation is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Normalized Entry candidate.                                      |
//+------------------------------------------------------------------+
struct SFTSEntryCandidateRiskInput
  {
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong trading_authority_cycle_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_RISK_REQUEST_DIRECTION direction;
   ENUM_FTS_RISK_REQUEST_ORDER_STYLE order_style;

   double entry_price;
   double stop_loss_price;
   double candidate_score;
   double minimum_required_score;

   SFTSEntryCandidateTarget targets[
      FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS];

   int target_count;

   datetime analysis_commit_time;
   datetime confirmation_time;
   datetime candidate_created_time;
   datetime candidate_expiration_time;

   string analysis_fingerprint;
   string configuration_fingerprint;
   string candidate_fingerprint;

   bool analysis_committed;
   bool confirmation_valid;
   bool candidate_valid;
   bool risk_eligible;
   bool cancelled;
   bool consumed;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      trading_authority_cycle_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_RISK_REQUEST_DIRECTION_NONE;
      order_style=FTS_RISK_REQUEST_ORDER_STYLE_NONE;

      entry_price=0.0;
      stop_loss_price=0.0;
      candidate_score=0.0;
      minimum_required_score=0.0;

      for(int index=0;
          index<FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS;
          index++)
         targets[index].Reset();

      target_count=0;

      analysis_commit_time=0;
      confirmation_time=0;
      candidate_created_time=0;
      candidate_expiration_time=0;

      analysis_fingerprint="";
      configuration_fingerprint="";
      candidate_fingerprint="";

      analysis_committed=false;
      confirmation_valid=false;
      candidate_valid=false;
      risk_eligible=false;
      cancelled=false;
      consumed=false;
      valid=false;

      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Entry candidate input is not marked valid.";
         return(false);
        }

      if(analysis_cycle_id==0 ||
         confirmation_id==0 ||
         candidate_id==0 ||
         trading_authority_cycle_id==0)
        {
         validation_error="Entry candidate provenance identity is incomplete.";
         return(false);
        }

      if(StringLen(symbol)==0)
        {
         validation_error="Entry candidate symbol is empty.";
         return(false);
        }

      if(timeframe==PERIOD_CURRENT)
        {
         validation_error="Entry candidate timeframe is unresolved.";
         return(false);
        }

      if(direction==FTS_RISK_REQUEST_DIRECTION_NONE)
        {
         validation_error="Entry candidate direction is invalid.";
         return(false);
        }

      if(order_style==FTS_RISK_REQUEST_ORDER_STYLE_NONE)
        {
         validation_error="Entry candidate order style is invalid.";
         return(false);
        }

      if(!MathIsValidNumber(entry_price) ||
         !MathIsValidNumber(stop_loss_price) ||
         entry_price<=0.0 ||
         stop_loss_price<=0.0)
        {
         validation_error="Entry candidate price geometry is invalid.";
         return(false);
        }

      if(!MathIsValidNumber(candidate_score) ||
         !MathIsValidNumber(minimum_required_score) ||
         candidate_score<0.0 ||
         minimum_required_score<0.0)
        {
         validation_error="Entry candidate score is invalid.";
         return(false);
        }

      if(target_count<=0 ||
         target_count>FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS)
        {
         validation_error="Entry candidate target count is invalid.";
         return(false);
        }

      if(analysis_commit_time<=0 ||
         confirmation_time<=0 ||
         candidate_created_time<=0 ||
         candidate_expiration_time<=candidate_created_time)
        {
         validation_error="Entry candidate timestamps are invalid.";
         return(false);
        }

      if(StringLen(analysis_fingerprint)==0 ||
         StringLen(configuration_fingerprint)==0 ||
         StringLen(candidate_fingerprint)==0)
        {
         validation_error="Entry candidate fingerprints are incomplete.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Target supplied to Risk Engine.                                  |
//+------------------------------------------------------------------+
struct SFTSRiskRequestTarget
  {
   int target_number;
   double price;
   double allocation_percent;
   double reward_distance;
   double risk_reward_ratio;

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

      final_target=false;
      valid=false;

      label="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message="Risk request target is not marked valid.";
         return(false);
        }

      if(target_number<=0 ||
         price<=0.0 ||
         allocation_percent<=0.0 ||
         reward_distance<=0.0 ||
         risk_reward_ratio<=0.0)
        {
         error_message="Risk request target contains invalid values.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Immutable Risk-evaluation request.                               |
//+------------------------------------------------------------------+
struct SFTSRiskEvaluationRequest
  {
   int schema_version;

   ulong request_id;
   ulong adapter_cycle_id;
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong trading_authority_cycle_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_RISK_REQUEST_DIRECTION direction;
   ENUM_FTS_RISK_REQUEST_ORDER_STYLE order_style;

   double proposed_entry_price;
   double proposed_stop_loss_price;
   double risk_distance;

   double candidate_score;
   double minimum_required_score;

   SFTSRiskRequestTarget targets[
      FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS];

   int target_count;

   datetime analysis_commit_time;
   datetime candidate_created_time;
   datetime candidate_expiration_time;
   datetime request_created_time;

   string analysis_fingerprint;
   string configuration_fingerprint;
   string candidate_fingerprint;
   string request_fingerprint;

   bool trading_gate_verified;
   bool entry_evaluation_verified;
   bool candidate_verified;
   bool risk_decision_created;
   bool risk_approved;
   bool risk_vetoed;
   bool consumed;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_ENTRY_RISK_ADAPTER_SCHEMA_VERSION;

      request_id=0;
      adapter_cycle_id=0;
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      trading_authority_cycle_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_RISK_REQUEST_DIRECTION_NONE;
      order_style=FTS_RISK_REQUEST_ORDER_STYLE_NONE;

      proposed_entry_price=0.0;
      proposed_stop_loss_price=0.0;
      risk_distance=0.0;

      candidate_score=0.0;
      minimum_required_score=0.0;

      for(int index=0;
          index<FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS;
          index++)
         targets[index].Reset();

      target_count=0;

      analysis_commit_time=0;
      candidate_created_time=0;
      candidate_expiration_time=0;
      request_created_time=0;

      analysis_fingerprint="";
      configuration_fingerprint="";
      candidate_fingerprint="";
      request_fingerprint="";

      trading_gate_verified=false;
      entry_evaluation_verified=false;
      candidate_verified=false;
      risk_decision_created=false;
      risk_approved=false;
      risk_vetoed=false;
      consumed=false;
      valid=false;

      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Risk request is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_ENTRY_RISK_ADAPTER_SCHEMA_VERSION ||
         request_id==0 ||
         adapter_cycle_id==0 ||
         analysis_cycle_id==0 ||
         confirmation_id==0 ||
         candidate_id==0 ||
         trading_authority_cycle_id==0)
        {
         validation_error="Risk request identity is invalid.";
         return(false);
        }

      if(StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         direction==FTS_RISK_REQUEST_DIRECTION_NONE ||
         order_style==FTS_RISK_REQUEST_ORDER_STYLE_NONE)
        {
         validation_error="Risk request market identity is invalid.";
         return(false);
        }

      if(proposed_entry_price<=0.0 ||
         proposed_stop_loss_price<=0.0 ||
         risk_distance<=0.0)
        {
         validation_error="Risk request price geometry is invalid.";
         return(false);
        }

      if(target_count<=0 ||
         target_count>FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS)
        {
         validation_error="Risk request target count is invalid.";
         return(false);
        }

      if(request_created_time<=0 ||
         candidate_expiration_time<=request_created_time)
        {
         validation_error="Risk request timestamps are invalid.";
         return(false);
        }

      if(StringLen(request_fingerprint)==0)
        {
         validation_error="Risk request fingerprint is empty.";
         return(false);
        }

      if(!trading_gate_verified ||
         !entry_evaluation_verified ||
         !candidate_verified)
        {
         validation_error="Risk request verification flags are incomplete.";
         return(false);
        }

      if(risk_decision_created ||
         risk_approved ||
         risk_vetoed ||
         consumed)
        {
         validation_error="New Risk request contains downstream authority.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Adapter policy.                                                  |
//+------------------------------------------------------------------+
struct SFTSEntryRiskAdapterPolicy
  {
   int maximum_candidate_age_seconds;

   double allocation_tolerance;
   double minimum_risk_distance;

   bool require_trading_gate;
   bool require_entry_evaluation_eligibility;
   bool require_closed_downstream_authorities;

   bool require_committed_analysis;
   bool require_valid_confirmation;
   bool require_valid_candidate;
   bool require_risk_eligibility;

   bool reject_cancelled_candidate;
   bool reject_consumed_candidate;
   bool reject_expired_candidate;
   bool reject_duplicate_candidate;

   bool require_stop_loss;
   bool require_take_profit;
   bool require_complete_allocation;
   bool require_fingerprints;

   bool valid;

   void Reset()
     {
      maximum_candidate_age_seconds=300;

      allocation_tolerance=
         FTS_ENTRY_RISK_ALLOCATION_TOLERANCE;

      minimum_risk_distance=
         FTS_ENTRY_RISK_PRICE_EPSILON;

      require_trading_gate=true;
      require_entry_evaluation_eligibility=true;
      require_closed_downstream_authorities=true;

      require_committed_analysis=true;
      require_valid_confirmation=true;
      require_valid_candidate=true;
      require_risk_eligibility=true;

      reject_cancelled_candidate=true;
      reject_consumed_candidate=true;
      reject_expired_candidate=true;
      reject_duplicate_candidate=true;

      require_stop_loss=true;
      require_take_profit=true;
      require_complete_allocation=true;
      require_fingerprints=true;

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
         error_message="Entry-to-Risk adapter policy is not marked valid.";
         return(false);
        }

      if(maximum_candidate_age_seconds<=0 ||
         maximum_candidate_age_seconds>86400)
        {
         error_message="Candidate maximum age is invalid.";
         return(false);
        }

      if(!MathIsValidNumber(allocation_tolerance) ||
         allocation_tolerance<0.0 ||
         allocation_tolerance>1.0 ||
         !MathIsValidNumber(minimum_risk_distance) ||
         minimum_risk_distance<=0.0)
        {
         error_message="Entry-to-Risk numeric policy is invalid.";
         return(false);
        }

      if(!require_trading_gate ||
         !require_entry_evaluation_eligibility ||
         !require_closed_downstream_authorities ||
         !require_committed_analysis ||
         !require_valid_confirmation ||
         !require_valid_candidate ||
         !require_risk_eligibility ||
         !reject_cancelled_candidate ||
         !reject_consumed_candidate ||
         !reject_expired_candidate ||
         !reject_duplicate_candidate ||
         !require_stop_loss ||
         !require_take_profit ||
         !require_complete_allocation ||
         !require_fingerprints)
        {
         error_message=
            "Entry-to-Risk policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Adapter operation result.                                        |
//+------------------------------------------------------------------+
struct SFTSEntryRiskAdapterResult
  {
   int schema_version;

   ulong operation_id;
   ulong adapter_cycle_id;
   ulong candidate_id;
   ulong risk_request_id;

   ENUM_FTS_ENTRY_RISK_ADAPTER_STATE state;
   ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool request_built;
   bool candidate_consumed;
   bool risk_approved;
   bool execution_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSRiskEvaluationRequest request;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_ENTRY_RISK_ADAPTER_SCHEMA_VERSION;

      operation_id=0;
      adapter_cycle_id=0;
      candidate_id=0;
      risk_request_id=0;

      state=FTS_ENTRY_RISK_ADAPTER_STATE_CREATED;
      issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      request_built=false;
      candidate_consumed=false;
      risk_approved=false;
      execution_enabled=false;
      valid=false;

      message="";
      error_message="";

      request.Reset();
      operation_result.Reset();
     }

   bool IsBuilt() const
     {
      return(
         valid &&
         accepted &&
         request_built &&
         candidate_consumed &&
         !risk_approved &&
         !execution_enabled &&
         state==FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT &&
         issue==FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Entry-to-Risk result is not marked valid.";
         return(false);
        }

      if(operation_id==0 ||
         adapter_cycle_id==0 ||
         candidate_id==0 ||
         operation_time<=0)
        {
         validation_error="Entry-to-Risk result identity is invalid.";
         return(false);
        }

      if(request_built)
        {
         if(!accepted ||
            risk_request_id==0 ||
            !candidate_consumed ||
            risk_approved ||
            execution_enabled ||
            state!=FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT ||
            issue!=FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE)
           {
            validation_error="Built Entry-to-Risk result is inconsistent.";
            return(false);
           }

         string request_error="";

         if(!request.Validate(request_error))
           {
            validation_error=
               "Risk request is invalid: "+
               request_error;

            return(false);
           }
        }
      else
        {
         if(risk_request_id!=0 ||
            risk_approved ||
            execution_enabled)
           {
            validation_error="Rejected adapter result contains authority.";
            return(false);
           }
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Entry-to-Risk operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Adapter implementation.                                         |
//+------------------------------------------------------------------+
class CFTSEntryCandidateRiskAdapter
  {
private:
   SFTSEntryRiskAdapterPolicy m_policy;

   ENUM_FTS_ENTRY_RISK_ADAPTER_STATE m_state;

   ulong m_adapter_cycle_id;
   ulong m_trading_authority_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_request_id;
   ulong m_consumed_candidate_id;

   datetime m_cycle_start_time;

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_request_built;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      const ulong value=m_next_operation_id++;

      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(value);
     }

   ulong NextRequestId()
     {
      if(m_next_request_id==0)
         m_next_request_id=1;

      const ulong value=m_next_request_id++;

      if(m_next_request_id==0)
         m_next_request_id=1;

      return(value);
     }

   string BuildFingerprint(
      const SFTSEntryCandidateRiskInput &candidate,
      const ulong request_id,
      const datetime request_time)
     {
      return(
         StringFormat(
            "%I64u|%I64u|%I64u|%s|%d|%d|%.10f|%.10f|%I64u",
            candidate.analysis_cycle_id,
            candidate.confirmation_id,
            candidate.candidate_id,
            candidate.symbol,
            (int)candidate.direction,
            (int)candidate.order_style,
            candidate.entry_price,
            candidate.stop_loss_price,
            request_id+
            (ulong)request_time));
     }

   bool BuildOperation(
      const ulong operation_id,
      const bool success,
      const ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE issue,
      const datetime operation_time,
      const string message,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      string operation_error="";

      if(success)
        {
         return(
            FTSBuildCoreCommittedResult(
               operation_id,
               m_adapter_cycle_id,
               0,
               m_adapter_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               operation_time,
               0,
               message,
               operation_result,
               operation_error));
        }

      return(
         FTSBuildSafetyRejectionResult(
            operation_id,
            m_adapter_cycle_id,
            0,
            m_adapter_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,
            0,
            (int)issue,
            "entry_candidate_risk_adapter",
            message,
            operation_result,
            operation_error));
     }

   bool Reject(
      const ulong candidate_id,
      const datetime operation_time,
      const ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE issue,
      const string message,
      SFTSEntryRiskAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_REJECTED;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=
         (m_adapter_cycle_id==0 ? 1 : m_adapter_cycle_id);

      result.candidate_id=
         (candidate_id==0 ? 1 : candidate_id);

      result.state=FTS_ENTRY_RISK_ADAPTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=false;
      result.request_built=false;
      result.candidate_consumed=false;
      result.risk_approved=false;
      result.execution_enabled=false;

      result.message=
         FTSEntryRiskTrimText(
            message,
            FTS_ENTRY_RISK_ADAPTER_MAX_TEXT_LENGTH);

      result.error_message=
         FTSEntryRiskAdapterIssueToString(issue);

      string operation_error="";

      if(!BuildOperation(
            result.operation_id,
            false,
            issue,
            operation_time,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      result.valid=true;

      string validation_error="";

      if(!result.Validate(validation_error))
        {
         result.valid=false;
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   bool ValidateCandidate(
      const SFTSEntryCandidateRiskInput &candidate,
      const SFTSTradingAuthorityGateSnapshot &authority,
      const datetime build_time,
      ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE &issue,
      string &message)
     {
      issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE;
      message="";

      string candidate_error="";

      if(!candidate.Validate(candidate_error))
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CANDIDATE;
         message="Entry candidate is invalid: "+candidate_error;
         return(false);
        }

      if(!authority.IsCommitted())
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_NOT_COMMITTED;

         message="Trading Authority is not committed.";
         return(false);
        }

      if(!authority.TradingGateOpen())
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_CLOSED;

         message="Trading Gate is closed.";
         return(false);
        }

      if(!authority.EntryEvaluationEligible())
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_NOT_ELIGIBLE;

         message="Entry evaluation is not eligible.";
         return(false);
        }

      if(m_policy.require_closed_downstream_authorities &&
         !authority.DownstreamExecutionAuthorityDisabled())
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_UPSTREAM_AUTHORITY_LEAK;

         message=
            "Entry, Risk, or Execution authority is already open.";

         return(false);
        }

      if(candidate.trading_authority_cycle_id!=
         authority.committed_authority_cycle_id)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_STALE_CYCLE;
         message=
            "Candidate references another Trading Authority cycle.";

         return(false);
        }

      if(candidate.analysis_cycle_id!=m_adapter_cycle_id)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_STALE_CYCLE;
         message="Candidate references another adapter cycle.";
         return(false);
        }

      if(m_policy.require_committed_analysis &&
         !candidate.analysis_committed)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_PROVENANCE_INVALID;
         message="Candidate analysis is not committed.";
         return(false);
        }

      if(m_policy.require_valid_confirmation &&
         !candidate.confirmation_valid)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_PROVENANCE_INVALID;
         message="Candidate confirmation is invalid.";
         return(false);
        }

      if(m_policy.require_valid_candidate &&
         !candidate.candidate_valid)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_VALID;

         message="Entry candidate is not valid.";
         return(false);
        }

      if(m_policy.require_risk_eligibility &&
         !candidate.risk_eligible)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_NOT_RISK_ELIGIBLE;

         message="Entry candidate is not Risk-eligible.";
         return(false);
        }

      if(m_policy.reject_cancelled_candidate &&
         candidate.cancelled)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CANCELLED;

         message="Entry candidate was cancelled.";
         return(false);
        }

      if(m_policy.reject_consumed_candidate &&
         candidate.consumed)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_CONSUMED;

         message="Entry candidate was already consumed.";
         return(false);
        }

      if(m_policy.reject_duplicate_candidate &&
         m_request_built &&
         m_consumed_candidate_id==candidate.candidate_id)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_DUPLICATE_CANDIDATE;

         message="Entry candidate already produced a Risk request.";
         return(false);
        }

      if(build_time<=0)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_BUILD_TIME_INVALID;
         message="Risk request build time is invalid.";
         return(false);
        }

      if(m_policy.reject_expired_candidate &&
         build_time>=candidate.candidate_expiration_time)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_EXPIRED;
         message="Entry candidate has expired.";
         return(false);
        }

      if((long)(build_time-candidate.candidate_created_time)>
         m_policy.maximum_candidate_age_seconds)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_CANDIDATE_STALE;
         message="Entry candidate is stale.";
         return(false);
        }

      if(candidate.candidate_score<
         candidate.minimum_required_score)
        {
         issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_SCORE_INVALID;
         message="Candidate score is below the required threshold.";
         return(false);
        }

      const double risk_distance=
         MathAbs(
            candidate.entry_price-
            candidate.stop_loss_price);

      if(risk_distance<m_policy.minimum_risk_distance)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_RISK_GEOMETRY_INVALID;

         message="Entry-to-Stop-Loss distance is invalid.";
         return(false);
        }

      if(candidate.direction==FTS_RISK_REQUEST_DIRECTION_BUY &&
         candidate.stop_loss_price>=candidate.entry_price)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_RISK_GEOMETRY_INVALID;

         message="BUY Stop Loss must be below Entry.";
         return(false);
        }

      if(candidate.direction==FTS_RISK_REQUEST_DIRECTION_SELL &&
         candidate.stop_loss_price<=candidate.entry_price)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_RISK_GEOMETRY_INVALID;

         message="SELL Stop Loss must be above Entry.";
         return(false);
        }

      double total_allocation=0.0;
      int final_target_count=0;

      for(int index=0;
          index<candidate.target_count;
          index++)
        {
         string target_error="";

         if(!candidate.targets[index].Validate(target_error))
           {
            issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_INVALID;
            message="Candidate target is invalid: "+target_error;
            return(false);
           }

         if(candidate.direction==FTS_RISK_REQUEST_DIRECTION_BUY &&
            candidate.targets[index].price<=candidate.entry_price)
           {
            issue=
               FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_GEOMETRY_INVALID;

            message="BUY target must be above Entry.";
            return(false);
           }

         if(candidate.direction==FTS_RISK_REQUEST_DIRECTION_SELL &&
            candidate.targets[index].price>=candidate.entry_price)
           {
            issue=
               FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_GEOMETRY_INVALID;

            message="SELL target must be below Entry.";
            return(false);
           }

         total_allocation+=
            candidate.targets[index].allocation_percent;

         if(candidate.targets[index].final_target)
            final_target_count++;
        }

      if(m_policy.require_complete_allocation &&
         MathAbs(total_allocation-100.0)>
            m_policy.allocation_tolerance)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_ALLOCATION_INVALID;

         message="Take-Profit allocation does not total 100%.";
         return(false);
        }

      if(final_target_count!=1)
        {
         issue=
            FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_INVALID;

         message="Exactly one final target is required.";
         return(false);
        }

      return(true);
     }

public:
   CFTSEntryCandidateRiskAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();

      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_CREATED;

      m_adapter_cycle_id=0;
      m_trading_authority_cycle_id=0;
      m_next_operation_id=1;
      m_next_request_id=1;
      m_consumed_candidate_id=0;

      m_cycle_start_time=0;

      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_request_built=false;
     }

   bool Configure(
      const SFTSEntryRiskAdapterPolicy &policy,
      string &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_state=FTS_ENTRY_RISK_ADAPTER_STATE_FAILED;
         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_CONFIGURED;

      return(true);
     }

   bool BeginCycle(
      const ulong analysis_cycle_id,
      const SFTSTradingAuthorityGateSnapshot &authority,
      const datetime cycle_start_time,
      SFTSEntryRiskAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_cycle=
         (analysis_cycle_id==0 ? 1 : analysis_cycle_id);

      const datetime safe_time=
         (cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
        {
         return(
            Reject(
               safe_cycle,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_NOT_CONFIGURED,
               "Entry-to-Risk adapter is not configured.",
               result,
               error_message));
        }

      if(analysis_cycle_id==0 || cycle_start_time<=0)
        {
         return(
            Reject(
               safe_cycle,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_CYCLE,
               "Entry-to-Risk adapter cycle identity is invalid.",
               result,
               error_message));
        }

      if(!authority.IsCommitted() ||
         !authority.TradingGateOpen())
        {
         return(
            Reject(
               analysis_cycle_id,
               cycle_start_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_TRADING_GATE_NOT_COMMITTED,
               "Trading Authority must be committed before Risk adaptation.",
               result,
               error_message));
        }

      if(!authority.EntryEvaluationEligible())
        {
         return(
            Reject(
               analysis_cycle_id,
               cycle_start_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_ENTRY_NOT_ELIGIBLE,
               "Entry evaluation is not eligible.",
               result,
               error_message));
        }

      m_adapter_cycle_id=analysis_cycle_id;
      m_trading_authority_cycle_id=
         authority.committed_authority_cycle_id;

      m_cycle_start_time=cycle_start_time;

      m_cycle_active=true;
      m_invalidated=false;
      m_request_built=false;
      m_consumed_candidate_id=0;

      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=analysis_cycle_id;
      result.candidate_id=analysis_cycle_id;
      result.state=FTS_ENTRY_RISK_ADAPTER_STATE_CYCLE_ACTIVE;
      result.issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE;
      result.operation_time=cycle_start_time;

      result.accepted=true;
      result.request_built=false;
      result.candidate_consumed=false;
      result.risk_approved=false;
      result.execution_enabled=false;

      result.message=
         "Entry-to-Risk adapter cycle started.";

      string operation_error="";

      if(!BuildOperation(
            result.operation_id,
            true,
            FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE,
            cycle_start_time,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      result.valid=true;

      return(true);
     }

   bool BuildRiskRequest(
      const SFTSEntryCandidateRiskInput &candidate,
      const SFTSTradingAuthorityGateSnapshot &authority,
      const datetime build_time,
      SFTSEntryRiskAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_candidate_id=
         (candidate.candidate_id==0 ? 1 : candidate.candidate_id);

      const datetime safe_time=
         (build_time<=0 ? TimeLocal() : build_time);

      if(!m_configured)
        {
         return(
            Reject(
               safe_candidate_id,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_NOT_CONFIGURED,
               "Entry-to-Risk adapter is not configured.",
               result,
               error_message));
        }

      if(!m_cycle_active)
        {
         return(
            Reject(
               safe_candidate_id,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_INVALID_STATE,
               "No active Entry-to-Risk adapter cycle exists.",
               result,
               error_message));
        }

      if(m_invalidated)
        {
         return(
            Reject(
               safe_candidate_id,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_CYCLE_INVALIDATED,
               "Entry-to-Risk adapter cycle was invalidated.",
               result,
               error_message));
        }

      if(m_request_built)
        {
         return(
            Reject(
               safe_candidate_id,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_DUPLICATE_CANDIDATE,
               "The active adapter cycle already produced a Risk request.",
               result,
               error_message));
        }

      ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE validation_issue=
         FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE;

      string validation_message="";

      if(!ValidateCandidate(
            candidate,
            authority,
            build_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               safe_candidate_id,
               safe_time,
               validation_issue,
               validation_message,
               result,
               error_message));
        }

      SFTSRiskEvaluationRequest request;
      request.Reset();

      request.request_id=NextRequestId();
      request.adapter_cycle_id=m_adapter_cycle_id;
      request.analysis_cycle_id=candidate.analysis_cycle_id;
      request.confirmation_id=candidate.confirmation_id;
      request.candidate_id=candidate.candidate_id;
      request.trading_authority_cycle_id=
         candidate.trading_authority_cycle_id;

      request.symbol=candidate.symbol;
      request.timeframe=candidate.timeframe;
      request.direction=candidate.direction;
      request.order_style=candidate.order_style;

      request.proposed_entry_price=candidate.entry_price;
      request.proposed_stop_loss_price=
         candidate.stop_loss_price;

      request.risk_distance=
         MathAbs(
            candidate.entry_price-
            candidate.stop_loss_price);

      request.candidate_score=candidate.candidate_score;
      request.minimum_required_score=
         candidate.minimum_required_score;

      request.target_count=candidate.target_count;

      for(int index=0;
          index<candidate.target_count;
          index++)
        {
         request.targets[index].Reset();

         request.targets[index].target_number=
            candidate.targets[index].target_number;

         request.targets[index].price=
            candidate.targets[index].price;

         request.targets[index].allocation_percent=
            candidate.targets[index].allocation_percent;

         request.targets[index].reward_distance=
            MathAbs(
               candidate.targets[index].price-
               candidate.entry_price);

         request.targets[index].risk_reward_ratio=
            request.targets[index].reward_distance/
            request.risk_distance;

         request.targets[index].final_target=
            candidate.targets[index].final_target;

         request.targets[index].valid=true;
         request.targets[index].label=
            candidate.targets[index].label;
        }

      request.analysis_commit_time=
         candidate.analysis_commit_time;

      request.candidate_created_time=
         candidate.candidate_created_time;

      request.candidate_expiration_time=
         candidate.candidate_expiration_time;

      request.request_created_time=build_time;

      request.analysis_fingerprint=
         candidate.analysis_fingerprint;

      request.configuration_fingerprint=
         candidate.configuration_fingerprint;

      request.candidate_fingerprint=
         candidate.candidate_fingerprint;

      request.request_fingerprint=
         BuildFingerprint(
            candidate,
            request.request_id,
            build_time);

      request.trading_gate_verified=true;
      request.entry_evaluation_verified=true;
      request.candidate_verified=true;

      request.risk_decision_created=false;
      request.risk_approved=false;
      request.risk_vetoed=false;
      request.consumed=false;

      request.message=
         "Entry candidate normalized for Risk evaluation.";

      request.valid=true;

      string request_error="";

      if(!request.Validate(request_error))
        {
         return(
            Reject(
               candidate.candidate_id,
               build_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_INTERNAL_FAILURE,
               "Built Risk request failed validation: "+
               request_error,
               result,
               error_message));
        }

      m_request_built=true;
      m_consumed_candidate_id=candidate.candidate_id;
      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.candidate_id=candidate.candidate_id;
      result.risk_request_id=request.request_id;

      result.state=
         FTS_ENTRY_RISK_ADAPTER_STATE_REQUEST_BUILT;

      result.issue=FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE;
      result.operation_time=build_time;

      result.accepted=true;
      result.request_built=true;
      result.candidate_consumed=true;
      result.risk_approved=false;
      result.execution_enabled=false;

      result.message=
         "Entry candidate converted to immutable Risk request.";

      result.request=request;

      string operation_error="";

      if(!BuildOperation(
            result.operation_id,
            true,
            FTS_ENTRY_RISK_ADAPTER_ISSUE_NONE,
            build_time,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      result.valid=true;

      string validation_error="";

      if(!result.Validate(validation_error))
        {
         result.valid=false;
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   bool InvalidateCycle(
      const ulong analysis_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSEntryRiskAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_cycle=
         (analysis_cycle_id==0 ? 1 : analysis_cycle_id);

      const datetime safe_time=
         (invalidation_time<=0 ?
          TimeLocal() :
          invalidation_time);

      if(!m_configured)
        {
         return(
            Reject(
               safe_cycle,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_NOT_CONFIGURED,
               "Entry-to-Risk adapter is not configured.",
               result,
               error_message));
        }

      if(analysis_cycle_id==0 ||
         analysis_cycle_id!=m_adapter_cycle_id)
        {
         return(
            Reject(
               safe_cycle,
               safe_time,
               FTS_ENTRY_RISK_ADAPTER_ISSUE_STALE_CYCLE,
               "Invalidation references a non-active adapter cycle.",
               result,
               error_message));
        }

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_ENTRY_RISK_ADAPTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.candidate_id=
         (m_consumed_candidate_id==0 ?
          m_adapter_cycle_id :
          m_consumed_candidate_id);

      result.state=FTS_ENTRY_RISK_ADAPTER_STATE_INVALIDATED;
      result.issue=
         FTS_ENTRY_RISK_ADAPTER_ISSUE_EXPLICIT_INVALIDATION;

      result.operation_time=invalidation_time;

      result.accepted=true;
      result.request_built=false;
      result.candidate_consumed=false;
      result.risk_approved=false;
      result.execution_enabled=false;

      result.message=
         FTSEntryRiskTrimText(
            reason,
            FTS_ENTRY_RISK_ADAPTER_MAX_TEXT_LENGTH);

      if(StringLen(result.message)==0)
         result.message=
            "Entry-to-Risk adapter cycle invalidated.";

      result.error_message="EXPLICIT_INVALIDATION";

      string operation_error="";

      if(!BuildOperation(
            result.operation_id,
            false,
            result.issue,
            invalidation_time,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      result.valid=true;

      return(true);
     }

   bool IsConfigured() const
     {
      return(m_configured);
     }

   bool RequestBuilt() const
     {
      return(m_request_built);
     }

   bool CandidateConsumed() const
     {
      return(
         m_request_built &&
         m_consumed_candidate_id>0);
     }

   ENUM_FTS_ENTRY_RISK_ADAPTER_STATE State() const
     {
      return(m_state);
     }
  };

#endif // FTS_ENTRY_CANDIDATE_RISK_ADAPTER_MQH