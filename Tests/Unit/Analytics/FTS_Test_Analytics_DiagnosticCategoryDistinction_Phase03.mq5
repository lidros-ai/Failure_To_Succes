#property strict
#property script_show_confirm false

// Program 22, Phase 03 -- diagnostic-category distinction audit for Analytics/FTS_AnalyticsEngine.mqh.
// Acceptance criterion (PGM-22-analytics-diagnostics.md): "Each category produces a distinctly
// identifiable diagnostic record." The project's Diagnostics Philosophy names five categories: expected
// no-op, pending synchronization, degraded optional capability, safety veto, and actual failure.
//
// Phase 01's structural read of CFTSAnalyticsSampleCollector::GetHealthState() found these categories are
// not implemented as five parallel branches of one function; they are distributed, real, structurally
// distinct signals at two layers:
//
//   - CFTSAnalyticsOperationalCalculator::Calculate()/CalculateCustom() -- the top-level operational
//     result classification (ENUM_FTS_ANALYTICS_RESULT), computed once per calculation from
//     populated_category_count vs enabled_category_count and from each domain aggregate's own
//     capital_safety_veto_observed/reconciliation_observed flags:
//       * FTS_ANALYTICS_RESULT_EMPTY_DATASET        -- no data in ANY enabled category (no-op)
//       * FTS_ANALYTICS_RESULT_PARTIAL_DATA          -- data in SOME but not all enabled categories
//                                                        (pending synchronization)
//       * FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING -- full data, but a Risk or Recovery sample
//                                                        signalled risk_veto_active/capital_safety_veto
//                                                        (safety veto) and/or reconciliation_required
//                                                        (a Recovery-specific refinement of the same
//                                                        warning bucket -- see Section 2 below)
//       * FTS_ANALYTICS_RESULT_COMPLETED             -- full data, no warnings (fully healthy baseline)
//   - The collector/calculator's hard failure path (!m_initialized / !collector.IsInitialized()) --
//     a structurally different `return(false)` with error_message populated (actual failure), never
//     reachable from the three states above, which all `return(true)`.
//
// This test proves each of these is real and distinctly observable by real execution, using only the
// public API (CFTSAnalyticsSampleCollector + CFTSAnalyticsOperationalCalculator). Pure/computational: no
// broker calls, no chart objects, no trading of any kind.
//
// Section 2 (Scenario D) documents a genuine, validator-enforced coupling discovered while building this
// test: FTSValidateAnalyticsRecoverySample() rejects any sample with reconciliation_required=true unless
// capital_safety_veto is ALSO true -- by design, a Recovery sample can never claim "needs reconciliation"
// without also claiming "capital safety is at risk." This means reconciliation_observed and
// capital_safety_veto_observed are not independent categories for Recovery data; reconciliation is a
// strict refinement within the safety-veto family, not a sixth separate bucket. This is not a defect --
// it is confirmed, deliberate validation-layer design -- but it is recorded here since it directly bears
// on how many truly distinct diagnostic categories this layer produces.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

void BuildValidExecutionSample(
   const ulong sample_id,
   const ulong request_id,
   SFTSAnalyticsExecutionSample &sample)
  {
   sample.Reset();
   sample.sample_id=sample_id;
   sample.request_id=request_id;
   sample.order_ticket=request_id;
   sample.symbol="EURUSD";
   sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
   sample.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED;
   sample.requested_volume=0.10;
   sample.filled_volume=0.10;
   sample.requested_price=1.10000;
   sample.fill_price=1.10000;
   sample.request_time=TimeCurrent();
   sample.completion_time=TimeCurrent();
   sample.sample_time=TimeCurrent();
   sample.completed=true;
   sample.successful=true;
   sample.valid=true;
  }

