#property strict
#property script_show_confirm false

// Program 22, Phase 02 -- reason-code completeness audit for Analytics/FTS_AnalyticsEngine.mqh.
// Acceptance criterion (PGM-22-analytics-diagnostics.md): "Each reason code is independently tested and
// confirmed."
//
// Phase 01 established, by direct code read, that the roadmap's own illustrative example reason codes
// (HTF_BIAS_CONFLICT etc.) exist nowhere in this codebase; Analytics' real, directly-testable reason-code
// vocabulary is ENUM_FTS_ANALYTICS_REGISTRY_RESULT (10 members). Direct code tracing during this phase
// found THREE of those ten codes -- NOT_INITIALIZED, INTERNAL_ERROR, and INVALID_COUNT -- were declared,
// documented (ToString cases), and included in the struct's own validation bounds, but never actually
// assigned anywhere in the 20,725-line file: every "registry not initialized" and "invalid batch count"
// rejection path (across all 5 sample registries) left the operation result's .result field at its
// generic NONE default instead of the purpose-built classification. Per explicit user decision
// ("Remediate now"), this was fixed at every affected call site across all 5 registries
// (CFTSAnalyticsTradeSampleRegistry/Equity/Execution/Risk/RecoverySampleRegistry).
//
// This test proves the fix by real execution: for all 5 registries, AddSample() called before
// Initialize() must now report NOT_INITIALIZED (not NONE), and AddSamples() called with a negative count
// must report INVALID_COUNT (not NONE). It also exercises the remaining reachable reason codes
// (COMPLETED, COMPLETED_EMPTY, DUPLICATE_SAMPLE_ID, DUPLICATE_SOURCE_IDENTITY, CAPACITY_REACHED,
// INVALID_SAMPLE) against the Trade registry as the representative case, since all 5 registries share an
// identical AddSample/AddSamples contract (confirmed in Phase 01). INTERNAL_ERROR (a genuine allocation
// failure) and NONE (the pre-operation Reset() default, never itself a fired result) are not
// independently exercisable via real execution without artificial memory exhaustion; INTERNAL_ERROR's fix
// is confirmed by code read only, consistent with this engagement's established precedent for similarly
// unreachable-without-artificial-conditions paths.
//
// This is a pure/computational test: it constructs registries directly and feeds them hand-built sample
// structs. No broker calls, no chart objects, no trading of any kind.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

