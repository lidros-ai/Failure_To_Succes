//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_OptimizationEngine.mqh                              |
//+------------------------------------------------------------------+
#ifndef FAILURE_TO_SUCCESS_OPTIMIZATION_FTS_OPTIMIZATION_ENGINE_MQH
#define FAILURE_TO_SUCCESS_OPTIMIZATION_FTS_OPTIMIZATION_ENGINE_MQH

#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

//+------------------------------------------------------------------+
//| Foundation constants.                                            |
//+------------------------------------------------------------------+
#define FTS_OPTIMIZATION_MIN_PARAMETER_CAPACITY          1
#define FTS_OPTIMIZATION_MAX_PARAMETER_CAPACITY          256
#define FTS_OPTIMIZATION_MIN_CANDIDATE_CAPACITY          1
#define FTS_OPTIMIZATION_MAX_CANDIDATE_CAPACITY          100000
#define FTS_OPTIMIZATION_MIN_HISTORY_CAPACITY            1
#define FTS_OPTIMIZATION_MAX_HISTORY_CAPACITY            100000

#define FTS_OPTIMIZATION_SCORE_MIN                       0.0
#define FTS_OPTIMIZATION_SCORE_MAX                       100.0
#define FTS_OPTIMIZATION_DEFAULT_TOLERANCE               0.000000001
#define FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED             24052026
#define FTS_OPTIMIZATION_DEFAULT_MAX_PARAMETERS          64
#define FTS_OPTIMIZATION_DEFAULT_MAX_CANDIDATES          1000
#define FTS_OPTIMIZATION_DEFAULT_MAX_HISTORY             5000

#define FTS_OPTIMIZATION_FINGERPRINT_PREFIX              "FTSOPT"

