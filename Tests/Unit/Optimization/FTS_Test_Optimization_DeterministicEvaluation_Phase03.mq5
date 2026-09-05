#property strict
#property script_show_confirm false

// Program 23, Phase 03 -- deterministic-evaluation audit for Optimization/FTS_OptimizationEngine.mqh.
// Acceptance criterion (PGM-23-offline-optimization.md): "Running the same evaluation twice produces
// byte-identical results." Certification requirement: regression comparison.
//
// Phase 01 established, by direct code read, that the mechanisms this claim depends on are all
// structurally deterministic when SFTSOptimizationConfig.deterministic_mode==true (the default):
//   - the candidate generator's PRNG is seeded purely from configuration.random_seed in that mode (no
//     clock/tick entropy);
//   - the PRNG itself is a textbook PCG linear-congruential step, fully reproducible given the same seed
//     and call sequence;
//   - candidate fingerprinting canonically sorts parameter values before a deterministic FNV-1a hash;
//   - candidate comparison/ranking uses a fully deterministic tie-break chain ending in candidate_id (a
//     strict total order) -- no randomness;
//   - fitness scoring is pure arithmetic over the caller-supplied evaluation package -- no live data, no
//     wall-clock-dependent branching in the score itself.
//
// This test proves the claim by real execution rather than code trace alone: it runs the ENTIRE pipeline
// (Configure -> Initialize -> Start -> RegisterParameters -> GenerateRandomCandidates -> ValidateAll ->
// EvaluateCandidate (each) -> RankCandidates -> BuildRecommendation) twice, from two completely
// independent CFTSOptimizationEngine instances, with identical configuration (including the same fixed
// random_seed and deterministic_mode=true) and identical hand-built inputs, then asserts every observable
// output -- candidate IDs, fingerprints, fitness scores, ranking order, and the final recommendation --
// is byte-identical between the two runs.
//
// Per Phase 01's documented scope nuance: deterministic_mode is an explicit opt-in default; a caller who
// sets it to false accepts non-deterministic Random/Hybrid generation by design (clock/tick entropy
// enters the seed). That is not tested here as a "failure" -- it is the certified mode's contrast case,
// not a defect, and non-determinism under an explicit opt-out is not something a single script execution
// could meaningfully demonstrate as a regression anyway.
//
// Pure/computational: constructs engines and hand-built structs directly; zero broker calls, zero trades.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Optimization/FTS_OptimizationEngine.mqh>

#define FTS_TEST_OPT_CANDIDATE_COUNT 5

void BuildTestConfig(
   SFTSOptimizationConfig &config)
  {
   config.SetDefaults();
   config.deterministic_mode = true;
   config.random_seed = 20260802;
   config.configuration_name = "Phase03_DeterminismTest";
  }

void BuildParameterDefinitions(
   SFTSOptimizationParameterDefinition &definitions[])
  {
   ArrayResize(definitions, 3);

   definitions[0].Reset();
   definitions[0].parameter_id = 1;
   definitions[0].parameter_key = "risk_percent";
   definitions[0].display_name = "Risk Percent";
   definitions[0].category = "risk";
   definitions[0].parameter_type = FTS_OPTIMIZATION_PARAMETER_DOUBLE;
   definitions[0].minimum_numeric_value = 0.5;
   definitions[0].maximum_numeric_value = 2.0;
   definitions[0].step_numeric_value = 0.1;
   definitions[0].default_numeric_value = 0.5;
   definitions[0].current_numeric_value = 0.5;
   definitions[0].enabled = true;
   definitions[0].requires_step_alignment = true;
   definitions[0].valid = true;

   definitions[1].Reset();
   definitions[1].parameter_id = 2;
   definitions[1].parameter_key = "stop_atr_multiplier";
   definitions[1].display_name = "Stop ATR Multiplier";
   definitions[1].category = "risk";
   definitions[1].parameter_type = FTS_OPTIMIZATION_PARAMETER_DOUBLE;
   definitions[1].minimum_numeric_value = 1.0;
   definitions[1].maximum_numeric_value = 3.0;
   definitions[1].step_numeric_value = 0.5;
   definitions[1].default_numeric_value = 1.0;
   definitions[1].current_numeric_value = 1.0;
   definitions[1].enabled = true;
   definitions[1].requires_step_alignment = true;
   definitions[1].valid = true;

   definitions[2].Reset();
   definitions[2].parameter_id = 3;
   definitions[2].parameter_key = "trailing_enabled";
   definitions[2].display_name = "Trailing Enabled";
   definitions[2].category = "position";
   definitions[2].parameter_type = FTS_OPTIMIZATION_PARAMETER_BOOLEAN;
   definitions[2].default_boolean_value = false;
   definitions[2].current_boolean_value = false;
   definitions[2].enabled = true;
   definitions[2].valid = true;
  }