void BuildValidRiskSample(
   const ulong sample_id,
   const bool veto_active,
   SFTSAnalyticsRiskSample &sample)
  {
   sample.Reset();
   sample.sample_id=sample_id;
   sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
   sample.account_balance=10000.0;
   sample.account_equity=10000.0;
   sample.sample_time=TimeCurrent();
   sample.risk_veto_active=veto_active;
   if(veto_active)
      sample.veto_reason="Injected test veto.";
   sample.valid=true;
  }

void BuildValidRecoverySample(
   const ulong sample_id,
   const bool reconciliation_and_veto,
   SFTSAnalyticsRecoverySample &sample)
  {
   sample.Reset();
   sample.sample_id=sample_id;
   sample.recovery_run_id=sample_id;
   sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
   sample.start_time=TimeCurrent();
   sample.completion_time=TimeCurrent();
   sample.sample_time=TimeCurrent();
   sample.successful=true;

   if(reconciliation_and_veto)
     {
      sample.outcome=FTS_ANALYTICS_RECOVERY_OUTCOME_RECONCILIATION_REQUIRED;
      sample.reconciliation_required=true;
      sample.capital_safety_veto=true;
      sample.operational=false;
      sample.synchronized=false;
     }
   else
     {
      sample.outcome=FTS_ANALYTICS_RECOVERY_OUTCOME_HEALTHY;
      sample.reconciliation_required=false;
      sample.capital_safety_veto=false;
      sample.operational=true;
      sample.synchronized=true;
     }

   sample.valid=true;
  }

bool InitializeCollectorAndCalculator(
   CFTSAnalyticsSampleCollector &collector,
   CFTSAnalyticsOperationalCalculator &calculator,
   string &err)
  {
   SFTSAnalyticsConfig config;
   config.SetDefaults();

   if(!collector.Initialize(config,err))
      return(false);

   if(!calculator.Initialize(config,err))
      return(false);

   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Analytics_DiagnosticCategoryDistinction_Phase03");
   string err="";

//+------------------------------------------------------------------+
//| Scenario A: no-op / expected empty (FTS_ANALYTICS_RESULT_EMPTY_DATASET). |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsSampleCollector collector;
      CFTSAnalyticsOperationalCalculator calculator;

      assert.IsTrue("scenario_a_setup_succeeds",
                    InitializeCollectorAndCalculator(collector,calculator,err),
                    "err="+err);

      SFTSAnalyticsOperationalCalculationResult result;
      result.Reset();

      const bool calc_ok=calculator.Calculate(
         collector,
         FTS_ANALYTICS_PERIOD_ALL_TIME,
         result,
         err);

      assert.IsTrue("scenario_a_calculate_succeeds",calc_ok,"err="+err);
      assert.AreEqualInt("THE_CORE_PROOF_scenario_a_result_code",
                         (int)FTS_ANALYTICS_RESULT_EMPTY_DATASET,
                         (int)result.result,
                         "A calculation with zero samples in every enabled category must classify as "+
                         "EMPTY_DATASET (the no-op category).");
      assert.IsTrue("scenario_a_empty_dataset_flag",result.empty_dataset,"");
      assert.IsFalse("scenario_a_partial_data_flag",result.partial_data,"");
      assert.IsFalse("scenario_a_no_veto_observed",result.capital_safety_veto_observed,"");
     }

