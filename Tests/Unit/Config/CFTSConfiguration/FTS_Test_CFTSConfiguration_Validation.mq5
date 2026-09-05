#property strict
#property script_show_confirm false

// Program 3, Phase 05 — boundary-condition tests for CFTSConfiguration's validation logic.
// CFTSConfiguration is unused in production (Discovery Item D6, docs/institutional-roadmap/
// 00-MASTER-ROADMAP.md) -- this test certifies its own internal correctness in isolation, per
// Program 3's scope, and is not a claim that these values reach any live engine today.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Config/FTS_Configuration.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_CFTSConfiguration_Validation");
   SFTSConfigValidationReport report;

   // Baseline: default configuration must validate clean.
   CFTSConfiguration baseline;
   bool baseline_valid=baseline.Validate(report);
   assert.IsTrue("defaults_validate_clean",baseline_valid,
                 StringFormat("error_count=%d",report.TotalIssues()));

   // Phase 03 fix #1: processing_mode enum-bounds check.
   {
      CFTSConfiguration config;
      SFTSCoreConfig core=config.Core();
      core.processing_mode=(ENUM_FTS_PROCESSING_MODE)99;
      config.ConfigureCore(core);
      bool valid=config.Validate(report);
      assert.IsFalse("invalid_processing_mode_rejected",valid);
   }

   // Phase 03 fix #2: primary_timeframe explicit-value check.
   {
      CFTSConfiguration config;
      SFTSConfigMarketDataConfig market_data=config.MarketData();
      market_data.primary_timeframe=PERIOD_CURRENT;
      config.ConfigureMarketData(market_data);
      bool valid=config.Validate(report);
      assert.IsFalse("period_current_primary_timeframe_rejected",valid);
   }

   // Phase 03 fix #3: signal-policy "at least one confirmation requirement" check.
   {
      CFTSConfiguration config;
      SFTSSignalPolicyConfig signal=config.SignalPolicy();
      signal.require_higher_timeframe_bias=false;
      signal.require_market_structure=false;
      signal.require_liquidity_event=false;
      signal.require_entry_zone=false;
      signal.require_momentum_confirmation=false;
      signal.require_volume_confirmation=false;
      signal.require_volatility_confirmation=false;
      config.ConfigureSignalPolicy(signal);
      bool valid=config.Validate(report);
      assert.IsFalse("zero_confirmation_requirements_rejected",valid);
   }

   // Phase 03 fix #4: execution mode enum-bounds check.
   {
      CFTSConfiguration config;
      SFTSExecutionPolicyConfig execution=config.ExecutionPolicy();
      execution.mode=(ENUM_FTS_EXECUTION_MODE)99;
      config.ConfigureExecutionPolicy(execution);
      bool valid=config.Validate(report);
      assert.IsFalse("invalid_execution_mode_rejected",valid);
   }

   // Pre-existing cross-field check: risk-per-trade cannot exceed the hard maximum.
   {
      CFTSConfiguration config;
      SFTSRiskPolicyConfig risk=config.RiskPolicy();
      risk.risk_per_trade_percent=5.0;
      risk.maximum_risk_per_trade_percent=2.0;
      config.ConfigureRiskPolicy(risk);
      bool valid=config.Validate(report);
      assert.IsFalse("risk_per_trade_exceeding_maximum_rejected",valid);
   }

   // Pre-existing cross-field check: at least one trading day must be enabled.
   {
      CFTSConfiguration config;
      SFTSSessionConfig session=config.Session();
      session.allow_monday=false;
      session.allow_tuesday=false;
      session.allow_wednesday=false;
      session.allow_thursday=false;
      session.allow_friday=false;
      session.allow_saturday=false;
      session.allow_sunday=false;
      config.ConfigureSession(session);
      bool valid=config.Validate(report);
      assert.IsFalse("zero_allowed_trading_days_rejected",valid);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