void BuildFixedEvaluationPackage(
   const ulong evaluation_id,
   const ulong candidate_id,
   SFTSOptimizationEvaluationPackage &evaluation)
  {
   evaluation.Reset();
   evaluation.evaluation_id = evaluation_id;
   evaluation.candidate_id = candidate_id;
   evaluation.evaluation_stage = FTS_OPTIMIZATION_EVALUATION_STAGE_OUT_OF_SAMPLE;
   evaluation.period_start = D'2026.01.01';
   evaluation.period_end = D'2026.06.30';
   evaluation.evaluation_time = D'2026.07.01';
   evaluation.trade_sample_count = 50;
   evaluation.equity_sample_count = 50;
   evaluation.execution_sample_count = 20;
   evaluation.risk_sample_count = 20;
   evaluation.recovery_sample_count = 5;
   evaluation.net_profit = 500.0;
   evaluation.expectancy_amount = 10.0;
   evaluation.expectancy_r_multiple = 0.5;
   evaluation.profit_factor = 1.8;
   evaluation.win_rate_percent = 55.0;
   evaluation.maximum_equity_drawdown_amount = 200.0;
   evaluation.maximum_equity_drawdown_percent = 5.0;
   evaluation.execution_fill_rate_percent = 95.0;
   evaluation.execution_rejection_rate_percent = 2.0;
   evaluation.average_execution_latency_microseconds = 50000.0;
   evaluation.risk_veto_rate_percent = 0.0;
   evaluation.maximum_open_risk_percent = 2.0;
   evaluation.maximum_risk_drawdown_percent = 5.0;
   evaluation.recovery_healthy_rate_percent = 100.0;
   evaluation.recovery_failure_rate_percent = 0.0;
   evaluation.recovery_veto_rate_percent = 0.0;
   evaluation.recovery_reconciliation_rate_percent = 0.0;
   evaluation.stability_score_input = 70.0;
   evaluation.source_completed = true;
   evaluation.source_successful = true;
   evaluation.partial_data = false;
   evaluation.empty_dataset = false;
   evaluation.stale_data = false;
   evaluation.capital_safety_veto_observed = false;
   evaluation.reconciliation_observed = false;
   evaluation.valid = true;
   evaluation.dataset_name = "OOS_2026H1";
   evaluation.source_name = "Analytics_InjectedTest";
  }