//+------------------------------------------------------------------+
//| Build one minimal, valid, open trade sample.                    |
//+------------------------------------------------------------------+
void BuildValidTradeSample(
   const ulong sample_id,
   const ulong position_ticket,
   const ulong deal_ticket,
   SFTSAnalyticsTradeSample &sample)
  {
   sample.Reset();

   sample.sample_id=sample_id;
   sample.position_ticket=position_ticket;
   sample.deal_ticket=deal_ticket;
   sample.symbol="EURUSD";
   sample.sample_time=TimeCurrent();
   sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
   sample.direction=FTS_ANALYTICS_DIRECTION_BUY;
   sample.outcome=FTS_ANALYTICS_TRADE_OUTCOME_OPEN;
   sample.initial_volume=0.10;
   sample.closed_volume=0.0;
   sample.entry_price=1.10000;
   sample.closed=false;
   sample.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Analytics_ReasonCodeCompleteness_Phase02");
   string err="";

//+------------------------------------------------------------------+
//| THE CORE PROOF (1/2): NOT_INITIALIZED now fires correctly       |
//| across all 5 sample registries.                                 |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsTradeSampleRegistry registry;
      SFTSAnalyticsTradeSample sample;
      BuildValidTradeSample(1,1001,2001,sample);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSample(sample,result,err);

      assert.IsFalse("trade_not_initialized_add_fails",add_ok,
                     "AddSample must fail before Initialize().");
      assert.AreEqualInt("THE_CORE_PROOF_trade_not_initialized_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
                         (int)result.result,
                         "A registry AddSample() call before Initialize() must report the "+
                         "purpose-built NOT_INITIALIZED code, not the generic NONE default.");
      assert.IsTrue("trade_not_initialized_result_valid",result.valid,"");
     }

     {
      CFTSAnalyticsEquitySampleRegistry registry;
      SFTSAnalyticsEquitySample sample;
      sample.Reset();
      sample.sample_id=1;
      sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      sample.balance=10000.0;
      sample.equity=10000.0;
      sample.sample_time=TimeCurrent();
      sample.account_state_valid=true;
      sample.currency="USD";
      sample.valid=true;

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSample(sample,result,err);

      assert.IsFalse("equity_not_initialized_add_fails",add_ok,"");
      assert.AreEqualInt("equity_not_initialized_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsExecutionSampleRegistry registry;
      SFTSAnalyticsExecutionSample sample;
      sample.Reset();
      sample.sample_id=1;
      sample.request_id=1;
      sample.order_ticket=1;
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

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSample(sample,result,err);

      assert.IsFalse("execution_not_initialized_add_fails",add_ok,"");
      assert.AreEqualInt("execution_not_initialized_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsRiskSampleRegistry registry;
      SFTSAnalyticsRiskSample sample;
      sample.Reset();
      sample.sample_id=1;
      sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      sample.account_balance=10000.0;
      sample.account_equity=10000.0;
      sample.sample_time=TimeCurrent();
      sample.valid=true;

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSample(sample,result,err);

      assert.IsFalse("risk_not_initialized_add_fails",add_ok,"");
      assert.AreEqualInt("risk_not_initialized_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsRecoverySampleRegistry registry;
      SFTSAnalyticsRecoverySample sample;
      sample.Reset();
      sample.sample_id=1;
      sample.recovery_run_id=1;
      sample.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      sample.outcome=FTS_ANALYTICS_RECOVERY_OUTCOME_HEALTHY;
      sample.start_time=TimeCurrent();
      sample.completion_time=TimeCurrent();
      sample.sample_time=TimeCurrent();
      sample.capital_safety_veto=false;
      sample.successful=true;
      sample.valid=true;

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSample(sample,result,err);

      assert.IsFalse("recovery_not_initialized_add_fails",add_ok,"");
      assert.AreEqualInt("recovery_not_initialized_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
                         (int)result.result,"");
     }

//+------------------------------------------------------------------+
//| THE CORE PROOF (2/2): INVALID_COUNT now fires correctly across  |
//| all 5 sample registries (each initialized, then a negative      |
//| batch count is submitted).                                      |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsTradeSampleRegistry registry;
      const bool init_ok=registry.Initialize(100,err);
      assert.IsTrue("trade_initializes_for_invalid_count_test",init_ok,
                   "Initialize must succeed. err="+err);

      SFTSAnalyticsTradeSample samples[];
      ArrayResize(samples,1);
      BuildValidTradeSample(1,1001,2001,samples[0]);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      const bool add_ok=registry.AddSamples(samples,-1,result,err);

      assert.IsFalse("trade_invalid_count_add_fails",add_ok,
                     "AddSamples must fail for a negative sample_count.");
      assert.AreEqualInt("THE_CORE_PROOF_trade_invalid_count_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
                         (int)result.result,
                         "A registry AddSamples() call with an invalid count must report the "+
                         "purpose-built INVALID_COUNT code, not the generic NONE default.");
      assert.IsTrue("trade_invalid_count_result_valid",result.valid,"");
     }

     {
      CFTSAnalyticsEquitySampleRegistry registry;
      registry.Initialize(100,err);

      SFTSAnalyticsEquitySample samples[];
      ArrayResize(samples,1);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      registry.AddSamples(samples,-1,result,err);

      assert.AreEqualInt("equity_invalid_count_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsExecutionSampleRegistry registry;
      registry.Initialize(100,err);

      SFTSAnalyticsExecutionSample samples[];
      ArrayResize(samples,1);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      registry.AddSamples(samples,-1,result,err);

      assert.AreEqualInt("execution_invalid_count_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsRiskSampleRegistry registry;
      registry.Initialize(100,err);

      SFTSAnalyticsRiskSample samples[];
      ArrayResize(samples,1);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      registry.AddSamples(samples,-1,result,err);

      assert.AreEqualInt("risk_invalid_count_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
                         (int)result.result,"");
     }

     {
      CFTSAnalyticsRecoverySampleRegistry registry;
      registry.Initialize(100,err);

      SFTSAnalyticsRecoverySample samples[];
      ArrayResize(samples,1);

      SFTSAnalyticsRegistryOperationResult result;
      result.Reset();

      registry.AddSamples(samples,-1,result,err);

      assert.AreEqualInt("recovery_invalid_count_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
                         (int)result.result,"");
     }

//+------------------------------------------------------------------+
//| Remaining reachable reason codes, exercised against the Trade   |
//| registry as the representative case (Phase 01 confirmed all 5   |
//| registries share an identical AddSample/AddSamples contract).   |
//+------------------------------------------------------------------+
     {
      CFTSAnalyticsTradeSampleRegistry registry;
      registry.Initialize(3,err);

      // INVALID_SAMPLE: valid=false.
      SFTSAnalyticsTradeSample invalid_sample;
      invalid_sample.Reset();
      invalid_sample.valid=false;

      SFTSAnalyticsRegistryOperationResult invalid_result;
      invalid_result.Reset();

      registry.AddSample(invalid_sample,invalid_result,err);

      assert.AreEqualInt("invalid_sample_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_INVALID_SAMPLE,
                         (int)invalid_result.result,"");

      // COMPLETED: a genuinely valid sample.
      SFTSAnalyticsTradeSample sample_a;
      BuildValidTradeSample(101,5001,6001,sample_a);

      SFTSAnalyticsRegistryOperationResult completed_result;
      completed_result.Reset();

      const bool completed_ok=registry.AddSample(sample_a,completed_result,err);

      assert.IsTrue("completed_add_succeeds",completed_ok,"err="+err);
      assert.AreEqualInt("completed_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED,
                         (int)completed_result.result,"");

      // DUPLICATE_SAMPLE_ID: same sample_id, different position ticket.
      SFTSAnalyticsTradeSample sample_dup_id;
      BuildValidTradeSample(101,5002,6002,sample_dup_id);

      SFTSAnalyticsRegistryOperationResult dup_id_result;
      dup_id_result.Reset();

      registry.AddSample(sample_dup_id,dup_id_result,err);

      assert.AreEqualInt("duplicate_sample_id_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SAMPLE_ID,
                         (int)dup_id_result.result,"");

      // DUPLICATE_SOURCE_IDENTITY: new sample_id, same deal_ticket as sample_a.
      SFTSAnalyticsTradeSample sample_dup_source;
      BuildValidTradeSample(102,5003,6001,sample_dup_source);

      SFTSAnalyticsRegistryOperationResult dup_source_result;
      dup_source_result.Reset();

      registry.AddSample(sample_dup_source,dup_source_result,err);

      assert.AreEqualInt("duplicate_source_identity_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SOURCE_IDENTITY,
                         (int)dup_source_result.result,"");

      // CAPACITY_REACHED: registry capacity is 3; 1 sample already accepted (sample_a). Add 2
      // more distinct valid samples to fill capacity, then a 4th must be rejected.
      SFTSAnalyticsTradeSample sample_b;
      BuildValidTradeSample(103,5004,6003,sample_b);
      SFTSAnalyticsRegistryOperationResult result_b;
      result_b.Reset();
      registry.AddSample(sample_b,result_b,err);

      SFTSAnalyticsTradeSample sample_c;
      BuildValidTradeSample(104,5005,6004,sample_c);
      SFTSAnalyticsRegistryOperationResult result_c;
      result_c.Reset();
      registry.AddSample(sample_c,result_c,err);

      SFTSAnalyticsTradeSample sample_d;
      BuildValidTradeSample(105,5006,6005,sample_d);
      SFTSAnalyticsRegistryOperationResult capacity_result;
      capacity_result.Reset();

      registry.AddSample(sample_d,capacity_result,err);

      assert.AreEqualInt("capacity_reached_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_CAPACITY_REACHED,
                         (int)capacity_result.result,"");

      // COMPLETED_EMPTY: an empty batch.
      SFTSAnalyticsTradeSample empty_samples[];
      SFTSAnalyticsRegistryOperationResult empty_result;
      empty_result.Reset();

      const bool empty_ok=registry.AddSamples(empty_samples,0,empty_result,err);

      assert.IsTrue("completed_empty_add_succeeds",empty_ok,"err="+err);
      assert.AreEqualInt("completed_empty_result_code",
                         (int)FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY,
                         (int)empty_result.result,"");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