//+------------------------------------------------------------------+
//| Optimization Engine lifecycle.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_ENGINE_STATE
  {
   FTS_OPTIMIZATION_ENGINE_UNINITIALIZED = 0,
   FTS_OPTIMIZATION_ENGINE_CONFIGURED,
   FTS_OPTIMIZATION_ENGINE_INITIALIZING,
   FTS_OPTIMIZATION_ENGINE_READY,
   FTS_OPTIMIZATION_ENGINE_RUNNING,
   FTS_OPTIMIZATION_ENGINE_COMPLETED,
   FTS_OPTIMIZATION_ENGINE_STOPPED,
   FTS_OPTIMIZATION_ENGINE_FAILED,
   FTS_OPTIMIZATION_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Optimization operation result.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_RESULT
  {
   FTS_OPTIMIZATION_RESULT_NONE = 0,
   FTS_OPTIMIZATION_RESULT_COMPLETED,
   FTS_OPTIMIZATION_RESULT_COMPLETED_WITH_WARNING,
   FTS_OPTIMIZATION_RESULT_PARTIAL,
   FTS_OPTIMIZATION_RESULT_EMPTY,
   FTS_OPTIMIZATION_RESULT_CANCELLED,
   FTS_OPTIMIZATION_RESULT_INVALID_CONFIGURATION,
   FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
   FTS_OPTIMIZATION_RESULT_CONSTRAINT_REJECTED,
   FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO,
   FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE,
   FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
   FTS_OPTIMIZATION_RESULT_INSUFFICIENT_DATA,
   FTS_OPTIMIZATION_RESULT_EVALUATION_FAILED,
   FTS_OPTIMIZATION_RESULT_NOT_CONFIGURED,
   FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
   FTS_OPTIMIZATION_RESULT_NOT_RUNNING,
   FTS_OPTIMIZATION_RESULT_VALIDATION_FAILED,
   FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Parameter data type.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_PARAMETER_TYPE
  {
   FTS_OPTIMIZATION_PARAMETER_NONE = 0,
   FTS_OPTIMIZATION_PARAMETER_INTEGER,
   FTS_OPTIMIZATION_PARAMETER_DOUBLE,
   FTS_OPTIMIZATION_PARAMETER_BOOLEAN,
   FTS_OPTIMIZATION_PARAMETER_ENUM
  };

//+------------------------------------------------------------------+
//| Candidate generation mode.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_GENERATION_MODE
  {
   FTS_OPTIMIZATION_GENERATION_NONE = 0,
   FTS_OPTIMIZATION_GENERATION_EXPLICIT,
   FTS_OPTIMIZATION_GENERATION_GRID,
   FTS_OPTIMIZATION_GENERATION_RANDOM,
   FTS_OPTIMIZATION_GENERATION_HYBRID
  };

//+------------------------------------------------------------------+
//| Candidate lifecycle state.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_CANDIDATE_STATE
  {
   FTS_OPTIMIZATION_CANDIDATE_NONE = 0,
   FTS_OPTIMIZATION_CANDIDATE_GENERATED,
   FTS_OPTIMIZATION_CANDIDATE_VALIDATING,
   FTS_OPTIMIZATION_CANDIDATE_VALIDATED,
   FTS_OPTIMIZATION_CANDIDATE_REJECTED,
   FTS_OPTIMIZATION_CANDIDATE_EVALUATING,
   FTS_OPTIMIZATION_CANDIDATE_EVALUATED,
   FTS_OPTIMIZATION_CANDIDATE_RANKED,
   FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED
  };

//+------------------------------------------------------------------+
//| Constraint severity.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY
  {
   FTS_OPTIMIZATION_CONSTRAINT_NONE = 0,
   FTS_OPTIMIZATION_CONSTRAINT_INFORMATION,
   FTS_OPTIMIZATION_CONSTRAINT_WARNING,
   FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
   FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO
  };

//+------------------------------------------------------------------+
//| Constraint category.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_CONSTRAINT_CATEGORY
  {
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_NONE = 0,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_BOUNDS,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_STEP_ALIGNMENT,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_CROSS_PARAMETER,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RISK,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_DRAWDOWN,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_EXECUTION,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RECOVERY,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_SAMPLE_SUFFICIENCY,
   FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_LIVE_APPLICATION
  };

//+------------------------------------------------------------------+
//| Fitness objective direction.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_OBJECTIVE_DIRECTION
  {
   FTS_OPTIMIZATION_OBJECTIVE_NONE = 0,
   FTS_OPTIMIZATION_OBJECTIVE_MAXIMIZE,
   FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE
  };

//+------------------------------------------------------------------+
//| External evaluation stage.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE
  {
   FTS_OPTIMIZATION_EVALUATION_STAGE_NONE = 0,
   FTS_OPTIMIZATION_EVALUATION_STAGE_IN_SAMPLE,
   FTS_OPTIMIZATION_EVALUATION_STAGE_OUT_OF_SAMPLE,
   FTS_OPTIMIZATION_EVALUATION_STAGE_FORWARD_TEST,
   FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD
  };

//+------------------------------------------------------------------+
//| Candidate comparison result.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_COMPARISON_RESULT
  {
   FTS_OPTIMIZATION_COMPARISON_EQUAL = 0,
   FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER,
   FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER
  };

//+------------------------------------------------------------------+
//| Recommendation state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPTIMIZATION_RECOMMENDATION_STATE
  {
   FTS_OPTIMIZATION_RECOMMENDATION_NONE = 0,
   FTS_OPTIMIZATION_RECOMMENDATION_CREATED,
   FTS_OPTIMIZATION_RECOMMENDATION_PENDING_APPROVAL,
   FTS_OPTIMIZATION_RECOMMENDATION_APPROVED_EXTERNALLY,
   FTS_OPTIMIZATION_RECOMMENDATION_REJECTED_EXTERNALLY,
   FTS_OPTIMIZATION_RECOMMENDATION_EXPIRED
  };

//+------------------------------------------------------------------+
//| Convert Engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSOptimizationEngineStateToString(
   const ENUM_FTS_OPTIMIZATION_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_OPTIMIZATION_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_OPTIMIZATION_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_OPTIMIZATION_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_OPTIMIZATION_ENGINE_READY:
         return("READY");

      case FTS_OPTIMIZATION_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_OPTIMIZATION_ENGINE_COMPLETED:
         return("COMPLETED");

      case FTS_OPTIMIZATION_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_OPTIMIZATION_ENGINE_FAILED:
         return("FAILED");

      case FTS_OPTIMIZATION_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert result to text.                                          |
//+------------------------------------------------------------------+
string FTSOptimizationResultToString(
   const ENUM_FTS_OPTIMIZATION_RESULT result)
  {
   switch(result)
     {
      case FTS_OPTIMIZATION_RESULT_NONE:
         return("NONE");

      case FTS_OPTIMIZATION_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_OPTIMIZATION_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_OPTIMIZATION_RESULT_PARTIAL:
         return("PARTIAL");

      case FTS_OPTIMIZATION_RESULT_EMPTY:
         return("EMPTY");

      case FTS_OPTIMIZATION_RESULT_CANCELLED:
         return("CANCELLED");

      case FTS_OPTIMIZATION_RESULT_INVALID_CONFIGURATION:
         return("INVALID_CONFIGURATION");

      case FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER:
         return("INVALID_PARAMETER");

      case FTS_OPTIMIZATION_RESULT_CONSTRAINT_REJECTED:
         return("CONSTRAINT_REJECTED");

      case FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO:
         return("CAPITAL_SAFETY_VETO");

      case FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE:
         return("DUPLICATE_CANDIDATE");

      case FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_OPTIMIZATION_RESULT_INSUFFICIENT_DATA:
         return("INSUFFICIENT_DATA");

      case FTS_OPTIMIZATION_RESULT_EVALUATION_FAILED:
         return("EVALUATION_FAILED");

      case FTS_OPTIMIZATION_RESULT_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_OPTIMIZATION_RESULT_NOT_RUNNING:
         return("NOT_RUNNING");

      case FTS_OPTIMIZATION_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert parameter type to text.                                  |
//+------------------------------------------------------------------+
string FTSOptimizationParameterTypeToString(
   const ENUM_FTS_OPTIMIZATION_PARAMETER_TYPE parameter_type)
  {
   switch(parameter_type)
     {
      case FTS_OPTIMIZATION_PARAMETER_NONE:
         return("NONE");

      case FTS_OPTIMIZATION_PARAMETER_INTEGER:
         return("INTEGER");

      case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
         return("DOUBLE");

      case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
         return("BOOLEAN");

      case FTS_OPTIMIZATION_PARAMETER_ENUM:
         return("ENUM");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert generation mode to text.                                 |
//+------------------------------------------------------------------+
string FTSOptimizationGenerationModeToString(
   const ENUM_FTS_OPTIMIZATION_GENERATION_MODE mode)
  {
   switch(mode)
     {
      case FTS_OPTIMIZATION_GENERATION_NONE:
         return("NONE");

      case FTS_OPTIMIZATION_GENERATION_EXPLICIT:
         return("EXPLICIT");

      case FTS_OPTIMIZATION_GENERATION_GRID:
         return("GRID");

      case FTS_OPTIMIZATION_GENERATION_RANDOM:
         return("RANDOM");

      case FTS_OPTIMIZATION_GENERATION_HYBRID:
         return("HYBRID");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert candidate state to text.                                 |
//+------------------------------------------------------------------+
string FTSOptimizationCandidateStateToString(
   const ENUM_FTS_OPTIMIZATION_CANDIDATE_STATE state)
  {
   switch(state)
     {
      case FTS_OPTIMIZATION_CANDIDATE_NONE:
         return("NONE");

      case FTS_OPTIMIZATION_CANDIDATE_GENERATED:
         return("GENERATED");

      case FTS_OPTIMIZATION_CANDIDATE_VALIDATING:
         return("VALIDATING");

      case FTS_OPTIMIZATION_CANDIDATE_VALIDATED:
         return("VALIDATED");

      case FTS_OPTIMIZATION_CANDIDATE_REJECTED:
         return("REJECTED");

      case FTS_OPTIMIZATION_CANDIDATE_EVALUATING:
         return("EVALUATING");

      case FTS_OPTIMIZATION_CANDIDATE_EVALUATED:
         return("EVALUATED");

      case FTS_OPTIMIZATION_CANDIDATE_RANKED:
         return("RANKED");

      case FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED:
         return("RECOMMENDED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert evaluation stage to text.                                |
//+------------------------------------------------------------------+
string FTSOptimizationEvaluationStageToString(
   const ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE stage)
  {
   switch(stage)
     {
      case FTS_OPTIMIZATION_EVALUATION_STAGE_NONE:
         return("NONE");

      case FTS_OPTIMIZATION_EVALUATION_STAGE_IN_SAMPLE:
         return("IN_SAMPLE");

      case FTS_OPTIMIZATION_EVALUATION_STAGE_OUT_OF_SAMPLE:
         return("OUT_OF_SAMPLE");

      case FTS_OPTIMIZATION_EVALUATION_STAGE_FORWARD_TEST:
         return("FORWARD_TEST");

      case FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD:
         return("WALK_FORWARD");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Check finite number.                                             |
//+------------------------------------------------------------------+
bool FTSOptimizationIsFinite(
   const double value)
  {
   return(
      MathIsValidNumber(value));
  }

//+------------------------------------------------------------------+
//| Clamp a number to a bounded range.                               |
//+------------------------------------------------------------------+
double FTSOptimizationClamp(
   const double value,
   const double minimum_value,
   const double maximum_value)
  {
   if(!FTSOptimizationIsFinite(value) ||
      !FTSOptimizationIsFinite(minimum_value) ||
      !FTSOptimizationIsFinite(maximum_value) ||
      minimum_value >
         maximum_value)
      return(0.0);

   if(value <
      minimum_value)
      return(minimum_value);

   if(value >
      maximum_value)
      return(maximum_value);

   return(value);
  }

//+------------------------------------------------------------------+
//| Safe division.                                                   |
//+------------------------------------------------------------------+
double FTSOptimizationSafeDivide(
   const double numerator,
   const double denominator)
  {
   if(!FTSOptimizationIsFinite(numerator) ||
      !FTSOptimizationIsFinite(denominator) ||
      MathAbs(denominator) <=
         FTS_OPTIMIZATION_DEFAULT_TOLERANCE)
      return(0.0);

   return(
      numerator/
      denominator);
  }

//+------------------------------------------------------------------+
//| Safe percentage.                                                 |
//+------------------------------------------------------------------+
double FTSOptimizationSafePercent(
   const double numerator,
   const double denominator)
  {
   return(
      FTSOptimizationSafeDivide(
         numerator,
         denominator)*
      100.0);
  }

//+------------------------------------------------------------------+
//| Normalize value to 0-100.                                        |
//+------------------------------------------------------------------+
double FTSOptimizationNormalize(
   const double value,
   const double minimum_value,
   const double maximum_value,
   const ENUM_FTS_OPTIMIZATION_OBJECTIVE_DIRECTION direction)
  {
   if(!FTSOptimizationIsFinite(value) ||
      !FTSOptimizationIsFinite(minimum_value) ||
      !FTSOptimizationIsFinite(maximum_value) ||
      maximum_value <=
         minimum_value)
      return(0.0);

   const double bounded_value =
      FTSOptimizationClamp(
         value,
         minimum_value,
         maximum_value);

   double normalized =
      FTSOptimizationSafeDivide(
         bounded_value-
         minimum_value,
         maximum_value-
         minimum_value)*
      100.0;

   if(direction ==
      FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE)
      normalized =
         100.0-
         normalized;

   return(
      FTSOptimizationClamp(
         normalized,
         FTS_OPTIMIZATION_SCORE_MIN,
         FTS_OPTIMIZATION_SCORE_MAX));
  }

//+------------------------------------------------------------------+
//| Stable floating-point equality.                                  |
//+------------------------------------------------------------------+
bool FTSOptimizationAlmostEqual(
   const double first,
   const double second,
   const double tolerance =
      FTS_OPTIMIZATION_DEFAULT_TOLERANCE)
  {
   if(!FTSOptimizationIsFinite(first) ||
      !FTSOptimizationIsFinite(second) ||
      !FTSOptimizationIsFinite(tolerance) ||
      tolerance < 0.0)
      return(false);

   return(
      MathAbs(first-second) <=
      tolerance);
  }

//+------------------------------------------------------------------+
//| Round numeric value to a configured step.                        |
//+------------------------------------------------------------------+
double FTSOptimizationRoundToStep(
   const double value,
   const double minimum_value,
   const double maximum_value,
   const double step_value)
  {
   if(!FTSOptimizationIsFinite(value) ||
      !FTSOptimizationIsFinite(minimum_value) ||
      !FTSOptimizationIsFinite(maximum_value) ||
      !FTSOptimizationIsFinite(step_value) ||
      minimum_value >
         maximum_value ||
      step_value <= 0.0)
      return(0.0);

   const double bounded =
      FTSOptimizationClamp(
         value,
         minimum_value,
         maximum_value);

   const double step_index =
      MathRound(
         FTSOptimizationSafeDivide(
            bounded-
            minimum_value,
            step_value));

   const double normalized =
      minimum_value+
      step_index*
      step_value;

   return(
      FTSOptimizationClamp(
         normalized,
         minimum_value,
         maximum_value));
  }

//+------------------------------------------------------------------+
//| Check step alignment.                                            |
//+------------------------------------------------------------------+
bool FTSOptimizationIsStepAligned(
   const double value,
   const double minimum_value,
   const double step_value,
   const double tolerance =
      FTS_OPTIMIZATION_DEFAULT_TOLERANCE)
  {
   if(!FTSOptimizationIsFinite(value) ||
      !FTSOptimizationIsFinite(minimum_value) ||
      !FTSOptimizationIsFinite(step_value) ||
      step_value <= 0.0)
      return(false);

   const double step_index =
      FTSOptimizationSafeDivide(
         value-
         minimum_value,
         step_value);

   return(
      FTSOptimizationAlmostEqual(
         step_index,
         MathRound(step_index),
         tolerance));
  }

//+------------------------------------------------------------------+
//| Safe current time.                                               |
//+------------------------------------------------------------------+
datetime FTSOptimizationSafeCurrentTime()
  {
   datetime current_time =
      TimeCurrent();

   if(current_time <= 0)
      current_time =
         TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| FNV-1a deterministic string hash.                                |
//+------------------------------------------------------------------+
ulong FTSOptimizationHashString(
   const string value)
  {
   ulong hash =
      (ulong)1469598103934665603;

   const int length =
      StringLen(value);

   for(int index = 0;
       index < length;
       index++)
     {
      const ushort character =
         StringGetCharacter(
            value,
            index);

      hash ^=
         (ulong)character;

      hash *=
         (ulong)1099511628211;
     }

   return(hash);
  }

//+------------------------------------------------------------------+
//| Canonical numeric serialization.                                 |
//+------------------------------------------------------------------+
string FTSOptimizationCanonicalDouble(
   const double value)
  {
   if(!FTSOptimizationIsFinite(value))
      return("INVALID");

   return(
      DoubleToString(
         value,
         12));
  }

//+------------------------------------------------------------------+
//| Safe Optimization configuration.                                |
//+------------------------------------------------------------------+
struct SFTSOptimizationConfig
  {
   ENUM_FTS_OPTIMIZATION_GENERATION_MODE generation_mode;

   int maximum_parameters;
   int maximum_candidates;
   int maximum_history_records;

   uint random_seed;

   int minimum_trade_samples;
   int minimum_equity_samples;
   int minimum_execution_samples;
   int minimum_risk_samples;
   int minimum_recovery_samples;

   double maximum_allowed_drawdown_percent;
   double maximum_allowed_risk_veto_rate_percent;
   double maximum_allowed_recovery_failure_rate_percent;
   double maximum_allowed_recovery_veto_rate_percent;
   double minimum_execution_fill_rate_percent;
   double maximum_execution_rejection_rate_percent;

   double net_profit_weight;
   double expectancy_weight;
   double profit_factor_weight;
   double drawdown_weight;
   double stability_weight;
   double execution_quality_weight;
   double risk_compliance_weight;
   double recovery_reliability_weight;
   double sample_sufficiency_weight;

   double drawdown_penalty_weight;
   double risk_veto_penalty_weight;
   double execution_penalty_weight;
   double recovery_penalty_weight;
   double insufficient_sample_penalty_weight;

   double numeric_tolerance;

   bool deterministic_mode;
   bool retain_rejected_candidates;
   bool retain_evaluation_history;
   bool require_out_of_sample_validation;
   bool require_capital_safety_pass;
   bool reject_insufficient_data;
   bool reject_excessive_drawdown;
   bool reject_risk_veto;
   bool reject_recovery_veto;

   bool allow_live_parameter_application;
   bool require_external_approval;

   bool valid;

   string configuration_name;
   string error_message;

   void Reset()
     {
      generation_mode =
         FTS_OPTIMIZATION_GENERATION_RANDOM;

      maximum_parameters =
         FTS_OPTIMIZATION_DEFAULT_MAX_PARAMETERS;

      maximum_candidates =
         FTS_OPTIMIZATION_DEFAULT_MAX_CANDIDATES;

      maximum_history_records =
         FTS_OPTIMIZATION_DEFAULT_MAX_HISTORY;

      random_seed =
         FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED;

      minimum_trade_samples =
         30;

      minimum_equity_samples =
         30;

      minimum_execution_samples =
         10;

      minimum_risk_samples =
         10;

      minimum_recovery_samples =
         1;

      maximum_allowed_drawdown_percent =
         20.0;

      maximum_allowed_risk_veto_rate_percent =
         0.0;

      maximum_allowed_recovery_failure_rate_percent =
         0.0;

      maximum_allowed_recovery_veto_rate_percent =
         0.0;

      minimum_execution_fill_rate_percent =
         90.0;

      maximum_execution_rejection_rate_percent =
         10.0;

      net_profit_weight =
         15.0;

      expectancy_weight =
         15.0;

      profit_factor_weight =
         10.0;

      drawdown_weight =
         20.0;

      stability_weight =
         10.0;

      execution_quality_weight =
         10.0;

      risk_compliance_weight =
         10.0;

      recovery_reliability_weight =
         5.0;

      sample_sufficiency_weight =
         5.0;

      drawdown_penalty_weight =
         25.0;

      risk_veto_penalty_weight =
         100.0;

      execution_penalty_weight =
         20.0;

      recovery_penalty_weight =
         50.0;

      insufficient_sample_penalty_weight =
         50.0;

      numeric_tolerance =
         FTS_OPTIMIZATION_DEFAULT_TOLERANCE;

      deterministic_mode =
         true;

      retain_rejected_candidates =
         true;

      retain_evaluation_history =
         true;

      require_out_of_sample_validation =
         true;

      require_capital_safety_pass =
         true;

      reject_insufficient_data =
         true;

      reject_excessive_drawdown =
         true;

      reject_risk_veto =
         true;

      reject_recovery_veto =
         true;

      allow_live_parameter_application =
         false;

      require_external_approval =
         true;

      valid =
         false;

      configuration_name =
         "Failure_To_Success_Default_Optimization";

      error_message =
         "";
     }

   void SetDefaults()
     {
      Reset();

      valid =
         true;
     }

   double TotalObjectiveWeight()
     {
      return(
         net_profit_weight+
         expectancy_weight+
         profit_factor_weight+
         drawdown_weight+
         stability_weight+
         execution_quality_weight+
         risk_compliance_weight+
         recovery_reliability_weight+
         sample_sufficiency_weight);
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(generation_mode <=
            FTS_OPTIMIZATION_GENERATION_NONE ||
         generation_mode >
            FTS_OPTIMIZATION_GENERATION_HYBRID)
        {
         validation_error =
            "Optimization generation mode is invalid.";

         return(false);
        }

      if(maximum_parameters <
            FTS_OPTIMIZATION_MIN_PARAMETER_CAPACITY ||
         maximum_parameters >
            FTS_OPTIMIZATION_MAX_PARAMETER_CAPACITY)
        {
         validation_error =
            "Optimization parameter capacity is invalid.";

         return(false);
        }

      if(maximum_candidates <
            FTS_OPTIMIZATION_MIN_CANDIDATE_CAPACITY ||
         maximum_candidates >
            FTS_OPTIMIZATION_MAX_CANDIDATE_CAPACITY)
        {
         validation_error =
            "Optimization candidate capacity is invalid.";

         return(false);
        }

      if(maximum_history_records <
            FTS_OPTIMIZATION_MIN_HISTORY_CAPACITY ||
         maximum_history_records >
            FTS_OPTIMIZATION_MAX_HISTORY_CAPACITY)
        {
         validation_error =
            "Optimization history capacity is invalid.";

         return(false);
        }

      if(minimum_trade_samples < 0 ||
         minimum_equity_samples < 0 ||
         minimum_execution_samples < 0 ||
         minimum_risk_samples < 0 ||
         minimum_recovery_samples < 0)
        {
         validation_error =
            "Optimization minimum sample counts cannot be negative.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(
            maximum_allowed_drawdown_percent) ||
         maximum_allowed_drawdown_percent < 0.0 ||
         maximum_allowed_drawdown_percent > 100.0 ||
         !FTSOptimizationIsFinite(
            maximum_allowed_risk_veto_rate_percent) ||
         maximum_allowed_risk_veto_rate_percent < 0.0 ||
         maximum_allowed_risk_veto_rate_percent > 100.0 ||
         !FTSOptimizationIsFinite(
            maximum_allowed_recovery_failure_rate_percent) ||
         maximum_allowed_recovery_failure_rate_percent < 0.0 ||
         maximum_allowed_recovery_failure_rate_percent > 100.0 ||
         !FTSOptimizationIsFinite(
            maximum_allowed_recovery_veto_rate_percent) ||
         maximum_allowed_recovery_veto_rate_percent < 0.0 ||
         maximum_allowed_recovery_veto_rate_percent > 100.0 ||
         !FTSOptimizationIsFinite(
            minimum_execution_fill_rate_percent) ||
         minimum_execution_fill_rate_percent < 0.0 ||
         minimum_execution_fill_rate_percent > 100.0 ||
         !FTSOptimizationIsFinite(
            maximum_execution_rejection_rate_percent) ||
         maximum_execution_rejection_rate_percent < 0.0 ||
         maximum_execution_rejection_rate_percent > 100.0)
        {
         validation_error =
            "Optimization safety threshold is invalid.";

         return(false);
        }

      if(net_profit_weight < 0.0 ||
         expectancy_weight < 0.0 ||
         profit_factor_weight < 0.0 ||
         drawdown_weight < 0.0 ||
         stability_weight < 0.0 ||
         execution_quality_weight < 0.0 ||
         risk_compliance_weight < 0.0 ||
         recovery_reliability_weight < 0.0 ||
         sample_sufficiency_weight < 0.0)
        {
         validation_error =
            "Optimization objective weights cannot be negative.";

         return(false);
        }

      if(TotalObjectiveWeight() <= 0.0)
        {
         validation_error =
            "Optimization requires at least one positive objective weight.";

         return(false);
        }

      if(drawdown_penalty_weight < 0.0 ||
         risk_veto_penalty_weight < 0.0 ||
         execution_penalty_weight < 0.0 ||
         recovery_penalty_weight < 0.0 ||
         insufficient_sample_penalty_weight < 0.0)
        {
         validation_error =
            "Optimization penalty weights cannot be negative.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(
            numeric_tolerance) ||
         numeric_tolerance <= 0.0)
        {
         validation_error =
            "Optimization numeric tolerance must be positive.";

         return(false);
        }

      if(allow_live_parameter_application)
        {
         validation_error =
            "Live parameter application is prohibited by the Phase 24 safety contract.";

         return(false);
        }

      if(!require_external_approval)
        {
         validation_error =
            "Optimization recommendations must require external approval.";

         return(false);
        }

      if(StringLen(configuration_name) == 0)
        {
         validation_error =
            "Optimization configuration name is required.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Typed Optimization parameter definition.                         |
//+------------------------------------------------------------------+
struct SFTSOptimizationParameterDefinition
  {
   ulong parameter_id;

   string parameter_key;
   string display_name;
   string description;
   string category;

   ENUM_FTS_OPTIMIZATION_PARAMETER_TYPE parameter_type;

   double minimum_numeric_value;
   double maximum_numeric_value;
   double step_numeric_value;
   double default_numeric_value;
   double current_numeric_value;

   long minimum_integer_value;
   long maximum_integer_value;
   long step_integer_value;
   long default_integer_value;
   long current_integer_value;

   bool default_boolean_value;
   bool current_boolean_value;

   int minimum_enum_value;
   int maximum_enum_value;
   int default_enum_value;
   int current_enum_value;

   bool enabled;
   bool risk_sensitive;
   bool requires_step_alignment;
   bool requires_integer_normalization;
   bool live_application_allowed;
   bool valid;

   string error_message;

   void Reset()
     {
      parameter_id =
         0;

      parameter_key =
         "";

      display_name =
         "";

      description =
         "";

      category =
         "";

      parameter_type =
         FTS_OPTIMIZATION_PARAMETER_NONE;

      minimum_numeric_value =
         0.0;

      maximum_numeric_value =
         0.0;

      step_numeric_value =
         0.0;

      default_numeric_value =
         0.0;

      current_numeric_value =
         0.0;

      minimum_integer_value =
         0;

      maximum_integer_value =
         0;

      step_integer_value =
         0;

      default_integer_value =
         0;

      current_integer_value =
         0;

      default_boolean_value =
         false;

      current_boolean_value =
         false;

      minimum_enum_value =
         0;

      maximum_enum_value =
         0;

      default_enum_value =
         0;

      current_enum_value =
         0;

      enabled =
         true;

      risk_sensitive =
         false;

      requires_step_alignment =
         true;

      requires_integer_normalization =
         true;

      live_application_allowed =
         false;

      valid =
         false;

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization parameter definition is not marked valid.";

         return(false);
        }

      if(parameter_id == 0)
        {
         validation_error =
            "Optimization parameter ID is invalid.";

         return(false);
        }

      if(StringLen(parameter_key) == 0 ||
         StringLen(display_name) == 0)
        {
         validation_error =
            "Optimization parameter key and display name are required.";

         return(false);
        }

      if(parameter_type <=
            FTS_OPTIMIZATION_PARAMETER_NONE ||
         parameter_type >
            FTS_OPTIMIZATION_PARAMETER_ENUM)
        {
         validation_error =
            "Optimization parameter type is invalid.";

         return(false);
        }

      if(live_application_allowed)
        {
         validation_error =
            "Optimization parameter definitions cannot permit live application.";

         return(false);
        }

      switch(parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
           {
            if(!FTSOptimizationIsFinite(
                  minimum_numeric_value) ||
               !FTSOptimizationIsFinite(
                  maximum_numeric_value) ||
               !FTSOptimizationIsFinite(
                  step_numeric_value) ||
               !FTSOptimizationIsFinite(
                  default_numeric_value) ||
               !FTSOptimizationIsFinite(
                  current_numeric_value))
              {
               validation_error =
                  "Double parameter contains an invalid number.";

               return(false);
              }

            if(minimum_numeric_value >
                  maximum_numeric_value ||
               step_numeric_value <= 0.0)
              {
               validation_error =
                  "Double parameter range or step is invalid.";

               return(false);
              }

            if(default_numeric_value <
                  minimum_numeric_value ||
               default_numeric_value >
                  maximum_numeric_value ||
               current_numeric_value <
                  minimum_numeric_value ||
               current_numeric_value >
                  maximum_numeric_value)
              {
               validation_error =
                  "Double parameter default or current value is out of bounds.";

               return(false);
              }

            if(requires_step_alignment &&
               (!FTSOptimizationIsStepAligned(
                    default_numeric_value,
                    minimum_numeric_value,
                    step_numeric_value) ||
                !FTSOptimizationIsStepAligned(
                    current_numeric_value,
                    minimum_numeric_value,
                    step_numeric_value)))
              {
               validation_error =
                  "Double parameter default or current value is not step aligned.";

               return(false);
              }

            break;
           }

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
           {
            if(minimum_integer_value >
                  maximum_integer_value ||
               step_integer_value <= 0)
              {
               validation_error =
                  "Integer parameter range or step is invalid.";

               return(false);
              }

            if(default_integer_value <
                  minimum_integer_value ||
               default_integer_value >
                  maximum_integer_value ||
               current_integer_value <
                  minimum_integer_value ||
               current_integer_value >
                  maximum_integer_value)
              {
               validation_error =
                  "Integer parameter default or current value is out of bounds.";

               return(false);
              }

            if(requires_step_alignment)
              {
               const long default_difference =
                  default_integer_value-
                  minimum_integer_value;

               const long current_difference =
                  current_integer_value-
                  minimum_integer_value;

               if(default_difference%
                     step_integer_value != 0 ||
                  current_difference%
                     step_integer_value != 0)
                 {
                  validation_error =
                     "Integer parameter default or current value is not step aligned.";

                  return(false);
                 }
              }

            break;
           }

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
           {
            break;
           }

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
           {
            if(minimum_enum_value >
                  maximum_enum_value)
              {
               validation_error =
                  "Enum parameter range is invalid.";

               return(false);
              }

            if(default_enum_value <
                  minimum_enum_value ||
               default_enum_value >
                  maximum_enum_value ||
               current_enum_value <
                  minimum_enum_value ||
               current_enum_value >
                  maximum_enum_value)
              {
               validation_error =
                  "Enum parameter default or current value is out of bounds.";

               return(false);
              }

            break;
           }

         default:
            validation_error =
               "Unsupported Optimization parameter type.";

            return(false);
        }

      if(risk_sensitive &&
         live_application_allowed)
        {
         validation_error =
            "Risk-sensitive parameter cannot permit live application.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Typed value inside one candidate.                                |
//+------------------------------------------------------------------+
struct SFTSOptimizationParameterValue
  {
   ulong parameter_id;

   string parameter_key;

   ENUM_FTS_OPTIMIZATION_PARAMETER_TYPE parameter_type;

   double numeric_value;
   long integer_value;
   bool boolean_value;
   int enum_value;

   bool normalized;
   bool within_bounds;
   bool step_aligned;
   bool valid;

   string error_message;

   void Reset()
     {
      parameter_id =
         0;

      parameter_key =
         "";

      parameter_type =
         FTS_OPTIMIZATION_PARAMETER_NONE;

      numeric_value =
         0.0;

      integer_value =
         0;

      boolean_value =
         false;

      enum_value =
         0;

      normalized =
         false;

      within_bounds =
         false;

      step_aligned =
         false;

      valid =
         false;

      error_message =
         "";
     }

   string CanonicalValue()
     {
      switch(parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
            return(
               FTSOptimizationCanonicalDouble(
                  numeric_value));

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
            return(
               StringFormat(
                  "%I64d",
                  integer_value));

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            return(
               boolean_value ?
               "1" :
               "0");

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
            return(
               IntegerToString(
                  enum_value));

         default:
            return("INVALID");
        }
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization parameter value is not marked valid.";

         return(false);
        }

      if(parameter_id == 0 ||
         StringLen(parameter_key) == 0)
        {
         validation_error =
            "Optimization parameter value identity is invalid.";

         return(false);
        }

      if(parameter_type <=
            FTS_OPTIMIZATION_PARAMETER_NONE ||
         parameter_type >
            FTS_OPTIMIZATION_PARAMETER_ENUM)
        {
         validation_error =
            "Optimization parameter value type is invalid.";

         return(false);
        }

      if(parameter_type ==
            FTS_OPTIMIZATION_PARAMETER_DOUBLE &&
         !FTSOptimizationIsFinite(
            numeric_value))
        {
         validation_error =
            "Optimization double value is invalid.";

         return(false);
        }

      if(!normalized ||
         !within_bounds ||
         !step_aligned)
        {
         validation_error =
            "Optimization parameter value has not completed normalization and validation.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Constraint finding.                                              |
//+------------------------------------------------------------------+
struct SFTSOptimizationConstraintFinding
  {
   ulong finding_id;
   ulong candidate_id;
   ulong parameter_id;

   ENUM_FTS_OPTIMIZATION_CONSTRAINT_CATEGORY category;
   ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY severity;

   datetime finding_time;

   bool rejected;
   bool capital_safety_veto;
   bool resolved;
   bool valid;

   string parameter_key;
   string rule_key;
   string message;
   string error_message;

   void Reset()
     {
      finding_id =
         0;

      candidate_id =
         0;

      parameter_id =
         0;

      category =
         FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_NONE;

      severity =
         FTS_OPTIMIZATION_CONSTRAINT_NONE;

      finding_time =
         0;

      rejected =
         false;

      capital_safety_veto =
         false;

      resolved =
         false;

      valid =
         false;

      parameter_key =
         "";

      rule_key =
         "";

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization constraint finding is not marked valid.";

         return(false);
        }

      if(finding_id == 0 ||
         candidate_id == 0 ||
         finding_time <= 0)
        {
         validation_error =
            "Optimization constraint finding identity is invalid.";

         return(false);
        }

      if(category <=
            FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_NONE ||
         category >
            FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_LIVE_APPLICATION)
        {
         validation_error =
            "Optimization constraint category is invalid.";

         return(false);
        }

      if(severity <=
            FTS_OPTIMIZATION_CONSTRAINT_NONE ||
         severity >
            FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO)
        {
         validation_error =
            "Optimization constraint severity is invalid.";

         return(false);
        }

      if(StringLen(rule_key) == 0 ||
         StringLen(message) == 0)
        {
         validation_error =
            "Optimization constraint finding lacks rule metadata.";

         return(false);
        }

      if(capital_safety_veto &&
         severity !=
            FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO)
        {
         validation_error =
            "Capital-safety finding lacks veto severity.";

         return(false);
        }

      if(severity ==
            FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO &&
         (!capital_safety_veto ||
          !rejected))
        {
         validation_error =
            "Capital-safety veto must reject the candidate.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| External candidate evaluation package.                           |
//+------------------------------------------------------------------+
struct SFTSOptimizationEvaluationPackage
  {
   ulong evaluation_id;
   ulong candidate_id;

   ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE evaluation_stage;

   datetime period_start;
   datetime period_end;
   datetime evaluation_time;

   int trade_sample_count;
   int equity_sample_count;
   int execution_sample_count;
   int risk_sample_count;
   int recovery_sample_count;

   double net_profit;
   double expectancy_amount;
   double expectancy_r_multiple;
   double profit_factor;
   double win_rate_percent;

   double maximum_equity_drawdown_amount;
   double maximum_equity_drawdown_percent;

   double execution_fill_rate_percent;
   double execution_rejection_rate_percent;
   double average_execution_latency_microseconds;

   double risk_veto_rate_percent;
   double maximum_open_risk_percent;
   double maximum_risk_drawdown_percent;

   double recovery_healthy_rate_percent;
   double recovery_failure_rate_percent;
   double recovery_veto_rate_percent;
   double recovery_reconciliation_rate_percent;

   double stability_score_input;

   bool source_completed;
   bool source_successful;
   bool partial_data;
   bool empty_dataset;
   bool stale_data;

   bool capital_safety_veto_observed;
   bool reconciliation_observed;

   bool valid;

   string dataset_name;
   string source_name;
   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      candidate_id =
         0;

      evaluation_stage =
         FTS_OPTIMIZATION_EVALUATION_STAGE_NONE;

      period_start =
         0;

      period_end =
         0;

      evaluation_time =
         0;

      trade_sample_count =
         0;

      equity_sample_count =
         0;

      execution_sample_count =
         0;

      risk_sample_count =
         0;

      recovery_sample_count =
         0;

      net_profit =
         0.0;

      expectancy_amount =
         0.0;

      expectancy_r_multiple =
         0.0;

      profit_factor =
         0.0;

      win_rate_percent =
         0.0;

      maximum_equity_drawdown_amount =
         0.0;

      maximum_equity_drawdown_percent =
         0.0;

      execution_fill_rate_percent =
         0.0;

      execution_rejection_rate_percent =
         0.0;

      average_execution_latency_microseconds =
         0.0;

      risk_veto_rate_percent =
         0.0;

      maximum_open_risk_percent =
         0.0;

      maximum_risk_drawdown_percent =
         0.0;

      recovery_healthy_rate_percent =
         0.0;

      recovery_failure_rate_percent =
         0.0;

      recovery_veto_rate_percent =
         0.0;

      recovery_reconciliation_rate_percent =
         0.0;

      stability_score_input =
         0.0;

      source_completed =
         false;

      source_successful =
         false;

      partial_data =
         false;

      empty_dataset =
         true;

      stale_data =
         false;

      capital_safety_veto_observed =
         false;

      reconciliation_observed =
         false;

      valid =
         false;

      dataset_name =
         "";

      source_name =
         "";

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization evaluation package is not marked valid.";

         return(false);
        }

      if(evaluation_id == 0 ||
         candidate_id == 0 ||
         evaluation_time <= 0)
        {
         validation_error =
            "Optimization evaluation identity is invalid.";

         return(false);
        }

      if(evaluation_stage <=
            FTS_OPTIMIZATION_EVALUATION_STAGE_NONE ||
         evaluation_stage >
            FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD)
        {
         validation_error =
            "Optimization evaluation stage is invalid.";

         return(false);
        }

      if(period_start <= 0 ||
         period_end <= 0 ||
         period_start >
            period_end)
        {
         validation_error =
            "Optimization evaluation period is invalid.";

         return(false);
        }

      if(trade_sample_count < 0 ||
         equity_sample_count < 0 ||
         execution_sample_count < 0 ||
         risk_sample_count < 0 ||
         recovery_sample_count < 0)
        {
         validation_error =
            "Optimization evaluation sample count cannot be negative.";

         return(false);
        }

      if(!source_completed ||
         !source_successful)
        {
         validation_error =
            "Optimization evaluation source did not complete successfully.";

         return(false);
        }

      if(empty_dataset)
        {
         validation_error =
            "Optimization evaluation dataset is empty.";

         return(false);
        }

      if(StringLen(dataset_name) == 0 ||
         StringLen(source_name) == 0)
        {
         validation_error =
            "Optimization evaluation source metadata is required.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(net_profit) ||
         !FTSOptimizationIsFinite(expectancy_amount) ||
         !FTSOptimizationIsFinite(expectancy_r_multiple) ||
         !FTSOptimizationIsFinite(profit_factor) ||
         !FTSOptimizationIsFinite(win_rate_percent) ||
         !FTSOptimizationIsFinite(maximum_equity_drawdown_amount) ||
         !FTSOptimizationIsFinite(maximum_equity_drawdown_percent) ||
         !FTSOptimizationIsFinite(execution_fill_rate_percent) ||
         !FTSOptimizationIsFinite(execution_rejection_rate_percent) ||
         !FTSOptimizationIsFinite(average_execution_latency_microseconds) ||
         !FTSOptimizationIsFinite(risk_veto_rate_percent) ||
         !FTSOptimizationIsFinite(maximum_open_risk_percent) ||
         !FTSOptimizationIsFinite(maximum_risk_drawdown_percent) ||
         !FTSOptimizationIsFinite(recovery_healthy_rate_percent) ||
         !FTSOptimizationIsFinite(recovery_failure_rate_percent) ||
         !FTSOptimizationIsFinite(recovery_veto_rate_percent) ||
         !FTSOptimizationIsFinite(recovery_reconciliation_rate_percent) ||
         !FTSOptimizationIsFinite(stability_score_input))
        {
         validation_error =
            "Optimization evaluation contains an invalid number.";

         return(false);
        }

      if(win_rate_percent < 0.0 ||
         win_rate_percent > 100.0 ||
         maximum_equity_drawdown_percent < 0.0 ||
         maximum_equity_drawdown_percent > 100.0 ||
         execution_fill_rate_percent < 0.0 ||
         execution_fill_rate_percent > 100.0 ||
         execution_rejection_rate_percent < 0.0 ||
         execution_rejection_rate_percent > 100.0 ||
         risk_veto_rate_percent < 0.0 ||
         risk_veto_rate_percent > 100.0 ||
         maximum_open_risk_percent < 0.0 ||
         maximum_risk_drawdown_percent < 0.0 ||
         maximum_risk_drawdown_percent > 100.0 ||
         recovery_healthy_rate_percent < 0.0 ||
         recovery_healthy_rate_percent > 100.0 ||
         recovery_failure_rate_percent < 0.0 ||
         recovery_failure_rate_percent > 100.0 ||
         recovery_veto_rate_percent < 0.0 ||
         recovery_veto_rate_percent > 100.0 ||
         recovery_reconciliation_rate_percent < 0.0 ||
         recovery_reconciliation_rate_percent > 100.0 ||
         stability_score_input < 0.0 ||
         stability_score_input > 100.0)
        {
         validation_error =
            "Optimization evaluation percentage or score is out of range.";

         return(false);
        }

      if(maximum_equity_drawdown_amount < 0.0 ||
         average_execution_latency_microseconds < 0.0)
        {
         validation_error =
            "Optimization evaluation contains a negative magnitude.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Candidate fitness.                                               |
//+------------------------------------------------------------------+
struct SFTSOptimizationFitness
  {
   ulong evaluation_id;
   ulong candidate_id;

   ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE evaluation_stage;

   double net_profit_score;
   double expectancy_score;
   double profit_factor_score;
   double drawdown_score;
   double stability_score;
   double execution_quality_score;
   double risk_compliance_score;
   double recovery_reliability_score;
   double sample_sufficiency_score;

   double drawdown_penalty;
   double risk_veto_penalty;
   double execution_penalty;
   double recovery_penalty;
   double insufficient_sample_penalty;
   double total_penalty;

   double weighted_raw_score;
   double normalized_score;

   double observed_drawdown_percent;
   double observed_expectancy;
   double observed_profit_factor;
   double observed_risk_veto_rate_percent;
   double observed_recovery_failure_rate_percent;

   datetime calculation_time;

   bool sufficient_data;
   bool capital_safety_veto;
   bool out_of_sample_validated;
   bool recommendation_eligible;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      candidate_id =
         0;

      evaluation_stage =
         FTS_OPTIMIZATION_EVALUATION_STAGE_NONE;

      net_profit_score =
         0.0;

      expectancy_score =
         0.0;

      profit_factor_score =
         0.0;

      drawdown_score =
         0.0;

      stability_score =
         0.0;

      execution_quality_score =
         0.0;

      risk_compliance_score =
         0.0;

      recovery_reliability_score =
         0.0;

      sample_sufficiency_score =
         0.0;

      drawdown_penalty =
         0.0;

      risk_veto_penalty =
         0.0;

      execution_penalty =
         0.0;

      recovery_penalty =
         0.0;

      insufficient_sample_penalty =
         0.0;

      total_penalty =
         0.0;

      weighted_raw_score =
         0.0;

      normalized_score =
         0.0;

      observed_drawdown_percent =
         0.0;

      observed_expectancy =
         0.0;

      observed_profit_factor =
         0.0;

      observed_risk_veto_rate_percent =
         0.0;

      observed_recovery_failure_rate_percent =
         0.0;

      calculation_time =
         0;

      sufficient_data =
         false;

      capital_safety_veto =
         false;

      out_of_sample_validated =
         false;

      recommendation_eligible =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization fitness is not marked valid.";

         return(false);
        }

      if(evaluation_id == 0 ||
         candidate_id == 0 ||
         calculation_time <= 0)
        {
         validation_error =
            "Optimization fitness identity is invalid.";

         return(false);
        }

      if(evaluation_stage <=
            FTS_OPTIMIZATION_EVALUATION_STAGE_NONE ||
         evaluation_stage >
            FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD)
        {
         validation_error =
            "Optimization fitness evaluation stage is invalid.";

         return(false);
        }

      double scores[9];

      scores[0] =
         net_profit_score;

      scores[1] =
         expectancy_score;

      scores[2] =
         profit_factor_score;

      scores[3] =
         drawdown_score;

      scores[4] =
         stability_score;

      scores[5] =
         execution_quality_score;

      scores[6] =
         risk_compliance_score;

      scores[7] =
         recovery_reliability_score;

      scores[8] =
         sample_sufficiency_score;

      for(int index = 0;
          index < 9;
          index++)
        {
         if(!FTSOptimizationIsFinite(
               scores[index]) ||
            scores[index] <
               FTS_OPTIMIZATION_SCORE_MIN ||
            scores[index] >
               FTS_OPTIMIZATION_SCORE_MAX)
           {
            validation_error =
               "Optimization component fitness score is out of range.";

            return(false);
           }
        }

      if(drawdown_penalty < 0.0 ||
         risk_veto_penalty < 0.0 ||
         execution_penalty < 0.0 ||
         recovery_penalty < 0.0 ||
         insufficient_sample_penalty < 0.0 ||
         total_penalty < 0.0)
        {
         validation_error =
            "Optimization penalty cannot be negative.";

         return(false);
        }

      const double calculated_total_penalty =
         drawdown_penalty+
         risk_veto_penalty+
         execution_penalty+
         recovery_penalty+
         insufficient_sample_penalty;

      if(!FTSOptimizationAlmostEqual(
            calculated_total_penalty,
            total_penalty,
            0.000001))
        {
         validation_error =
            "Optimization total penalty does not match component penalties.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(
            weighted_raw_score) ||
         !FTSOptimizationIsFinite(
            normalized_score) ||
         normalized_score <
            FTS_OPTIMIZATION_SCORE_MIN ||
         normalized_score >
            FTS_OPTIMIZATION_SCORE_MAX)
        {
         validation_error =
            "Optimization final fitness score is invalid.";

         return(false);
        }

      if(capital_safety_veto &&
         recommendation_eligible)
        {
         validation_error =
            "Capital-safety-vetoed fitness cannot be recommendation eligible.";

         return(false);
        }

      if(!sufficient_data &&
         recommendation_eligible)
        {
         validation_error =
            "Insufficient-data fitness cannot be recommendation eligible.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete Optimization candidate.                                 |
//+------------------------------------------------------------------+
struct SFTSOptimizationCandidate
  {
   ulong candidate_id;
   ulong generation_index;

   ENUM_FTS_OPTIMIZATION_GENERATION_MODE generation_mode;
   ENUM_FTS_OPTIMIZATION_CANDIDATE_STATE state;

   SFTSOptimizationParameterValue parameter_values[];

   int parameter_count;

   string fingerprint;

   bool structurally_valid;
   bool individual_constraints_passed;
   bool cross_parameter_constraints_passed;
   bool risk_constraints_passed;
   bool capital_safety_passed;

   bool duplicate;
   bool evaluated;
   bool ranked;
   bool recommended;
   bool valid;

   datetime generation_time;
   datetime validation_time;
   datetime evaluation_time;
   datetime ranking_time;

   int rank;

   SFTSOptimizationFitness fitness;

   string message;
   string error_message;

   void Reset()
     {
      candidate_id =
         0;

      generation_index =
         0;

      generation_mode =
         FTS_OPTIMIZATION_GENERATION_NONE;

      state =
         FTS_OPTIMIZATION_CANDIDATE_NONE;

      ArrayFree(
         parameter_values);

      parameter_count =
         0;

      fingerprint =
         "";

      structurally_valid =
         false;

      individual_constraints_passed =
         false;

      cross_parameter_constraints_passed =
         false;

      risk_constraints_passed =
         false;

      capital_safety_passed =
         false;

      duplicate =
         false;

      evaluated =
         false;

      ranked =
         false;

      recommended =
         false;

      valid =
         false;

      generation_time =
         0;

      validation_time =
         0;

      evaluation_time =
         0;

      ranking_time =
         0;

      rank =
         0;

      fitness.Reset();

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization candidate is not marked valid.";

         return(false);
        }

      if(candidate_id == 0 ||
         generation_index == 0 ||
         generation_time <= 0)
        {
         validation_error =
            "Optimization candidate identity is invalid.";

         return(false);
        }

      if(generation_mode <=
            FTS_OPTIMIZATION_GENERATION_NONE ||
         generation_mode >
            FTS_OPTIMIZATION_GENERATION_HYBRID)
        {
         validation_error =
            "Optimization candidate generation mode is invalid.";

         return(false);
        }

      if(state <=
            FTS_OPTIMIZATION_CANDIDATE_NONE ||
         state >
            FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED)
        {
         validation_error =
            "Optimization candidate state is invalid.";

         return(false);
        }

      if(parameter_count <= 0 ||
         parameter_count !=
            ArraySize(parameter_values))
        {
         validation_error =
            "Optimization candidate parameter count is invalid.";

         return(false);
        }

      if(StringLen(fingerprint) == 0)
        {
         validation_error =
            "Optimization candidate fingerprint is missing.";

         return(false);
        }

      for(int first = 0;
          first < parameter_count;
          first++)
        {
         string value_error =
            "";

         if(!parameter_values[first].Validate(
               value_error))
           {
            validation_error =
               "Candidate parameter value is invalid: "+
               value_error;

            return(false);
           }

         for(int second = first+1;
             second < parameter_count;
             second++)
           {
            if(parameter_values[first].parameter_id ==
                  parameter_values[second].parameter_id ||
               parameter_values[first].parameter_key ==
                  parameter_values[second].parameter_key)
              {
               validation_error =
                  "Optimization candidate contains duplicate parameters.";

               return(false);
              }
           }
        }

      if(duplicate &&
         state !=
            FTS_OPTIMIZATION_CANDIDATE_REJECTED)
        {
         validation_error =
            "Duplicate Optimization candidate must be rejected.";

         return(false);
        }

      if(evaluated)
        {
         string fitness_error =
            "";

         if(!fitness.Validate(
               fitness_error))
           {
            validation_error =
               "Evaluated Optimization candidate has invalid fitness: "+
               fitness_error;

            return(false);
           }

         if(evaluation_time <= 0)
           {
            validation_error =
               "Evaluated Optimization candidate lacks evaluation time.";

            return(false);
           }
        }

      if(ranked &&
         (!evaluated ||
          rank <= 0 ||
          ranking_time <= 0))
        {
         validation_error =
            "Ranked Optimization candidate state is inconsistent.";

         return(false);
        }

      if(recommended &&
         (!ranked ||
          rank != 1 ||
          !fitness.recommendation_eligible ||
          !capital_safety_passed))
        {
         validation_error =
            "Recommended Optimization candidate state is unsafe or inconsistent.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Ranked-candidate record.                                         |
//+------------------------------------------------------------------+
struct SFTSOptimizationRankedCandidate
  {
   ulong candidate_id;
   int rank;

   double normalized_score;
   double weighted_raw_score;
   double drawdown_percent;
   double expectancy_amount;
   double sample_sufficiency_score;

   datetime ranking_time;

   bool capital_safety_passed;
   bool recommendation_eligible;
   bool valid;

   string fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      candidate_id =
         0;

      rank =
         0;

      normalized_score =
         0.0;

      weighted_raw_score =
         0.0;

      drawdown_percent =
         0.0;

      expectancy_amount =
         0.0;

      sample_sufficiency_score =
         0.0;

      ranking_time =
         0;

      capital_safety_passed =
         false;

      recommendation_eligible =
         false;

      valid =
         false;

      fingerprint =
         "";

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization ranked-candidate record is not marked valid.";

         return(false);
        }

      if(candidate_id == 0 ||
         rank <= 0 ||
         ranking_time <= 0 ||
         StringLen(fingerprint) == 0)
        {
         validation_error =
            "Optimization ranked-candidate identity is invalid.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(normalized_score) ||
         normalized_score < 0.0 ||
         normalized_score > 100.0 ||
         !FTSOptimizationIsFinite(weighted_raw_score) ||
         !FTSOptimizationIsFinite(drawdown_percent) ||
         drawdown_percent < 0.0 ||
         !FTSOptimizationIsFinite(expectancy_amount) ||
         !FTSOptimizationIsFinite(sample_sufficiency_score) ||
         sample_sufficiency_score < 0.0 ||
         sample_sufficiency_score > 100.0)
        {
         validation_error =
            "Optimization ranked-candidate metric is invalid.";

         return(false);
        }

      if(recommendation_eligible &&
         !capital_safety_passed)
        {
         validation_error =
            "Unsafe ranked candidate cannot be recommendation eligible.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Optimization recommendation.                                     |
//+------------------------------------------------------------------+
struct SFTSOptimizationRecommendation
  {
   ulong recommendation_id;
   ulong candidate_id;

   int rank;

   ENUM_FTS_OPTIMIZATION_RECOMMENDATION_STATE state;

   datetime recommendation_time;
   datetime expiration_time;

   double normalized_score;
   double observed_drawdown_percent;
   double observed_expectancy;
   double observed_profit_factor;

   bool approval_required;
   bool live_application_permitted;
   bool capital_safety_passed;
   bool sufficient_data;
   bool out_of_sample_validation_required;
   bool out_of_sample_validated;
   bool valid;

   string candidate_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      recommendation_id =
         0;

      candidate_id =
         0;

      rank =
         0;

      state =
         FTS_OPTIMIZATION_RECOMMENDATION_NONE;

      recommendation_time =
         0;

      expiration_time =
         0;

      normalized_score =
         0.0;

      observed_drawdown_percent =
         0.0;

      observed_expectancy =
         0.0;

      observed_profit_factor =
         0.0;

      approval_required =
         true;

      live_application_permitted =
         false;

      capital_safety_passed =
         false;

      sufficient_data =
         false;

      out_of_sample_validation_required =
         true;

      out_of_sample_validated =
         false;

      valid =
         false;

      candidate_fingerprint =
         "";

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization recommendation is not marked valid.";

         return(false);
        }

      if(recommendation_id == 0 ||
         candidate_id == 0 ||
         rank != 1 ||
         recommendation_time <= 0 ||
         StringLen(candidate_fingerprint) == 0)
        {
         validation_error =
            "Optimization recommendation identity is invalid.";

         return(false);
        }

      if(state <
            FTS_OPTIMIZATION_RECOMMENDATION_CREATED ||
         state >
            FTS_OPTIMIZATION_RECOMMENDATION_EXPIRED)
        {
         validation_error =
            "Optimization recommendation state is invalid.";

         return(false);
        }

      if(!approval_required)
        {
         validation_error =
            "Optimization recommendation must require external approval.";

         return(false);
        }

      if(live_application_permitted)
        {
         validation_error =
            "Optimization recommendation cannot permit live application.";

         return(false);
        }

      if(!capital_safety_passed ||
         !sufficient_data)
        {
         validation_error =
            "Optimization recommendation has not passed safety or sample requirements.";

         return(false);
        }

      if(out_of_sample_validation_required &&
         !out_of_sample_validated)
        {
         validation_error =
            "Optimization recommendation requires out-of-sample validation.";

         return(false);
        }

      if(!FTSOptimizationIsFinite(normalized_score) ||
         normalized_score < 0.0 ||
         normalized_score > 100.0 ||
         !FTSOptimizationIsFinite(observed_drawdown_percent) ||
         observed_drawdown_percent < 0.0 ||
         !FTSOptimizationIsFinite(observed_expectancy) ||
         !FTSOptimizationIsFinite(observed_profit_factor))
        {
         validation_error =
            "Optimization recommendation metric is invalid.";

         return(false);
        }

      if(expiration_time > 0 &&
         expiration_time <
            recommendation_time)
        {
         validation_error =
            "Optimization recommendation expiration precedes creation.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Generic operation result.                                        |
//+------------------------------------------------------------------+
struct SFTSOptimizationOperationResult
  {
   ulong operation_id;

   ENUM_FTS_OPTIMIZATION_RESULT result;

   datetime operation_time;

   int requested_count;
   int accepted_count;
   int rejected_count;

   ulong elapsed_microseconds;

   bool completed;
   bool successful;
   bool warning;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      operation_id =
         0;

      result =
         FTS_OPTIMIZATION_RESULT_NONE;

      operation_time =
         0;

      requested_count =
         0;

      accepted_count =
         0;

      rejected_count =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      successful =
         false;

      warning =
         false;

      capital_safety_veto =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization operation result is not marked valid.";

         return(false);
        }

      if(operation_id == 0 ||
         operation_time <= 0)
        {
         validation_error =
            "Optimization operation identity is invalid.";

         return(false);
        }

      if(result <=
            FTS_OPTIMIZATION_RESULT_NONE ||
         result >
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR)
        {
         validation_error =
            "Optimization operation result classification is invalid.";

         return(false);
        }

      if(requested_count < 0 ||
         accepted_count < 0 ||
         rejected_count < 0 ||
         accepted_count+
            rejected_count >
            requested_count)
        {
         validation_error =
            "Optimization operation counts are inconsistent.";

         return(false);
        }

      if(successful &&
         !completed)
        {
         validation_error =
            "Successful Optimization operation is incomplete.";

         return(false);
        }

      if(capital_safety_veto &&
         result !=
            FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO)
        {
         validation_error =
            "Optimization operation veto result is inconsistent.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Parameter registry statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSOptimizationRegistryStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong registration_attempts;
   ulong successful_registrations;
   ulong failed_registrations;

   ulong duplicate_id_rejections;
   ulong duplicate_key_rejections;
   ulong invalid_definition_rejections;
   ulong capacity_rejections;

   ulong lookup_requests;
   ulong successful_lookups;
   ulong failed_lookups;

   ulong copy_requests;
   ulong successful_copies;
   ulong failed_copies;

   ulong clear_operations;

   datetime initialization_time;
   datetime latest_registration_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      registration_attempts =
         0;

      successful_registrations =
         0;

      failed_registrations =
         0;

      duplicate_id_rejections =
         0;

      duplicate_key_rejections =
         0;

      invalid_definition_rejections =
         0;

      capacity_rejections =
         0;

      lookup_requests =
         0;

      successful_lookups =
         0;

      failed_lookups =
         0;

      copy_requests =
         0;

      successful_copies =
         0;

      failed_copies =
         0;

      clear_operations =
         0;

      initialization_time =
         0;

      latest_registration_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Candidate generator statistics.                                  |
//+------------------------------------------------------------------+
struct SFTSOptimizationGeneratorStatistics
  {
   ulong generation_attempts;
   ulong successful_generations;
   ulong failed_generations;

   ulong explicit_candidates_generated;
   ulong grid_candidates_generated;
   ulong random_candidates_generated;
   ulong hybrid_candidates_generated;

   ulong duplicate_candidates_rejected;
   ulong capacity_rejections;
   ulong normalization_failures;
   ulong fingerprint_failures;

   ulong deterministic_sequences_created;

   ulong cumulative_generation_microseconds;
   ulong maximum_generation_microseconds;

   datetime latest_generation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      generation_attempts =
         0;

      successful_generations =
         0;

      failed_generations =
         0;

      explicit_candidates_generated =
         0;

      grid_candidates_generated =
         0;

      random_candidates_generated =
         0;

      hybrid_candidates_generated =
         0;

      duplicate_candidates_rejected =
         0;

      capacity_rejections =
         0;

      normalization_failures =
         0;

      fingerprint_failures =
         0;

      deterministic_sequences_created =
         0;

      cumulative_generation_microseconds =
         0;

      maximum_generation_microseconds =
         0;

      latest_generation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Constraint validator statistics.                                 |
//+------------------------------------------------------------------+
struct SFTSOptimizationValidatorStatistics
  {
   ulong validation_attempts;
   ulong successful_validations;
   ulong warning_validations;
   ulong rejected_validations;
   ulong failed_validations;

   ulong parameter_findings;
   ulong bounds_findings;
   ulong step_findings;
   ulong cross_parameter_findings;
   ulong risk_findings;
   ulong capital_safety_vetoes;

   ulong findings_created;

   ulong cumulative_validation_microseconds;
   ulong maximum_validation_microseconds;

   datetime latest_validation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      validation_attempts =
         0;

      successful_validations =
         0;

      warning_validations =
         0;

      rejected_validations =
         0;

      failed_validations =
         0;

      parameter_findings =
         0;

      bounds_findings =
         0;

      step_findings =
         0;

      cross_parameter_findings =
         0;

      risk_findings =
         0;

      capital_safety_vetoes =
         0;

      findings_created =
         0;

      cumulative_validation_microseconds =
         0;

      maximum_validation_microseconds =
         0;

      latest_validation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Fitness evaluator statistics.                                    |
//+------------------------------------------------------------------+
struct SFTSOptimizationEvaluatorStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong warning_evaluations;
   ulong rejected_evaluations;
   ulong failed_evaluations;

   ulong insufficient_data_rejections;
   ulong drawdown_rejections;
   ulong risk_veto_rejections;
   ulong execution_rejections;
   ulong recovery_rejections;

   ulong in_sample_evaluations;
   ulong out_of_sample_evaluations;
   ulong forward_test_evaluations;
   ulong walk_forward_evaluations;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime latest_evaluation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      warning_evaluations =
         0;

      rejected_evaluations =
         0;

      failed_evaluations =
         0;

      insufficient_data_rejections =
         0;

      drawdown_rejections =
         0;

      risk_veto_rejections =
         0;

      execution_rejections =
         0;

      recovery_rejections =
         0;

      in_sample_evaluations =
         0;

      out_of_sample_evaluations =
         0;

      forward_test_evaluations =
         0;

      walk_forward_evaluations =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      latest_evaluation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Ranking statistics.                                              |
//+------------------------------------------------------------------+
struct SFTSOptimizationRankingStatistics
  {
   ulong ranking_attempts;
   ulong successful_rankings;
   ulong empty_rankings;
   ulong failed_rankings;

   ulong candidates_received;
   ulong candidates_ranked;
   ulong candidates_excluded;

   ulong score_tie_breaks;
   ulong drawdown_tie_breaks;
   ulong expectancy_tie_breaks;
   ulong sample_tie_breaks;
   ulong candidate_id_tie_breaks;

   ulong recommendation_attempts;
   ulong successful_recommendations;
   ulong failed_recommendations;

   ulong cumulative_ranking_microseconds;
   ulong maximum_ranking_microseconds;

   datetime latest_ranking_time;
   datetime latest_recommendation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      ranking_attempts =
         0;

      successful_rankings =
         0;

      empty_rankings =
         0;

      failed_rankings =
         0;

      candidates_received =
         0;

      candidates_ranked =
         0;

      candidates_excluded =
         0;

      score_tie_breaks =
         0;

      drawdown_tie_breaks =
         0;

      expectancy_tie_breaks =
         0;

      sample_tie_breaks =
         0;

      candidate_id_tie_breaks =
         0;

      recommendation_attempts =
         0;

      successful_recommendations =
         0;

      failed_recommendations =
         0;

      cumulative_ranking_microseconds =
         0;

      maximum_ranking_microseconds =
         0;

      latest_ranking_time =
         0;

      latest_recommendation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Top-level Optimization Engine statistics.                        |
//+------------------------------------------------------------------+
struct SFTSOptimizationEngineStatistics
  {
   ulong configuration_attempts;
   ulong successful_configurations;
   ulong failed_configurations;

   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong start_attempts;
   ulong successful_starts;
   ulong failed_starts;

   ulong stop_attempts;
   ulong successful_stops;
   ulong failed_stops;

   ulong parameters_registered;
   ulong candidates_generated;
   ulong candidates_rejected;
   ulong candidates_evaluated;
   ulong candidates_ranked;
   ulong recommendations_created;

   ulong capital_safety_vetoes;
   ulong insufficient_data_rejections;
   ulong excessive_drawdown_rejections;

   ulong clear_operations;
   ulong reset_operations;
   ulong shutdown_operations;

   ulong internal_failures;
   ulong validation_failures;

   datetime configuration_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_candidate_time;
   datetime latest_evaluation_time;
   datetime latest_ranking_time;
   datetime latest_recommendation_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      configuration_attempts =
         0;

      successful_configurations =
         0;

      failed_configurations =
         0;

      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      start_attempts =
         0;

      successful_starts =
         0;

      failed_starts =
         0;

      stop_attempts =
         0;

      successful_stops =
         0;

      failed_stops =
         0;

      parameters_registered =
         0;

      candidates_generated =
         0;

      candidates_rejected =
         0;

      candidates_evaluated =
         0;

      candidates_ranked =
         0;

      recommendations_created =
         0;

      capital_safety_vetoes =
         0;

      insufficient_data_rejections =
         0;

      excessive_drawdown_rejections =
         0;

      clear_operations =
         0;

      reset_operations =
         0;

      shutdown_operations =
         0;

      internal_failures =
         0;

      validation_failures =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_start_time =
         0;

      latest_stop_time =
         0;

      latest_candidate_time =
         0;

      latest_evaluation_time =
         0;

      latest_ranking_time =
         0;

      latest_recommendation_time =
         0;

      latest_failure_time =
         0;

      latest_shutdown_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate configuration wrapper.                                  |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationConfig(
   SFTSOptimizationConfig &configuration,
   string                 &error_message)
  {
   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate parameter-definition wrapper.                           |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationParameterDefinition(
   SFTSOptimizationParameterDefinition &definition,
   string                              &error_message)
  {
   return(
      definition.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate parameter-value wrapper.                                |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationParameterValue(
   SFTSOptimizationParameterValue &value,
   string                         &error_message)
  {
   return(
      value.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate candidate wrapper.                                      |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationCandidate(
   SFTSOptimizationCandidate &candidate,
   string                    &error_message)
  {
   return(
      candidate.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate finding wrapper.                                        |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationConstraintFinding(
   SFTSOptimizationConstraintFinding &finding,
   string                            &error_message)
  {
   return(
      finding.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate evaluation wrapper.                                     |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationEvaluationPackage(
   SFTSOptimizationEvaluationPackage &evaluation,
   string                            &error_message)
  {
   return(
      evaluation.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate fitness wrapper.                                        |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationFitness(
   SFTSOptimizationFitness &fitness,
   string                  &error_message)
  {
   return(
      fitness.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate ranked-candidate wrapper.                               |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationRankedCandidate(
   SFTSOptimizationRankedCandidate &candidate,
   string                          &error_message)
  {
   return(
      candidate.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate recommendation wrapper.                                |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationRecommendation(
   SFTSOptimizationRecommendation &recommendation,
   string                         &error_message)
  {
   return(
      recommendation.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate value against one definition.                           |
//+------------------------------------------------------------------+
bool FTSOptimizationValidateValueAgainstDefinition(
   SFTSOptimizationParameterValue      &value,
   SFTSOptimizationParameterDefinition &definition,
   const double                         tolerance,
   string                              &error_message)
  {
   error_message =
      "";

   string definition_error =
      "";

   if(!definition.Validate(
         definition_error))
     {
      error_message =
         definition_error;

      return(false);
     }

   if(value.parameter_id !=
         definition.parameter_id ||
      value.parameter_key !=
         definition.parameter_key ||
      value.parameter_type !=
         definition.parameter_type)
     {
      error_message =
         "Optimization parameter value does not match its definition.";

      return(false);
     }

   value.within_bounds =
      false;

   value.step_aligned =
      false;

   switch(definition.parameter_type)
     {
      case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
        {
         value.within_bounds =
            value.numeric_value >=
               definition.minimum_numeric_value-
               tolerance &&
            value.numeric_value <=
               definition.maximum_numeric_value+
               tolerance;

         value.step_aligned =
            !definition.requires_step_alignment ||
            FTSOptimizationIsStepAligned(
               value.numeric_value,
               definition.minimum_numeric_value,
               definition.step_numeric_value,
               tolerance);

         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_INTEGER:
        {
         value.within_bounds =
            value.integer_value >=
               definition.minimum_integer_value &&
            value.integer_value <=
               definition.maximum_integer_value;

         value.step_aligned =
            !definition.requires_step_alignment ||
            ((value.integer_value-
              definition.minimum_integer_value)%
             definition.step_integer_value == 0);

         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
        {
         value.within_bounds =
            true;

         value.step_aligned =
            true;

         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_ENUM:
        {
         value.within_bounds =
            value.enum_value >=
               definition.minimum_enum_value &&
            value.enum_value <=
               definition.maximum_enum_value;

         value.step_aligned =
            true;

         break;
        }

      default:
         error_message =
            "Unsupported Optimization parameter type.";

         return(false);
     }

   if(!value.within_bounds)
     {
      error_message =
         "Optimization parameter value is outside its definition bounds.";

      return(false);
     }

   if(!value.step_aligned)
     {
      error_message =
         "Optimization parameter value is not step aligned.";

      return(false);
     }

   value.normalized =
      true;

   value.valid =
      true;

   value.error_message =
      "";

   return(
      value.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Normalize one value to its definition.                           |
//+------------------------------------------------------------------+
bool FTSOptimizationNormalizeParameterValue(
   SFTSOptimizationParameterValue      &value,
   SFTSOptimizationParameterDefinition &definition,
   const double                         tolerance,
   string                              &error_message)
  {
   error_message =
      "";

   string definition_error =
      "";

   if(!definition.Validate(
         definition_error))
     {
      error_message =
         definition_error;

      return(false);
     }

   value.parameter_id =
      definition.parameter_id;

   value.parameter_key =
      definition.parameter_key;

   value.parameter_type =
      definition.parameter_type;

   switch(definition.parameter_type)
     {
      case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
        {
         value.numeric_value =
            FTSOptimizationRoundToStep(
               value.numeric_value,
               definition.minimum_numeric_value,
               definition.maximum_numeric_value,
               definition.step_numeric_value);

         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_INTEGER:
        {
         long bounded_value =
            value.integer_value;

         if(bounded_value <
            definition.minimum_integer_value)
            bounded_value =
               definition.minimum_integer_value;

         if(bounded_value >
            definition.maximum_integer_value)
            bounded_value =
               definition.maximum_integer_value;

         const double step_index =
            MathRound(
               FTSOptimizationSafeDivide(
                  (double)(bounded_value-
                           definition.minimum_integer_value),
                  (double)definition.step_integer_value));

         long normalized_value =
            definition.minimum_integer_value+
            (long)step_index*
            definition.step_integer_value;

         if(normalized_value <
            definition.minimum_integer_value)
            normalized_value =
               definition.minimum_integer_value;

         if(normalized_value >
            definition.maximum_integer_value)
            normalized_value =
               definition.maximum_integer_value;

         value.integer_value =
            normalized_value;

         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
        {
         break;
        }

      case FTS_OPTIMIZATION_PARAMETER_ENUM:
        {
         if(value.enum_value <
            definition.minimum_enum_value)
            value.enum_value =
               definition.minimum_enum_value;

         if(value.enum_value >
            definition.maximum_enum_value)
            value.enum_value =
               definition.maximum_enum_value;

         break;
        }

      default:
         error_message =
            "Unsupported Optimization parameter type.";

         return(false);
     }

   value.normalized =
      true;

   return(
      FTSOptimizationValidateValueAgainstDefinition(
         value,
         definition,
         tolerance,
         error_message));
  }

//+------------------------------------------------------------------+
//| Sort parameter values canonically by parameter ID.               |
//+------------------------------------------------------------------+
void FTSOptimizationSortParameterValues(
   SFTSOptimizationParameterValue &values[],
   const int                       value_count)
  {
   if(value_count <= 1)
      return;

   for(int first = 0;
       first < value_count-1;
       first++)
     {
      for(int second = first+1;
          second < value_count;
          second++)
        {
         bool swap_required =
            false;

         if(values[second].parameter_id <
            values[first].parameter_id)
            swap_required =
               true;
         else
         if(values[second].parameter_id ==
               values[first].parameter_id &&
            values[second].parameter_key <
               values[first].parameter_key)
            swap_required =
               true;

         if(swap_required)
           {
            SFTSOptimizationParameterValue temporary =
               values[first];

            values[first] =
               values[second];

            values[second] =
               temporary;
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Build canonical candidate fingerprint.                           |
//+------------------------------------------------------------------+
bool FTSOptimizationBuildCandidateFingerprint(
   SFTSOptimizationParameterValue &values[],
   const int                       value_count,
   string                         &fingerprint,
   string                         &error_message)
  {
   fingerprint =
      "";

   error_message =
      "";

   if(value_count <= 0 ||
      value_count >
         ArraySize(values))
     {
      error_message =
         "Optimization fingerprint value count is invalid.";

      return(false);
     }

   SFTSOptimizationParameterValue canonical_values[];

   ArrayFree(
      canonical_values);

   if(ArrayResize(
         canonical_values,
         value_count) !=
      value_count)
     {
      error_message =
         "Unable to allocate Optimization fingerprint values.";

      return(false);
     }

   for(int index = 0;
       index < value_count;
       index++)
     {
      string value_error =
         "";

      if(!values[index].Validate(
            value_error))
        {
         ArrayFree(
            canonical_values);

         error_message =
            "Cannot fingerprint invalid Optimization value: "+
            value_error;

         return(false);
        }

      canonical_values[index] =
         values[index];
     }

   FTSOptimizationSortParameterValues(
      canonical_values,
      value_count);

   string canonical_text =
      FTS_OPTIMIZATION_FINGERPRINT_PREFIX;

   for(int index = 0;
       index < value_count;
       index++)
     {
      canonical_text +=
         "|"+
         StringFormat(
            "%I64u",
            canonical_values[index].parameter_id)+
         ":"+
         canonical_values[index].parameter_key+
         ":"+
         FTSOptimizationParameterTypeToString(
            canonical_values[index].parameter_type)+
         ":"+
         canonical_values[index].CanonicalValue();
     }

   const ulong hash =
      FTSOptimizationHashString(
         canonical_text);

   fingerprint =
      StringFormat(
         "%s-%I64u-%d",
         FTS_OPTIMIZATION_FINGERPRINT_PREFIX,
         hash,
         value_count);

   ArrayFree(
      canonical_values);

   if(StringLen(fingerprint) == 0)
     {
      error_message =
         "Optimization candidate fingerprint generation failed.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Compare two evaluated candidates deterministically.              |
//+------------------------------------------------------------------+
ENUM_FTS_OPTIMIZATION_COMPARISON_RESULT
FTSOptimizationCompareCandidates(
   SFTSOptimizationCandidate &first,
   SFTSOptimizationCandidate &second,
   const double               tolerance =
      FTS_OPTIMIZATION_DEFAULT_TOLERANCE)
  {
   if(first.fitness.normalized_score >
      second.fitness.normalized_score+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER);

   if(second.fitness.normalized_score >
      first.fitness.normalized_score+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER);

   if(first.fitness.observed_drawdown_percent+
         tolerance <
      second.fitness.observed_drawdown_percent)
      return(
         FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER);

   if(second.fitness.observed_drawdown_percent+
         tolerance <
      first.fitness.observed_drawdown_percent)
      return(
         FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER);

   if(first.fitness.observed_expectancy >
      second.fitness.observed_expectancy+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER);

   if(second.fitness.observed_expectancy >
      first.fitness.observed_expectancy+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER);

   if(first.fitness.sample_sufficiency_score >
      second.fitness.sample_sufficiency_score+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER);

   if(second.fitness.sample_sufficiency_score >
      first.fitness.sample_sufficiency_score+
      tolerance)
      return(
         FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER);

   if(first.candidate_id <
      second.candidate_id)
      return(
         FTS_OPTIMIZATION_COMPARISON_FIRST_BETTER);

   if(second.candidate_id <
      first.candidate_id)
      return(
         FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER);

   return(
      FTS_OPTIMIZATION_COMPARISON_EQUAL);
  }

//+------------------------------------------------------------------+
//| Validate registry statistics.                                    |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationRegistryStatistics(
   SFTSOptimizationRegistryStatistics &statistics,
   string                             &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Optimization Registry initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_registrations+
      statistics.failed_registrations >
      statistics.registration_attempts)
     {
      error_message =
         "Optimization Registry registration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_lookups+
      statistics.failed_lookups >
      statistics.lookup_requests)
     {
      error_message =
         "Optimization Registry lookup outcomes exceed requests.";

      return(false);
     }

   if(statistics.successful_copies+
      statistics.failed_copies >
      statistics.copy_requests)
     {
      error_message =
         "Optimization Registry copy outcomes exceed requests.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate generator statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationGeneratorStatistics(
   SFTSOptimizationGeneratorStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_generations+
      statistics.failed_generations >
      statistics.generation_attempts)
     {
      error_message =
         "Optimization Generator outcomes exceed attempts.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate validator statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationValidatorStatistics(
   SFTSOptimizationValidatorStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_validations+
      statistics.rejected_validations+
      statistics.failed_validations >
      statistics.validation_attempts)
     {
      error_message =
         "Optimization Validator outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_validations >
      statistics.successful_validations)
     {
      error_message =
         "Optimization warning validations exceed successful validations.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate evaluator statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationEvaluatorStatistics(
   SFTSOptimizationEvaluatorStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.rejected_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         "Optimization Evaluator outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_evaluations >
      statistics.successful_evaluations)
     {
      error_message =
         "Optimization warning evaluations exceed successful evaluations.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate ranking statistics.                                     |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationRankingStatistics(
   SFTSOptimizationRankingStatistics &statistics,
   string                            &error_message)
  {
   error_message =
      "";

   if(statistics.successful_rankings+
      statistics.failed_rankings >
      statistics.ranking_attempts)
     {
      error_message =
         "Optimization Ranking outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_recommendations+
      statistics.failed_recommendations >
      statistics.recommendation_attempts)
     {
      error_message =
         "Optimization Recommendation outcomes exceed attempts.";

      return(false);
     }

   if(statistics.candidates_ranked+
      statistics.candidates_excluded >
      statistics.candidates_received)
     {
      error_message =
         "Optimization Ranking candidate outcomes exceed received count.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Engine statistics.                                      |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationEngineStatistics(
   SFTSOptimizationEngineStatistics &statistics,
   string                           &error_message)
  {
   error_message =
      "";

   if(statistics.successful_configurations+
      statistics.failed_configurations >
      statistics.configuration_attempts)
     {
      error_message =
         "Optimization Engine configuration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Optimization Engine initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_starts+
      statistics.failed_starts >
      statistics.start_attempts)
     {
      error_message =
         "Optimization Engine Start outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_stops+
      statistics.failed_stops >
      statistics.stop_attempts)
     {
      error_message =
         "Optimization Engine Stop outcomes exceed attempts.";

      return(false);
     }

   return(true);
  }
  
//+------------------------------------------------------------------+
//| Phase 24 Part 3 - Optimization Parameter Registry                |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Optimization Parameter Registry.                                 |
//+------------------------------------------------------------------+
class CFTSOptimizationParameterRegistry
  {
private:
   SFTSOptimizationConfig m_config;

   SFTSOptimizationParameterDefinition m_definitions[];

   SFTSOptimizationRegistryStatistics m_statistics;

   ulong m_next_operation_id;

   datetime m_initialization_time;
   datetime m_latest_registration_time;
   datetime m_latest_clear_time;
   datetime m_latest_shutdown_time;

   bool m_initialized;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record registry failure.                                        |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Generate next operation ID.                                     |
   //+------------------------------------------------------------------+
   bool ResolveOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id =
         0;

      error_message =
         "";

      if(m_next_operation_id == 0)
        {
         error_message =
            "Optimization Registry operation identifier overflow.";

         return(false);
        }

      operation_id =
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve definition index by ID without statistics mutation.     |
   //+------------------------------------------------------------------+
   int FindIndexByIdInternal(
      const ulong parameter_id)
     {
      if(parameter_id == 0)
         return(-1);

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int index = 0;
          index < definition_count;
          index++)
        {
         if(m_definitions[index].parameter_id ==
            parameter_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Resolve definition index by key without statistics mutation.    |
   //+------------------------------------------------------------------+
   int FindIndexByKeyInternal(
      const string parameter_key)
     {
      if(StringLen(parameter_key) == 0)
         return(-1);

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int index = 0;
          index < definition_count;
          index++)
        {
         if(m_definitions[index].parameter_key ==
            parameter_key)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Validate one definition against Registry policy.                |
   //+------------------------------------------------------------------+
   bool ValidateDefinitionForRegistration(
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      error_message =
         "";

      string validation_error =
         "";

      if(!definition.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      if(definition.live_application_allowed)
        {
         error_message =
            "Optimization Registry rejects definitions permitting live application.";

         return(false);
        }

      if(definition.risk_sensitive &&
         definition.live_application_allowed)
        {
         error_message =
            "Risk-sensitive Optimization parameter cannot permit live application.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Check duplicates against canonical Registry.                    |
   //+------------------------------------------------------------------+
   bool CheckCanonicalDuplicates(
      SFTSOptimizationParameterDefinition &definition,
      bool                                &duplicate_id,
      bool                                &duplicate_key,
      string                              &error_message)
     {
      duplicate_id =
         false;

      duplicate_key =
         false;

      error_message =
         "";

      duplicate_id =
         FindIndexByIdInternal(
            definition.parameter_id) >= 0;

      duplicate_key =
         FindIndexByKeyInternal(
            definition.parameter_key) >= 0;

      if(duplicate_id)
        {
         error_message =
            StringFormat(
               "Optimization parameter ID %I64u is already registered.",
               definition.parameter_id);

         return(false);
        }

      if(duplicate_key)
        {
         error_message =
            "Optimization parameter key '"+definition.parameter_key+
            "' is already registered.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build successful operation result.                              |
   //+------------------------------------------------------------------+
   void BuildSuccessOperationResult(
      const ulong operation_id,
      const int requested_count,
      const int accepted_count,
      const string message,
      const ulong elapsed_microseconds,
      SFTSOptimizationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         FTS_OPTIMIZATION_RESULT_COMPLETED;

      operation_result.operation_time =
         FTSOptimizationSafeCurrentTime();

      operation_result.requested_count =
         requested_count;

      operation_result.accepted_count =
         accepted_count;

      operation_result.rejected_count =
         requested_count-
         accepted_count;

      operation_result.elapsed_microseconds =
         elapsed_microseconds;

      operation_result.completed =
         true;

      operation_result.successful =
         true;

      operation_result.warning =
         false;

      operation_result.capital_safety_veto =
         false;

      operation_result.valid =
         true;

      operation_result.message =
         message;

      operation_result.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build failed operation result.                                  |
   //+------------------------------------------------------------------+
   void BuildFailureOperationResult(
      const ulong operation_id,
      const ENUM_FTS_OPTIMIZATION_RESULT result_code,
      const int requested_count,
      const int accepted_count,
      const string error_message,
      const ulong elapsed_microseconds,
      SFTSOptimizationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         result_code;

      operation_result.operation_time =
         FTSOptimizationSafeCurrentTime();

      operation_result.requested_count =
         requested_count;

      operation_result.accepted_count =
         accepted_count;

      operation_result.rejected_count =
         requested_count-
         accepted_count;

      operation_result.elapsed_microseconds =
         elapsed_microseconds;

      operation_result.completed =
         true;

      operation_result.successful =
         false;

      operation_result.warning =
         false;

      operation_result.capital_safety_veto =
         result_code ==
         FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO;

      operation_result.valid =
         true;

      operation_result.message =
         "Optimization Registry operation failed.";

      operation_result.error_message =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds safely.                            |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationParameterRegistry()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_definitions);

      m_statistics.Reset();

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_registration_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Initialize Registry.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is already initialized.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Optimization Registry initialization time.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_definitions);

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_next_operation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_registration_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         true;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one parameter definition.                              |
   //+------------------------------------------------------------------+
   bool RegisterParameter(
      SFTSOptimizationParameterDefinition &definition,
      SFTSOptimizationOperationResult      &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.registration_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_registrations++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!ValidateDefinitionForRegistration(
            definition,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_registrations++;

         m_statistics.invalid_definition_rejections++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const int current_count =
         ArraySize(
            m_definitions);

      if(current_count >=
         m_config.maximum_parameters)
        {
         error_message =
            "Optimization Parameter Registry capacity has been reached.";

         m_statistics.failed_registrations++;

         m_statistics.capacity_rejections++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      bool duplicate_id =
         false;

      bool duplicate_key =
         false;

      if(!CheckCanonicalDuplicates(
            definition,
            duplicate_id,
            duplicate_key,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_registrations++;

         if(duplicate_id)
            m_statistics.duplicate_id_rejections++;

         if(duplicate_key)
            m_statistics.duplicate_key_rejections++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const int new_count =
         current_count+
         1;

      if(ArrayResize(
            m_definitions,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Optimization Parameter Registry storage.";

         m_statistics.failed_registrations++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      m_definitions[current_count] =
         definition;

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_latest_registration_time =
         current_time;

      m_statistics.successful_registrations++;

      m_statistics.latest_registration_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         1,
         1,
         "Optimization parameter registered successfully.",
         elapsed,
         operation_result);

      string operation_error =
         "";

      if(!operation_result.Validate(
            operation_error))
        {
         error_message =
            operation_error;

         m_statistics.failed_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register multiple parameter definitions transactionally.        |
   //+------------------------------------------------------------------+
   bool RegisterParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      const int                            definition_count,
      SFTSOptimizationOperationResult     &operation_result,
      string                              &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.registration_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_registrations++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            MathMax(0,definition_count),
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(definition_count <= 0 ||
         definition_count >
            ArraySize(definitions))
        {
         error_message =
            "Optimization parameter batch count is invalid.";

         m_statistics.failed_registrations++;

         m_statistics.invalid_definition_rejections++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            MathMax(0,definition_count),
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const int current_count =
         ArraySize(
            m_definitions);

      if(current_count+
            definition_count >
         m_config.maximum_parameters)
        {
         error_message =
            "Optimization parameter batch exceeds Registry capacity.";

         m_statistics.failed_registrations++;

         m_statistics.capacity_rejections++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            definition_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      for(int first = 0;
          first < definition_count;
          first++)
        {
         string validation_error =
            "";

         if(!ValidateDefinitionForRegistration(
               definitions[first],
               validation_error))
           {
            error_message =
               StringFormat(
                  "Optimization parameter batch item %d is invalid: ",
                  first)+
               validation_error;

            m_statistics.failed_registrations++;

            m_statistics.invalid_definition_rejections++;

            const ulong elapsed =
               ResolveElapsedMicroseconds(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
               definition_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         bool duplicate_id =
            false;

         bool duplicate_key =
            false;

         if(!CheckCanonicalDuplicates(
               definitions[first],
               duplicate_id,
               duplicate_key,
               validation_error))
           {
            error_message =
               StringFormat(
                  "Optimization parameter batch item %d conflicts with Registry: ",
                  first)+
               validation_error;

            m_statistics.failed_registrations++;

            if(duplicate_id)
               m_statistics.duplicate_id_rejections++;

            if(duplicate_key)
               m_statistics.duplicate_key_rejections++;

            const ulong elapsed =
               ResolveElapsedMicroseconds(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
               definition_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         for(int second = first+1;
             second < definition_count;
             second++)
           {
            if(definitions[first].parameter_id ==
               definitions[second].parameter_id)
              {
               error_message =
                  StringFormat(
                     "Optimization parameter batch contains duplicate ID %I64u.",
                     definitions[first].parameter_id);

               m_statistics.failed_registrations++;

               m_statistics.duplicate_id_rejections++;

               const ulong elapsed =
                  ResolveElapsedMicroseconds(
                     start_microseconds);

               BuildFailureOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
                  definition_count,
                  0,
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }

            if(definitions[first].parameter_key ==
               definitions[second].parameter_key)
              {
               error_message =
                  "Optimization parameter batch contains duplicate key '"+
                  definitions[first].parameter_key+
                  "'.";

               m_statistics.failed_registrations++;

               m_statistics.duplicate_key_rejections++;

               const ulong elapsed =
                  ResolveElapsedMicroseconds(
                     start_microseconds);

               BuildFailureOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
                  definition_count,
                  0,
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }
           }
        }

      const int new_count =
         current_count+
         definition_count;

      if(ArrayResize(
            m_definitions,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to allocate Optimization parameter batch storage.";

         m_statistics.failed_registrations++;

         const ulong elapsed =
            ResolveElapsedMicroseconds(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            definition_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      for(int index = 0;
          index < definition_count;
          index++)
        {
         m_definitions[current_count+index] =
            definitions[index];
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_latest_registration_time =
         current_time;

      m_statistics.successful_registrations++;

      m_statistics.latest_registration_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         definition_count,
         definition_count,
         StringFormat(
            "%d Optimization parameters registered transactionally.",
            definition_count),
         elapsed,
         operation_result);

      string operation_error =
         "";

      if(!operation_result.Validate(
            operation_error))
        {
         error_message =
            operation_error;

         m_statistics.failed_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Get parameter by ID.                                            |
   //+------------------------------------------------------------------+
   bool GetParameterById(
      const ulong parameter_id,
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      definition.Reset();

      error_message =
         "";

      m_statistics.lookup_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int index =
         FindIndexByIdInternal(
            parameter_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "Optimization parameter ID %I64u is not registered.",
               parameter_id);

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      definition =
         m_definitions[index];

      m_statistics.successful_lookups++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Get parameter by key.                                           |
   //+------------------------------------------------------------------+
   bool GetParameterByKey(
      const string parameter_key,
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      definition.Reset();

      error_message =
         "";

      m_statistics.lookup_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int index =
         FindIndexByKeyInternal(
            parameter_key);

      if(index < 0)
        {
         error_message =
            "Optimization parameter key '"+parameter_key+
            "' is not registered.";

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      definition =
         m_definitions[index];

      m_statistics.successful_lookups++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Get parameter by registration index.                            |
   //+------------------------------------------------------------------+
   bool GetParameterByIndex(
      const int index,
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      definition.Reset();

      error_message =
         "";

      m_statistics.lookup_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int definition_count =
         ArraySize(
            m_definitions);

      if(index < 0 ||
         index >=
            definition_count)
        {
         error_message =
            "Optimization parameter Registry index is out of range.";

         m_statistics.failed_lookups++;

         RecordFailure(
            error_message);

         return(false);
        }

      definition =
         m_definitions[index];

      m_statistics.successful_lookups++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all registered parameters.                                 |
   //+------------------------------------------------------------------+
   bool CopyParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      int                                 &copied_count,
      string                              &error_message)
     {
      ArrayFree(
         definitions);

      copied_count =
         0;

      error_message =
         "";

      m_statistics.copy_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int definition_count =
         ArraySize(
            m_definitions);

      if(definition_count == 0)
        {
         m_statistics.successful_copies++;

         return(true);
        }

      if(ArrayResize(
            definitions,
            definition_count) !=
         definition_count)
        {
         error_message =
            "Unable to allocate Optimization parameter copy.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      for(int index = 0;
          index < definition_count;
          index++)
        {
         definitions[index] =
            m_definitions[index];
        }

      copied_count =
         definition_count;

      m_statistics.successful_copies++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy enabled parameters only.                                   |
   //+------------------------------------------------------------------+
   bool CopyEnabledParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      int                                 &copied_count,
      string                              &error_message)
     {
      ArrayFree(
         definitions);

      copied_count =
         0;

      error_message =
         "";

      m_statistics.copy_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int enabled_count =
         EnabledParameterCount();

      if(enabled_count == 0)
        {
         m_statistics.successful_copies++;

         return(true);
        }

      if(ArrayResize(
            definitions,
            enabled_count) !=
         enabled_count)
        {
         error_message =
            "Unable to allocate enabled Optimization parameter copy.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      int destination_index =
         0;

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int source_index = 0;
          source_index < definition_count;
          source_index++)
        {
         if(!m_definitions[source_index].enabled)
            continue;

         definitions[destination_index] =
            m_definitions[source_index];

         destination_index++;
        }

      copied_count =
         destination_index;

      m_statistics.successful_copies++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy risk-sensitive parameters only.                            |
   //+------------------------------------------------------------------+
   bool CopyRiskSensitiveParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      int                                 &copied_count,
      string                              &error_message)
     {
      ArrayFree(
         definitions);

      copied_count =
         0;

      error_message =
         "";

      m_statistics.copy_requests++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      const int risk_sensitive_count =
         RiskSensitiveParameterCount();

      if(risk_sensitive_count == 0)
        {
         m_statistics.successful_copies++;

         return(true);
        }

      if(ArrayResize(
            definitions,
            risk_sensitive_count) !=
         risk_sensitive_count)
        {
         error_message =
            "Unable to allocate risk-sensitive Optimization parameter copy.";

         m_statistics.failed_copies++;

         RecordFailure(
            error_message);

         return(false);
        }

      int destination_index =
         0;

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int source_index = 0;
          source_index < definition_count;
          source_index++)
        {
         if(!m_definitions[source_index].risk_sensitive)
            continue;

         definitions[destination_index] =
            m_definitions[source_index];

         destination_index++;
        }

      copied_count =
         destination_index;

      m_statistics.successful_copies++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query parameter ID existence.                                   |
   //+------------------------------------------------------------------+
   bool HasParameterId(
      const ulong parameter_id)
     {
      if(!m_initialized)
         return(false);

      return(
         FindIndexByIdInternal(
            parameter_id) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Query parameter-key existence.                                  |
   //+------------------------------------------------------------------+
   bool HasParameterKey(
      const string parameter_key)
     {
      if(!m_initialized)
         return(false);

      return(
         FindIndexByKeyInternal(
            parameter_key) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return total registered definitions.                            |
   //+------------------------------------------------------------------+
   int ParameterCount()
     {
      if(!m_initialized)
         return(0);

      return(
         ArraySize(
            m_definitions));
     }

   //+------------------------------------------------------------------+
   //| Count enabled parameters.                                       |
   //+------------------------------------------------------------------+
   int EnabledParameterCount()
     {
      if(!m_initialized)
         return(0);

      int enabled_count =
         0;

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int index = 0;
          index < definition_count;
          index++)
        {
         if(m_definitions[index].enabled)
            enabled_count++;
        }

      return(enabled_count);
     }

   //+------------------------------------------------------------------+
   //| Count risk-sensitive parameters.                                |
   //+------------------------------------------------------------------+
   int RiskSensitiveParameterCount()
     {
      if(!m_initialized)
         return(0);

      int risk_sensitive_count =
         0;

      const int definition_count =
         ArraySize(
            m_definitions);

      for(int index = 0;
          index < definition_count;
          index++)
        {
         if(m_definitions[index].risk_sensitive)
            risk_sensitive_count++;
        }

      return(risk_sensitive_count);
     }

   //+------------------------------------------------------------------+
   //| Return configured Registry capacity.                            |
   //+------------------------------------------------------------------+
   int Capacity()
     {
      if(!m_initialized)
         return(0);

      return(
         m_config.maximum_parameters);
     }

   //+------------------------------------------------------------------+
   //| Return remaining capacity.                                      |
   //+------------------------------------------------------------------+
   int RemainingCapacity()
     {
      if(!m_initialized)
         return(0);

      return(
         MathMax(
            0,
            m_config.maximum_parameters-
            ArraySize(m_definitions)));
     }

   //+------------------------------------------------------------------+
   //| Return Registry statistics.                                     |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSOptimizationRegistryStatistics &statistics,
      string                             &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationRegistryStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear registered definitions.                                   |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_definitions);

      m_latest_registration_time =
         0;

      m_latest_clear_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.clear_operations++;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Registry.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_definitions);

      m_config.SetDefaults();

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.Reset();

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_registration_time =
         0;

      m_latest_clear_time =
         0;

      m_initialized =
         false;

      m_last_error =
         "";
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 24 Part 4 - Candidate Generation and Duplicate Detection   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Candidate Generator.                                             |
//+------------------------------------------------------------------+
class CFTSOptimizationCandidateGenerator
  {
private:
   SFTSOptimizationConfig m_config;

   SFTSOptimizationCandidate m_candidates[];

   SFTSOptimizationGeneratorStatistics m_statistics;

   ulong m_next_candidate_id;
   ulong m_next_generation_index;
   ulong m_next_operation_id;

   ulong m_random_state;

   datetime m_initialization_time;
   datetime m_latest_generation_time;
   datetime m_latest_clear_time;
   datetime m_latest_shutdown_time;

   bool m_initialized;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record Generator failure.                                       |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds.                                   |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Record generation latency.                                      |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      m_statistics.cumulative_generation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_generation_microseconds)
        {
         m_statistics.maximum_generation_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Resolve next operation ID.                                      |
   //+------------------------------------------------------------------+
   bool ResolveOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id =
         0;

      error_message =
         "";

      if(m_next_operation_id == 0)
        {
         error_message =
            "Optimization Generator operation identifier overflow.";

         return(false);
        }

      operation_id =
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve next candidate identity.                                |
   //+------------------------------------------------------------------+
   bool ResolveCandidateIdentity(
      ulong  &candidate_id,
      ulong  &generation_index,
      string &error_message)
     {
      candidate_id =
         0;

      generation_index =
         0;

      error_message =
         "";

      if(m_next_candidate_id == 0 ||
         m_next_generation_index == 0)
        {
         error_message =
            "Optimization candidate identifier overflow.";

         return(false);
        }

      candidate_id =
         m_next_candidate_id;

      generation_index =
         m_next_generation_index;

      m_next_candidate_id++;
      m_next_generation_index++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Private deterministic 64-bit generator.                         |
   //+------------------------------------------------------------------+
   ulong NextRandomValue()
     {
      m_random_state =
         m_random_state*
         (ulong)6364136223846793005+
         (ulong)1442695040888963407;

      return(m_random_state);
     }

   //+------------------------------------------------------------------+
   //| Return deterministic integer in inclusive range.                |
   //+------------------------------------------------------------------+
   ulong RandomIndex(
      const ulong maximum_inclusive)
     {
      if(maximum_inclusive == 0)
         return(0);

      const ulong divisor =
         maximum_inclusive+
         1;

      if(divisor == 0)
         return(
            NextRandomValue());

      return(
         NextRandomValue()%
         divisor);
     }

   //+------------------------------------------------------------------+
   //| Deep-copy one candidate.                                        |
   //+------------------------------------------------------------------+
   bool CopyCandidateInternal(
      SFTSOptimizationCandidate &source,
      SFTSOptimizationCandidate &destination,
      string                    &error_message)
     {
      destination.Reset();

      error_message =
         "";

      destination.candidate_id =
         source.candidate_id;

      destination.generation_index =
         source.generation_index;

      destination.generation_mode =
         source.generation_mode;

      destination.state =
         source.state;

      destination.parameter_count =
         source.parameter_count;

      if(source.parameter_count > 0)
        {
         if(ArrayResize(
               destination.parameter_values,
               source.parameter_count) !=
            source.parameter_count)
           {
            error_message =
               "Unable to allocate Optimization candidate parameter copy.";

            destination.Reset();

            return(false);
           }

         for(int index = 0;
             index < source.parameter_count;
             index++)
           {
            destination.parameter_values[index] =
               source.parameter_values[index];
           }
        }

      destination.fingerprint =
         source.fingerprint;

      destination.structurally_valid =
         source.structurally_valid;

      destination.individual_constraints_passed =
         source.individual_constraints_passed;

      destination.cross_parameter_constraints_passed =
         source.cross_parameter_constraints_passed;

      destination.risk_constraints_passed =
         source.risk_constraints_passed;

      destination.capital_safety_passed =
         source.capital_safety_passed;

      destination.duplicate =
         source.duplicate;

      destination.evaluated =
         source.evaluated;

      destination.ranked =
         source.ranked;

      destination.recommended =
         source.recommended;

      destination.valid =
         source.valid;

      destination.generation_time =
         source.generation_time;

      destination.validation_time =
         source.validation_time;

      destination.evaluation_time =
         source.evaluation_time;

      destination.ranking_time =
         source.ranking_time;

      destination.rank =
         source.rank;

      destination.fitness =
         source.fitness;

      destination.message =
         source.message;

      destination.error_message =
         source.error_message;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Compare two typed parameter values.                             |
   //+------------------------------------------------------------------+
   bool ParameterValuesEqual(
      SFTSOptimizationParameterValue &first,
      SFTSOptimizationParameterValue &second)
     {
      if(first.parameter_id !=
            second.parameter_id ||
         first.parameter_key !=
            second.parameter_key ||
         first.parameter_type !=
            second.parameter_type)
         return(false);

      switch(first.parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
            return(
               FTSOptimizationAlmostEqual(
                  first.numeric_value,
                  second.numeric_value,
                  m_config.numeric_tolerance));

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
            return(
               first.integer_value ==
               second.integer_value);

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            return(
               first.boolean_value ==
               second.boolean_value);

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
            return(
               first.enum_value ==
               second.enum_value);

         default:
            return(false);
        }
     }

   //+------------------------------------------------------------------+
   //| Collision-safe candidate equality.                              |
   //+------------------------------------------------------------------+
   bool CandidatesEqual(
      SFTSOptimizationCandidate &first,
      SFTSOptimizationCandidate &second)
     {
      if(first.parameter_count !=
         second.parameter_count)
         return(false);

      if(first.parameter_count <= 0)
         return(false);

      SFTSOptimizationParameterValue first_values[];
      SFTSOptimizationParameterValue second_values[];

      ArrayFree(
         first_values);

      ArrayFree(
         second_values);

      if(ArrayResize(
            first_values,
            first.parameter_count) !=
         first.parameter_count)
         return(false);

      if(ArrayResize(
            second_values,
            second.parameter_count) !=
         second.parameter_count)
        {
         ArrayFree(
            first_values);

         return(false);
        }

      for(int index = 0;
          index < first.parameter_count;
          index++)
        {
         first_values[index] =
            first.parameter_values[index];

         second_values[index] =
            second.parameter_values[index];
        }

      FTSOptimizationSortParameterValues(
         first_values,
         first.parameter_count);

      FTSOptimizationSortParameterValues(
         second_values,
         second.parameter_count);

      bool equal =
         true;

      for(int index = 0;
          index < first.parameter_count;
          index++)
        {
         if(!ParameterValuesEqual(
               first_values[index],
               second_values[index]))
           {
            equal =
               false;

            break;
           }
        }

      ArrayFree(
         first_values);

      ArrayFree(
         second_values);

      return(equal);
     }

   //+------------------------------------------------------------------+
   //| Find canonical candidate index by ID.                           |
   //+------------------------------------------------------------------+
   int FindCandidateIndexByIdInternal(
      const ulong candidate_id)
     {
      if(candidate_id == 0)
         return(-1);

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].candidate_id ==
            candidate_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find first candidate index by fingerprint.                      |
   //+------------------------------------------------------------------+
   int FindCandidateIndexByFingerprintInternal(
      const string fingerprint)
     {
      if(StringLen(fingerprint) == 0)
         return(-1);

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].fingerprint ==
            fingerprint)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Check candidate duplicate using hash and typed values.          |
   //+------------------------------------------------------------------+
   bool DuplicateExistsInternal(
      SFTSOptimizationCandidate &candidate,
      int                       &duplicate_index)
     {
      duplicate_index =
         -1;

      if(StringLen(candidate.fingerprint) == 0)
         return(false);

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].fingerprint !=
            candidate.fingerprint)
            continue;

         if(CandidatesEqual(
               m_candidates[index],
               candidate))
           {
            duplicate_index =
               index;

            return(true);
           }
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Find provided explicit value for one definition.                |
   //+------------------------------------------------------------------+
   int FindProvidedValueIndex(
      SFTSOptimizationParameterValue      &values[],
      const int                            value_count,
      SFTSOptimizationParameterDefinition &definition)
     {
      for(int index = 0;
          index < value_count;
          index++)
        {
         if(values[index].parameter_id ==
               definition.parameter_id &&
            values[index].parameter_key ==
               definition.parameter_key)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Calculate number of legal values for one definition.            |
   //+------------------------------------------------------------------+
   bool DefinitionValueCount(
      SFTSOptimizationParameterDefinition &definition,
      ulong                               &value_count,
      string                              &error_message)
     {
      value_count =
         0;

      error_message =
         "";

      string validation_error =
         "";

      if(!definition.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      switch(definition.parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
           {
            const double range =
               definition.maximum_numeric_value-
               definition.minimum_numeric_value;

            const double step_count =
               MathFloor(
                  FTSOptimizationSafeDivide(
                     range,
                     definition.step_numeric_value)+
                  m_config.numeric_tolerance);

            if(step_count < 0.0)
              {
               error_message =
                  "Double Optimization parameter produced an invalid grid size.";

               return(false);
              }

            value_count =
               (ulong)step_count+
               1;

            break;
           }

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
           {
            const long range =
               definition.maximum_integer_value-
               definition.minimum_integer_value;

            if(range < 0 ||
               definition.step_integer_value <= 0)
              {
               error_message =
                  "Integer Optimization parameter produced an invalid grid size.";

               return(false);
              }

            value_count =
               (ulong)(range/
                       definition.step_integer_value)+
               1;

            break;
           }

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            value_count =
               2;
            break;

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
           {
            const int range =
               definition.maximum_enum_value-
               definition.minimum_enum_value;

            if(range < 0)
              {
               error_message =
                  "Enum Optimization parameter produced an invalid grid size.";

               return(false);
              }

            value_count =
               (ulong)range+
               1;

            break;
           }

         default:
            error_message =
               "Unsupported Optimization parameter type.";

            return(false);
        }

      if(value_count == 0)
        {
         error_message =
            "Optimization parameter has no legal candidate values.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build typed value from one discrete index.                      |
   //+------------------------------------------------------------------+
   bool BuildValueFromDiscreteIndex(
      SFTSOptimizationParameterDefinition &definition,
      const ulong                          discrete_index,
      SFTSOptimizationParameterValue      &value,
      string                              &error_message)
     {
      value.Reset();

      error_message =
         "";

      ulong available_value_count =
         0;

      if(!DefinitionValueCount(
            definition,
            available_value_count,
            error_message))
         return(false);

      if(discrete_index >=
         available_value_count)
        {
         error_message =
            "Optimization discrete value index is outside its legal range.";

         return(false);
        }

      value.parameter_id =
         definition.parameter_id;

      value.parameter_key =
         definition.parameter_key;

      value.parameter_type =
         definition.parameter_type;

      switch(definition.parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
            value.numeric_value =
               definition.minimum_numeric_value+
               (double)discrete_index*
               definition.step_numeric_value;
            break;

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
            value.integer_value =
               definition.minimum_integer_value+
               (long)discrete_index*
               definition.step_integer_value;
            break;

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            value.boolean_value =
               discrete_index != 0;
            break;

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
            value.enum_value =
               definition.minimum_enum_value+
               (int)discrete_index;
            break;

         default:
            error_message =
               "Unsupported Optimization parameter type.";

            return(false);
        }

      return(
         FTSOptimizationNormalizeParameterValue(
            value,
            definition,
            m_config.numeric_tolerance,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build one random legal value.                                   |
   //+------------------------------------------------------------------+
   bool BuildRandomValue(
      SFTSOptimizationParameterDefinition &definition,
      SFTSOptimizationParameterValue      &value,
      string                              &error_message)
     {
      value.Reset();

      error_message =
         "";

      ulong value_count =
         0;

      if(!DefinitionValueCount(
            definition,
            value_count,
            error_message))
         return(false);

      const ulong selected_index =
         RandomIndex(
            value_count-
            1);

      return(
         BuildValueFromDiscreteIndex(
            definition,
            selected_index,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build current-value baseline.                                   |
   //+------------------------------------------------------------------+
   bool BuildCurrentValue(
      SFTSOptimizationParameterDefinition &definition,
      SFTSOptimizationParameterValue      &value,
      string                              &error_message)
     {
      value.Reset();

      error_message =
         "";

      value.parameter_id =
         definition.parameter_id;

      value.parameter_key =
         definition.parameter_key;

      value.parameter_type =
         definition.parameter_type;

      switch(definition.parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
            value.numeric_value =
               definition.current_numeric_value;
            break;

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
            value.integer_value =
               definition.current_integer_value;
            break;

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            value.boolean_value =
               definition.current_boolean_value;
            break;

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
            value.enum_value =
               definition.current_enum_value;
            break;

         default:
            error_message =
               "Unsupported Optimization parameter type.";

            return(false);
        }

      return(
         FTSOptimizationNormalizeParameterValue(
            value,
            definition,
            m_config.numeric_tolerance,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build candidate from normalized values.                         |
   //+------------------------------------------------------------------+
   bool BuildCandidate(
      SFTSOptimizationParameterValue &normalized_values[],
      const int                       value_count,
      const ENUM_FTS_OPTIMIZATION_GENERATION_MODE mode,
      SFTSOptimizationCandidate      &candidate,
      string                         &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(value_count <= 0 ||
         value_count >
            ArraySize(normalized_values))
        {
         error_message =
            "Optimization candidate value count is invalid.";

         return(false);
        }

      ulong candidate_id =
         0;

      ulong generation_index =
         0;

      if(!ResolveCandidateIdentity(
            candidate_id,
            generation_index,
            error_message))
         return(false);

      candidate.candidate_id =
         candidate_id;

      candidate.generation_index =
         generation_index;

      candidate.generation_mode =
         mode;

      candidate.state =
         FTS_OPTIMIZATION_CANDIDATE_GENERATED;

      candidate.parameter_count =
         value_count;

      if(ArrayResize(
            candidate.parameter_values,
            value_count) !=
         value_count)
        {
         candidate.Reset();

         error_message =
            "Unable to allocate Optimization candidate parameter storage.";

         return(false);
        }

      for(int index = 0;
          index < value_count;
          index++)
        {
         string value_error =
            "";

         if(!normalized_values[index].Validate(
               value_error))
           {
            candidate.Reset();

            error_message =
               "Optimization candidate contains an invalid normalized value: "+
               value_error;

            return(false);
           }

         candidate.parameter_values[index] =
            normalized_values[index];
        }

      FTSOptimizationSortParameterValues(
         candidate.parameter_values,
         candidate.parameter_count);

      if(!FTSOptimizationBuildCandidateFingerprint(
            candidate.parameter_values,
            candidate.parameter_count,
            candidate.fingerprint,
            error_message))
        {
         candidate.Reset();

         m_statistics.fingerprint_failures++;

         return(false);
        }

      candidate.structurally_valid =
         false;

      candidate.individual_constraints_passed =
         false;

      candidate.cross_parameter_constraints_passed =
         false;

      candidate.risk_constraints_passed =
         false;

      candidate.capital_safety_passed =
         false;

      candidate.duplicate =
         false;

      candidate.evaluated =
         false;

      candidate.ranked =
         false;

      candidate.recommended =
         false;

      candidate.generation_time =
         FTSOptimizationSafeCurrentTime();

      candidate.validation_time =
         0;

      candidate.evaluation_time =
         0;

      candidate.ranking_time =
         0;

      candidate.rank =
         0;

      candidate.fitness.Reset();

      candidate.valid =
         true;

      candidate.message =
         "Optimization candidate generated and awaiting constraint validation.";

      candidate.error_message =
         "";

      return(
         candidate.Validate(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Append candidate to canonical storage.                          |
   //+------------------------------------------------------------------+
   bool StoreCandidate(
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      error_message =
         "";

      const int current_count =
         ArraySize(
            m_candidates);

      if(current_count >=
         m_config.maximum_candidates)
        {
         error_message =
            "Optimization candidate capacity has been reached.";

         m_statistics.capacity_rejections++;

         return(false);
        }

      int duplicate_index =
         -1;

      if(DuplicateExistsInternal(
            candidate,
            duplicate_index))
        {
         error_message =
            StringFormat(
               "Optimization candidate duplicates candidate ID %I64u.",
               m_candidates[duplicate_index].candidate_id);

         m_statistics.duplicate_candidates_rejected++;

         return(false);
        }

      const int new_count =
         current_count+
         1;

      if(ArrayResize(
            m_candidates,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Optimization candidate storage.";

         return(false);
        }

      string copy_error =
         "";

      if(!CopyCandidateInternal(
            candidate,
            m_candidates[current_count],
            copy_error))
        {
         ArrayResize(
            m_candidates,
            current_count);

         error_message =
            copy_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build successful operation result.                              |
   //+------------------------------------------------------------------+
   void BuildSuccessOperationResult(
      const ulong operation_id,
      const int requested_count,
      const int accepted_count,
      const bool warning,
      const string message,
      const ulong elapsed_microseconds,
      SFTSOptimizationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         warning ?
         FTS_OPTIMIZATION_RESULT_COMPLETED_WITH_WARNING :
         FTS_OPTIMIZATION_RESULT_COMPLETED;

      operation_result.operation_time =
         FTSOptimizationSafeCurrentTime();

      operation_result.requested_count =
         requested_count;

      operation_result.accepted_count =
         accepted_count;

      operation_result.rejected_count =
         MathMax(
            0,
            requested_count-
            accepted_count);

      operation_result.elapsed_microseconds =
         elapsed_microseconds;

      operation_result.completed =
         true;

      operation_result.successful =
         true;

      operation_result.warning =
         warning;

      operation_result.capital_safety_veto =
         false;

      operation_result.valid =
         true;

      operation_result.message =
         message;

      operation_result.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build failed operation result.                                  |
   //+------------------------------------------------------------------+
   void BuildFailureOperationResult(
      const ulong operation_id,
      const ENUM_FTS_OPTIMIZATION_RESULT result_code,
      const int requested_count,
      const int accepted_count,
      const string error_message,
      const ulong elapsed_microseconds,
      SFTSOptimizationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         result_code;

      operation_result.operation_time =
         FTSOptimizationSafeCurrentTime();

      operation_result.requested_count =
         MathMax(
            0,
            requested_count);

      operation_result.accepted_count =
         MathMax(
            0,
            accepted_count);

      operation_result.rejected_count =
         MathMax(
            0,
            requested_count-
            accepted_count);

      operation_result.elapsed_microseconds =
         elapsed_microseconds;

      operation_result.completed =
         true;

      operation_result.successful =
         false;

      operation_result.warning =
         false;

      operation_result.capital_safety_veto =
         result_code ==
         FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO;

      operation_result.valid =
         true;

      operation_result.message =
         "Optimization candidate generation failed.";

      operation_result.error_message =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Copy candidate array returned by a batch operation.             |
   //+------------------------------------------------------------------+
   bool AppendCandidateToOutput(
      SFTSOptimizationCandidate &candidate,
      SFTSOptimizationCandidate &output_candidates[],
      int                       &output_count,
      string                    &error_message)
     {
      error_message =
         "";

      const int new_count =
         output_count+
         1;

      if(ArrayResize(
            output_candidates,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand generated-candidate output storage.";

         return(false);
        }

      if(!CopyCandidateInternal(
            candidate,
            output_candidates[output_count],
            error_message))
        {
         ArrayResize(
            output_candidates,
            output_count);

         return(false);
        }

      output_count =
         new_count;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationCandidateGenerator()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_candidates);

      m_statistics.Reset();

      m_next_candidate_id =
         1;

      m_next_generation_index =
         1;

      m_next_operation_id =
         1;

      m_random_state =
         FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED;

      m_initialization_time =
         0;

      m_latest_generation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Initialize Candidate Generator.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is already initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Optimization Candidate Generator initialization time.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_candidates);

      m_statistics.Reset();

      m_next_candidate_id =
         1;

      m_next_generation_index =
         1;

      m_next_operation_id =
         1;

      m_random_state =
         configuration.deterministic_mode ?
         (ulong)configuration.random_seed :
         ((ulong)configuration.random_seed ^
          (ulong)current_time ^
          (ulong)GetTickCount64());

      if(m_random_state == 0)
         m_random_state =
            FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED;

      if(configuration.deterministic_mode)
         m_statistics.deterministic_sequences_created++;

      m_initialization_time =
         current_time;

      m_latest_generation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         true;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate explicit candidate.                                    |
   //+------------------------------------------------------------------+
   bool GenerateExplicitCandidate(
      CFTSOptimizationParameterRegistry &registry,
      SFTSOptimizationParameterValue    &provided_values[],
      const int                          provided_value_count,
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.generation_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_generations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Optimization Parameter Registry is not initialized.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      string registry_error =
         "";

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            registry_error))
        {
         error_message =
            registry_error;

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(definition_count <= 0)
        {
         ArrayFree(
            definitions);

         error_message =
            "No enabled Optimization parameters are registered.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_EMPTY,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(provided_value_count !=
            definition_count ||
         provided_value_count >
            ArraySize(provided_values))
        {
         ArrayFree(
            definitions);

         error_message =
            "Explicit Optimization candidate must provide one value for every enabled parameter.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterValue normalized_values[];
      ArrayFree(
         normalized_values);

      if(ArrayResize(
            normalized_values,
            definition_count) !=
         definition_count)
        {
         ArrayFree(
            definitions);

         error_message =
            "Unable to allocate explicit Optimization candidate values.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      for(int definition_index = 0;
          definition_index < definition_count;
          definition_index++)
        {
         const int supplied_index =
            FindProvidedValueIndex(
               provided_values,
               provided_value_count,
               definitions[definition_index]);

         if(supplied_index < 0)
           {
            ArrayFree(
               normalized_values);

            ArrayFree(
               definitions);

            error_message =
               "Explicit Optimization candidate is missing parameter '"+
               definitions[definition_index].parameter_key+
               "'.";

            m_statistics.failed_generations++;
            m_statistics.normalization_failures++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
               1,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         normalized_values[definition_index] =
            provided_values[supplied_index];

         string normalization_error =
            "";

         if(!FTSOptimizationNormalizeParameterValue(
               normalized_values[definition_index],
               definitions[definition_index],
               m_config.numeric_tolerance,
               normalization_error))
           {
            ArrayFree(
               normalized_values);

            ArrayFree(
               definitions);

            error_message =
               "Explicit Optimization parameter normalization failed: "+
               normalization_error;

            m_statistics.failed_generations++;
            m_statistics.normalization_failures++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
               1,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      if(!BuildCandidate(
            normalized_values,
            definition_count,
            FTS_OPTIMIZATION_GENERATION_EXPLICIT,
            candidate,
            error_message))
        {
         ArrayFree(
            normalized_values);

         ArrayFree(
            definitions);

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(!StoreCandidate(
            candidate,
            error_message))
        {
         candidate.duplicate =
            StringFind(
               error_message,
               "duplicates candidate") >= 0;

         if(candidate.duplicate)
           {
            candidate.state =
               FTS_OPTIMIZATION_CANDIDATE_REJECTED;

            candidate.message =
               "Explicit Optimization candidate rejected as duplicate.";

            candidate.error_message =
               error_message;
           }

         ArrayFree(
            normalized_values);

         ArrayFree(
            definitions);

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            candidate.duplicate ?
               FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE :
               FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            1,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         normalized_values);

      ArrayFree(
         definitions);

      m_statistics.successful_generations++;
      m_statistics.explicit_candidates_generated++;

      m_latest_generation_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_generation_time =
         m_latest_generation_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         1,
         1,
         false,
         "Explicit Optimization candidate generated successfully.",
         elapsed,
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate one random candidate.                                  |
   //+------------------------------------------------------------------+
   bool GenerateRandomCandidate(
      CFTSOptimizationParameterRegistry &registry,
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      SFTSOptimizationCandidate generated_candidates[];
      ArrayFree(
         generated_candidates);

      int generated_count =
         0;

      if(!GenerateRandomCandidates(
            registry,
            1,
            generated_candidates,
            generated_count,
            operation_result,
            error_message))
         return(false);

      if(generated_count != 1)
        {
         ArrayFree(
            generated_candidates);

         error_message =
            "Random Optimization generation did not return exactly one candidate.";

         return(false);
        }

      const bool copied =
         CopyCandidateInternal(
            generated_candidates[0],
            candidate,
            error_message);

      ArrayFree(
         generated_candidates);

      return(copied);
     }

   //+------------------------------------------------------------------+
   //| Generate random candidate batch.                                |
   //+------------------------------------------------------------------+
   bool GenerateRandomCandidates(
      CFTSOptimizationParameterRegistry &registry,
      const int                          requested_count,
      SFTSOptimizationCandidate         &generated_candidates[],
      int                               &generated_count,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.generation_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_generations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized ||
         !registry.IsInitialized())
        {
         error_message =
            "Optimization Generator and Parameter Registry must both be initialized.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(requested_count <= 0)
        {
         error_message =
            "Random Optimization candidate count must be positive.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(requested_count >
         RemainingCapacity())
        {
         error_message =
            "Random Optimization request exceeds remaining candidate capacity.";

         m_statistics.failed_generations++;
         m_statistics.capacity_rejections++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      string registry_error =
         "";

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            registry_error) ||
         definition_count <= 0)
        {
         ArrayFree(
            definitions);

         error_message =
            StringLen(registry_error) > 0 ?
            registry_error :
            "No enabled Optimization parameters are available.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_EMPTY,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      int attempt_count =
         0;

      const int maximum_attempts =
         MathMax(
            requested_count*100,
            100);

      while(generated_count <
               requested_count &&
            attempt_count <
               maximum_attempts)
        {
         attempt_count++;

         SFTSOptimizationParameterValue values[];
         ArrayFree(
            values);

         if(ArrayResize(
               values,
               definition_count) !=
            definition_count)
           {
            ArrayFree(
               definitions);

            ArrayFree(
               generated_candidates);

            generated_count =
               0;

            error_message =
               "Unable to allocate random Optimization candidate values.";

            m_statistics.failed_generations++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               requested_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         bool value_build_failed =
            false;

         string value_error =
            "";

         for(int parameter_index = 0;
             parameter_index < definition_count;
             parameter_index++)
           {
            if(!BuildRandomValue(
                  definitions[parameter_index],
                  values[parameter_index],
                  value_error))
              {
               value_build_failed =
                  true;

               break;
              }
           }

         if(value_build_failed)
           {
            ArrayFree(
               values);

            ArrayFree(
               definitions);

            ArrayFree(
               generated_candidates);

            generated_count =
               0;

            error_message =
               "Random Optimization value generation failed: "+
               value_error;

            m_statistics.failed_generations++;
            m_statistics.normalization_failures++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               requested_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         SFTSOptimizationCandidate candidate;
         candidate.Reset();

         string candidate_error =
            "";

         if(!BuildCandidate(
               values,
               definition_count,
               FTS_OPTIMIZATION_GENERATION_RANDOM,
               candidate,
               candidate_error))
           {
            ArrayFree(
               values);

            continue;
           }

         if(!StoreCandidate(
               candidate,
               candidate_error))
           {
            ArrayFree(
               values);

            continue;
           }

         if(!AppendCandidateToOutput(
               candidate,
               generated_candidates,
               generated_count,
               candidate_error))
           {
            ArrayFree(
               values);

            ArrayFree(
               definitions);

            ArrayFree(
               generated_candidates);

            generated_count =
               0;

            error_message =
               candidate_error;

            m_statistics.failed_generations++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               requested_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }

         ArrayFree(
            values);
        }

      ArrayFree(
         definitions);

      if(generated_count == 0)
        {
         ArrayFree(
            generated_candidates);

         error_message =
            "Unable to generate a unique random Optimization candidate.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const bool partial =
         generated_count <
         requested_count;

      m_statistics.successful_generations++;

      m_statistics.random_candidates_generated +=
         (ulong)generated_count;

      m_latest_generation_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_generation_time =
         m_latest_generation_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         requested_count,
         generated_count,
         partial,
         partial ?
            "Random Optimization generation completed with fewer unique candidates than requested." :
            "Random Optimization candidates generated successfully.",
         elapsed,
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Estimate full enabled-parameter grid size.                      |
   //+------------------------------------------------------------------+
   bool EstimateGridCandidateCount(
      CFTSOptimizationParameterRegistry &registry,
      ulong                             &estimated_count,
      string                            &error_message)
     {
      estimated_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !registry.IsInitialized())
        {
         error_message =
            "Optimization Generator and Parameter Registry must both be initialized.";

         return(false);
        }

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            error_message))
         return(false);

      if(definition_count <= 0)
        {
         ArrayFree(
            definitions);

         error_message =
            "No enabled Optimization parameters are available.";

         return(false);
        }

      ulong product =
         1;

      for(int index = 0;
          index < definition_count;
          index++)
        {
         ulong value_count =
            0;

         string count_error =
            "";

         if(!DefinitionValueCount(
               definitions[index],
               value_count,
               count_error))
           {
            ArrayFree(
               definitions);

            error_message =
               count_error;

            return(false);
           }

         if(value_count > 0 &&
            product >
               (ulong)m_config.maximum_candidates/
               value_count)
           {
            ArrayFree(
               definitions);

            estimated_count =
               (ulong)m_config.maximum_candidates+
               1;

            return(true);
           }

         product *=
            value_count;
        }

      ArrayFree(
         definitions);

      estimated_count =
         product;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate complete grid.                                         |
   //+------------------------------------------------------------------+
   bool GenerateGridCandidates(
      CFTSOptimizationParameterRegistry &registry,
      SFTSOptimizationCandidate         &generated_candidates[],
      int                               &generated_count,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.generation_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_generations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized ||
         !registry.IsInitialized())
        {
         error_message =
            "Optimization Generator and Parameter Registry must both be initialized.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            0,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      ulong estimated_count =
         0;

      if(!EstimateGridCandidateCount(
            registry,
            estimated_count,
            error_message))
        {
         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            0,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(estimated_count == 0 ||
         estimated_count >
            (ulong)RemainingCapacity())
        {
         error_message =
            StringFormat(
               "Optimization grid requires %I64u candidates but only %d storage slots remain.",
               estimated_count,
               RemainingCapacity());

         m_statistics.failed_generations++;
         m_statistics.capacity_rejections++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            estimated_count >
               2147483647 ?
               2147483647 :
               (int)estimated_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            error_message))
        {
         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            (int)estimated_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      ulong value_counts[];
      ulong indices[];

      ArrayFree(
         value_counts);

      ArrayFree(
         indices);

      if(ArrayResize(
            value_counts,
            definition_count) !=
            definition_count ||
         ArrayResize(
            indices,
            definition_count) !=
            definition_count)
        {
         ArrayFree(
            definitions);

         ArrayFree(
            value_counts);

         ArrayFree(
            indices);

         error_message =
            "Unable to allocate Optimization grid enumerator.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            (int)estimated_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      for(int index = 0;
          index < definition_count;
          index++)
        {
         indices[index] =
            0;

         if(!DefinitionValueCount(
               definitions[index],
               value_counts[index],
               error_message))
           {
            ArrayFree(
               definitions);

            ArrayFree(
               value_counts);

            ArrayFree(
               indices);

            m_statistics.failed_generations++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               (int)estimated_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      bool enumeration_complete =
         false;

      while(!enumeration_complete)
        {
         SFTSOptimizationParameterValue values[];
         ArrayFree(
            values);

         if(ArrayResize(
               values,
               definition_count) !=
            definition_count)
           {
            error_message =
               "Unable to allocate Optimization grid candidate values.";

            break;
           }

         bool candidate_values_valid =
            true;

         for(int parameter_index = 0;
             parameter_index < definition_count;
             parameter_index++)
           {
            string value_error =
               "";

            if(!BuildValueFromDiscreteIndex(
                  definitions[parameter_index],
                  indices[parameter_index],
                  values[parameter_index],
                  value_error))
              {
               error_message =
                  value_error;

               candidate_values_valid =
                  false;

               break;
              }
           }

         if(!candidate_values_valid)
           {
            ArrayFree(
               values);

            break;
           }

         SFTSOptimizationCandidate candidate;
         candidate.Reset();

         string candidate_error =
            "";

         if(BuildCandidate(
               values,
               definition_count,
               FTS_OPTIMIZATION_GENERATION_GRID,
               candidate,
               candidate_error))
           {
            if(StoreCandidate(
                  candidate,
                  candidate_error))
              {
               if(!AppendCandidateToOutput(
                     candidate,
                     generated_candidates,
                     generated_count,
                     candidate_error))
                 {
                  error_message =
                     candidate_error;

                  ArrayFree(
                     values);

                  break;
                 }
              }
           }

         ArrayFree(
            values);

         for(int position = definition_count-1;
             position >= 0;
             position--)
           {
            indices[position]++;

            if(indices[position] <
               value_counts[position])
               break;

            indices[position] =
               0;

            if(position == 0)
               enumeration_complete =
                  true;
           }
        }

      ArrayFree(
         definitions);

      ArrayFree(
         value_counts);

      ArrayFree(
         indices);

      if(StringLen(error_message) > 0)
        {
         ArrayFree(
            generated_candidates);

         generated_count =
            0;

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            (int)estimated_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(generated_count !=
         (int)estimated_count)
        {
         error_message =
            "Optimization grid produced fewer candidates than its estimated Cartesian product.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE,
            (int)estimated_count,
            generated_count,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_generations++;

      m_statistics.grid_candidates_generated +=
         (ulong)generated_count;

      m_latest_generation_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_generation_time =
         m_latest_generation_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         generated_count,
         generated_count,
         false,
         "Optimization grid generated successfully.",
         elapsed,
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate baseline plus seeded-random hybrid candidates.         |
   //+------------------------------------------------------------------+
   bool GenerateHybridCandidates(
      CFTSOptimizationParameterRegistry &registry,
      const int                          requested_count,
      SFTSOptimizationCandidate         &generated_candidates[],
      int                               &generated_count,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.generation_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_generations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized ||
         !registry.IsInitialized())
        {
         error_message =
            "Optimization Generator and Parameter Registry must both be initialized.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(requested_count <= 0 ||
         requested_count >
            RemainingCapacity())
        {
         error_message =
            "Hybrid Optimization request count is invalid or exceeds remaining capacity.";

         m_statistics.failed_generations++;
         m_statistics.capacity_rejections++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_CAPACITY_REACHED,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            error_message) ||
         definition_count <= 0)
        {
         ArrayFree(
            definitions);

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_EMPTY,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationParameterValue baseline_values[];
      ArrayFree(
         baseline_values);

      if(ArrayResize(
            baseline_values,
            definition_count) !=
         definition_count)
        {
         ArrayFree(
            definitions);

         error_message =
            "Unable to allocate hybrid baseline values.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      bool baseline_valid =
         true;

      for(int index = 0;
          index < definition_count;
          index++)
        {
         string value_error =
            "";

         if(!BuildCurrentValue(
               definitions[index],
               baseline_values[index],
               value_error))
           {
            baseline_valid =
               false;

            error_message =
               value_error;

            break;
           }
        }

      if(baseline_valid)
        {
         SFTSOptimizationCandidate baseline_candidate;
         baseline_candidate.Reset();

         string candidate_error =
            "";

         if(BuildCandidate(
               baseline_values,
               definition_count,
               FTS_OPTIMIZATION_GENERATION_HYBRID,
               baseline_candidate,
               candidate_error))
           {
            if(StoreCandidate(
                  baseline_candidate,
                  candidate_error))
              {
               if(!AppendCandidateToOutput(
                     baseline_candidate,
                     generated_candidates,
                     generated_count,
                     candidate_error))
                 {
                  error_message =
                     candidate_error;
                 }
              }
           }
        }

      ArrayFree(
         baseline_values);

      ArrayFree(
         definitions);

      if(StringLen(error_message) > 0)
        {
         ArrayFree(
            generated_candidates);

         generated_count =
            0;

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const int remaining_requested =
         requested_count-
         generated_count;

      if(remaining_requested > 0)
        {
         SFTSOptimizationCandidate random_candidates[];
         ArrayFree(
            random_candidates);

         int random_count =
            0;

         SFTSOptimizationOperationResult random_result;
         random_result.Reset();

         string random_error =
            "";

         if(GenerateRandomCandidates(
               registry,
               remaining_requested,
               random_candidates,
               random_count,
               random_result,
               random_error))
           {
            for(int index = 0;
                index < random_count;
                index++)
              {
               random_candidates[index].generation_mode =
                  FTS_OPTIMIZATION_GENERATION_HYBRID;

               if(!AppendCandidateToOutput(
                     random_candidates[index],
                     generated_candidates,
                     generated_count,
                     error_message))
                 {
                  break;
                 }
              }
           }

         ArrayFree(
            random_candidates);

         if(StringLen(error_message) > 0)
           {
            ArrayFree(
               generated_candidates);

            generated_count =
               0;

            m_statistics.failed_generations++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildFailureOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               requested_count,
               0,
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      if(generated_count == 0)
        {
         error_message =
            "Hybrid Optimization generation produced no unique candidates.";

         m_statistics.failed_generations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildFailureOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_DUPLICATE_CANDIDATE,
            requested_count,
            0,
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      const bool partial =
         generated_count <
         requested_count;

      m_statistics.successful_generations++;

      m_statistics.hybrid_candidates_generated +=
         (ulong)generated_count;

      m_latest_generation_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_generation_time =
         m_latest_generation_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      BuildSuccessOperationResult(
         operation_id,
         requested_count,
         generated_count,
         partial,
         partial ?
            "Hybrid Optimization generation completed with fewer unique candidates than requested." :
            "Hybrid Optimization candidates generated successfully.",
         elapsed,
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return candidate by ID.                                         |
   //+------------------------------------------------------------------+
   bool GetCandidateById(
      const ulong candidate_id,
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         return(false);
        }

      const int index =
         FindCandidateIndexByIdInternal(
            candidate_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "Optimization candidate ID %I64u is not stored.",
               candidate_id);

         return(false);
        }

      return(
         CopyCandidateInternal(
            m_candidates[index],
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return first candidate matching fingerprint.                    |
   //+------------------------------------------------------------------+
   bool GetCandidateByFingerprint(
      const string fingerprint,
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         return(false);
        }

      const int index =
         FindCandidateIndexByFingerprintInternal(
            fingerprint);

      if(index < 0)
        {
         error_message =
            "Optimization candidate fingerprint is not stored.";

         return(false);
        }

      return(
         CopyCandidateInternal(
            m_candidates[index],
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy all stored candidates.                                     |
   //+------------------------------------------------------------------+
   bool CopyCandidates(
      SFTSOptimizationCandidate &candidates[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         candidates);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(candidate_count == 0)
         return(true);

      if(ArrayResize(
            candidates,
            candidate_count) !=
         candidate_count)
        {
         error_message =
            "Unable to allocate Optimization candidate copy.";

         return(false);
        }

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         string copy_error =
            "";

         if(!CopyCandidateInternal(
               m_candidates[index],
               candidates[index],
               copy_error))
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            error_message =
               copy_error;

            return(false);
           }
        }

      copied_count =
         candidate_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query fingerprint existence.                                    |
   //+------------------------------------------------------------------+
   bool FingerprintExists(
      const string fingerprint)
     {
      if(!m_initialized)
         return(false);

      return(
         FindCandidateIndexByFingerprintInternal(
            fingerprint) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return candidate count.                                         |
   //+------------------------------------------------------------------+
   int CandidateCount()
     {
      if(!m_initialized)
         return(0);

      return(
         ArraySize(
            m_candidates));
     }

   //+------------------------------------------------------------------+
   //| Return configured capacity.                                     |
   //+------------------------------------------------------------------+
   int Capacity()
     {
      if(!m_initialized)
         return(0);

      return(
         m_config.maximum_candidates);
     }

   //+------------------------------------------------------------------+
   //| Return remaining capacity.                                      |
   //+------------------------------------------------------------------+
   int RemainingCapacity()
     {
      if(!m_initialized)
         return(0);

      return(
         MathMax(
            0,
            m_config.maximum_candidates-
            ArraySize(m_candidates)));
     }

   //+------------------------------------------------------------------+
   //| Return Generator statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSOptimizationGeneratorStatistics &statistics,
      string                              &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationGeneratorStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear candidates and restart deterministic sequence.            |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Candidate Generator is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_candidates);

      m_next_candidate_id =
         1;

      m_next_generation_index =
         1;

      m_random_state =
         m_config.deterministic_mode ?
         (ulong)m_config.random_seed :
         ((ulong)m_config.random_seed ^
          (ulong)FTSOptimizationSafeCurrentTime() ^
          (ulong)GetTickCount64());

      if(m_random_state == 0)
         m_random_state =
            FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED;

      m_latest_generation_time =
         0;

      m_latest_clear_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Candidate Generator.                                   |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_candidates);

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_candidate_id =
         1;

      m_next_generation_index =
         1;

      m_next_operation_id =
         1;

      m_random_state =
         FTS_OPTIMIZATION_DEFAULT_RANDOM_SEED;

      m_initialization_time =
         0;

      m_latest_generation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_initialized =
         false;

      m_last_error =
         "";
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 24 Part 5 - Constraint Validation and Fitness Evaluation   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Optimization Constraint Validator.                               |
//+------------------------------------------------------------------+
class CFTSOptimizationConstraintValidator
  {
private:
   SFTSOptimizationConfig m_config;

   SFTSOptimizationConstraintFinding m_findings[];

   SFTSOptimizationValidatorStatistics m_statistics;

   ulong m_next_finding_id;
   ulong m_next_operation_id;

   datetime m_initialization_time;
   datetime m_latest_validation_time;
   datetime m_latest_clear_time;
   datetime m_latest_shutdown_time;

   bool m_initialized;
   bool m_capital_safety_veto_observed;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record Validator failure.                                       |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds.                                   |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Record validation latency.                                      |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      m_statistics.cumulative_validation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_validation_microseconds)
         m_statistics.maximum_validation_microseconds =
            elapsed;

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Resolve next operation ID.                                      |
   //+------------------------------------------------------------------+
   bool ResolveOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id =
         0;

      error_message =
         "";

      if(m_next_operation_id == 0)
        {
         error_message =
            "Optimization Validator operation identifier overflow.";

         return(false);
        }

      operation_id =
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add one finding.                                                |
   //+------------------------------------------------------------------+
   bool AddFinding(
      const ulong candidate_id,
      const ulong parameter_id,
      const string parameter_key,
      const ENUM_FTS_OPTIMIZATION_CONSTRAINT_CATEGORY category,
      const ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY severity,
      const string rule_key,
      const string message,
      SFTSOptimizationConstraintFinding &finding,
      string &error_message)
     {
      finding.Reset();

      error_message =
         "";

      if(m_next_finding_id == 0)
        {
         error_message =
            "Optimization finding identifier overflow.";

         return(false);
        }

      finding.finding_id =
         m_next_finding_id;

      m_next_finding_id++;

      finding.candidate_id =
         candidate_id;

      finding.parameter_id =
         parameter_id;

      finding.category =
         category;

      finding.severity =
         severity;

      finding.finding_time =
         FTSOptimizationSafeCurrentTime();

      finding.rejected =
         severity ==
            FTS_OPTIMIZATION_CONSTRAINT_REJECTION ||
         severity ==
            FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO;

      finding.capital_safety_veto =
         severity ==
         FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO;

      finding.resolved =
         false;

      finding.valid =
         true;

      finding.parameter_key =
         parameter_key;

      finding.rule_key =
         rule_key;

      finding.message =
         message;

      finding.error_message =
         "";

      string validation_error =
         "";

      if(!finding.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int current_count =
         ArraySize(
            m_findings);

      const int new_count =
         current_count+
         1;

      if(ArrayResize(
            m_findings,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Optimization finding storage.";

         return(false);
        }

      m_findings[current_count] =
         finding;

      m_statistics.findings_created++;

      switch(category)
        {
         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER:
            m_statistics.parameter_findings++;
            break;

         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_BOUNDS:
            m_statistics.bounds_findings++;
            break;

         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_STEP_ALIGNMENT:
            m_statistics.step_findings++;
            break;

         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_CROSS_PARAMETER:
            m_statistics.cross_parameter_findings++;
            break;

         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RISK:
         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_DRAWDOWN:
         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_EXECUTION:
         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RECOVERY:
         case FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_LIVE_APPLICATION:
            m_statistics.risk_findings++;
            break;

         default:
            break;
        }

      if(finding.capital_safety_veto)
        {
         m_statistics.capital_safety_vetoes++;

         m_capital_safety_veto_observed =
            true;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find definition by key in copied definitions.                   |
   //+------------------------------------------------------------------+
   int FindDefinitionIndexByKey(
      SFTSOptimizationParameterDefinition &definitions[],
      const int definition_count,
      const string parameter_key)
     {
      for(int index = 0;
          index < definition_count;
          index++)
        {
         if(definitions[index].parameter_key ==
            parameter_key)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find candidate value by parameter ID.                           |
   //+------------------------------------------------------------------+
   int FindValueIndexById(
      SFTSOptimizationCandidate &candidate,
      const ulong parameter_id)
     {
      for(int index = 0;
          index < candidate.parameter_count;
          index++)
        {
         if(candidate.parameter_values[index].parameter_id ==
            parameter_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find candidate value by key.                                    |
   //+------------------------------------------------------------------+
   int FindValueIndexByKey(
      SFTSOptimizationCandidate &candidate,
      const string parameter_key)
     {
      for(int index = 0;
          index < candidate.parameter_count;
          index++)
        {
         if(candidate.parameter_values[index].parameter_key ==
            parameter_key)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Extract candidate value as double.                              |
   //+------------------------------------------------------------------+
   bool GetValueAsDouble(
      SFTSOptimizationCandidate &candidate,
      const string parameter_key,
      double &value)
     {
      value =
         0.0;

      const int index =
         FindValueIndexByKey(
            candidate,
            parameter_key);

      if(index < 0)
         return(false);

      switch(candidate.parameter_values[index].parameter_type)
        {
         case FTS_OPTIMIZATION_PARAMETER_DOUBLE:
            value =
               candidate.parameter_values[index].numeric_value;
            return(true);

         case FTS_OPTIMIZATION_PARAMETER_INTEGER:
            value =
               (double)candidate.parameter_values[index].integer_value;
            return(true);

         case FTS_OPTIMIZATION_PARAMETER_ENUM:
            value =
               (double)candidate.parameter_values[index].enum_value;
            return(true);

         case FTS_OPTIMIZATION_PARAMETER_BOOLEAN:
            value =
               candidate.parameter_values[index].boolean_value ?
               1.0 :
               0.0;
            return(true);

         default:
            return(false);
        }
     }

   //+------------------------------------------------------------------+
   //| Add optional cross-parameter less-than finding.                 |
   //+------------------------------------------------------------------+
   bool ValidateLessThanRule(
      SFTSOptimizationCandidate &candidate,
      const string lower_key,
      const string upper_key,
      const string rule_key,
      const bool capital_safety_rule,
      bool &passed,
      string &error_message)
     {
      error_message =
         "";

      double lower_value =
         0.0;

      double upper_value =
         0.0;

      if(!GetValueAsDouble(
            candidate,
            lower_key,
            lower_value) ||
         !GetValueAsDouble(
            candidate,
            upper_key,
            upper_value))
         return(true);

      if(lower_value <
         upper_value)
         return(true);

      SFTSOptimizationConstraintFinding finding;
      finding.Reset();

      const ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY severity =
         capital_safety_rule ?
         FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO :
         FTS_OPTIMIZATION_CONSTRAINT_REJECTION;

      if(!AddFinding(
            candidate.candidate_id,
            0,
            lower_key+"|"+upper_key,
            capital_safety_rule ?
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RISK :
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_CROSS_PARAMETER,
            severity,
            rule_key,
            "Parameter '"+lower_key+
            "' must be lower than '"+upper_key+"'.",
            finding,
            error_message))
         return(false);

      passed =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add optional less-than-or-equal cross rule.                     |
   //+------------------------------------------------------------------+
   bool ValidateLessThanOrEqualRule(
      SFTSOptimizationCandidate &candidate,
      const string lower_key,
      const string upper_key,
      const string rule_key,
      const bool capital_safety_rule,
      bool &passed,
      string &error_message)
     {
      error_message =
         "";

      double lower_value =
         0.0;

      double upper_value =
         0.0;

      if(!GetValueAsDouble(
            candidate,
            lower_key,
            lower_value) ||
         !GetValueAsDouble(
            candidate,
            upper_key,
            upper_value))
         return(true);

      if(lower_value <=
         upper_value+
         m_config.numeric_tolerance)
         return(true);

      SFTSOptimizationConstraintFinding finding;
      finding.Reset();

      const ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY severity =
         capital_safety_rule ?
         FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO :
         FTS_OPTIMIZATION_CONSTRAINT_REJECTION;

      if(!AddFinding(
            candidate.candidate_id,
            0,
            lower_key+"|"+upper_key,
            capital_safety_rule ?
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_RISK :
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_CROSS_PARAMETER,
            severity,
            rule_key,
            "Parameter '"+lower_key+
            "' must not exceed '"+upper_key+"'.",
            finding,
            error_message))
         return(false);

      passed =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate canonical cross-parameter rules.                       |
   //+------------------------------------------------------------------+
   bool ValidateCrossParameterRules(
      SFTSOptimizationCandidate &candidate,
      bool                      &passed,
      string                    &error_message)
     {
      passed =
         true;

      error_message =
         "";

      if(!ValidateLessThanRule(
            candidate,
            "minimum_stop_distance_points",
            "maximum_stop_distance_points",
            "STOP_DISTANCE_ORDER",
            true,
            passed,
            error_message))
         return(false);

      if(!ValidateLessThanOrEqualRule(
            candidate,
            "minimum_risk_percent",
            "maximum_risk_percent",
            "RISK_RANGE_ORDER",
            true,
            passed,
            error_message))
         return(false);

      if(!ValidateLessThanRule(
            candidate,
            "break_even_trigger_r",
            "final_take_profit_r",
            "BREAK_EVEN_BEFORE_FINAL_TARGET",
            false,
            passed,
            error_message))
         return(false);

      if(!ValidateLessThanOrEqualRule(
            candidate,
            "maximum_daily_loss_percent",
            "maximum_total_drawdown_percent",
            "DAILY_LOSS_WITHIN_TOTAL_DRAWDOWN",
            true,
            passed,
            error_message))
         return(false);

      double partial_one =
         0.0;

      double partial_two =
         0.0;

      double partial_three =
         0.0;

      double partial_four =
         0.0;

      const bool has_partial_one =
         GetValueAsDouble(
            candidate,
            "partial_close_1_percent",
            partial_one);

      const bool has_partial_two =
         GetValueAsDouble(
            candidate,
            "partial_close_2_percent",
            partial_two);

      const bool has_partial_three =
         GetValueAsDouble(
            candidate,
            "partial_close_3_percent",
            partial_three);

      const bool has_partial_four =
         GetValueAsDouble(
            candidate,
            "partial_close_4_percent",
            partial_four);

      if(has_partial_one ||
         has_partial_two ||
         has_partial_three ||
         has_partial_four)
        {
         const double total_partial =
            partial_one+
            partial_two+
            partial_three+
            partial_four;

         if(total_partial >
            100.0+
            m_config.numeric_tolerance)
           {
            SFTSOptimizationConstraintFinding finding;
            finding.Reset();

            if(!AddFinding(
                  candidate.candidate_id,
                  0,
                  "partial_close_total",
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_CROSS_PARAMETER,
                  FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
                  "PARTIAL_CLOSE_TOTAL",
                  "Combined partial-close percentages cannot exceed 100%.",
                  finding,
                  error_message))
               return(false);

            passed =
               false;
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build operation result.                                         |
   //+------------------------------------------------------------------+
   void BuildOperationResult(
      const ulong operation_id,
      const ENUM_FTS_OPTIMIZATION_RESULT result_code,
      const bool successful,
      const bool warning,
      const bool capital_safety_veto,
      const string message,
      const string operation_error,
      const ulong elapsed_microseconds,
      SFTSOptimizationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         result_code;

      operation_result.operation_time =
         FTSOptimizationSafeCurrentTime();

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         successful ?
         1 :
         0;

      operation_result.rejected_count =
         successful ?
         0 :
         1;

      operation_result.elapsed_microseconds =
         elapsed_microseconds;

      operation_result.completed =
         true;

      operation_result.successful =
         successful;

      operation_result.warning =
         warning;

      operation_result.capital_safety_veto =
         capital_safety_veto;

      operation_result.valid =
         true;

      operation_result.message =
         message;

      operation_result.error_message =
         operation_error;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationConstraintValidator()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_next_finding_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_validation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         false;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Initialize Validator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Optimization Constraint Validator is already initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Optimization Validator initialization time.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_next_finding_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_validation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         true;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate one candidate.                                         |
   //+------------------------------------------------------------------+
   bool ValidateCandidate(
      CFTSOptimizationParameterRegistry &registry,
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.validation_attempts++;

      ulong operation_id =
         0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_validations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_initialized ||
         !registry.IsInitialized())
        {
         error_message =
            "Optimization Validator and Parameter Registry must both be initialized.";

         m_statistics.failed_validations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_NOT_INITIALIZED,
            false,
            false,
            false,
            "Candidate validation failed.",
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      if(candidate.candidate_id == 0 ||
         candidate.parameter_count <= 0 ||
         candidate.parameter_count !=
            ArraySize(candidate.parameter_values))
        {
         error_message =
            "Optimization candidate identity or parameter count is invalid.";

         m_statistics.failed_validations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER,
            false,
            false,
            false,
            "Candidate validation failed.",
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_findings);

      m_capital_safety_veto_observed =
         false;

      candidate.state =
         FTS_OPTIMIZATION_CANDIDATE_VALIDATING;

      candidate.structurally_valid =
         false;

      candidate.individual_constraints_passed =
         false;

      candidate.cross_parameter_constraints_passed =
         false;

      candidate.risk_constraints_passed =
         false;

      candidate.capital_safety_passed =
         false;

      SFTSOptimizationParameterDefinition definitions[];
      ArrayFree(
         definitions);

      int definition_count =
         0;

      if(!registry.CopyEnabledParameters(
            definitions,
            definition_count,
            error_message))
        {
         candidate.state =
            FTS_OPTIMIZATION_CANDIDATE_REJECTED;

         m_statistics.failed_validations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            false,
            false,
            false,
            "Candidate validation failed.",
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      bool individual_passed =
         true;

      bool structural_passed =
         true;

      if(definition_count !=
         candidate.parameter_count)
        {
         structural_passed =
            false;

         SFTSOptimizationConstraintFinding finding;
         finding.Reset();

         if(!AddFinding(
               candidate.candidate_id,
               0,
               "",
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER,
               FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
               "PARAMETER_COUNT_MATCH",
               "Candidate must contain one value for every enabled parameter.",
               finding,
               error_message))
           {
            ArrayFree(
               definitions);

            candidate.state =
               FTS_OPTIMIZATION_CANDIDATE_REJECTED;

            m_statistics.failed_validations++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            BuildOperationResult(
               operation_id,
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
               false,
               false,
               false,
               "Candidate validation failed.",
               error_message,
               elapsed,
               operation_result);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      for(int first = 0;
          first < candidate.parameter_count;
          first++)
        {
         for(int second = first+1;
             second < candidate.parameter_count;
             second++)
           {
            if(candidate.parameter_values[first].parameter_id ==
                  candidate.parameter_values[second].parameter_id ||
               candidate.parameter_values[first].parameter_key ==
                  candidate.parameter_values[second].parameter_key)
              {
               structural_passed =
                  false;

               SFTSOptimizationConstraintFinding finding;
               finding.Reset();

               if(!AddFinding(
                     candidate.candidate_id,
                     candidate.parameter_values[first].parameter_id,
                     candidate.parameter_values[first].parameter_key,
                     FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER,
                     FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
                     "DUPLICATE_PARAMETER_VALUE",
                     "Candidate contains a duplicate parameter ID or key.",
                     finding,
                     error_message))
                 {
                  ArrayFree(
                     definitions);

                  candidate.state =
                     FTS_OPTIMIZATION_CANDIDATE_REJECTED;

                  m_statistics.failed_validations++;

                  const ulong elapsed =
                     RecordLatency(
                        start_microseconds);

                  BuildOperationResult(
                     operation_id,
                     FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
                     false,
                     false,
                     false,
                     "Candidate validation failed.",
                     error_message,
                     elapsed,
                     operation_result);

                  RecordFailure(
                     error_message);

                  return(false);
                 }
              }
           }
        }

      for(int definition_index = 0;
          definition_index < definition_count;
          definition_index++)
        {
         const int value_index =
            FindValueIndexById(
               candidate,
               definitions[definition_index].parameter_id);

         if(value_index < 0)
           {
            structural_passed =
               false;

            SFTSOptimizationConstraintFinding finding;
            finding.Reset();

            if(!AddFinding(
                  candidate.candidate_id,
                  definitions[definition_index].parameter_id,
                  definitions[definition_index].parameter_key,
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER,
                  FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
                  "MISSING_PARAMETER_VALUE",
                  "Candidate is missing required parameter '"+
                  definitions[definition_index].parameter_key+"'.",
                  finding,
                  error_message))
              {
               ArrayFree(
                  definitions);

               candidate.state =
                  FTS_OPTIMIZATION_CANDIDATE_REJECTED;

               m_statistics.failed_validations++;

               const ulong elapsed =
                  RecordLatency(
                     start_microseconds);

               BuildOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
                  false,
                  false,
                  false,
                  "Candidate validation failed.",
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }

            continue;
           }

         string value_error =
            "";

         if(!FTSOptimizationValidateValueAgainstDefinition(
               candidate.parameter_values[value_index],
               definitions[definition_index],
               m_config.numeric_tolerance,
               value_error))
           {
            individual_passed =
               false;

            ENUM_FTS_OPTIMIZATION_CONSTRAINT_CATEGORY category =
               FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER;

            if(StringFind(
                  value_error,
                  "bounds") >= 0)
               category =
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_BOUNDS;
            else
            if(StringFind(
                  value_error,
                  "step") >= 0)
               category =
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_STEP_ALIGNMENT;

            SFTSOptimizationConstraintFinding finding;
            finding.Reset();

            if(!AddFinding(
                  candidate.candidate_id,
                  definitions[definition_index].parameter_id,
                  definitions[definition_index].parameter_key,
                  category,
                  definitions[definition_index].risk_sensitive ?
                     FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO :
                     FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
                  "PARAMETER_VALUE_VALIDATION",
                  value_error,
                  finding,
                  error_message))
              {
               ArrayFree(
                  definitions);

               candidate.state =
                  FTS_OPTIMIZATION_CANDIDATE_REJECTED;

               m_statistics.failed_validations++;

               const ulong elapsed =
                  RecordLatency(
                     start_microseconds);

               BuildOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
                  false,
                  false,
                  false,
                  "Candidate validation failed.",
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }
           }

         if(definitions[definition_index].live_application_allowed)
           {
            individual_passed =
               false;

            SFTSOptimizationConstraintFinding finding;
            finding.Reset();

            if(!AddFinding(
                  candidate.candidate_id,
                  definitions[definition_index].parameter_id,
                  definitions[definition_index].parameter_key,
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_LIVE_APPLICATION,
                  FTS_OPTIMIZATION_CONSTRAINT_CAPITAL_SAFETY_VETO,
                  "LIVE_APPLICATION_PROHIBITED",
                  "Optimization parameter cannot permit live application.",
                  finding,
                  error_message))
              {
               ArrayFree(
                  definitions);

               candidate.state =
                  FTS_OPTIMIZATION_CANDIDATE_REJECTED;

               m_statistics.failed_validations++;

               const ulong elapsed =
                  RecordLatency(
                     start_microseconds);

               BuildOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
                  false,
                  false,
                  false,
                  "Candidate validation failed.",
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }
           }
        }

      for(int value_index = 0;
          value_index < candidate.parameter_count;
          value_index++)
        {
         bool known_parameter =
            false;

         for(int definition_index = 0;
             definition_index < definition_count;
             definition_index++)
           {
            if(candidate.parameter_values[value_index].parameter_id ==
                  definitions[definition_index].parameter_id &&
               candidate.parameter_values[value_index].parameter_key ==
                  definitions[definition_index].parameter_key)
              {
               known_parameter =
                  true;

               break;
              }
           }

         if(!known_parameter)
           {
            structural_passed =
               false;

            SFTSOptimizationConstraintFinding finding;
            finding.Reset();

            if(!AddFinding(
                  candidate.candidate_id,
                  candidate.parameter_values[value_index].parameter_id,
                  candidate.parameter_values[value_index].parameter_key,
                  FTS_OPTIMIZATION_CONSTRAINT_CATEGORY_PARAMETER,
                  FTS_OPTIMIZATION_CONSTRAINT_REJECTION,
                  "UNEXPECTED_PARAMETER_VALUE",
                  "Candidate contains an unregistered or disabled parameter.",
                  finding,
                  error_message))
              {
               ArrayFree(
                  definitions);

               candidate.state =
                  FTS_OPTIMIZATION_CANDIDATE_REJECTED;

               m_statistics.failed_validations++;

               const ulong elapsed =
                  RecordLatency(
                     start_microseconds);

               BuildOperationResult(
                  operation_id,
                  FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
                  false,
                  false,
                  false,
                  "Candidate validation failed.",
                  error_message,
                  elapsed,
                  operation_result);

               RecordFailure(
                  error_message);

               return(false);
              }
           }
        }

      bool cross_parameter_passed =
         true;

      if(!ValidateCrossParameterRules(
            candidate,
            cross_parameter_passed,
            error_message))
        {
         ArrayFree(
            definitions);

         candidate.state =
            FTS_OPTIMIZATION_CANDIDATE_REJECTED;

         m_statistics.failed_validations++;

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         BuildOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR,
            false,
            false,
            false,
            "Candidate validation failed.",
            error_message,
            elapsed,
            operation_result);

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         definitions);

      candidate.structurally_valid =
         structural_passed;

      candidate.individual_constraints_passed =
         individual_passed;

      candidate.cross_parameter_constraints_passed =
         cross_parameter_passed;

      candidate.risk_constraints_passed =
         !m_capital_safety_veto_observed;

      candidate.capital_safety_passed =
         structural_passed &&
         individual_passed &&
         cross_parameter_passed &&
         !m_capital_safety_veto_observed;

      candidate.validation_time =
         FTSOptimizationSafeCurrentTime();

      const bool passed =
         candidate.structurally_valid &&
         candidate.individual_constraints_passed &&
         candidate.cross_parameter_constraints_passed &&
         candidate.risk_constraints_passed &&
         candidate.capital_safety_passed;

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      m_latest_validation_time =
         candidate.validation_time;

      m_statistics.latest_validation_time =
         candidate.validation_time;

      if(passed)
        {
         candidate.state =
            FTS_OPTIMIZATION_CANDIDATE_VALIDATED;

         candidate.message =
            "Optimization candidate passed structural and capital-safety validation.";

         candidate.error_message =
            "";

         candidate.valid =
            true;

         m_statistics.successful_validations++;

         BuildOperationResult(
            operation_id,
            FTS_OPTIMIZATION_RESULT_COMPLETED,
            true,
            false,
            false,
            "Candidate validation completed successfully.",
            "",
            elapsed,
            operation_result);

         m_statistics.last_error =
            "";

         m_last_error =
            "";

         return(true);
        }

      candidate.state =
         FTS_OPTIMIZATION_CANDIDATE_REJECTED;

      candidate.message =
         "Optimization candidate failed constraint validation.";

      candidate.error_message =
         m_capital_safety_veto_observed ?
         "Capital-safety veto rejected the candidate." :
         "One or more structural constraints rejected the candidate.";

      candidate.valid =
         true;

      m_statistics.rejected_validations++;

      BuildOperationResult(
         operation_id,
         m_capital_safety_veto_observed ?
            FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO :
            FTS_OPTIMIZATION_RESULT_CONSTRAINT_REJECTED,
         false,
         false,
         m_capital_safety_veto_observed,
         "Candidate validation completed with rejection.",
         candidate.error_message,
         elapsed,
         operation_result);

      error_message =
         candidate.error_message;

      RecordFailure(
         error_message);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy findings.                                                  |
   //+------------------------------------------------------------------+
   bool CopyFindings(
      SFTSOptimizationConstraintFinding &findings[],
      int                               &copied_count,
      string                            &error_message)
     {
      ArrayFree(
         findings);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Constraint Validator is not initialized.";

         return(false);
        }

      const int finding_count =
         ArraySize(
            m_findings);

      if(finding_count == 0)
         return(true);

      if(ArrayResize(
            findings,
            finding_count) !=
         finding_count)
        {
         error_message =
            "Unable to allocate Optimization finding copy.";

         return(false);
        }

      for(int index = 0;
          index < finding_count;
          index++)
         findings[index] =
            m_findings[index];

      copied_count =
         finding_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return finding count.                                           |
   //+------------------------------------------------------------------+
   int FindingCount()
     {
      if(!m_initialized)
         return(0);

      return(
         ArraySize(
            m_findings));
     }

   //+------------------------------------------------------------------+
   //| Query capital-safety finding.                                   |
   //+------------------------------------------------------------------+
   bool HasCapitalSafetyVeto()
     {
      return(
         m_initialized &&
         m_capital_safety_veto_observed);
     }

   //+------------------------------------------------------------------+
   //| Return statistics.                                              |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSOptimizationValidatorStatistics &statistics,
      string                              &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Constraint Validator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationValidatorStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear findings.                                                 |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Constraint Validator is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_findings);

      m_next_finding_id =
         1;

      m_latest_validation_time =
         0;

      m_latest_clear_time =
         FTSOptimizationSafeCurrentTime();

      m_capital_safety_veto_observed =
         false;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Validator.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_findings);

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_finding_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_validation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_initialized =
         false;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Optimization Fitness Evaluator.                                  |
//+------------------------------------------------------------------+
class CFTSOptimizationFitnessEvaluator
  {
private:
   SFTSOptimizationConfig m_config;

   SFTSOptimizationFitness m_latest_fitness;

   SFTSOptimizationEvaluatorStatistics m_statistics;

   datetime m_initialization_time;
   datetime m_latest_evaluation_time;
   datetime m_latest_clear_time;
   datetime m_latest_shutdown_time;

   bool m_initialized;
   bool m_evaluation_available;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record Evaluator failure.                                       |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds.                                   |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Record evaluation latency.                                      |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_evaluation_microseconds)
         m_statistics.maximum_evaluation_microseconds =
            elapsed;

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Calculate one sample sufficiency component.                     |
   //+------------------------------------------------------------------+
   double SampleRatio(
      const int observed_count,
      const int required_count)
     {
      if(required_count <= 0)
         return(100.0);

      return(
         FTSOptimizationClamp(
            FTSOptimizationSafePercent(
               (double)observed_count,
               (double)required_count),
            0.0,
            100.0));
     }

   //+------------------------------------------------------------------+
   //| Calculate aggregate sample sufficiency.                         |
   //+------------------------------------------------------------------+
   double CalculateSampleSufficiency(
      SFTSOptimizationEvaluationPackage &evaluation,
      bool                              &sufficient)
     {
      const double trade_score =
         SampleRatio(
            evaluation.trade_sample_count,
            m_config.minimum_trade_samples);

      const double equity_score =
         SampleRatio(
            evaluation.equity_sample_count,
            m_config.minimum_equity_samples);

      const double execution_score =
         SampleRatio(
            evaluation.execution_sample_count,
            m_config.minimum_execution_samples);

      const double risk_score =
         SampleRatio(
            evaluation.risk_sample_count,
            m_config.minimum_risk_samples);

      const double recovery_score =
         SampleRatio(
            evaluation.recovery_sample_count,
            m_config.minimum_recovery_samples);

      sufficient =
         trade_score >= 100.0 &&
         equity_score >= 100.0 &&
         execution_score >= 100.0 &&
         risk_score >= 100.0 &&
         recovery_score >= 100.0;

      return(
         (trade_score+
          equity_score+
          execution_score+
          risk_score+
          recovery_score)/
         5.0);
     }

   //+------------------------------------------------------------------+
   //| Score signed metric around zero.                                |
   //+------------------------------------------------------------------+
   double ScoreSignedMetric(
      const double value,
      const double negative_limit,
      const double positive_limit)
     {
      if(value >= 0.0)
        {
         if(positive_limit <= 0.0)
            return(
               value > 0.0 ?
               100.0 :
               50.0);

         return(
            50.0+
            50.0*
            FTSOptimizationClamp(
               FTSOptimizationSafeDivide(
                  value,
                  positive_limit),
               0.0,
               1.0));
        }

      if(negative_limit <= 0.0)
         return(0.0);

      return(
         50.0-
         50.0*
         FTSOptimizationClamp(
            FTSOptimizationSafeDivide(
               MathAbs(value),
               negative_limit),
            0.0,
            1.0));
     }

   //+------------------------------------------------------------------+
   //| Calculate profit-factor score.                                  |
   //+------------------------------------------------------------------+
   double CalculateProfitFactorScore(
      const double profit_factor)
     {
      if(profit_factor <= 0.0)
         return(0.0);

      if(profit_factor >= 3.0)
         return(100.0);

      return(
         FTSOptimizationNormalize(
            profit_factor,
            0.0,
            3.0,
            FTS_OPTIMIZATION_OBJECTIVE_MAXIMIZE));
     }

   //+------------------------------------------------------------------+
   //| Calculate drawdown score.                                       |
   //+------------------------------------------------------------------+
   double CalculateDrawdownScore(
      const double drawdown_percent)
     {
      const double scoring_maximum =
         MathMax(
            1.0,
            m_config.maximum_allowed_drawdown_percent);

      return(
         FTSOptimizationNormalize(
            drawdown_percent,
            0.0,
            scoring_maximum,
            FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE));
     }

   //+------------------------------------------------------------------+
   //| Calculate execution-quality score.                              |
   //+------------------------------------------------------------------+
   double CalculateExecutionScore(
      SFTSOptimizationEvaluationPackage &evaluation)
     {
      const double fill_score =
         FTSOptimizationClamp(
            evaluation.execution_fill_rate_percent,
            0.0,
            100.0);

      const double rejection_score =
         100.0-
         FTSOptimizationClamp(
            evaluation.execution_rejection_rate_percent,
            0.0,
            100.0);

      double latency_score =
         100.0;

      if(evaluation.average_execution_latency_microseconds > 0.0)
        {
         latency_score =
            FTSOptimizationNormalize(
               evaluation.average_execution_latency_microseconds,
               0.0,
               1000000.0,
               FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE);
        }

      return(
         (fill_score+
          rejection_score+
          latency_score)/
         3.0);
     }

   //+------------------------------------------------------------------+
   //| Calculate risk-compliance score.                                |
   //+------------------------------------------------------------------+
   double CalculateRiskScore(
      SFTSOptimizationEvaluationPackage &evaluation)
     {
      const double veto_score =
         100.0-
         FTSOptimizationClamp(
            evaluation.risk_veto_rate_percent,
            0.0,
            100.0);

      const double drawdown_score =
         FTSOptimizationNormalize(
            evaluation.maximum_risk_drawdown_percent,
            0.0,
            MathMax(
               1.0,
               m_config.maximum_allowed_drawdown_percent),
            FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE);

      const double open_risk_score =
         FTSOptimizationNormalize(
            evaluation.maximum_open_risk_percent,
            0.0,
            10.0,
            FTS_OPTIMIZATION_OBJECTIVE_MINIMIZE);

      return(
         (veto_score+
          drawdown_score+
          open_risk_score)/
         3.0);
     }

   //+------------------------------------------------------------------+
   //| Calculate Recovery score.                                       |
   //+------------------------------------------------------------------+
   double CalculateRecoveryScore(
      SFTSOptimizationEvaluationPackage &evaluation)
     {
      const double healthy_score =
         FTSOptimizationClamp(
            evaluation.recovery_healthy_rate_percent,
            0.0,
            100.0);

      const double failure_score =
         100.0-
         FTSOptimizationClamp(
            evaluation.recovery_failure_rate_percent,
            0.0,
            100.0);

      const double veto_score =
         100.0-
         FTSOptimizationClamp(
            evaluation.recovery_veto_rate_percent,
            0.0,
            100.0);

      const double reconciliation_score =
         100.0-
         FTSOptimizationClamp(
            evaluation.recovery_reconciliation_rate_percent,
            0.0,
            100.0);

      return(
         (healthy_score+
          failure_score+
          veto_score+
          reconciliation_score)/
         4.0);
     }

   //+------------------------------------------------------------------+
   //| Calculate weighted objective score.                             |
   //+------------------------------------------------------------------+
   double CalculateWeightedScore(
      SFTSOptimizationFitness &fitness)
     {
      const double total_weight =
         m_config.TotalObjectiveWeight();

      if(total_weight <= 0.0)
         return(0.0);

      const double weighted_sum =
         fitness.net_profit_score*
            m_config.net_profit_weight+
         fitness.expectancy_score*
            m_config.expectancy_weight+
         fitness.profit_factor_score*
            m_config.profit_factor_weight+
         fitness.drawdown_score*
            m_config.drawdown_weight+
         fitness.stability_score*
            m_config.stability_weight+
         fitness.execution_quality_score*
            m_config.execution_quality_weight+
         fitness.risk_compliance_score*
            m_config.risk_compliance_weight+
         fitness.recovery_reliability_score*
            m_config.recovery_reliability_weight+
         fitness.sample_sufficiency_score*
            m_config.sample_sufficiency_weight;

      return(
         FTSOptimizationSafeDivide(
            weighted_sum,
            total_weight));
     }

   //+------------------------------------------------------------------+
   //| Record evaluation-stage statistic.                              |
   //+------------------------------------------------------------------+
   void RecordEvaluationStage(
      const ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE stage)
     {
      switch(stage)
        {
         case FTS_OPTIMIZATION_EVALUATION_STAGE_IN_SAMPLE:
            m_statistics.in_sample_evaluations++;
            break;

         case FTS_OPTIMIZATION_EVALUATION_STAGE_OUT_OF_SAMPLE:
            m_statistics.out_of_sample_evaluations++;
            break;

         case FTS_OPTIMIZATION_EVALUATION_STAGE_FORWARD_TEST:
            m_statistics.forward_test_evaluations++;
            break;

         case FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD:
            m_statistics.walk_forward_evaluations++;
            break;

         default:
            break;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationFitnessEvaluator()
     {
      m_config.SetDefaults();

      m_latest_fitness.Reset();

      m_statistics.Reset();

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         false;

      m_evaluation_available =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Initialize Evaluator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Optimization Fitness Evaluator is already initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Optimization Evaluator initialization time.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      m_latest_fitness.Reset();

      m_statistics.Reset();

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         true;

      m_evaluation_available =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one validated candidate.                               |
   //+------------------------------------------------------------------+
   bool EvaluateCandidate(
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationEvaluationPackage &evaluation,
      SFTSOptimizationFitness           &fitness,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      fitness.Reset();
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.evaluation_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Fitness Evaluator is not initialized.";

         m_statistics.failed_evaluations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(candidate.state !=
            FTS_OPTIMIZATION_CANDIDATE_VALIDATED ||
         !candidate.structurally_valid ||
         !candidate.individual_constraints_passed ||
         !candidate.cross_parameter_constraints_passed ||
         !candidate.risk_constraints_passed ||
         !candidate.capital_safety_passed)
        {
         error_message =
            "Optimization candidate has not passed constraint validation.";

         m_statistics.failed_evaluations++;

         RecordFailure(
            error_message);

         return(false);
        }

      string evaluation_error =
         "";

      if(!evaluation.Validate(
            evaluation_error))
        {
         error_message =
            evaluation_error;

         m_statistics.failed_evaluations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(evaluation.candidate_id !=
         candidate.candidate_id)
        {
         error_message =
            "Optimization evaluation candidate ID does not match the candidate.";

         m_statistics.failed_evaluations++;

         RecordFailure(
            error_message);

         return(false);
        }

      RecordEvaluationStage(
         evaluation.evaluation_stage);

      candidate.state =
         FTS_OPTIMIZATION_CANDIDATE_EVALUATING;

      bool sufficient_data =
         false;

      fitness.evaluation_id =
         evaluation.evaluation_id;

      fitness.candidate_id =
         candidate.candidate_id;

      fitness.evaluation_stage =
         evaluation.evaluation_stage;

      fitness.sample_sufficiency_score =
         CalculateSampleSufficiency(
            evaluation,
            sufficient_data);

      fitness.sufficient_data =
         sufficient_data;

      const double profit_scale =
         MathMax(
            1.0,
            MathAbs(
               evaluation.maximum_equity_drawdown_amount)*
            5.0);

      fitness.net_profit_score =
         ScoreSignedMetric(
            evaluation.net_profit,
            profit_scale,
            profit_scale);

      const double expectancy_scale =
         MathMax(
            1.0,
            MathAbs(evaluation.expectancy_amount)*
            2.0);

      fitness.expectancy_score =
         ScoreSignedMetric(
            evaluation.expectancy_amount,
            expectancy_scale,
            expectancy_scale);

      fitness.profit_factor_score =
         CalculateProfitFactorScore(
            evaluation.profit_factor);

      fitness.drawdown_score =
         CalculateDrawdownScore(
            evaluation.maximum_equity_drawdown_percent);

      fitness.stability_score =
         FTSOptimizationClamp(
            evaluation.stability_score_input,
            0.0,
            100.0);

      fitness.execution_quality_score =
         CalculateExecutionScore(
            evaluation);

      fitness.risk_compliance_score =
         CalculateRiskScore(
            evaluation);

      fitness.recovery_reliability_score =
         CalculateRecoveryScore(
            evaluation);

      fitness.observed_drawdown_percent =
         evaluation.maximum_equity_drawdown_percent;

      fitness.observed_expectancy =
         evaluation.expectancy_amount;

      fitness.observed_profit_factor =
         evaluation.profit_factor;

      fitness.observed_risk_veto_rate_percent =
         evaluation.risk_veto_rate_percent;

      fitness.observed_recovery_failure_rate_percent =
         evaluation.recovery_failure_rate_percent;

      fitness.drawdown_penalty =
         0.0;

      fitness.risk_veto_penalty =
         0.0;

      fitness.execution_penalty =
         0.0;

      fitness.recovery_penalty =
         0.0;

      fitness.insufficient_sample_penalty =
         0.0;

      if(evaluation.maximum_equity_drawdown_percent >
         m_config.maximum_allowed_drawdown_percent)
        {
         const double excess_ratio =
            FTSOptimizationSafeDivide(
               evaluation.maximum_equity_drawdown_percent-
               m_config.maximum_allowed_drawdown_percent,
               MathMax(
                  1.0,
                  m_config.maximum_allowed_drawdown_percent));

         fitness.drawdown_penalty =
            m_config.drawdown_penalty_weight*
            MathMax(
               1.0,
               excess_ratio);

         m_statistics.drawdown_rejections++;
        }

      if(evaluation.risk_veto_rate_percent >
            m_config.maximum_allowed_risk_veto_rate_percent ||
         evaluation.capital_safety_veto_observed)
        {
         fitness.risk_veto_penalty =
            m_config.risk_veto_penalty_weight;

         m_statistics.risk_veto_rejections++;
        }

      if(evaluation.execution_fill_rate_percent <
            m_config.minimum_execution_fill_rate_percent ||
         evaluation.execution_rejection_rate_percent >
            m_config.maximum_execution_rejection_rate_percent)
        {
         fitness.execution_penalty =
            m_config.execution_penalty_weight;

         m_statistics.execution_rejections++;
        }

      if(evaluation.recovery_failure_rate_percent >
            m_config.maximum_allowed_recovery_failure_rate_percent ||
         evaluation.recovery_veto_rate_percent >
            m_config.maximum_allowed_recovery_veto_rate_percent ||
         evaluation.reconciliation_observed)
        {
         fitness.recovery_penalty =
            m_config.recovery_penalty_weight;

         m_statistics.recovery_rejections++;
        }

      if(!sufficient_data)
        {
         fitness.insufficient_sample_penalty =
            m_config.insufficient_sample_penalty_weight;

         m_statistics.insufficient_data_rejections++;
        }

      fitness.total_penalty =
         fitness.drawdown_penalty+
         fitness.risk_veto_penalty+
         fitness.execution_penalty+
         fitness.recovery_penalty+
         fitness.insufficient_sample_penalty;

      fitness.weighted_raw_score =
         CalculateWeightedScore(
            fitness);

      fitness.normalized_score =
         FTSOptimizationClamp(
            fitness.weighted_raw_score-
            fitness.total_penalty,
            0.0,
            100.0);

      fitness.capital_safety_veto =
         evaluation.capital_safety_veto_observed ||
         (m_config.reject_excessive_drawdown &&
          evaluation.maximum_equity_drawdown_percent >
             m_config.maximum_allowed_drawdown_percent) ||
         (m_config.reject_risk_veto &&
          evaluation.risk_veto_rate_percent >
             m_config.maximum_allowed_risk_veto_rate_percent) ||
         (m_config.reject_recovery_veto &&
          (evaluation.recovery_veto_rate_percent >
              m_config.maximum_allowed_recovery_veto_rate_percent ||
           evaluation.reconciliation_observed));

      fitness.out_of_sample_validated =
         evaluation.evaluation_stage ==
            FTS_OPTIMIZATION_EVALUATION_STAGE_OUT_OF_SAMPLE ||
         evaluation.evaluation_stage ==
            FTS_OPTIMIZATION_EVALUATION_STAGE_FORWARD_TEST ||
         evaluation.evaluation_stage ==
            FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD;

      const bool sample_requirement_passed =
         sufficient_data ||
         !m_config.reject_insufficient_data;

      const bool out_of_sample_requirement_passed =
         !m_config.require_out_of_sample_validation ||
         fitness.out_of_sample_validated;

      fitness.recommendation_eligible =
         !fitness.capital_safety_veto &&
         sample_requirement_passed &&
         out_of_sample_requirement_passed &&
         !evaluation.empty_dataset &&
         !evaluation.stale_data &&
         !evaluation.partial_data;

      fitness.calculation_time =
         FTSOptimizationSafeCurrentTime();

      fitness.valid =
         true;

      if(fitness.capital_safety_veto)
        {
         fitness.message =
            "Optimization fitness calculated, but capital-safety veto blocks recommendation.";
        }
      else
      if(!sufficient_data)
        {
         fitness.message =
            "Optimization fitness calculated with insufficient evaluation samples.";
        }
      else
      if(!out_of_sample_requirement_passed)
        {
         fitness.message =
            "Optimization fitness calculated, but out-of-sample validation is required.";
        }
      else
        {
         fitness.message =
            "Optimization fitness calculated successfully.";
        }

      fitness.error_message =
         "";

      string fitness_error =
         "";

      if(!fitness.Validate(
            fitness_error))
        {
         candidate.state =
            FTS_OPTIMIZATION_CANDIDATE_REJECTED;

         error_message =
            fitness_error;

         m_statistics.failed_evaluations++;

         RecordLatency(
            start_microseconds);

         RecordFailure(
            error_message);

         return(false);
        }

      candidate.fitness =
         fitness;

      candidate.evaluated =
         true;

      candidate.evaluation_time =
         fitness.calculation_time;

      candidate.state =
         FTS_OPTIMIZATION_CANDIDATE_EVALUATED;

      candidate.message =
         fitness.message;

      candidate.error_message =
         "";

      m_latest_fitness =
         fitness;

      m_latest_evaluation_time =
         fitness.calculation_time;

      m_evaluation_available =
         true;

      m_statistics.latest_evaluation_time =
         fitness.calculation_time;

      RecordLatency(
         start_microseconds);

      const bool hard_rejected =
         fitness.capital_safety_veto ||
         (m_config.reject_insufficient_data &&
          !fitness.sufficient_data);

      operation_result.operation_id =
         evaluation.evaluation_id;

      operation_result.result =
         fitness.capital_safety_veto ?
            FTS_OPTIMIZATION_RESULT_CAPITAL_SAFETY_VETO :
         hard_rejected ?
            FTS_OPTIMIZATION_RESULT_INSUFFICIENT_DATA :
         fitness.recommendation_eligible ?
            FTS_OPTIMIZATION_RESULT_COMPLETED :
            FTS_OPTIMIZATION_RESULT_COMPLETED_WITH_WARNING;

      operation_result.operation_time =
         fitness.calculation_time;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         hard_rejected ?
         0 :
         1;

      operation_result.rejected_count =
         hard_rejected ?
         1 :
         0;

      operation_result.elapsed_microseconds =
         ResolveElapsedMicroseconds(
            start_microseconds);

      operation_result.completed =
         true;

      operation_result.successful =
         !hard_rejected;

      operation_result.warning =
         !fitness.recommendation_eligible;

      operation_result.capital_safety_veto =
         fitness.capital_safety_veto;

      operation_result.valid =
         true;

      operation_result.message =
         fitness.message;

      operation_result.error_message =
         hard_rejected ?
         fitness.message :
         "";

      if(hard_rejected)
        {
         m_statistics.rejected_evaluations++;

         error_message =
            fitness.message;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_evaluations++;

      if(!fitness.recommendation_eligible)
         m_statistics.warning_evaluations++;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest fitness.                                          |
   //+------------------------------------------------------------------+
   bool GetLatestFitness(
      SFTSOptimizationFitness &fitness,
      string                  &error_message)
     {
      fitness.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_evaluation_available ||
         !m_latest_fitness.valid)
        {
         error_message =
            "Latest Optimization fitness is unavailable.";

         return(false);
        }

      fitness =
         m_latest_fitness;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Evaluator statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSOptimizationEvaluatorStatistics &statistics,
      string                              &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Fitness Evaluator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationEvaluatorStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query evaluation availability.                                  |
   //+------------------------------------------------------------------+
   bool HasEvaluation()
     {
      return(
         m_initialized &&
         m_evaluation_available);
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear latest evaluation state.                                  |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Fitness Evaluator is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_fitness.Reset();

      m_latest_evaluation_time =
         0;

      m_latest_clear_time =
         FTSOptimizationSafeCurrentTime();

      m_evaluation_available =
         false;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Evaluator.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_latest_fitness.Reset();

      m_statistics.Reset();

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_initialized =
         false;

      m_evaluation_available =
         false;

      m_last_error =
         "";
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 24 Part 6 - Ranking, Recommendation, and Top-Level Engine  |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Deep-copy one Optimization candidate.                            |
//+------------------------------------------------------------------+
bool FTSCopyOptimizationCandidate(
   SFTSOptimizationCandidate &source,
   SFTSOptimizationCandidate &destination,
   string                    &error_message)
  {
   destination.Reset();

   error_message =
      "";

   destination.candidate_id =
      source.candidate_id;

   destination.generation_index =
      source.generation_index;

   destination.generation_mode =
      source.generation_mode;

   destination.state =
      source.state;

   destination.parameter_count =
      source.parameter_count;

   if(source.parameter_count > 0)
     {
      if(ArrayResize(
            destination.parameter_values,
            source.parameter_count) !=
         source.parameter_count)
        {
         destination.Reset();

         error_message =
            "Unable to allocate Optimization candidate parameter copy.";

         return(false);
        }

      for(int index = 0;
          index < source.parameter_count;
          index++)
        {
         destination.parameter_values[index] =
            source.parameter_values[index];
        }
     }

   destination.fingerprint =
      source.fingerprint;

   destination.structurally_valid =
      source.structurally_valid;

   destination.individual_constraints_passed =
      source.individual_constraints_passed;

   destination.cross_parameter_constraints_passed =
      source.cross_parameter_constraints_passed;

   destination.risk_constraints_passed =
      source.risk_constraints_passed;

   destination.capital_safety_passed =
      source.capital_safety_passed;

   destination.duplicate =
      source.duplicate;

   destination.evaluated =
      source.evaluated;

   destination.ranked =
      source.ranked;

   destination.recommended =
      source.recommended;

   destination.valid =
      source.valid;

   destination.generation_time =
      source.generation_time;

   destination.validation_time =
      source.validation_time;

   destination.evaluation_time =
      source.evaluation_time;

   destination.ranking_time =
      source.ranking_time;

   destination.rank =
      source.rank;

   destination.fitness =
      source.fitness;

   destination.message =
      source.message;

   destination.error_message =
      source.error_message;

   return(true);
  }

//+------------------------------------------------------------------+
//| Evaluation-history record.                                       |
//+------------------------------------------------------------------+
struct SFTSOptimizationEvaluationHistoryRecord
  {
   ulong history_id;
   ulong evaluation_id;
   ulong candidate_id;

   ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE evaluation_stage;
   ENUM_FTS_OPTIMIZATION_RESULT result;

   datetime evaluation_time;

   SFTSOptimizationEvaluationPackage evaluation;
   SFTSOptimizationFitness fitness;

   bool accepted;
   bool warning;
   bool capital_safety_veto;
   bool recommendation_eligible;
   bool valid;

   string candidate_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      history_id =
         0;

      evaluation_id =
         0;

      candidate_id =
         0;

      evaluation_stage =
         FTS_OPTIMIZATION_EVALUATION_STAGE_NONE;

      result =
         FTS_OPTIMIZATION_RESULT_NONE;

      evaluation_time =
         0;

      evaluation.Reset();
      fitness.Reset();

      accepted =
         false;

      warning =
         false;

      capital_safety_veto =
         false;

      recommendation_eligible =
         false;

      valid =
         false;

      candidate_fingerprint =
         "";

      message =
         "";

      error_message =
         "";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error =
         "";

      if(!valid)
        {
         validation_error =
            "Optimization evaluation-history record is not marked valid.";

         return(false);
        }

      if(history_id == 0 ||
         evaluation_id == 0 ||
         candidate_id == 0 ||
         evaluation_time <= 0 ||
         StringLen(candidate_fingerprint) == 0)
        {
         validation_error =
            "Optimization evaluation-history identity is invalid.";

         return(false);
        }

      if(evaluation_stage <=
            FTS_OPTIMIZATION_EVALUATION_STAGE_NONE ||
         evaluation_stage >
            FTS_OPTIMIZATION_EVALUATION_STAGE_WALK_FORWARD)
        {
         validation_error =
            "Optimization evaluation-history stage is invalid.";

         return(false);
        }

      if(result <=
            FTS_OPTIMIZATION_RESULT_NONE ||
         result >
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR)
        {
         validation_error =
            "Optimization evaluation-history result is invalid.";

         return(false);
        }

      string evaluation_error =
         "";

      if(!evaluation.Validate(
            evaluation_error))
        {
         validation_error =
            "Optimization evaluation-history package is invalid: "+
            evaluation_error;

         return(false);
        }

      string fitness_error =
         "";

      if(!fitness.Validate(
            fitness_error))
        {
         validation_error =
            "Optimization evaluation-history fitness is invalid: "+
            fitness_error;

         return(false);
        }

      if(capital_safety_veto &&
         recommendation_eligible)
        {
         validation_error =
            "Vetoed evaluation history cannot be recommendation eligible.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Top-level Optimization Engine health.                            |
//+------------------------------------------------------------------+
struct SFTSOptimizationEngineHealth
  {
   ENUM_FTS_OPTIMIZATION_ENGINE_STATE engine_state;
   ENUM_FTS_OPTIMIZATION_RESULT latest_result;

   datetime evaluation_time;
   datetime configuration_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_candidate_time;
   datetime latest_evaluation_time;
   datetime latest_ranking_time;
   datetime latest_recommendation_time;

   int parameter_count;
   int candidate_count;
   int validated_candidate_count;
   int rejected_candidate_count;
   int evaluated_candidate_count;
   int ranked_candidate_count;
   int evaluation_history_count;

   bool configured;
   bool initialized;
   bool running;

   bool registry_initialized;
   bool generator_initialized;
   bool validator_initialized;
   bool evaluator_initialized;
   bool ranking_initialized;

   bool parameters_available;
   bool candidates_available;
   bool evaluations_available;
   bool ranking_available;
   bool recommendation_available;

   bool capital_safety_veto_observed;
   bool live_parameter_application_permitted;
   bool external_approval_required;

   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      engine_state =
         FTS_OPTIMIZATION_ENGINE_UNINITIALIZED;

      latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      evaluation_time =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_start_time =
         0;

      latest_stop_time =
         0;

      latest_candidate_time =
         0;

      latest_evaluation_time =
         0;

      latest_ranking_time =
         0;

      latest_recommendation_time =
         0;

      parameter_count =
         0;

      candidate_count =
         0;

      validated_candidate_count =
         0;

      rejected_candidate_count =
         0;

      evaluated_candidate_count =
         0;

      ranked_candidate_count =
         0;

      evaluation_history_count =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      registry_initialized =
         false;

      generator_initialized =
         false;

      validator_initialized =
         false;

      evaluator_initialized =
         false;

      ranking_initialized =
         false;

      parameters_available =
         false;

      candidates_available =
         false;

      evaluations_available =
         false;

      ranking_available =
         false;

      recommendation_available =
         false;

      capital_safety_veto_observed =
         false;

      live_parameter_application_permitted =
         false;

      external_approval_required =
         true;

      operational =
         false;

      valid =
         false;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate evaluation-history record.                              |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationEvaluationHistoryRecord(
   SFTSOptimizationEvaluationHistoryRecord &record,
   string                                  &error_message)
  {
   return(
      record.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate Engine health.                                         |
//+------------------------------------------------------------------+
bool FTSValidateOptimizationEngineHealth(
   SFTSOptimizationEngineHealth &health,
   string                       &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Optimization Engine health is not marked valid.";

      return(false);
     }

   if(health.engine_state <
         FTS_OPTIMIZATION_ENGINE_UNINITIALIZED ||
      health.engine_state >
         FTS_OPTIMIZATION_ENGINE_SHUTDOWN ||
      health.evaluation_time <= 0)
     {
      error_message =
         "Optimization Engine health identity is invalid.";

      return(false);
     }

   if(health.parameter_count < 0 ||
      health.candidate_count < 0 ||
      health.validated_candidate_count < 0 ||
      health.rejected_candidate_count < 0 ||
      health.evaluated_candidate_count < 0 ||
      health.ranked_candidate_count < 0 ||
      health.evaluation_history_count < 0)
     {
      error_message =
         "Optimization Engine health contains negative counts.";

      return(false);
     }

   if(health.running &&
      (!health.initialized ||
       !health.registry_initialized ||
       !health.generator_initialized ||
       !health.validator_initialized ||
       !health.evaluator_initialized ||
       !health.ranking_initialized))
     {
      error_message =
         "Running Optimization Engine has an unavailable subsystem.";

      return(false);
     }

   if(health.live_parameter_application_permitted)
     {
      error_message =
         "Optimization Engine health cannot permit live parameter application.";

      return(false);
     }

   if(!health.external_approval_required)
     {
      error_message =
         "Optimization Engine health must require external approval.";

      return(false);
     }

   if(health.operational &&
      (!health.running ||
       !health.parameters_available))
     {
      error_message =
         "Optimization Engine operational state is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Optimization Ranking Engine.                                     |
//+------------------------------------------------------------------+
class CFTSOptimizationRankingEngine
  {
private:
   SFTSOptimizationConfig m_config;

   SFTSOptimizationCandidate m_ranked_candidates[];
   SFTSOptimizationRankedCandidate m_ranked_records[];

   SFTSOptimizationRecommendation m_recommendation;
   SFTSOptimizationRankingStatistics m_statistics;

   ulong m_next_recommendation_id;

   datetime m_initialization_time;
   datetime m_latest_ranking_time;
   datetime m_latest_recommendation_time;
   datetime m_latest_clear_time;
   datetime m_latest_shutdown_time;

   bool m_initialized;
   bool m_ranking_available;
   bool m_recommendation_available;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record Ranking failure.                                         |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds.                                   |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Record ranking latency.                                         |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong elapsed =
         ResolveElapsedMicroseconds(
            start_microseconds);

      m_statistics.cumulative_ranking_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_ranking_microseconds)
         m_statistics.maximum_ranking_microseconds =
            elapsed;

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Determine candidate ranking eligibility.                        |
   //+------------------------------------------------------------------+
   bool CandidateEligible(
      SFTSOptimizationCandidate &candidate)
     {
      if(!candidate.valid ||
         !candidate.evaluated ||
         candidate.state !=
            FTS_OPTIMIZATION_CANDIDATE_EVALUATED ||
         !candidate.structurally_valid ||
         !candidate.individual_constraints_passed ||
         !candidate.cross_parameter_constraints_passed ||
         !candidate.risk_constraints_passed ||
         !candidate.capital_safety_passed ||
         !candidate.fitness.valid ||
         candidate.fitness.capital_safety_veto ||
         !candidate.fitness.sufficient_data)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count tie-break category.                                       |
   //+------------------------------------------------------------------+
   void RecordTieBreak(
      SFTSOptimizationCandidate &first,
      SFTSOptimizationCandidate &second)
     {
      const double tolerance =
         m_config.numeric_tolerance;

      if(FTSOptimizationAlmostEqual(
            first.fitness.normalized_score,
            second.fitness.normalized_score,
            tolerance))
        {
         m_statistics.score_tie_breaks++;

         if(FTSOptimizationAlmostEqual(
               first.fitness.observed_drawdown_percent,
               second.fitness.observed_drawdown_percent,
               tolerance))
           {
            m_statistics.drawdown_tie_breaks++;

            if(FTSOptimizationAlmostEqual(
                  first.fitness.observed_expectancy,
                  second.fitness.observed_expectancy,
                  tolerance))
              {
               m_statistics.expectancy_tie_breaks++;

               if(FTSOptimizationAlmostEqual(
                     first.fitness.sample_sufficiency_score,
                     second.fitness.sample_sufficiency_score,
                     tolerance))
                 {
                  m_statistics.sample_tie_breaks++;
                  m_statistics.candidate_id_tie_breaks++;
                 }
              }
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Swap candidates.                                                |
   //+------------------------------------------------------------------+
   bool SwapCandidates(
      SFTSOptimizationCandidate &first,
      SFTSOptimizationCandidate &second,
      string                    &error_message)
     {
      error_message =
         "";

      SFTSOptimizationCandidate temporary;
      temporary.Reset();

      if(!FTSCopyOptimizationCandidate(
            first,
            temporary,
            error_message))
         return(false);

      SFTSOptimizationCandidate first_copy;
      first_copy.Reset();

      if(!FTSCopyOptimizationCandidate(
            second,
            first_copy,
            error_message))
         return(false);

      SFTSOptimizationCandidate second_copy;
      second_copy.Reset();

      if(!FTSCopyOptimizationCandidate(
            temporary,
            second_copy,
            error_message))
         return(false);

      first =
         first_copy;

      second =
         second_copy;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationRankingEngine()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_ranked_candidates);

      ArrayFree(
         m_ranked_records);

      m_recommendation.Reset();
      m_statistics.Reset();

      m_next_recommendation_id =
         1;

      m_initialization_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Initialize Ranking Engine.                                      |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Optimization Ranking Engine is already initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Optimization Ranking initialization time.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_ranked_candidates);

      ArrayFree(
         m_ranked_records);

      m_recommendation.Reset();
      m_statistics.Reset();

      m_next_recommendation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         0;

      m_initialized =
         true;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Rank eligible candidates deterministically.                     |
   //+------------------------------------------------------------------+
   bool RankCandidates(
      SFTSOptimizationCandidate       &candidates[],
      const int                        candidate_count,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.ranking_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Ranking Engine is not initialized.";

         m_statistics.failed_rankings++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(candidate_count <= 0 ||
         candidate_count >
            ArraySize(candidates))
        {
         error_message =
            "Optimization ranking candidate count is invalid.";

         m_statistics.failed_rankings++;

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_ranked_candidates);

      ArrayFree(
         m_ranked_records);

      m_recommendation.Reset();

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_statistics.candidates_received +=
         (ulong)candidate_count;

      int eligible_count =
         0;

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(CandidateEligible(
               candidates[index]))
            eligible_count++;
         else
            m_statistics.candidates_excluded++;
        }

      if(eligible_count == 0)
        {
         m_statistics.empty_rankings++;

         const datetime current_time =
            FTSOptimizationSafeCurrentTime();

         operation_result.operation_id =
            (ulong)MathMax(
               1,
               candidate_count);

         operation_result.result =
            FTS_OPTIMIZATION_RESULT_EMPTY;

         operation_result.operation_time =
            current_time;

         operation_result.requested_count =
            candidate_count;

         operation_result.accepted_count =
            0;

         operation_result.rejected_count =
            candidate_count;

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.completed =
            true;

         operation_result.successful =
            false;

         operation_result.warning =
            false;

         operation_result.capital_safety_veto =
            false;

         operation_result.valid =
            true;

         operation_result.message =
            "No eligible Optimization candidates are available for ranking.";

         operation_result.error_message =
            operation_result.message;

         error_message =
            operation_result.error_message;

         RecordFailure(
            error_message);

         return(false);
        }

      if(ArrayResize(
            m_ranked_candidates,
            eligible_count) !=
         eligible_count)
        {
         error_message =
            "Unable to allocate Optimization ranked-candidate storage.";

         m_statistics.failed_rankings++;

         RecordFailure(
            error_message);

         return(false);
        }

      int destination_index =
         0;

      for(int source_index = 0;
          source_index < candidate_count;
          source_index++)
        {
         if(!CandidateEligible(
               candidates[source_index]))
            continue;

         string copy_error =
            "";

         if(!FTSCopyOptimizationCandidate(
               candidates[source_index],
               m_ranked_candidates[destination_index],
               copy_error))
           {
            ArrayFree(
               m_ranked_candidates);

            error_message =
               copy_error;

            m_statistics.failed_rankings++;

            RecordFailure(
               error_message);

            return(false);
           }

         destination_index++;
        }

      for(int first = 0;
          first < eligible_count-1;
          first++)
        {
         for(int second = first+1;
             second < eligible_count;
             second++)
           {
            RecordTieBreak(
               m_ranked_candidates[first],
               m_ranked_candidates[second]);

            const ENUM_FTS_OPTIMIZATION_COMPARISON_RESULT comparison =
               FTSOptimizationCompareCandidates(
                  m_ranked_candidates[first],
                  m_ranked_candidates[second],
                  m_config.numeric_tolerance);

            if(comparison ==
               FTS_OPTIMIZATION_COMPARISON_SECOND_BETTER)
              {
               if(!SwapCandidates(
                     m_ranked_candidates[first],
                     m_ranked_candidates[second],
                     error_message))
                 {
                  ArrayFree(
                     m_ranked_candidates);

                  m_statistics.failed_rankings++;

                  RecordFailure(
                     error_message);

                  return(false);
                 }
              }
           }
        }

      const datetime ranking_time =
         FTSOptimizationSafeCurrentTime();

      if(ArrayResize(
            m_ranked_records,
            eligible_count) !=
         eligible_count)
        {
         ArrayFree(
            m_ranked_candidates);

         error_message =
            "Unable to allocate Optimization ranking records.";

         m_statistics.failed_rankings++;

         RecordFailure(
            error_message);

         return(false);
        }

      for(int index = 0;
          index < eligible_count;
          index++)
        {
         const int rank =
            index+
            1;

         m_ranked_candidates[index].rank =
            rank;

         m_ranked_candidates[index].ranked =
            true;

         m_ranked_candidates[index].ranking_time =
            ranking_time;

         m_ranked_candidates[index].state =
            FTS_OPTIMIZATION_CANDIDATE_RANKED;

         m_ranked_candidates[index].message =
            StringFormat(
               "Optimization candidate ranked at position %d.",
               rank);

         m_ranked_records[index].Reset();

         m_ranked_records[index].candidate_id =
            m_ranked_candidates[index].candidate_id;

         m_ranked_records[index].rank =
            rank;

         m_ranked_records[index].normalized_score =
            m_ranked_candidates[index].fitness.normalized_score;

         m_ranked_records[index].weighted_raw_score =
            m_ranked_candidates[index].fitness.weighted_raw_score;

         m_ranked_records[index].drawdown_percent =
            m_ranked_candidates[index].fitness.observed_drawdown_percent;

         m_ranked_records[index].expectancy_amount =
            m_ranked_candidates[index].fitness.observed_expectancy;

         m_ranked_records[index].sample_sufficiency_score =
            m_ranked_candidates[index].fitness.sample_sufficiency_score;

         m_ranked_records[index].ranking_time =
            ranking_time;

         m_ranked_records[index].capital_safety_passed =
            m_ranked_candidates[index].capital_safety_passed &&
            !m_ranked_candidates[index].fitness.capital_safety_veto;

         m_ranked_records[index].recommendation_eligible =
            m_ranked_candidates[index].fitness.recommendation_eligible;

         m_ranked_records[index].valid =
            true;

         m_ranked_records[index].fingerprint =
            m_ranked_candidates[index].fingerprint;

         m_ranked_records[index].message =
            StringFormat(
               "Optimization ranking record %d.",
               rank);

         m_ranked_records[index].error_message =
            "";

         string record_error =
            "";

         if(!m_ranked_records[index].Validate(
               record_error))
           {
            ArrayFree(
               m_ranked_candidates);

            ArrayFree(
               m_ranked_records);

            error_message =
               record_error;

            m_statistics.failed_rankings++;

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_latest_ranking_time =
         ranking_time;

      m_ranking_available =
         true;

      m_statistics.successful_rankings++;

      m_statistics.candidates_ranked +=
         (ulong)eligible_count;

      m_statistics.latest_ranking_time =
         ranking_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      operation_result.operation_id =
         m_ranked_candidates[0].candidate_id;

      operation_result.result =
         FTS_OPTIMIZATION_RESULT_COMPLETED;

      operation_result.operation_time =
         ranking_time;

      operation_result.requested_count =
         candidate_count;

      operation_result.accepted_count =
         eligible_count;

      operation_result.rejected_count =
         candidate_count-
         eligible_count;

      operation_result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      operation_result.completed =
         true;

      operation_result.successful =
         true;

      operation_result.warning =
         eligible_count <
         candidate_count;

      operation_result.capital_safety_veto =
         false;

      operation_result.valid =
         true;

      operation_result.message =
         "Optimization candidates ranked successfully.";

      operation_result.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build recommendation from rank-one candidate.                   |
   //+------------------------------------------------------------------+
   bool BuildRecommendation(
      SFTSOptimizationRecommendation &recommendation,
      SFTSOptimizationOperationResult &operation_result,
      string                         &error_message)
     {
      recommendation.Reset();
      operation_result.Reset();

      error_message =
         "";

      m_statistics.recommendation_attempts++;

      if(!m_initialized ||
         !m_ranking_available ||
         ArraySize(m_ranked_candidates) == 0)
        {
         error_message =
            "Optimization ranking is unavailable.";

         m_statistics.failed_recommendations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_next_recommendation_id == 0)
        {
         error_message =
            "Optimization recommendation identifier overflow.";

         m_statistics.failed_recommendations++;

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationCandidate best;
      best.Reset();

      if(!FTSCopyOptimizationCandidate(
            m_ranked_candidates[0],
            best,
            error_message))
        {
         m_statistics.failed_recommendations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(best.rank != 1 ||
         !best.ranked ||
         !best.capital_safety_passed ||
         !best.fitness.valid ||
         best.fitness.capital_safety_veto ||
         !best.fitness.sufficient_data ||
         !best.fitness.recommendation_eligible)
        {
         error_message =
            "Rank-one Optimization candidate is not recommendation eligible.";

         m_statistics.failed_recommendations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      recommendation.recommendation_id =
         m_next_recommendation_id;

      m_next_recommendation_id++;

      recommendation.candidate_id =
         best.candidate_id;

      recommendation.rank =
         1;

      recommendation.state =
         FTS_OPTIMIZATION_RECOMMENDATION_PENDING_APPROVAL;

      recommendation.recommendation_time =
         current_time;

      recommendation.expiration_time =
         0;

      recommendation.normalized_score =
         best.fitness.normalized_score;

      recommendation.observed_drawdown_percent =
         best.fitness.observed_drawdown_percent;

      recommendation.observed_expectancy =
         best.fitness.observed_expectancy;

      recommendation.observed_profit_factor =
         best.fitness.observed_profit_factor;

      recommendation.approval_required =
         true;

      recommendation.live_application_permitted =
         false;

      recommendation.capital_safety_passed =
         true;

      recommendation.sufficient_data =
         best.fitness.sufficient_data;

      recommendation.out_of_sample_validation_required =
         m_config.require_out_of_sample_validation;

      recommendation.out_of_sample_validated =
         best.fitness.out_of_sample_validated;

      recommendation.valid =
         true;

      recommendation.candidate_fingerprint =
         best.fingerprint;

      recommendation.message =
         "Optimization recommendation created for external review and approval.";

      recommendation.error_message =
         "";

      string validation_error =
         "";

      if(!recommendation.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_recommendations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_ranked_candidates[0].recommended =
         true;

      m_ranked_candidates[0].state =
         FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED;

      m_ranked_candidates[0].message =
         "Optimization candidate selected for external-review recommendation.";

      m_recommendation =
         recommendation;

      m_latest_recommendation_time =
         current_time;

      m_recommendation_available =
         true;

      m_statistics.successful_recommendations++;

      m_statistics.latest_recommendation_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      operation_result.operation_id =
         recommendation.recommendation_id;

      operation_result.result =
         FTS_OPTIMIZATION_RESULT_COMPLETED;

      operation_result.operation_time =
         current_time;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.rejected_count =
         0;

      operation_result.elapsed_microseconds =
         0;

      operation_result.completed =
         true;

      operation_result.successful =
         true;

      operation_result.warning =
         false;

      operation_result.capital_safety_veto =
         false;

      operation_result.valid =
         true;

      operation_result.message =
         recommendation.message;

      operation_result.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return best ranked candidate.                                   |
   //+------------------------------------------------------------------+
   bool GetBestCandidate(
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_ranking_available ||
         ArraySize(m_ranked_candidates) == 0)
        {
         error_message =
            "Best Optimization candidate is unavailable.";

         return(false);
        }

      return(
         FTSCopyOptimizationCandidate(
            m_ranked_candidates[0],
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return candidate by rank.                                       |
   //+------------------------------------------------------------------+
   bool GetCandidateByRank(
      const int rank,
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_ranking_available ||
         rank <= 0 ||
         rank >
            ArraySize(m_ranked_candidates))
        {
         error_message =
            "Optimization candidate rank is unavailable.";

         return(false);
        }

      return(
         FTSCopyOptimizationCandidate(
            m_ranked_candidates[rank-1],
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy ranked candidate records.                                  |
   //+------------------------------------------------------------------+
   bool CopyRankedCandidates(
      SFTSOptimizationRankedCandidate &records[],
      int                             &copied_count,
      string                          &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !m_ranking_available)
        {
         error_message =
            "Optimization ranking records are unavailable.";

         return(false);
        }

      const int record_count =
         ArraySize(
            m_ranked_records);

      if(record_count == 0)
         return(true);

      if(ArrayResize(
            records,
            record_count) !=
         record_count)
        {
         error_message =
            "Unable to allocate Optimization ranking-record copy.";

         return(false);
        }

      for(int index = 0;
          index < record_count;
          index++)
         records[index] =
            m_ranked_records[index];

      copied_count =
         record_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest recommendation.                                   |
   //+------------------------------------------------------------------+
   bool GetRecommendation(
      SFTSOptimizationRecommendation &recommendation,
      string                         &error_message)
     {
      recommendation.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_recommendation_available ||
         !m_recommendation.valid)
        {
         error_message =
            "Optimization recommendation is unavailable.";

         return(false);
        }

      recommendation =
         m_recommendation;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Ranking statistics.                                      |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSOptimizationRankingStatistics &statistics,
      string                            &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Ranking Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationRankingStatistics(
            statistics,
            error_message));
     }

   bool HasRanking()
     {
      return(
         m_initialized &&
         m_ranking_available);
     }

   bool HasRecommendation()
     {
      return(
         m_initialized &&
         m_recommendation_available);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear ranking and recommendation state.                         |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Ranking Engine is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_ranked_candidates);

      ArrayFree(
         m_ranked_records);

      m_recommendation.Reset();

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_clear_time =
         FTSOptimizationSafeCurrentTime();

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Ranking Engine.                                        |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_ranked_candidates);

      ArrayFree(
         m_ranked_records);

      m_config.SetDefaults();

      m_recommendation.Reset();
      m_statistics.Reset();

      m_next_recommendation_id =
         1;

      m_initialization_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_clear_time =
         0;

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_initialized =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Top-Level Optimization Engine.                                   |
//+------------------------------------------------------------------+
class CFTSOptimizationEngine
  {
private:
   SFTSOptimizationConfig m_config;

   CFTSOptimizationParameterRegistry m_registry;
   CFTSOptimizationCandidateGenerator m_generator;
   CFTSOptimizationConstraintValidator m_validator;
   CFTSOptimizationFitnessEvaluator m_evaluator;
   CFTSOptimizationRankingEngine m_ranking;

   SFTSOptimizationCandidate m_candidates[];
   SFTSOptimizationEvaluationHistoryRecord m_evaluation_history[];

   SFTSOptimizationRecommendation m_latest_recommendation;
   SFTSOptimizationEngineStatistics m_statistics;

   ENUM_FTS_OPTIMIZATION_ENGINE_STATE m_state;
   ENUM_FTS_OPTIMIZATION_RESULT m_latest_result;

   ulong m_next_history_id;

   datetime m_configuration_time;
   datetime m_initialization_time;
   datetime m_latest_start_time;
   datetime m_latest_stop_time;
   datetime m_latest_candidate_time;
   datetime m_latest_evaluation_time;
   datetime m_latest_ranking_time;
   datetime m_latest_recommendation_time;
   datetime m_latest_failure_time;
   datetime m_latest_shutdown_time;

   bool m_configured;
   bool m_initialized;
   bool m_running;
   bool m_ranking_available;
   bool m_recommendation_available;
   bool m_capital_safety_veto_observed;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Record top-level failure.                                       |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_last_error =
         error_message;

      m_latest_failure_time =
         current_time;

      m_statistics.latest_failure_time =
         current_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Runtime-active query.                                           |
   //+------------------------------------------------------------------+
   bool RuntimeActive()
     {
      return(
         m_initialized &&
         m_running &&
         (m_state ==
            FTS_OPTIMIZATION_ENGINE_RUNNING ||
          m_state ==
            FTS_OPTIMIZATION_ENGINE_READY ||
          m_state ==
            FTS_OPTIMIZATION_ENGINE_COMPLETED));
     }

   //+------------------------------------------------------------------+
   //| Find canonical candidate index.                                 |
   //+------------------------------------------------------------------+
   int FindCandidateIndexById(
      const ulong candidate_id)
     {
      if(candidate_id == 0)
         return(-1);

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].candidate_id ==
            candidate_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Append canonical candidate.                                     |
   //+------------------------------------------------------------------+
   bool AppendCandidate(
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      error_message =
         "";

      if(FindCandidateIndexById(
            candidate.candidate_id) >= 0)
        {
         error_message =
            "Optimization candidate ID already exists in canonical storage.";

         return(false);
        }

      const int current_count =
         ArraySize(
            m_candidates);

      if(current_count >=
         m_config.maximum_candidates)
        {
         error_message =
            "Top-level Optimization candidate capacity has been reached.";

         return(false);
        }

      const int new_count =
         current_count+
         1;

      if(ArrayResize(
            m_candidates,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand top-level Optimization candidate storage.";

         return(false);
        }

      if(!FTSCopyOptimizationCandidate(
            candidate,
            m_candidates[current_count],
            error_message))
        {
         ArrayResize(
            m_candidates,
            current_count);

         return(false);
        }

      m_latest_candidate_time =
         candidate.generation_time;

      m_statistics.latest_candidate_time =
         candidate.generation_time;

      m_statistics.candidates_generated++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append generated candidate batch.                               |
   //+------------------------------------------------------------------+
   bool AppendGeneratedCandidates(
      SFTSOptimizationCandidate &generated_candidates[],
      const int                  generated_count,
      string                    &error_message)
     {
      error_message =
         "";

      for(int index = 0;
          index < generated_count;
          index++)
        {
         if(!AppendCandidate(
               generated_candidates[index],
               error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append evaluation-history record.                               |
   //+------------------------------------------------------------------+
   bool AppendEvaluationHistory(
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationEvaluationPackage &evaluation,
      SFTSOptimizationFitness           &fitness,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      error_message =
         "";

      if(!m_config.retain_evaluation_history)
         return(true);

      if(m_next_history_id == 0)
        {
         error_message =
            "Optimization evaluation-history identifier overflow.";

         return(false);
        }

      SFTSOptimizationEvaluationHistoryRecord record;
      record.Reset();

      record.history_id =
         m_next_history_id;

      m_next_history_id++;

      record.evaluation_id =
         evaluation.evaluation_id;

      record.candidate_id =
         candidate.candidate_id;

      record.evaluation_stage =
         evaluation.evaluation_stage;

      record.result =
         operation_result.result;

      record.evaluation_time =
         fitness.calculation_time;

      record.evaluation =
         evaluation;

      record.fitness =
         fitness;

      record.accepted =
         operation_result.successful;

      record.warning =
         operation_result.warning;

      record.capital_safety_veto =
         fitness.capital_safety_veto;

      record.recommendation_eligible =
         fitness.recommendation_eligible;

      record.valid =
         true;

      record.candidate_fingerprint =
         candidate.fingerprint;

      record.message =
         fitness.message;

      record.error_message =
         operation_result.error_message;

      string validation_error =
         "";

      if(!record.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      int current_count =
         ArraySize(
            m_evaluation_history);

      if(current_count >=
         m_config.maximum_history_records)
        {
         for(int index = 1;
             index < current_count;
             index++)
           {
            m_evaluation_history[index-1] =
               m_evaluation_history[index];
           }

         current_count =
            m_config.maximum_history_records-
            1;

         ArrayResize(
            m_evaluation_history,
            current_count);
        }

      const int new_count =
         current_count+
         1;

      if(ArrayResize(
            m_evaluation_history,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Optimization evaluation-history storage.";

         return(false);
        }

      m_evaluation_history[current_count] =
         record;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count candidate state.                                          |
   //+------------------------------------------------------------------+
   int CountCandidatesByState(
      const ENUM_FTS_OPTIMIZATION_CANDIDATE_STATE state)
     {
      int count =
         0;

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].state ==
            state)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count evaluated candidates.                                     |
   //+------------------------------------------------------------------+
   int EvaluatedCandidateCountInternal()
     {
      int count =
         0;

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].evaluated)
            count++;
        }

      return(count);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOptimizationEngine()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_candidates);

      ArrayFree(
         m_evaluation_history);

      m_latest_recommendation.Reset();
      m_statistics.Reset();

      m_state =
         FTS_OPTIMIZATION_ENGINE_UNINITIALIZED;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_next_history_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_candidate_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_failure_time =
         0;

      m_latest_shutdown_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Configure Engine.                                               |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSOptimizationConfig &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      m_statistics.configuration_attempts++;

      if(m_initialized ||
         m_running)
        {
         error_message =
            "Optimization Engine cannot be configured after initialization.";

         m_statistics.failed_configurations++;

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_configurations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSOptimizationSafeCurrentTime();

      m_config =
         configuration;

      m_configuration_time =
         current_time;

      m_state =
         FTS_OPTIMIZATION_ENGINE_CONFIGURED;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_configured =
         true;

      m_statistics.successful_configurations++;

      m_statistics.configuration_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Optimization subsystems transactionally.         |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(!m_configured)
        {
         error_message =
            "Optimization Engine is not configured.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_initialized)
        {
         error_message =
            "Optimization Engine is already initialized.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_state =
         FTS_OPTIMIZATION_ENGINE_INITIALIZING;

      string component_error =
         "";

      if(!m_registry.Initialize(
            m_config,
            component_error))
        {
         m_state =
            FTS_OPTIMIZATION_ENGINE_FAILED;

         error_message =
            "Optimization Registry initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.Initialize(
            m_config,
            component_error))
        {
         m_registry.Shutdown();

         m_state =
            FTS_OPTIMIZATION_ENGINE_FAILED;

         error_message =
            "Optimization Generator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_validator.Initialize(
            m_config,
            component_error))
        {
         m_generator.Shutdown();
         m_registry.Shutdown();

         m_state =
            FTS_OPTIMIZATION_ENGINE_FAILED;

         error_message =
            "Optimization Validator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_evaluator.Initialize(
            m_config,
            component_error))
        {
         m_validator.Shutdown();
         m_generator.Shutdown();
         m_registry.Shutdown();

         m_state =
            FTS_OPTIMIZATION_ENGINE_FAILED;

         error_message =
            "Optimization Evaluator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_ranking.Initialize(
            m_config,
            component_error))
        {
         m_evaluator.Shutdown();
         m_validator.Shutdown();
         m_generator.Shutdown();
         m_registry.Shutdown();

         m_state =
            FTS_OPTIMIZATION_ENGINE_FAILED;

         error_message =
            "Optimization Ranking initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      ArrayFree(
         m_candidates);

      ArrayFree(
         m_evaluation_history);

      m_latest_recommendation.Reset();

      m_next_history_id =
         1;

      m_initialization_time =
         FTSOptimizationSafeCurrentTime();

      m_initialized =
         true;

      m_running =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_capital_safety_veto_observed =
         false;

      m_state =
         FTS_OPTIMIZATION_ENGINE_READY;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_statistics.successful_initializations++;

      m_statistics.initialization_time =
         m_initialization_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Engine.                                                   |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.start_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         m_statistics.failed_starts++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Optimization Engine is already running.";

         m_statistics.failed_starts++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_running =
         true;

      m_state =
         FTS_OPTIMIZATION_ENGINE_RUNNING;

      m_latest_start_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.successful_starts++;

      m_statistics.latest_start_time =
         m_latest_start_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Engine.                                                    |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.stop_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         m_statistics.failed_stops++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Optimization Engine is already stopped.";

         m_statistics.failed_stops++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_running =
         false;

      m_state =
         FTS_OPTIMIZATION_ENGINE_STOPPED;

      m_latest_stop_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.successful_stops++;

      m_statistics.latest_stop_time =
         m_latest_stop_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   bool Restart(
      string &error_message)
     {
      error_message =
         "";

      if(m_running &&
         !Stop(error_message))
         return(false);

      return(
         Start(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Register one parameter.                                         |
   //+------------------------------------------------------------------+
   bool RegisterParameter(
      SFTSOptimizationParameterDefinition &definition,
      SFTSOptimizationOperationResult      &operation_result,
      string                               &error_message)
     {
      if(!RuntimeActive())
        {
         operation_result.Reset();

         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      const bool result =
         m_registry.RegisterParameter(
            definition,
            operation_result,
            error_message);

      if(result)
        {
         m_statistics.parameters_registered +=
            (ulong)operation_result.accepted_count;

         m_latest_result =
            operation_result.result;
        }
      else
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER;

         RecordFailure(
            error_message);
        }

      return(result);
     }

   //+------------------------------------------------------------------+
   //| Register parameter batch.                                       |
   //+------------------------------------------------------------------+
   bool RegisterParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      const int                            definition_count,
      SFTSOptimizationOperationResult     &operation_result,
      string                              &error_message)
     {
      if(!RuntimeActive())
        {
         operation_result.Reset();

         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      const bool result =
         m_registry.RegisterParameters(
            definitions,
            definition_count,
            operation_result,
            error_message);

      if(result)
        {
         m_statistics.parameters_registered +=
            (ulong)operation_result.accepted_count;

         m_latest_result =
            operation_result.result;
        }
      else
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER;

         RecordFailure(
            error_message);
        }

      return(result);
     }

   //+------------------------------------------------------------------+
   //| Generate explicit candidate.                                    |
   //+------------------------------------------------------------------+
   bool GenerateExplicitCandidate(
      SFTSOptimizationParameterValue  &values[],
      const int                        value_count,
      SFTSOptimizationCandidate       &candidate,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.GenerateExplicitCandidate(
            m_registry,
            values,
            value_count,
            candidate,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         m_statistics.candidates_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!AppendCandidate(
            candidate,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate one random candidate.                                  |
   //+------------------------------------------------------------------+
   bool GenerateRandomCandidate(
      SFTSOptimizationCandidate       &candidate,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.GenerateRandomCandidate(
            m_registry,
            candidate,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         m_statistics.candidates_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!AppendCandidate(
            candidate,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate random candidate batch.                                |
   //+------------------------------------------------------------------+
   bool GenerateRandomCandidates(
      const int                        requested_count,
      SFTSOptimizationCandidate       &generated_candidates[],
      int                             &generated_count,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.GenerateRandomCandidates(
            m_registry,
            requested_count,
            generated_candidates,
            generated_count,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         m_statistics.candidates_rejected +=
            (ulong)MathMax(
               0,
               requested_count);

         RecordFailure(
            error_message);

         return(false);
        }

      if(!AppendGeneratedCandidates(
            generated_candidates,
            generated_count,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate full grid.                                             |
   //+------------------------------------------------------------------+
   bool GenerateGridCandidates(
      SFTSOptimizationCandidate       &generated_candidates[],
      int                             &generated_count,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.GenerateGridCandidates(
            m_registry,
            generated_candidates,
            generated_count,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!AppendGeneratedCandidates(
            generated_candidates,
            generated_count,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Generate hybrid candidate batch.                                |
   //+------------------------------------------------------------------+
   bool GenerateHybridCandidates(
      const int                        requested_count,
      SFTSOptimizationCandidate       &generated_candidates[],
      int                             &generated_count,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      ArrayFree(
         generated_candidates);

      generated_count =
         0;

      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_generator.GenerateHybridCandidates(
            m_registry,
            requested_count,
            generated_candidates,
            generated_count,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!AppendGeneratedCandidates(
            generated_candidates,
            generated_count,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate canonical candidate.                                   |
   //+------------------------------------------------------------------+
   bool ValidateCandidate(
      const ulong                      candidate_id,
      SFTSOptimizationCandidate       &candidate,
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      const int index =
         FindCandidateIndexById(
            candidate_id);

      if(index < 0)
        {
         error_message =
            "Optimization candidate is not stored.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER;

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationCandidate working_candidate;
      working_candidate.Reset();

      if(!FTSCopyOptimizationCandidate(
            m_candidates[index],
            working_candidate,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      const bool result =
         m_validator.ValidateCandidate(
            m_registry,
            working_candidate,
            operation_result,
            error_message);

      m_candidates[index].Reset();

      string copy_error =
         "";

      if(!FTSCopyOptimizationCandidate(
            working_candidate,
            m_candidates[index],
            copy_error))
        {
         error_message =
            copy_error;

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!FTSCopyOptimizationCandidate(
            working_candidate,
            candidate,
            copy_error))
        {
         error_message =
            copy_error;

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_result =
         operation_result.valid ?
         operation_result.result :
         result ?
            FTS_OPTIMIZATION_RESULT_COMPLETED :
            FTS_OPTIMIZATION_RESULT_CONSTRAINT_REJECTED;

      if(!result)
        {
         m_statistics.candidates_rejected++;

         if(operation_result.capital_safety_veto)
           {
            m_capital_safety_veto_observed =
               true;

            m_statistics.capital_safety_vetoes++;
           }

         RecordFailure(
            error_message);
        }

      return(result);
     }

   //+------------------------------------------------------------------+
   //| Validate every generated candidate.                             |
   //+------------------------------------------------------------------+
   bool ValidateAllCandidates(
      int    &validated_count,
      int    &rejected_count,
      string &error_message)
     {
      validated_count =
         0;

      rejected_count =
         0;

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(candidate_count == 0)
        {
         error_message =
            "No Optimization candidates are available.";

         return(false);
        }

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].state !=
            FTS_OPTIMIZATION_CANDIDATE_GENERATED)
            continue;

         SFTSOptimizationCandidate candidate;
         candidate.Reset();

         SFTSOptimizationOperationResult operation_result;
         operation_result.Reset();

         string validation_error =
            "";

         if(ValidateCandidate(
               m_candidates[index].candidate_id,
               candidate,
               operation_result,
               validation_error))
            validated_count++;
         else
            rejected_count++;
        }

      if(validated_count == 0)
        {
         error_message =
            "No Optimization candidates passed validation.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one validated candidate.                               |
   //+------------------------------------------------------------------+
   bool EvaluateCandidate(
      const ulong                        candidate_id,
      SFTSOptimizationEvaluationPackage &evaluation,
      SFTSOptimizationCandidate         &candidate,
      SFTSOptimizationOperationResult   &operation_result,
      string                            &error_message)
     {
      candidate.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      const int index =
         FindCandidateIndexById(
            candidate_id);

      if(index < 0)
        {
         error_message =
            "Optimization candidate is not stored.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INVALID_PARAMETER;

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationCandidate working_candidate;
      working_candidate.Reset();

      if(!FTSCopyOptimizationCandidate(
            m_candidates[index],
            working_candidate,
            error_message))
        {
         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationFitness fitness;
      fitness.Reset();

      const bool evaluation_result =
         m_evaluator.EvaluateCandidate(
            working_candidate,
            evaluation,
            fitness,
            operation_result,
            error_message);

      m_candidates[index].Reset();

      string copy_error =
         "";

      if(!FTSCopyOptimizationCandidate(
            working_candidate,
            m_candidates[index],
            copy_error))
        {
         error_message =
            copy_error;

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!FTSCopyOptimizationCandidate(
            working_candidate,
            candidate,
            copy_error))
        {
         error_message =
            copy_error;

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

         RecordFailure(
            error_message);

         return(false);
        }

      if(working_candidate.evaluated &&
         fitness.valid)
        {
         string history_error =
            "";

         if(!AppendEvaluationHistory(
               working_candidate,
               evaluation,
               fitness,
               operation_result,
               history_error))
           {
            error_message =
               history_error;

            m_latest_result =
               FTS_OPTIMIZATION_RESULT_INTERNAL_ERROR;

            RecordFailure(
               error_message);

            return(false);
           }

         m_statistics.candidates_evaluated++;

         m_latest_evaluation_time =
            fitness.calculation_time;

         m_statistics.latest_evaluation_time =
            fitness.calculation_time;
        }

      m_latest_result =
         operation_result.valid ?
         operation_result.result :
         evaluation_result ?
            FTS_OPTIMIZATION_RESULT_COMPLETED :
            FTS_OPTIMIZATION_RESULT_EVALUATION_FAILED;

      if(fitness.capital_safety_veto)
        {
         m_capital_safety_veto_observed =
            true;

         m_statistics.capital_safety_vetoes++;

         if(evaluation.maximum_equity_drawdown_percent >
            m_config.maximum_allowed_drawdown_percent)
            m_statistics.excessive_drawdown_rejections++;
        }

      if(!fitness.sufficient_data)
         m_statistics.insufficient_data_rejections++;

      if(!evaluation_result)
         RecordFailure(
            error_message);

      return(evaluation_result);
     }

   //+------------------------------------------------------------------+
   //| Rank evaluated candidates.                                      |
   //+------------------------------------------------------------------+
   bool RankCandidates(
      SFTSOptimizationOperationResult &operation_result,
      string                          &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive())
        {
         error_message =
            "Optimization Engine is not running.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_NOT_RUNNING;

         RecordFailure(
            error_message);

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(!m_ranking.RankCandidates(
            m_candidates,
            candidate_count,
            operation_result,
            error_message))
        {
         m_ranking_available =
            false;

         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_EMPTY;

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSOptimizationRankedCandidate records[];
      ArrayFree(
         records);

      int ranked_count =
         0;

      string copy_error =
         "";

      if(m_ranking.CopyRankedCandidates(
            records,
            ranked_count,
            copy_error))
        {
         for(int record_index = 0;
             record_index < ranked_count;
             record_index++)
           {
            const int candidate_index =
               FindCandidateIndexById(
                  records[record_index].candidate_id);

            if(candidate_index < 0)
               continue;

            m_candidates[candidate_index].rank =
               records[record_index].rank;

            m_candidates[candidate_index].ranked =
               true;

            m_candidates[candidate_index].ranking_time =
               records[record_index].ranking_time;

            m_candidates[candidate_index].state =
               FTS_OPTIMIZATION_CANDIDATE_RANKED;
           }
        }

      ArrayFree(
         records);

      m_ranking_available =
         true;

      m_recommendation_available =
         false;

      m_latest_recommendation.Reset();

      m_latest_ranking_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_ranking_time =
         m_latest_ranking_time;

      m_statistics.candidates_ranked +=
         (ulong)ranked_count;

      m_state =
         FTS_OPTIMIZATION_ENGINE_COMPLETED;

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build external-review recommendation.                           |
   //+------------------------------------------------------------------+
   bool BuildRecommendation(
      SFTSOptimizationRecommendation &recommendation,
      SFTSOptimizationOperationResult &operation_result,
      string                         &error_message)
     {
      recommendation.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeActive() ||
         !m_ranking_available)
        {
         error_message =
            "Optimization ranking is unavailable.";

         m_latest_result =
            FTS_OPTIMIZATION_RESULT_EMPTY;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_ranking.BuildRecommendation(
            recommendation,
            operation_result,
            error_message))
        {
         m_latest_result =
            operation_result.valid ?
            operation_result.result :
            FTS_OPTIMIZATION_RESULT_VALIDATION_FAILED;

         RecordFailure(
            error_message);

         return(false);
        }

      const int candidate_index =
         FindCandidateIndexById(
            recommendation.candidate_id);

      if(candidate_index >= 0)
        {
         m_candidates[candidate_index].recommended =
            true;

         m_candidates[candidate_index].state =
            FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED;

         m_candidates[candidate_index].message =
            "Optimization candidate recommended for external review.";
        }

      m_latest_recommendation =
         recommendation;

      m_latest_recommendation_time =
         recommendation.recommendation_time;

      m_recommendation_available =
         true;

      m_statistics.recommendations_created++;

      m_statistics.latest_recommendation_time =
         recommendation.recommendation_time;

      m_latest_result =
         operation_result.result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Parameter queries.                                              |
   //+------------------------------------------------------------------+
   bool GetParameterById(
      const ulong parameter_id,
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      return(
         m_registry.GetParameterById(
            parameter_id,
            definition,
            error_message));
     }

   bool GetParameterByKey(
      const string parameter_key,
      SFTSOptimizationParameterDefinition &definition,
      string                              &error_message)
     {
      return(
         m_registry.GetParameterByKey(
            parameter_key,
            definition,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return canonical candidate by ID.                               |
   //+------------------------------------------------------------------+
   bool GetCandidateById(
      const ulong candidate_id,
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int index =
         FindCandidateIndexById(
            candidate_id);

      if(index < 0)
        {
         error_message =
            "Optimization candidate is unavailable.";

         return(false);
        }

      return(
         FTSCopyOptimizationCandidate(
            m_candidates[index],
            candidate,
            error_message));
     }

   bool GetBestCandidate(
      SFTSOptimizationCandidate &candidate,
      string                    &error_message)
     {
      return(
         m_ranking.GetBestCandidate(
            candidate,
            error_message));
     }

   bool GetRecommendation(
      SFTSOptimizationRecommendation &recommendation,
      string                         &error_message)
     {
      recommendation.Reset();

      error_message =
         "";

      if(!m_recommendation_available)
        {
         error_message =
            "Optimization recommendation is unavailable.";

         return(false);
        }

      recommendation =
         m_latest_recommendation;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Engine health.                                           |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSOptimizationEngineHealth &health,
      string                       &error_message)
     {
      health.Reset();

      error_message =
         "";

      health.engine_state =
         m_state;

      health.latest_result =
         m_latest_result;

      health.evaluation_time =
         FTSOptimizationSafeCurrentTime();

      health.configuration_time =
         m_configuration_time;

      health.initialization_time =
         m_initialization_time;

      health.latest_start_time =
         m_latest_start_time;

      health.latest_stop_time =
         m_latest_stop_time;

      health.latest_candidate_time =
         m_latest_candidate_time;

      health.latest_evaluation_time =
         m_latest_evaluation_time;

      health.latest_ranking_time =
         m_latest_ranking_time;

      health.latest_recommendation_time =
         m_latest_recommendation_time;

      health.parameter_count =
         m_registry.ParameterCount();

      health.candidate_count =
         ArraySize(
            m_candidates);

      health.validated_candidate_count =
         CountCandidatesByState(
            FTS_OPTIMIZATION_CANDIDATE_VALIDATED);

      health.rejected_candidate_count =
         CountCandidatesByState(
            FTS_OPTIMIZATION_CANDIDATE_REJECTED);

      health.evaluated_candidate_count =
         EvaluatedCandidateCountInternal();

      health.ranked_candidate_count =
         CountCandidatesByState(
            FTS_OPTIMIZATION_CANDIDATE_RANKED)+
         CountCandidatesByState(
            FTS_OPTIMIZATION_CANDIDATE_RECOMMENDED);

      health.evaluation_history_count =
         ArraySize(
            m_evaluation_history);

      health.configured =
         m_configured;

      health.initialized =
         m_initialized;

      health.running =
         m_running;

      health.registry_initialized =
         m_registry.IsInitialized();

      health.generator_initialized =
         m_generator.IsInitialized();

      health.validator_initialized =
         m_validator.IsInitialized();

      health.evaluator_initialized =
         m_evaluator.IsInitialized();

      health.ranking_initialized =
         m_ranking.IsInitialized();

      health.parameters_available =
         health.parameter_count > 0;

      health.candidates_available =
         health.candidate_count > 0;

      health.evaluations_available =
         health.evaluated_candidate_count > 0;

      health.ranking_available =
         m_ranking_available;

      health.recommendation_available =
         m_recommendation_available;

      health.capital_safety_veto_observed =
         m_capital_safety_veto_observed;

      health.live_parameter_application_permitted =
         false;

      health.external_approval_required =
         true;

      health.operational =
         RuntimeActive() &&
         health.parameters_available &&
         !m_config.allow_live_parameter_application;

      health.valid =
         true;

      health.message =
         health.operational ?
         "Optimization Engine is operational for offline candidate research." :
         "Optimization Engine is not operational.";

      health.last_error =
         m_last_error;

      return(
         FTSValidateOptimizationEngineHealth(
            health,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy parameters.                                                |
   //+------------------------------------------------------------------+
   bool CopyParameters(
      SFTSOptimizationParameterDefinition &definitions[],
      int                                 &copied_count,
      string                              &error_message)
     {
      return(
         m_registry.CopyParameters(
            definitions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy all canonical candidates.                                  |
   //+------------------------------------------------------------------+
   bool CopyCandidates(
      SFTSOptimizationCandidate &candidates[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         candidates);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(candidate_count == 0)
         return(true);

      if(ArrayResize(
            candidates,
            candidate_count) !=
         candidate_count)
        {
         error_message =
            "Unable to allocate Optimization candidate copy.";

         return(false);
        }

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(!FTSCopyOptimizationCandidate(
               m_candidates[index],
               candidates[index],
               error_message))
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            return(false);
           }
        }

      copied_count =
         candidate_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy rejected candidates.                                       |
   //+------------------------------------------------------------------+
   bool CopyRejectedCandidates(
      SFTSOptimizationCandidate &candidates[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         candidates);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(m_candidates[index].state !=
            FTS_OPTIMIZATION_CANDIDATE_REJECTED)
            continue;

         const int new_count =
            copied_count+
            1;

         if(ArrayResize(
               candidates,
               new_count) !=
            new_count)
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            error_message =
               "Unable to allocate rejected Optimization candidate copy.";

            return(false);
           }

         if(!FTSCopyOptimizationCandidate(
               m_candidates[index],
               candidates[copied_count],
               error_message))
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            return(false);
           }

         copied_count =
            new_count;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy evaluated candidates.                                      |
   //+------------------------------------------------------------------+
   bool CopyEvaluatedCandidates(
      SFTSOptimizationCandidate &candidates[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         candidates);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         if(!m_candidates[index].evaluated)
            continue;

         const int new_count =
            copied_count+
            1;

         if(ArrayResize(
               candidates,
               new_count) !=
            new_count)
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            error_message =
               "Unable to allocate evaluated Optimization candidate copy.";

            return(false);
           }

         if(!FTSCopyOptimizationCandidate(
               m_candidates[index],
               candidates[copied_count],
               error_message))
           {
            ArrayFree(
               candidates);

            copied_count =
               0;

            return(false);
           }

         copied_count =
            new_count;
        }

      return(true);
     }

   bool CopyRankedCandidates(
      SFTSOptimizationRankedCandidate &records[],
      int                             &copied_count,
      string                          &error_message)
     {
      return(
         m_ranking.CopyRankedCandidates(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy evaluation history.                                        |
   //+------------------------------------------------------------------+
   bool CopyEvaluationHistory(
      SFTSOptimizationEvaluationHistoryRecord &history[],
      int                                     &copied_count,
      string                                  &error_message)
     {
      ArrayFree(
         history);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int history_count =
         ArraySize(
            m_evaluation_history);

      if(history_count == 0)
         return(true);

      if(ArrayResize(
            history,
            history_count) !=
         history_count)
        {
         error_message =
            "Unable to allocate Optimization evaluation-history copy.";

         return(false);
        }

      for(int index = 0;
          index < history_count;
          index++)
         history[index] =
            m_evaluation_history[index];

      copied_count =
         history_count;

      return(true);
     }

   bool CopyConstraintFindings(
      SFTSOptimizationConstraintFinding &findings[],
      int                               &copied_count,
      string                            &error_message)
     {
      return(
         m_validator.CopyFindings(
            findings,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Statistics facades.                                             |
   //+------------------------------------------------------------------+
   bool GetRegistryStatistics(
      SFTSOptimizationRegistryStatistics &statistics,
      string                             &error_message)
     {
      return(
         m_registry.GetStatistics(
            statistics,
            error_message));
     }

   bool GetGeneratorStatistics(
      SFTSOptimizationGeneratorStatistics &statistics,
      string                              &error_message)
     {
      return(
         m_generator.GetStatistics(
            statistics,
            error_message));
     }

   bool GetValidatorStatistics(
      SFTSOptimizationValidatorStatistics &statistics,
      string                              &error_message)
     {
      return(
         m_validator.GetStatistics(
            statistics,
            error_message));
     }

   bool GetEvaluatorStatistics(
      SFTSOptimizationEvaluatorStatistics &statistics,
      string                              &error_message)
     {
      return(
         m_evaluator.GetStatistics(
            statistics,
            error_message));
     }

   bool GetRankingStatistics(
      SFTSOptimizationRankingStatistics &statistics,
      string                            &error_message)
     {
      return(
         m_ranking.GetStatistics(
            statistics,
            error_message));
     }

   bool GetEngineStatistics(
      SFTSOptimizationEngineStatistics &statistics,
      string                           &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateOptimizationEngineStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Clear candidates and dependent state.                           |
   //+------------------------------------------------------------------+
   bool ClearCandidates(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_candidates);

      ArrayFree(
         m_evaluation_history);

      if(!m_generator.Clear(
            error_message))
         return(false);

      if(!m_validator.Clear(
            error_message))
         return(false);

      if(!m_evaluator.Clear(
            error_message))
         return(false);

      if(!m_ranking.Clear(
            error_message))
         return(false);

      m_latest_recommendation.Reset();

      m_next_history_id =
         1;

      m_latest_candidate_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_capital_safety_veto_observed =
         false;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_statistics.clear_operations++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear evaluations while retaining generated candidates.         |
   //+------------------------------------------------------------------+
   bool ClearEvaluations(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         m_candidates[index].fitness.Reset();

         m_candidates[index].evaluated =
            false;

         m_candidates[index].ranked =
            false;

         m_candidates[index].recommended =
            false;

         m_candidates[index].evaluation_time =
            0;

         m_candidates[index].ranking_time =
            0;

         m_candidates[index].rank =
            0;

         if(m_candidates[index].capital_safety_passed)
            m_candidates[index].state =
               FTS_OPTIMIZATION_CANDIDATE_VALIDATED;
         else
            m_candidates[index].state =
               FTS_OPTIMIZATION_CANDIDATE_REJECTED;
        }

      ArrayFree(
         m_evaluation_history);

      if(!m_evaluator.Clear(
            error_message))
         return(false);

      if(!m_ranking.Clear(
            error_message))
         return(false);

      m_latest_recommendation.Reset();

      m_next_history_id =
         1;

      m_latest_evaluation_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_statistics.clear_operations++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear ranking only.                                             |
   //+------------------------------------------------------------------+
   bool ClearRanking(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      if(!m_ranking.Clear(
            error_message))
         return(false);

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int index = 0;
          index < candidate_count;
          index++)
        {
         m_candidates[index].ranked =
            false;

         m_candidates[index].recommended =
            false;

         m_candidates[index].ranking_time =
            0;

         m_candidates[index].rank =
            0;

         if(m_candidates[index].evaluated)
            m_candidates[index].state =
               FTS_OPTIMIZATION_CANDIDATE_EVALUATED;
        }

      m_latest_recommendation.Reset();

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_statistics.clear_operations++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear all Optimization runtime state including parameters.      |
   //+------------------------------------------------------------------+
   bool ClearOptimizationState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Optimization Engine is not initialized.";

         return(false);
        }

      if(!ClearCandidates(
            error_message))
         return(false);

      if(!m_registry.Clear(
            error_message))
         return(false);

      m_statistics.clear_operations++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset to unconfigured state.                                    |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         error_message =
            "Running Optimization Engine cannot be reset.";

         return(false);
        }

      m_ranking.Shutdown();
      m_evaluator.Shutdown();
      m_validator.Shutdown();
      m_generator.Shutdown();
      m_registry.Shutdown();

      m_config.SetDefaults();

      ArrayFree(
         m_candidates);

      ArrayFree(
         m_evaluation_history);

      m_latest_recommendation.Reset();
      m_statistics.Reset();

      m_state =
         FTS_OPTIMIZATION_ENGINE_UNINITIALIZED;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_next_history_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_candidate_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_ranking_time =
         0;

      m_latest_recommendation_time =
         0;

      m_latest_failure_time =
         0;

      m_latest_shutdown_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Engine.                                                |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         if(!Stop(
               error_message))
            return(false);
        }

      m_ranking.Shutdown();
      m_evaluator.Shutdown();
      m_validator.Shutdown();
      m_generator.Shutdown();
      m_registry.Shutdown();

      ArrayFree(
         m_candidates);

      ArrayFree(
         m_evaluation_history);

      m_latest_recommendation.Reset();

      m_latest_shutdown_time =
         FTSOptimizationSafeCurrentTime();

      m_statistics.latest_shutdown_time =
         m_latest_shutdown_time;

      m_statistics.shutdown_operations++;

      m_state =
         FTS_OPTIMIZATION_ENGINE_SHUTDOWN;

      m_latest_result =
         FTS_OPTIMIZATION_RESULT_NONE;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_ranking_available =
         false;

      m_recommendation_available =
         false;

      m_capital_safety_veto_observed =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| State queries.                                                  |
   //+------------------------------------------------------------------+
   ENUM_FTS_OPTIMIZATION_ENGINE_STATE State()
     {
      return(m_state);
     }

   ENUM_FTS_OPTIMIZATION_RESULT LatestResult()
     {
      return(m_latest_result);
     }

   bool IsConfigured()
     {
      return(m_configured);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(RuntimeActive());
     }

   bool IsOperational()
     {
      return(
         RuntimeActive() &&
         m_registry.ParameterCount() > 0 &&
         !m_config.allow_live_parameter_application);
     }

   bool HasParameters()
     {
      return(
         m_initialized &&
         m_registry.ParameterCount() > 0);
     }

   bool HasCandidates()
     {
      return(
         m_initialized &&
         ArraySize(m_candidates) > 0);
     }

   bool HasEvaluations()
     {
      return(
         m_initialized &&
         EvaluatedCandidateCountInternal() > 0);
     }

   bool HasRanking()
     {
      return(
         m_initialized &&
         m_ranking_available);
     }

   bool HasRecommendation()
     {
      return(
         m_initialized &&
         m_recommendation_available);
     }

   int ParameterCount()
     {
      return(m_registry.ParameterCount());
     }

   int CandidateCount()
     {
      if(!m_initialized)
         return(0);

      return(
         ArraySize(
            m_candidates));
     }

   int EvaluationHistoryCount()
     {
      if(!m_initialized)
         return(0);

      return(
         ArraySize(
            m_evaluation_history));
     }
  };

#endif
//+------------------------------------------------------------------+