// One full pipeline run. Returns true if every step succeeded.
bool RunPipeline(
   CFTSTestAssert &assert,
   const string    run_label,
   ulong          &out_candidate_ids[],
   string         &out_fingerprints[],
   double         &out_scores[],
   ulong          &out_ranked_ids[],
   ulong          &out_recommendation_candidate_id,
   double         &out_recommendation_score,
   string         &out_recommendation_fingerprint)
  {
   ArrayResize(out_candidate_ids, FTS_TEST_OPT_CANDIDATE_COUNT);
   ArrayResize(out_fingerprints, FTS_TEST_OPT_CANDIDATE_COUNT);
   ArrayResize(out_scores, FTS_TEST_OPT_CANDIDATE_COUNT);
   ArrayResize(out_ranked_ids, FTS_TEST_OPT_CANDIDATE_COUNT);

   out_recommendation_candidate_id = 0;
   out_recommendation_score = -1.0;
   out_recommendation_fingerprint = "";

   CFTSOptimizationEngine engine;
   SFTSOptimizationConfig config;
   BuildTestConfig(config);

   string err = "";

   bool step_ok = engine.Configure(config, err);
   assert.IsTrue(run_label+"_configure", step_ok, "err="+err);
   if(!step_ok) return(false);

   step_ok = engine.Initialize(err);
   assert.IsTrue(run_label+"_initialize", step_ok, "err="+err);
   if(!step_ok) return(false);

   step_ok = engine.Start(err);
   assert.IsTrue(run_label+"_start", step_ok, "err="+err);
   if(!step_ok) return(false);

   SFTSOptimizationParameterDefinition definitions[];
   BuildParameterDefinitions(definitions);

   SFTSOptimizationOperationResult register_result;
   register_result.Reset();

   step_ok = engine.RegisterParameters(definitions, 3, register_result, err);
   assert.IsTrue(run_label+"_register_parameters", step_ok, "err="+err);
   if(!step_ok) return(false);

   SFTSOptimizationCandidate generated[];
   int generated_count = 0;
   SFTSOptimizationOperationResult generate_result;
   generate_result.Reset();

   step_ok = engine.GenerateRandomCandidates(FTS_TEST_OPT_CANDIDATE_COUNT, generated,
                                               generated_count, generate_result, err);
   assert.IsTrue(run_label+"_generate_random_candidates", step_ok, "err="+err);
   if(!step_ok) return(false);

   assert.AreEqualInt(run_label+"_generated_count", FTS_TEST_OPT_CANDIDATE_COUNT, generated_count, "");

   for(int i = 0; i < generated_count; i++)
     {
      out_candidate_ids[i] = generated[i].candidate_id;
      out_fingerprints[i] = generated[i].fingerprint;
     }

   int validated_count = 0;
   int rejected_count = 0;

   step_ok = engine.ValidateAllCandidates(validated_count, rejected_count, err);
   assert.IsTrue(run_label+"_validate_all", step_ok, "err="+err);
   if(!step_ok) return(false);

   assert.AreEqualInt(run_label+"_validated_count", FTS_TEST_OPT_CANDIDATE_COUNT, validated_count, "");
   assert.AreEqualInt(run_label+"_rejected_count", 0, rejected_count, "");

   for(int i = 0; i < generated_count; i++)
     {
      SFTSOptimizationEvaluationPackage evaluation;
      BuildFixedEvaluationPackage((ulong)(i+1), out_candidate_ids[i], evaluation);

      SFTSOptimizationCandidate evaluated_candidate;
      evaluated_candidate.Reset();

      SFTSOptimizationOperationResult evaluate_result;
      evaluate_result.Reset();

      string evaluate_error = "";

      const bool evaluate_ok = engine.EvaluateCandidate(out_candidate_ids[i], evaluation,
                                                          evaluated_candidate, evaluate_result,
                                                          evaluate_error);
      assert.IsTrue(run_label+"_evaluate_"+IntegerToString(i), evaluate_ok, "err="+evaluate_error);
      if(!evaluate_ok) return(false);

      out_scores[i] = evaluated_candidate.fitness.normalized_score;
     }

   SFTSOptimizationOperationResult rank_result;
   rank_result.Reset();

   step_ok = engine.RankCandidates(rank_result, err);
   assert.IsTrue(run_label+"_rank_candidates", step_ok, "err="+err);
   if(!step_ok) return(false);

   SFTSOptimizationRankedCandidate ranked[];
   int ranked_count = 0;

   step_ok = engine.CopyRankedCandidates(ranked, ranked_count, err);
   assert.IsTrue(run_label+"_copy_ranked", step_ok, "err="+err);
   if(!step_ok) return(false);

   assert.AreEqualInt(run_label+"_ranked_count", FTS_TEST_OPT_CANDIDATE_COUNT, ranked_count, "");

   for(int i = 0; i < ranked_count; i++)
      out_ranked_ids[i] = ranked[i].candidate_id;

   SFTSOptimizationRecommendation recommendation;
   recommendation.Reset();

   SFTSOptimizationOperationResult recommend_result;
   recommend_result.Reset();

   step_ok = engine.BuildRecommendation(recommendation, recommend_result, err);
   assert.IsTrue(run_label+"_build_recommendation", step_ok, "err="+err);
   if(!step_ok) return(false);

   out_recommendation_candidate_id = recommendation.candidate_id;
   out_recommendation_score = recommendation.normalized_score;
   out_recommendation_fingerprint = recommendation.candidate_fingerprint;

   string shutdown_error = "";
   engine.Shutdown(shutdown_error);

   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Optimization_DeterministicEvaluation_Phase03");

   ulong run_a_candidate_ids[], run_a_ranked_ids[];
   string run_a_fingerprints[];
   double run_a_scores[];
   ulong run_a_recommendation_id;
   double run_a_recommendation_score;
   string run_a_recommendation_fingerprint;

   const bool run_a_ok = RunPipeline(
      assert, "run_a",
      run_a_candidate_ids, run_a_fingerprints, run_a_scores, run_a_ranked_ids,
      run_a_recommendation_id, run_a_recommendation_score, run_a_recommendation_fingerprint);

   ulong run_b_candidate_ids[], run_b_ranked_ids[];
   string run_b_fingerprints[];
   double run_b_scores[];
   ulong run_b_recommendation_id;
   double run_b_recommendation_score;
   string run_b_recommendation_fingerprint;

   const bool run_b_ok = RunPipeline(
      assert, "run_b",
      run_b_candidate_ids, run_b_fingerprints, run_b_scores, run_b_ranked_ids,
      run_b_recommendation_id, run_b_recommendation_score, run_b_recommendation_fingerprint);

   if(run_a_ok && run_b_ok)
     {
      for(int i = 0; i < FTS_TEST_OPT_CANDIDATE_COUNT; i++)
        {
         assert.AreEqualInt("THE_CORE_PROOF_candidate_id_"+IntegerToString(i),
                            (long)run_a_candidate_ids[i], (long)run_b_candidate_ids[i],
                            "Same generation sequence with the same seed must assign identical "+
                            "candidate IDs across two independent engine instances.");

         assert.AreEqualString("THE_CORE_PROOF_fingerprint_"+IntegerToString(i),
                               run_a_fingerprints[i], run_b_fingerprints[i],
                               "Deterministic PRNG + canonical fingerprinting must produce byte-identical "+
                               "candidate fingerprints across two independent runs.");

         assert.AreEqualDouble("THE_CORE_PROOF_fitness_score_"+IntegerToString(i),
                               run_a_scores[i], run_b_scores[i], 0.0,
                               "Pure-arithmetic fitness scoring over identical inputs must produce "+
                               "byte-identical normalized scores across two independent runs.");

         assert.AreEqualInt("THE_CORE_PROOF_ranked_order_"+IntegerToString(i),
                            (long)run_a_ranked_ids[i], (long)run_b_ranked_ids[i],
                            "Deterministic tie-break ranking must produce an identical candidate order "+
                            "across two independent runs.");
        }

      assert.AreEqualInt("THE_CORE_PROOF_recommendation_candidate_id",
                         (long)run_a_recommendation_id, (long)run_b_recommendation_id, "");

      assert.AreEqualDouble("THE_CORE_PROOF_recommendation_score",
                            run_a_recommendation_score, run_b_recommendation_score, 0.0,
                            "The final recommendation's score must be byte-identical across two "+
                            "independent runs of the same deterministic pipeline.");

      assert.AreEqualString("THE_CORE_PROOF_recommendation_fingerprint",
                            run_a_recommendation_fingerprint, run_b_recommendation_fingerprint, "");

      assert.IsTrue("recommendation_candidate_id_nonzero", run_a_recommendation_id > 0,
                    "A recommendation-eligible candidate must have been found in both runs.");
     }
   else
     {
      assert.Fail("both_runs_must_complete",
                  "run_a_ok="+(string)run_a_ok+" run_b_ok="+(string)run_b_ok);
     }

   CFTSTestResultReporter reporter;
   string report_error = "";
   reporter.Report(assert, report_error);
  }