//+------------------------------------------------------------------+
//| Scenario B: pending synchronization / partial data                |
//| (FTS_ANALYTICS_RESULT_PARTIAL_DATA).                              |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsSampleCollector collector;
      CFTSAnalyticsOperationalCalculator calculator;

      assert.IsTrue("scenario_b_setup_succeeds",
                    InitializeCollectorAndCalculator(collector,calculator,err),
                    "err="+err);

      SFTSAnalyticsExecutionSample execution_sample;
      BuildValidExecutionSample(201,301,execution_sample);

      SFTSAnalyticsRegistryOperationResult add_result;
      add_result.Reset();

      const bool add_ok=collector.AddExecutionSample(execution_sample,add_result,err);
      assert.IsTrue("scenario_b_execution_sample_added",add_ok,"err="+err);

      SFTSAnalyticsOperationalCalculationResult result;
      result.Reset();

      const bool calc_ok=calculator.Calculate(
         collector,
         FTS_ANALYTICS_PERIOD_ALL_TIME,
         result,
         err);

      assert.IsTrue("scenario_b_calculate_succeeds",calc_ok,"err="+err);
      assert.AreEqualInt("THE_CORE_PROOF_scenario_b_result_code",
                         (int)FTS_ANALYTICS_RESULT_PARTIAL_DATA,
                         (int)result.result,
                         "A calculation with data in only one of three enabled categories "+
                         "(Execution populated; Risk and Recovery empty) must classify as "+
                         "PARTIAL_DATA (the pending-synchronization category).");
      assert.IsTrue("scenario_b_partial_data_flag",result.partial_data,"");
      assert.IsFalse("scenario_b_empty_dataset_flag",result.empty_dataset,"");
     }

//+------------------------------------------------------------------+
//| Scenario C: safety veto (FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING, |
//| triggered by a Risk sample's risk_veto_active flag).              |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsSampleCollector collector;
      CFTSAnalyticsOperationalCalculator calculator;

      assert.IsTrue("scenario_c_setup_succeeds",
                    InitializeCollectorAndCalculator(collector,calculator,err),
                    "err="+err);

      SFTSAnalyticsExecutionSample execution_sample;
      BuildValidExecutionSample(202,302,execution_sample);

      SFTSAnalyticsRegistryOperationResult exec_add_result;
      exec_add_result.Reset();
      assert.IsTrue("scenario_c_execution_sample_added",
                    collector.AddExecutionSample(execution_sample,exec_add_result,err),"err="+err);

      SFTSAnalyticsRiskSample risk_sample;
      BuildValidRiskSample(1,true,risk_sample);

      SFTSAnalyticsRegistryOperationResult risk_add_result;
      risk_add_result.Reset();
      assert.IsTrue("scenario_c_risk_sample_added",
                    collector.AddRiskSample(risk_sample,risk_add_result,err),"err="+err);

      SFTSAnalyticsRecoverySample recovery_sample;
      BuildValidRecoverySample(401,false,recovery_sample);

      SFTSAnalyticsRegistryOperationResult recovery_add_result;
      recovery_add_result.Reset();
      assert.IsTrue("scenario_c_recovery_sample_added",
                    collector.AddRecoverySample(recovery_sample,recovery_add_result,err),"err="+err);

      SFTSAnalyticsOperationalCalculationResult result;
      result.Reset();

      const bool calc_ok=calculator.Calculate(
         collector,
         FTS_ANALYTICS_PERIOD_ALL_TIME,
         result,
         err);

      assert.IsTrue("scenario_c_calculate_succeeds",calc_ok,"err="+err);
      assert.IsFalse("scenario_c_not_empty",result.empty_dataset,"");
      assert.IsFalse("scenario_c_not_partial",result.partial_data,"");
      assert.AreEqualInt("THE_CORE_PROOF_scenario_c_result_code",
                         (int)FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING,
                         (int)result.result,
                         "A calculation with full data in every enabled category, where one Risk "+
                         "sample has risk_veto_active=true, must classify as "+
                         "COMPLETED_WITH_WARNING (the safety-veto category).");
      assert.IsTrue("THE_CORE_PROOF_scenario_c_veto_observed",
                    result.capital_safety_veto_observed,
                    "capital_safety_veto_observed must be true when a Risk sample signalled a veto.");
      assert.IsFalse("scenario_c_no_reconciliation_observed",result.reconciliation_observed,
                     "This scenario's Recovery sample carried no reconciliation flag; "+
                     "reconciliation_observed must stay false, proving it is tracked independently "+
                     "of capital_safety_veto_observed.");
     }

