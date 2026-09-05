#property strict
#property script_show_confirm false

// Program 24, Phase 03 -- fail-closed startup audit for Failure_To_Success.mq5.
// Acceptance criterion (PGM-24-main-ea-entry-point.md): "A constructed configuration-failure scenario at
// startup never permits a trade." Certification requirement: Integration test passes.
//
// Failure_To_Success.mq5's OnInit() cannot itself be invoked from a separate script -- it is the root
// EA's own MT5 lifecycle entry point, not a callable function. What CAN be tested directly, by real
// execution against the actual CFTSSystemIntegrationEngine class OnInit() depends on, is the underlying
// safety property OnInit()'s fail-closed design relies on: that Integration itself NEVER exposes trading
// authority (TradingGateOpen/EntriesEnabled/ExecutionEnabled) except at the end of a fully successful
// Configure->Initialize->Start chain. Phase 02 already confirmed, by direct code read, that OnInit()'s
// entire fail-closed behavior consists of checking each of these three calls' return values and rolling
// back (FTSRootShutdownIntegration + return INIT_FAILED/INIT_PARAMETERS_INCORRECT) on any failure -- it
// performs no independent authorization of its own. So if Integration itself is provably incapable of
// leaking trading authority from a rejected or incomplete lifecycle, OnInit()'s simple "check and
// rollback" pattern is provably sufficient, and this is a real, direct test of exactly the mechanism the
// root file's fail-closed guarantee rests on.
//
// Scenario A: six independently-constructed structurally-invalid configurations, each violating exactly
// one of SFTSSystemIntegrationConfig::Validate()'s own rules (the same rules FTSRootValidateInputs() /
// FTSRootBuildConfiguration() feed into via configuration.Validate() before OnInit() would ever call
// Configure()). Each must be rejected by a real CFTSSystemIntegrationEngine.Configure() call, and the
// g_test_engine must expose zero trading authority afterward.
//
// Scenario B: a single, fully valid configuration (mirroring exactly what FTSRootBuildConfiguration()
// would produce for valid inputs) is Configure()'d successfully, but Initialize()/Start() are
// deliberately never called -- simulating an OnInit() that stopped partway through its sequence (e.g. a
// crash, or a rollback triggered by a later stage). Configure() alone must never expose trading
// authority; this is the "partial-initialization can never leak trading authority" invariant the root's
// own SharedInfrastructureReleased() pre-check in OnInit() exists to protect.
//
// Pure/computational: constructs a real CFTSSystemIntegrationEngine and hand-built config structs
// directly. Zero broker calls; Initialize()/Start() are never reached for the invalid-config cases, and
// are deliberately not called at all for the partial-lifecycle case, so no live trading pipeline is ever
// engaged.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>

void BuildValidConfig(SFTSSystemIntegrationConfig &config)
  {
   config.Reset();
   config.SetDefaults(_Symbol,PERIOD_H1);
   config.configuration_name="Phase03_FailClosed_Control";
  }

void AssertZeroTradingAuthority(
   CFTSTestAssert &assert,
   CFTSSystemIntegrationEngine &target_engine,
   const string label)
  {
   assert.IsFalse(label+"_running",target_engine.IsRunning(),"");
   assert.IsFalse(label+"_trading_gate_open",target_engine.TradingGateOpen(),
                 "A rejected or incomplete lifecycle must never expose an open trading gate.");
   assert.IsFalse(label+"_entries_enabled",target_engine.EntriesEnabled(),
                 "A rejected or incomplete lifecycle must never enable entries.");
   assert.IsFalse(label+"_execution_enabled",target_engine.ExecutionEnabled(),
                 "A rejected or incomplete lifecycle must never enable execution.");
  }

// A single shared g_test_engine instance is reused across every scenario below. This class is large enough
// that declaring several independent local instances within one function overflows MQL5's 2 MB
// local-variables-section limit. Reuse is safe here because Configure() only refuses re-entry when
// m_initialized||m_running is already true (checked directly, Integration/FTS_SystemIntegrationEngine.mqh)
// -- every Scenario A sub-case is a REJECTED Configure() call, which never sets m_initialized or
// m_running, so the same instance can be Configure()'d again for the next sub-case, including the final
// successful call in Scenario B.
CFTSSystemIntegrationEngine g_test_engine;

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MainEA_OnInitFailClosed_Phase03");
   string err="";

//+------------------------------------------------------------------+
//| Scenario A: 6 structurally invalid configurations, each          |
//| violating exactly one Integration validation rule.               |
//+------------------------------------------------------------------+
     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.symbol="";

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a1_empty_symbol_rejected",configure_ok,
                     "Empty-symbol configuration must be rejected by Configure().");
      assert.IsFalse("a1_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a1");
     }

     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.chart_timeframe=PERIOD_CURRENT;

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a2_implicit_timeframe_rejected",configure_ok,
                     "PERIOD_CURRENT (non-explicit) timeframe configuration must be rejected.");
      assert.IsFalse("a2_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a2");
     }

     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.timer_interval_seconds=0;

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a3_invalid_timer_rejected",configure_ok,
                     "Out-of-bounds timer interval configuration must be rejected.");
      assert.IsFalse("a3_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a3");
     }

     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.strategy_id=0;

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a4_zero_strategy_id_rejected",configure_ok,
                     "Zero strategy_id configuration must be rejected.");
      assert.IsFalse("a4_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a4");
     }

     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.magic_number=0;

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a5_nonpositive_magic_rejected",configure_ok,
                     "Non-positive magic_number configuration must be rejected.");
      assert.IsFalse("a5_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a5");
     }

     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);
      config.enable_scheduled_confirmation=false;

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsFalse("THE_CORE_PROOF_a6_disabled_scheduling_rejected",configure_ok,
                     "Disabling mandatory Part 6H scheduled Confirmation must be rejected.");
      assert.IsFalse("a6_not_configured",g_test_engine.IsConfigured(),"");
      AssertZeroTradingAuthority(assert,g_test_engine,"a6");
     }

//+------------------------------------------------------------------+
//| Scenario B: a fully valid configuration, Configure()'d           |
//| successfully, but Initialize()/Start() deliberately never        |
//| called -- a partial lifecycle must still expose zero authority.  |
//+------------------------------------------------------------------+
     {
      SFTSSystemIntegrationConfig config;
      BuildValidConfig(config);

      SFTSSystemIntegrationOperationResult result;
      result.Reset();

      const bool configure_ok=g_test_engine.Configure(config,result,err);

      assert.IsTrue("scenario_b_valid_config_configure_succeeds",configure_ok,"err="+err);
      assert.IsTrue("scenario_b_is_configured",g_test_engine.IsConfigured(),"");

      // Deliberately do NOT call Initialize() or Start().
      assert.IsFalse("scenario_b_not_initialized",g_test_engine.IsInitialized(),"");
      assert.IsFalse("THE_CORE_PROOF_scenario_b_partial_lifecycle_no_authority",
                     g_test_engine.IsRunning() || g_test_engine.TradingGateOpen() ||
                     g_test_engine.EntriesEnabled() || g_test_engine.ExecutionEnabled(),
                     "A Configure()-only (Initialize/Start never called) lifecycle must never expose "+
                     "running state, an open trading gate, or enabled entries/execution -- this is the "+
                     "invariant OnInit()'s own SharedInfrastructureReleased() stale-lifecycle guard and "+
                     "its per-stage rollback-on-failure pattern both depend on.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