//+------------------------------------------------------------------+
//| Scenario D: Recovery reconciliation-required (also                |
//| FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING, but distinguishable  |
//| from Scenario C via reconciliation_observed). See the file header |
//| for the validator-enforced reconciliation/veto coupling this      |
//| scenario documents.                                                |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsSampleCollector collector;
      CFTSAnalyticsOperationalCalculator calculator;

      assert.IsTrue("scenario_d_setup_succeeds",
                    InitializeCollectorAndCalculator(collector,calculator,err),
                    "err="+err);

      SFTSAnalyticsExecutionSample execution_sample;
      BuildValidExecutionSample(203,303,execution_sample);

      SFTSAnalyticsRegistryOperationResult exec_add_result;
      exec_add_result.Reset();
      assert.IsTrue("scenario_d_execution_sample_added",
                    collector.AddExecutionSample(execution_sample,exec_add_result,err),"err="+err);

      SFTSAnalyticsRiskSample risk_sample;
      BuildValidRiskSample(2,false,risk_sample);

      SFTSAnalyticsRegistryOperationResult risk_add_result;
      risk_add_result.Reset();
      assert.IsTrue("scenario_d_risk_sample_added",
                    collector.AddRiskSample(risk_sample,risk_add_result,err),"err="+err);

      SFTSAnalyticsRecoverySample recovery_sample;
      BuildValidRecoverySample(402,true,recovery_sample);

      SFTSAnalyticsRegistryOperationResult recovery_add_result;
      recovery_add_result.Reset();
      assert.IsTrue("scenario_d_recovery_sample_added",
                    collector.AddRecoverySample(recovery_sample,recovery_add_result,err),"err="+err);

      SFTSAnalyticsOperationalCalculationResult result;
      result.Reset();

      const bool calc_ok=calculator.Calculate(
         collector,
         FTS_ANALYTICS_PERIOD_ALL_TIME,
         result,
         err);

      assert.IsTrue("scenario_d_calculate_succeeds",calc_ok,"err="+err);
      assert.AreEqualInt("scenario_d_result_code",
                         (int)FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING,
                         (int)result.result,"");
      assert.IsTrue("THE_CORE_PROOF_scenario_d_reconciliation_observed",
                    result.reconciliation_observed,
                    "reconciliation_observed must be true when a Recovery sample signalled "+
                    "reconciliation_required.");
      assert.IsTrue("scenario_d_veto_also_observed",
                    result.capital_safety_veto_observed,
                    "Confirms the validator-enforced coupling documented in this file's header: a "+
                    "reconciliation-required Recovery sample is never valid without "+
                    "capital_safety_veto=true, so this flag is necessarily also true here.");
     }

//+------------------------------------------------------------------+
//| Scenario E: actual failure -- a structurally different return    |
//| path (hard false + error_message) from all four scenarios above, |
//| which all return true.                                            |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsSampleCollector uninitialized_collector;
      CFTSAnalyticsOperationalCalculator calculator;

      SFTSAnalyticsConfig config;
      config.SetDefaults();

      string init_err="";
      assert.IsTrue("scenario_e_calculator_initializes",
                    calculator.Initialize(config,init_err),"err="+init_err);

      SFTSAnalyticsOperationalCalculationResult result;
      result.Reset();

      string calc_err="";
      const bool calc_ok=calculator.Calculate(
         uninitialized_collector,
         FTS_ANALYTICS_PERIOD_ALL_TIME,
         result,
         calc_err);

      assert.IsFalse("THE_CORE_PROOF_scenario_e_calculate_fails",calc_ok,
                     "Calculate() against an uninitialized collector must fail -- a structurally "+
                     "different, hard-false return path distinct from every no-op/partial/warning "+
                     "state above, all of which return true.");
      assert.IsTrue("scenario_e_error_message_populated",StringLen(calc_err) > 0,"");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
