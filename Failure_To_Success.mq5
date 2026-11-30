//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    Failure_To_Success.mq5                                  |                              |
//+------------------------------------------------------------------+
#property copyright "Failure_To_Success"
#property version   "1.10"
#property strict
#property description "Failure_To_Success v1.0 with configurable visual theme inputs and deterministic parameter-change restart cleanup."

#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>
#include <Failure_To_Success/Core/FTS_InstitutionalValidationHarness.mqh>
#include <Failure_To_Success/Core/FTS_StrategyTesterQualification.mqh>
#include <Failure_To_Success/Config/FTS_Configuration.mqh>

//+------------------------------------------------------------------+
//| Root EA inputs.                                                   |
//+------------------------------------------------------------------+
//====================================================================
// MT5 INPUTS — organized for operators (Inputs Interface Program).
// Section order: trading first, then visuals, then advanced/dev.
// Only inputs with a proven live consumer are exposed here; struct-wired
// but unconsumed trading fields and mandatory-internal flags are declared
// as non-input globals below; non-wireable visuals were removed (see
// docs/institutional-roadmap/INPUTS-INTERFACE-AUDIT.md, DEFERRED list).
//====================================================================

input group "01. Trading Setup"

input ENUM_TIMEFRAMES InpRuntimeTimeframe =
   PERIOD_CURRENT;                                     // Runtime Timeframe

input long InpMagicNumber =
   26000001;                                           // Magic Number

input ulong InpStrategyId =
   26000001;                                           // Strategy ID

input group "02. Entry Settings"

input int InpEntryMaximumDistancePoints =
   250;                                                // Maximum Entry Distance (points, ATR-unavailable fallback)

input double InpEntryMaximumDistanceAtrMultiple =
   11.0;                                               // Maximum Entry Distance (x ATR of chart timeframe; 0 = use points)

input double InpSignalMinimumRewardRiskRatio =
   1.50;                                               // Minimum Reward / Risk

input group "03. Risk Management"

input double InpRiskPerTradePercent =
   1.00;                                               // Risk Per Trade (%)

input double InpRiskMaximumDailyLossPercent =
   3.00;                                               // Maximum Daily Loss (%)

input double InpRiskMaximumTotalDrawdownPercent =
   10.00;                                              // Maximum Drawdown (%)

input int InpRiskMaximumOpenPositions =
   5;                                                  // Maximum Open Positions

input int InpRiskMaximumPositionsPerSymbol =
   1;                                                  // Maximum Positions Per Symbol

input double InpRiskMinimumStopDistancePoints =
   10.0;                                               // Minimum Stop Distance (points)

input double InpRiskMaximumStopDistancePoints =
   5000.0;                                             // Maximum Stop Distance (points)

input group "04. Signal & Confirmation"

input bool InpSignalRequireMarketStructure =
   true;                                               // Require Market Structure

input bool InpSignalRequireLiquidityEvent =
   true;                                               // Require Liquidity Event

input group "06. Trading Safety"

input bool InpDisableEntriesOnDegradedHealth =
   true;                                               // Disable Entries on Degraded Health

input bool InpAllowPositionManagementWhileGated =
   true;                                               // Allow Position Management While Gated

input bool InpProcessEmergencyRiskOnTick =
   true;                                               // Emergency Risk Check On Tick

input bool InpRequireTerminalConnection =
   true;                                               // Require Terminal Connection

input bool InpRequireSymbolSynchronization =
   true;                                               // Require Symbol Synchronization

input bool InpRequireTerminalTradePermission =
   false;                                              // Require Terminal Trade Permission

input bool InpRequireMQLTradePermission =
   false;                                              // Require EA Trade Permission

input group "08. Chart Components"

input bool InpShowHistoricalOrderBlocks =
   false;                                              // Show Historical Order Blocks

input bool InpShowMitigatedOrderBlocks =
   true;                                               // Show Mitigated Order Blocks

input bool InpOrderBlockDiagnosticMode =
   false;                                              // Order Block Diagnostic Mode

input bool InpShowHistoricalStructure =
   false;                                              // Show Historical Structure

input bool InpShowSwingLabels =
   false;                                              // Show Raw Swing Labels

input bool InpShowHistoricalLiquidity =
   false;                                              // Show Historical Liquidity

input bool InpShowSweptLiquidity =
   false;                                              // Show Swept Liquidity

input bool InpShowExpiredLiquidity =
   false;                                              // Show Expired Liquidity

input bool InpShowHistoricalFairValueGaps =
   false;                                              // Show Historical Fair Value Gaps

input bool InpShowMitigatedFairValueGaps =
   true;                                               // Show Mitigated Fair Value Gaps

input group "09. Trade Plan Display"

input bool InpShowPendingTradePlans =
   true;                                               // Show Pending Trade Plans

input bool InpShowVetoedTradePlans =
   true;                                               // Show Vetoed Trade Plans

input bool InpShowTradePlanMetrics =
   true;                                               // Show Trade Plan Metrics

input int InpTradePlanExtensionBars =
   12;                                                 // Trade Plan Extension (bars)

input int InpTradePlanLabelOffsetPoints =
   8;                                                  // Trade Plan Label Offset (points)

input group "10. Dashboard"

input ENUM_BASE_CORNER InpDashboardCorner =
   CORNER_LEFT_UPPER;                                  // Dashboard Corner

input int InpDashboardXOffset =
   8;                                                  // Dashboard X Offset

input int InpDashboardYOffset =
   18;                                                 // Dashboard Y Offset

input string InpDashboardFontName =
   "Consolas";                                         // Dashboard Font

input int InpDashboardFontSize =
   9;                                                  // Dashboard Font Size

input int InpDashboardPadding =
   8;                                                  // Dashboard Padding

input int InpDashboardRowGap =
   3;                                                  // Dashboard Row Gap

input int InpDashboardSectionGap =
   3;                                                  // Dashboard Section Gap

input group "11. Visual Theme"

input int InpVisualizationLineThickness =
   1;                                                  // Line Thickness

input int InpRecentStructureMarkerLimit =
   24;                                                 // Recent Structure Markers

input int InpRecentStructureBreakLimit =
   8;                                                  // Recent Structure Breaks

input int InpRecentLiquidityZoneLimit =
   8;                                                  // Recent Liquidity Zones

input int InpRecentOrderBlockLimit =
   6;                                                  // Recent Order Blocks

input int InpRecentFairValueGapLimit =
   6;                                                  // Recent Fair Value Gaps

input int InpOrderBlockOpacityPercent =
   34;                                                 // Order Block Opacity (%)

input int InpMitigatedOrderBlockOpacityPercent =
   16;                                                 // Mitigated Order Block Opacity (%)

input int InpFairValueGapOpacityPercent =
   28;                                                 // Fair Value Gap Opacity (%)

input int InpMitigatedFairValueGapOpacityPercent =
   14;                                                 // Mitigated FVG Opacity (%)

input int InpLiquidityOpacityPercent =
   24;                                                 // Liquidity Opacity (%)

input int InpRiskZoneOpacityPercent =
   28;                                                 // Risk Zone Opacity (%)

input int InpRewardZoneOpacityPercent =
   24;                                                 // Reward Zone Opacity (%)

input group "12. Colors"

input color InpBullishOrderBlockColor =
   C'32,120,52';                                       // Bullish Order Block Color

input color InpBearishOrderBlockColor =
   C'160,52,52';                                       // Bearish Order Block Color

input color InpBullishFairValueGapColor =
   C'70,105,155';                                      // Bullish FVG Color

input color InpBearishFairValueGapColor =
   C'120,86,96';                                       // Bearish FVG Color

input color InpBuySideLiquidityColor =
   C'30,110,60';                                       // Buy-Side Liquidity Color

input color InpSellSideLiquidityColor =
   C'150,45,45';                                       // Sell-Side Liquidity Color

input color InpEntryLineColor =
   clrDeepSkyBlue;                                     // Entry Line Color

input color InpStopLossLineColor =
   clrTomato;                                          // Stop Loss Color

input color InpTakeProfit1Color =
   clrLimeGreen;                                       // Take Profit 1 Color

input color InpTakeProfit2Color =
   clrLimeGreen;                                       // Take Profit 2 Color

input color InpTakeProfit3Color =
   clrLimeGreen;                                       // Take Profit 3 Color

input group "80. Advanced Runtime"

input int InpTimerIntervalSeconds =
   1;                                                  // Timer Interval (seconds)

input int InpRecoveryIntervalSeconds =
   5;                                                  // Recovery Interval (seconds)

input int InpHealthCheckIntervalSeconds =
   5;                                                  // Health Check Interval (seconds)

input int InpPortfolioIntervalSeconds =
   5;                                                  // Portfolio Reconciliation Interval (seconds)

input int InpAnalyticsIntervalSeconds =
   30;                                                 // Analytics Interval (seconds)

input int InpSchedulingPermitTTLSeconds =
   FTS_SCHEDULER_DEFAULT_TTL_SECONDS;                  // Scheduling Permit TTL (seconds)

input bool InpProcessAnalysisOnClosedBar =
   true;                                               // Process Analysis on Closed Bar

input bool InpProcessPositionManagementOnTick =
   true;                                               // Process Position Management on Tick

input bool InpEnableTimerMaintenance =
   true;                                               // Enable Timer Maintenance

input bool InpEnableAnalytics =
   true;                                               // Enable Analytics

input bool InpFailOnAnalyticsFailure =
   false;                                              // Fail Init on Analytics Failure

input group "81. Broker / Terminal"

input bool InpBrokerSnapshotRequireExactTicket =
   false;                                              // Require Exact Ticket Match

input bool InpBrokerSnapshotAllowUniqueFallback =
   true;                                               // Allow Unique-Position Fallback

input group "82. Persistence"

input string InpPersistenceDirectory =
   "Failure_To_Success\\TradePlans";                   // Persistence Directory

input string InpPersistenceFilePrefix =
   "FTS_TradePlan_";                                   // Persistence File Prefix

input bool InpPersistenceUseCommonFiles =
   true;                                               // Use Common Files Folder

input bool InpPersistenceAllowOverwrite =
   true;                                               // Allow Overwrite

input bool InpPersistenceDeleteClosedRecords =
   false;                                              // Delete Closed Records

input group "90. Developer Validation"

input bool InpEnableInstitutionalValidation =
   true;                                               // Enable Institutional Validation
input bool InpValidationWriteCsvReport =
   true;                                               // Write CSV Report
input bool InpValidationUseCommonFiles =
   false;                                              // Validation Uses Common Files
input string InpValidationReportFile =
   "FTS_Runtime_Validation.csv";                       // Validation Report File
input string InpValidationPersistenceProbeFile =
   "FTS_Persistence_Probe.csv";                        // Persistence Probe File

input group "91. Strategy Tester"

input bool InpEnableStrategyTesterQualification =
   true;                                               // Enable Tester Qualification
input bool InpTesterRequireTimerActivity =
   true;                                               // Require Timer Activity
input bool InpTesterRequireClosedBarActivity =
   true;                                               // Require Closed-Bar Activity
input bool InpTesterRequireHealthObservation =
   true;                                               // Require Health Observation
input bool InpTesterRequireZeroRoutingFailures =
   true;                                               // Require Zero Routing Failures
input ulong InpTesterMinimumTicks =
   100;                                                // Minimum Ticks
input ulong InpTesterMinimumClosedBars =
   1;                                                  // Minimum Closed Bars
input ulong InpTesterMinimumTimerEvents =
   1;                                                  // Minimum Timer Events
input string InpTesterQualificationReportFile =
   "FTS_StrategyTester_Qualification.csv";             // Tester Qualification Report File

input group "92. Fault Injection"

input bool InpEnableControlledFaultInjection =
   false;                                              // Enable Fault Injection
input int InpInjectTickFailureAfter =
   0;                                                  // Inject Tick Failure After
input int InpInjectTimerFailureAfter =
   0;                                                  // Inject Timer Failure After
input int InpInjectTransactionFailureAfter =
   0;                                                  // Inject Transaction Failure After

input group "99. Shutdown / Maintenance"

input bool InpWriteShutdownCheckpoint =
   true;                                               // Write Shutdown Checkpoint

input string InpShutdownCheckpointFile =
   "Failure_To_Success/Shutdown/FTS_Shutdown_Checkpoint.csv"; // Shutdown Checkpoint File

input bool InpCleanupChartObjectsOnShutdown =
   true;                                               // Cleanup Chart Objects on Shutdown

//====================================================================
// INTERNAL (not operator-facing). Declared as plain globals so the UI
// does not present a control the operator cannot legitimately change:
//  - Mandatory-internal flags: validation aborts init unless these are
//    true, so they are fixed here, not exposed.
//  - Struct-wired but unconsumed Risk/Signal policy fields (Discovery
//    Item D6): retained at their engine-matching defaults so behavior is
//    unchanged; hidden until an engine-side consumer is verified. See
//    docs/institutional-roadmap/INPUTS-INTERFACE-AUDIT.md.
//====================================================================
const bool   InpEnableScheduledConfirmation = true;
const bool   InpEnableScheduledEntry        = true;
const bool   InpPersistenceFlushAfterWrite  = true;

const bool   InpRiskEnforceVeto                   = true;
const double InpRiskMaximumPerTradePercent        = 2.00;
const int    InpRiskMaximumTradesPerDay           = 5;
const bool   InpRiskBlockDuplicateDirection       = true;
const bool   InpRiskEnforceCorrelationLimit       = false;
const double InpRiskMaximumCorrelation            = 0.80;
const bool   InpRiskUseNewsFilter                 = false;
const int    InpRiskNewsBlockMinutesBefore        = 30;
const int    InpRiskNewsBlockMinutesAfter         = 30;

const double InpSignalMinimumTradeScore           = 75.0;
const double InpSignalMinimumConfidenceScore      = 70.0;
const int    InpSignalMaximumSignalAgeBars        = 3;
const bool   InpSignalRequireHigherTimeframeBias  = true;
const bool   InpSignalRequireEntryZone            = true;
const bool   InpSignalRequireMomentumConfirmation = false;
const bool   InpSignalRequireVolumeConfirmation   = false;
const bool   InpSignalRequireVolatilityConfirmation = true;
const bool   InpSignalRejectConflictingSignals    = true;

//+------------------------------------------------------------------+
//| Root-owned Integration Engine.                                   |
//+------------------------------------------------------------------+
CFTSSystemIntegrationEngine g_integration_engine;
CFTSInstitutionalValidationHarness g_validation_harness;
CFTSStrategyTesterQualification g_tester_qualification;

//+------------------------------------------------------------------+
//| Root shutdown/rollback audit.                                    |
//+------------------------------------------------------------------+
struct SFTSRootShutdownAudit
  {
   ulong shutdown_id;
   string source;
   datetime started_time;
   datetime completed_time;

   bool gates_closed;
   bool timer_stopped;
   bool persistence_flushed;
   bool lifecycle_checkpoint_written;
   bool integration_stopped;
   bool integration_shutdown;
   bool handles_released;
   bool objects_cleaned;
   bool partial_initialization_rollback;
   bool successful;
   bool valid;

   int deleted_chart_objects;
   string checkpoint_file;
   string error_message;

   void Reset()
     {
      shutdown_id=0;
      source="";
      started_time=0;
      completed_time=0;

      gates_closed=false;
      timer_stopped=false;
      persistence_flushed=false;
      lifecycle_checkpoint_written=false;
      integration_stopped=false;
      integration_shutdown=false;
      handles_released=false;
      objects_cleaned=false;
      partial_initialization_rollback=false;
      successful=false;
      valid=false;

      deleted_chart_objects=0;
      checkpoint_file="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         shutdown_id==0 ||
         StringLen(source)==0 ||
         started_time<=0 ||
         completed_time<started_time)
        {
         validation_error="Root shutdown audit identity is invalid.";
         return(false);
        }

      if(successful &&
         (!gates_closed ||
          !timer_stopped ||
          !persistence_flushed ||
          !lifecycle_checkpoint_written ||
          !integration_shutdown ||
          !handles_released ||
          !objects_cleaned))
        {
         validation_error=
            "Successful root shutdown is missing a mandatory cleanup stage.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Root lifecycle and event state.                                  |
//+------------------------------------------------------------------+
bool g_root_configured=false;
bool g_root_initialized=false;
bool g_root_running=false;
bool g_root_stopping=false;
bool g_timer_active=false;
bool g_event_dispatch_active=false;

datetime g_latest_health_log_time=0;

ENUM_FTS_INTEGRATION_STATE g_latest_logged_state=
   FTS_INTEGRATION_STATE_CREATED;

bool g_latest_logged_trading_gate=false;

ulong g_tick_events_routed=0;
ulong g_timer_events_routed=0;

// Phase 27.6.3B: bounded Experts-log provenance reporting state.
ulong g_last_logged_fvg_provenance_cycle=0;
bool  g_last_logged_fvg_provenance_passed=false;
ulong g_transaction_events_routed=0;
ulong g_chart_events_routed=0;
ulong g_event_routing_failures=0;

bool g_shutdown_in_progress=false;
bool g_shutdown_completed=false;
ulong g_shutdown_requests=0;
ulong g_shutdown_failures=0;

SFTSRootShutdownAudit g_latest_shutdown_audit;
ulong g_next_shutdown_id=1;

//+------------------------------------------------------------------+
//| Forward declarations.                                            |
//+------------------------------------------------------------------+
void FTSRootReportHealth(const bool force_output);
void FTSRootShutdownIntegration(const string shutdown_source);

//+------------------------------------------------------------------+
//| Return whether the root may dispatch an MT5 runtime event.       |
//+------------------------------------------------------------------+
bool FTSRootCanDispatchEvent()
  {
   return(
      g_root_running &&
      !g_root_stopping &&
      !g_event_dispatch_active &&
      g_integration_engine.IsRunning());
  }

//+------------------------------------------------------------------+
//| Begin one guarded runtime event dispatch.                        |
//+------------------------------------------------------------------+
bool FTSRootBeginEventDispatch()
  {
   if(!FTSRootCanDispatchEvent())
      return(false);

   g_event_dispatch_active=true;
   return(true);
  }

//+------------------------------------------------------------------+
//| End one guarded runtime event dispatch.                          |
//+------------------------------------------------------------------+
void FTSRootEndEventDispatch()
  {
   g_event_dispatch_active=false;
  }

//+------------------------------------------------------------------+
//| Record one root-routing failure.                                 |
//+------------------------------------------------------------------+
void FTSRootRecordRoutingFailure(
   const string event_name,
   const string error_message)
  {
   g_event_routing_failures++;
   g_tester_qualification.ObserveRoutingFailure();

   PrintFormat(
      "[Failure_To_Success] %s routing failed | error=%s | "
      "routing_failures=%I64u",
      event_name,
      error_message,
      g_event_routing_failures);

   FTSRootReportHealth(true);
  }

//+------------------------------------------------------------------+
//| Resolve the explicit runtime timeframe.                          |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES FTSRootResolveTimeframe()
  {
   if(InpRuntimeTimeframe!=PERIOD_CURRENT)
      return(InpRuntimeTimeframe);

   return((ENUM_TIMEFRAMES)_Period);
  }

//+------------------------------------------------------------------+
//| Resolve the bounded timer interval.                              |
//+------------------------------------------------------------------+
int FTSRootResolveTimerInterval()
  {
   if(InpTimerIntervalSeconds<FTS_INTEGRATION_MIN_TIMER_SECONDS)
      return(FTS_INTEGRATION_MIN_TIMER_SECONDS);

   if(InpTimerIntervalSeconds>FTS_INTEGRATION_MAX_TIMER_SECONDS)
      return(FTS_INTEGRATION_MAX_TIMER_SECONDS);

   return(InpTimerIntervalSeconds);
  }

//+------------------------------------------------------------------+
//| Validate root inputs.                                            |
//+------------------------------------------------------------------+
bool FTSRootValidateInputs(string &error_message)
  {
   error_message="";

   if(InpMagicNumber<=0)
     {
      error_message="Magic number must be positive.";
      return(false);
     }

   if(InpStrategyId==0)
     {
      error_message="Strategy ID must be positive.";
      return(false);
     }

   if(InpTimerIntervalSeconds<FTS_INTEGRATION_MIN_TIMER_SECONDS ||
      InpTimerIntervalSeconds>FTS_INTEGRATION_MAX_TIMER_SECONDS)
     {
      error_message=
         StringFormat(
            "Timer interval must be between %d and %d seconds.",
            FTS_INTEGRATION_MIN_TIMER_SECONDS,
            FTS_INTEGRATION_MAX_TIMER_SECONDS);
      return(false);
     }

   if(InpRecoveryIntervalSeconds<=0 ||
      InpHealthCheckIntervalSeconds<=0 ||
      InpPortfolioIntervalSeconds<=0 ||
      InpAnalyticsIntervalSeconds<=0)
     {
      error_message=
         "Recovery, health, portfolio, and analytics intervals must be positive.";
      return(false);
     }

   if(!InpEnableScheduledConfirmation ||
      !InpEnableScheduledEntry)
     {
      error_message=
         "Part 6H requires scheduled Confirmation and Entry to remain enabled.";
      return(false);
     }

   if(InpSchedulingPermitTTLSeconds<1 ||
      InpSchedulingPermitTTLSeconds>FTS_SCHEDULER_MAX_TTL_SECONDS)
     {
      error_message=
         StringFormat(
            "Scheduling permit TTL must be between 1 and %d seconds.",
            FTS_SCHEDULER_MAX_TTL_SECONDS);
      return(false);
     }

   if(InpDashboardXOffset<0 ||
      InpDashboardYOffset<0)
     {
      error_message=
         "Dashboard position offsets must be non-negative.";
      return(false);
     }

   if(StringLen(InpDashboardFontName)==0 ||
      InpDashboardFontSize<6 ||
      InpDashboardFontSize>40 ||
      InpDashboardPadding<0 ||
      InpDashboardPadding>40 ||
      InpDashboardRowGap<0 ||
      InpDashboardRowGap>20 ||
      InpDashboardSectionGap<0 ||
      InpDashboardSectionGap>30)
     {
      error_message=
         "Dashboard typography or spacing inputs are invalid.";
      return(false);
     }

   if(InpVisualizationLineThickness<1 ||
      InpVisualizationLineThickness>5)
     {
      error_message=
         "Visualization line thickness must be between 1 and 5.";
      return(false);
     }

   if(InpOrderBlockOpacityPercent<0 ||
      InpOrderBlockOpacityPercent>100 ||
      InpMitigatedOrderBlockOpacityPercent<0 ||
      InpMitigatedOrderBlockOpacityPercent>InpOrderBlockOpacityPercent ||
      InpFairValueGapOpacityPercent<0 ||
      InpFairValueGapOpacityPercent>100 ||
      InpMitigatedFairValueGapOpacityPercent<0 ||
      InpMitigatedFairValueGapOpacityPercent>InpFairValueGapOpacityPercent ||
      InpLiquidityOpacityPercent<0 ||
      InpLiquidityOpacityPercent>100 ||
      InpRiskZoneOpacityPercent<0 ||
      InpRiskZoneOpacityPercent>100 ||
      InpRewardZoneOpacityPercent<0 ||
      InpRewardZoneOpacityPercent>100)
     {
      error_message=
         "Visualization opacity inputs must be between 0 and 100, with mitigated opacity not exceeding active opacity.";
      return(false);
     }

   if(InpRecentStructureMarkerLimit<1 ||
      InpRecentStructureMarkerLimit>64 ||
      InpRecentStructureBreakLimit<1 ||
      InpRecentStructureBreakLimit>64 ||
      InpRecentLiquidityZoneLimit<1 ||
      InpRecentLiquidityZoneLimit>64 ||
      InpRecentOrderBlockLimit<1 ||
      InpRecentOrderBlockLimit>32 ||
      InpRecentFairValueGapLimit<1 ||
      InpRecentFairValueGapLimit>32)
     {
      error_message=
         "Visualization object limits are outside supported bounds.";
      return(false);
     }

   if(InpTradePlanExtensionBars<1 ||
      InpTradePlanExtensionBars>500 ||
      InpTradePlanLabelOffsetPoints<0 ||
      InpTradePlanLabelOffsetPoints>500)
     {
      error_message=
         "Trade-plan visualization geometry is outside supported bounds.";
      return(false);
     }

   if(StringLen(InpPersistenceDirectory)==0 ||
      StringLen(InpPersistenceFilePrefix)==0 ||
      !InpPersistenceFlushAfterWrite)
     {
      error_message=
         "Durable persistence requires a directory, file prefix, and flush-after-write.";
      return(false);
     }

   if(!InpBrokerSnapshotRequireExactTicket &&
      !InpBrokerSnapshotAllowUniqueFallback)
     {
      error_message=
         "Broker snapshot authority has no permitted position-resolution route.";
      return(false);
     }

   if(FTSRootResolveTimeframe()==PERIOD_CURRENT)
     {
      error_message=
         "Runtime timeframe could not be resolved to an explicit timeframe.";
      return(false);
     }

   if(StringLen(_Symbol)==0)
     {
      error_message="Chart symbol is unavailable.";
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build the Integration configuration.                             |
//+------------------------------------------------------------------+
bool FTSRootBuildConfiguration(
   SFTSSystemIntegrationConfig &configuration,
   string &error_message)
  {
   configuration.Reset();
   error_message="";

   configuration.SetDefaults(
      _Symbol,
      FTSRootResolveTimeframe());

   configuration.timer_interval_seconds=
      FTSRootResolveTimerInterval();

   configuration.recovery_interval_seconds=
      InpRecoveryIntervalSeconds;

   configuration.health_check_interval_seconds=
      InpHealthCheckIntervalSeconds;

   configuration.portfolio_reconciliation_interval_seconds=
      InpPortfolioIntervalSeconds;

   configuration.analytics_maintenance_interval_seconds=
      InpAnalyticsIntervalSeconds;

   configuration.enable_scheduled_confirmation=
      InpEnableScheduledConfirmation;

   configuration.enable_scheduled_entry=
      InpEnableScheduledEntry;

   configuration.scheduling_permit_ttl_seconds=
      InpSchedulingPermitTTLSeconds;

   configuration.process_analysis_on_closed_bar=
      InpProcessAnalysisOnClosedBar;

   configuration.process_position_management_on_tick=
      InpProcessPositionManagementOnTick;

   configuration.process_emergency_risk_on_tick=
      InpProcessEmergencyRiskOnTick;

   configuration.process_trade_transactions=true;

   configuration.enable_timer_maintenance=
      InpEnableTimerMaintenance;

   configuration.require_symbol_synchronization=
      InpRequireSymbolSynchronization;

   configuration.require_terminal_connection=
      InpRequireTerminalConnection;

   configuration.require_terminal_trade_permission=
      InpRequireTerminalTradePermission;

   configuration.require_mql_trade_permission=
      InpRequireMQLTradePermission;

   configuration.persistence_directory_name=InpPersistenceDirectory;
   configuration.persistence_file_prefix=InpPersistenceFilePrefix;
   configuration.persistence_use_common_files=InpPersistenceUseCommonFiles;
   configuration.persistence_flush_after_write=InpPersistenceFlushAfterWrite;
   configuration.persistence_allow_overwrite=InpPersistenceAllowOverwrite;
   configuration.persistence_delete_closed_records=InpPersistenceDeleteClosedRecords;
   configuration.broker_snapshot_require_exact_ticket=
      InpBrokerSnapshotRequireExactTicket;
   configuration.broker_snapshot_allow_unique_fallback=
      InpBrokerSnapshotAllowUniqueFallback;

   configuration.visualization_order_block_diagnostic_mode=
      InpOrderBlockDiagnosticMode;
   configuration.visualization_show_historical_order_blocks=
      InpShowHistoricalOrderBlocks;
   configuration.visualization_show_mitigated_order_blocks=
      InpShowMitigatedOrderBlocks;
   configuration.visualization_recent_order_block_limit=
      InpRecentOrderBlockLimit;
   configuration.visualization_order_block_opacity_percent=
      InpOrderBlockOpacityPercent;
   configuration.visualization_mitigated_order_block_opacity_percent=
      InpMitigatedOrderBlockOpacityPercent;
   configuration.visualization_bullish_order_block_color=
      InpBullishOrderBlockColor;
   configuration.visualization_bearish_order_block_color=
      InpBearishOrderBlockColor;

   // Inputs Interface Program: operator-facing visualization controls wired 1:1 into the
   // Visualization Engine's existing capabilities (defaults already match the engine defaults, so
   // an operator who changes nothing sees identical rendering).
   configuration.visualization_dashboard_corner=InpDashboardCorner;
   configuration.visualization_dashboard_x=InpDashboardXOffset;
   configuration.visualization_dashboard_y=InpDashboardYOffset;
   configuration.visualization_dashboard_font_name=InpDashboardFontName;
   configuration.visualization_dashboard_font_size=InpDashboardFontSize;
   configuration.visualization_dashboard_padding=InpDashboardPadding;
   configuration.visualization_dashboard_row_gap=InpDashboardRowGap;
   configuration.visualization_dashboard_section_gap=InpDashboardSectionGap;
   configuration.visualization_line_width=InpVisualizationLineThickness;

   configuration.visualization_show_historical_structure=InpShowHistoricalStructure;
   configuration.visualization_show_raw_swing_labels=InpShowSwingLabels;
   configuration.visualization_recent_structure_marker_limit=InpRecentStructureMarkerLimit;
   configuration.visualization_recent_structure_break_limit=InpRecentStructureBreakLimit;

   configuration.visualization_show_historical_liquidity=InpShowHistoricalLiquidity;
   configuration.visualization_show_swept_liquidity=InpShowSweptLiquidity;
   configuration.visualization_show_expired_liquidity=InpShowExpiredLiquidity;
   configuration.visualization_recent_liquidity_zone_limit=InpRecentLiquidityZoneLimit;
   configuration.visualization_liquidity_opacity_percent=InpLiquidityOpacityPercent;

   configuration.visualization_show_historical_fair_value_gaps=InpShowHistoricalFairValueGaps;
   configuration.visualization_show_mitigated_fair_value_gaps=InpShowMitigatedFairValueGaps;
   configuration.visualization_recent_fair_value_gap_limit=InpRecentFairValueGapLimit;
   configuration.visualization_fair_value_gap_opacity_percent=InpFairValueGapOpacityPercent;
   configuration.visualization_mitigated_fair_value_gap_opacity_percent=InpMitigatedFairValueGapOpacityPercent;

   configuration.visualization_bullish_fvg_color=InpBullishFairValueGapColor;
   configuration.visualization_bearish_fvg_color=InpBearishFairValueGapColor;
   configuration.visualization_liquidity_buy_side_color=InpBuySideLiquidityColor;
   configuration.visualization_liquidity_sell_side_color=InpSellSideLiquidityColor;
   configuration.visualization_entry_line_color=InpEntryLineColor;
   configuration.visualization_stop_loss_line_color=InpStopLossLineColor;
   configuration.visualization_take_profit_1_color=InpTakeProfit1Color;
   configuration.visualization_take_profit_2_color=InpTakeProfit2Color;
   configuration.visualization_take_profit_3_color=InpTakeProfit3Color;

   configuration.visualization_risk_zone_opacity_percent=InpRiskZoneOpacityPercent;
   configuration.visualization_reward_zone_opacity_percent=InpRewardZoneOpacityPercent;

   configuration.visualization_show_pending_trade_plans=InpShowPendingTradePlans;
   configuration.visualization_show_vetoed_trade_plans=InpShowVetoedTradePlans;
   configuration.visualization_show_trade_plan_metrics=InpShowTradePlanMetrics;
   configuration.visualization_trade_plan_extension_bars=InpTradePlanExtensionBars;
   configuration.visualization_trade_plan_label_offset_points=InpTradePlanLabelOffsetPoints;

   // Mandatory structural capital-safety controls.
   configuration.require_recovery_before_entries=true;
   configuration.require_portfolio_synchronization=true;
   configuration.require_lifecycle_synchronization=true;
   configuration.require_critical_health_gate=true;

   configuration.enable_analytics=
      InpEnableAnalytics;

   configuration.enable_offline_optimization=false;
   configuration.enable_ai_runtime=false;

   configuration.disable_entries_on_degraded_health=
      InpDisableEntriesOnDegradedHealth;

   configuration.allow_existing_position_management_when_gated=
      InpAllowPositionManagementWhileGated;

   configuration.fail_initialization_on_optional_module_failure=
      InpFailOnAnalyticsFailure;

   configuration.strategy_id=InpStrategyId;
   configuration.magic_number=InpMagicNumber;

   configuration.maximum_recent_event_keys=
      FTS_INTEGRATION_MAX_RECENT_EVENT_KEYS;

   configuration.configuration_name=
      "Failure_To_Success_v1_Part6H_Root";

   // Discovery Item D6: build and validate the operator-facing Risk/Signal policy sub-structs from
   // the new EA inputs via CFTSConfiguration itself (not ad hoc field assignment), so its own
   // Validate() rules -- the fail-closed gate this class was designed for -- actually run before any
   // engine receives these values. CFTSConfiguration's Core/MarketData/Session/Execution/
   // Visualization/Diagnostics sub-structs are intentionally left at SetDefaults() here: their
   // wiring is out of Discovery Item D6's documented scope (see 00-MASTER-ROADMAP.md, D6 "Affected
   // programs and files" table) and is not attempted by this change.
   CFTSConfiguration operator_configuration;

   SFTSRiskPolicyConfig risk_policy_input;
   risk_policy_input.SetDefaults();
   risk_policy_input.enforce_risk_veto=InpRiskEnforceVeto;
   risk_policy_input.risk_per_trade_percent=InpRiskPerTradePercent;
   risk_policy_input.maximum_risk_per_trade_percent=InpRiskMaximumPerTradePercent;
   risk_policy_input.maximum_daily_loss_percent=InpRiskMaximumDailyLossPercent;
   risk_policy_input.maximum_total_drawdown_percent=InpRiskMaximumTotalDrawdownPercent;
   risk_policy_input.maximum_open_positions=InpRiskMaximumOpenPositions;
   risk_policy_input.maximum_positions_per_symbol=InpRiskMaximumPositionsPerSymbol;
   risk_policy_input.maximum_trades_per_day=InpRiskMaximumTradesPerDay;
   risk_policy_input.minimum_stop_distance_points=InpRiskMinimumStopDistancePoints;
   risk_policy_input.maximum_stop_distance_points=InpRiskMaximumStopDistancePoints;
   risk_policy_input.block_duplicate_direction=InpRiskBlockDuplicateDirection;
   risk_policy_input.enforce_correlation_limit=InpRiskEnforceCorrelationLimit;
   risk_policy_input.maximum_correlation=InpRiskMaximumCorrelation;
   risk_policy_input.use_news_filter=InpRiskUseNewsFilter;
   risk_policy_input.news_block_minutes_before=InpRiskNewsBlockMinutesBefore;
   risk_policy_input.news_block_minutes_after=InpRiskNewsBlockMinutesAfter;
   operator_configuration.ConfigureRiskPolicy(risk_policy_input);

   SFTSSignalPolicyConfig signal_policy_input;
   signal_policy_input.SetDefaults();
   signal_policy_input.minimum_trade_score=InpSignalMinimumTradeScore;
   signal_policy_input.minimum_confidence_score=InpSignalMinimumConfidenceScore;
   signal_policy_input.minimum_reward_risk_ratio=InpSignalMinimumRewardRiskRatio;
   signal_policy_input.maximum_signal_age_bars=InpSignalMaximumSignalAgeBars;
   signal_policy_input.require_higher_timeframe_bias=InpSignalRequireHigherTimeframeBias;
   signal_policy_input.require_market_structure=InpSignalRequireMarketStructure;
   signal_policy_input.require_liquidity_event=InpSignalRequireLiquidityEvent;
   signal_policy_input.require_entry_zone=InpSignalRequireEntryZone;
   signal_policy_input.require_momentum_confirmation=InpSignalRequireMomentumConfirmation;
   signal_policy_input.require_volume_confirmation=InpSignalRequireVolumeConfirmation;
   signal_policy_input.require_volatility_confirmation=InpSignalRequireVolatilityConfirmation;
   signal_policy_input.reject_conflicting_signals=InpSignalRejectConflictingSignals;
   signal_policy_input.maximum_entry_distance_points=InpEntryMaximumDistancePoints;
   signal_policy_input.maximum_entry_distance_atr_multiple=InpEntryMaximumDistanceAtrMultiple;
   operator_configuration.ConfigureSignalPolicy(signal_policy_input);

   SFTSConfigValidationReport operator_configuration_report;

   if(!operator_configuration.Validate(operator_configuration_report))
     {
      operator_configuration_report.PrintReport();
      error_message=
         StringFormat(
            "Discovery Item D6 Risk/Signal policy configuration is invalid (%d error(s)). See the "
            "Journal for the full CFTSConfiguration validation report.",
            operator_configuration_report.error_count);
      return(false);
     }

   configuration.operator_risk_policy=operator_configuration.RiskPolicy();
   configuration.operator_signal_policy=operator_configuration.SignalPolicy();
   configuration.operator_policy_provided=true;

   configuration.valid=true;

   return(configuration.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Print one Integration operation result.                          |
//+------------------------------------------------------------------+
void FTSRootPrintOperation(
   const string operation_name,
   SFTSSystemIntegrationOperationResult &operation_result)
  {
   PrintFormat(
      "[Failure_To_Success] %s | result=%s | success=%s | "
      "warning=%s | elapsed_us=%I64u | recovery_gate=%s | "
      "health_gate=%s | trading_gate=%s | message=%s | error=%s",
      operation_name,
      FTSIntegrationResultToString(operation_result.result),
      operation_result.successful ? "true" : "false",
      operation_result.warning ? "true" : "false",
      operation_result.elapsed_microseconds,
      operation_result.recovery_gate_open ? "open" : "closed",
      operation_result.health_gate_open ? "open" : "closed",
      operation_result.trading_gate_open ? "open" : "closed",
      operation_result.message,
      operation_result.error_message);
  }

//+------------------------------------------------------------------+
//| Print current Integration health and scheduler state.            |
//+------------------------------------------------------------------+
void FTSRootReportHealth(const bool force_output)
  {
   if(!g_root_configured)
      return;

   SFTSSystemIntegrationHealth health;
   health.Reset();

   string error_message="";

   if(!g_integration_engine.GetHealth(health,error_message))
     {
      PrintFormat(
         "[Failure_To_Success] Unable to query Integration health: %s",
         error_message);
      return;
     }

   const datetime current_time=
      FTSIntegrationSafeCurrentTime();

   const bool state_changed=
      health.state!=g_latest_logged_state;

   const bool gate_changed=
      health.trading_gate_open!=g_latest_logged_trading_gate;

   const bool interval_elapsed=
      g_latest_health_log_time<=0 ||
      current_time-g_latest_health_log_time>=
         InpHealthCheckIntervalSeconds;

   if(!force_output &&
      !state_changed &&
      !gate_changed &&
      !interval_elapsed)
      return;

   PrintFormat(
      "[Failure_To_Success] Health | state=%s | health=%d | "
      "configured=%s | initialized=%s | running=%s | "
      "recovery=%s | portfolio=%s | lifecycle=%s | health_gate=%s | "
      "trading=%s | entries=%s | execution=%s | "
      "scheduler=%s | confirmation_bound=%s | entry_bound=%s | "
      "confirmation_permit=%d | entry_permit=%d | scheduled_cycle=%I64u | "
      "required=%d | healthy=%d | degraded=%d | unhealthy=%d | "
      "message=%s | error=%s",
      FTSIntegrationStateToString(health.state),
      (int)health.health,
      health.configured ? "true" : "false",
      health.initialized ? "true" : "false",
      health.running ? "true" : "false",
      health.recovery_gate_open ? "open" : "closed",
      health.portfolio_gate_open ? "open" : "closed",
      health.lifecycle_gate_open ? "open" : "closed",
      health.health_gate_open ? "open" : "closed",
      health.trading_gate_open ? "open" : "closed",
      health.entries_enabled ? "enabled" : "disabled",
      health.execution_enabled ? "enabled" : "disabled",
      health.scheduling_coordinator_operational ? "operational" : "not-operational",
      health.confirmation_scheduler_bound ? "true" : "false",
      health.entry_scheduler_bound ? "true" : "false",
      (int)health.latest_confirmation_permit_state,
      (int)health.latest_entry_permit_state,
      health.latest_scheduled_cycle_id,
      health.required_engine_count,
      health.healthy_engine_count,
      health.degraded_engine_count,
      health.unhealthy_engine_count,
      health.message,
      health.last_error);

   g_latest_health_log_time=current_time;
   g_latest_logged_state=health.state;
   g_latest_logged_trading_gate=health.trading_gate_open;
  }

//+------------------------------------------------------------------+
//| Validate the started Integration runtime.                        |
//+------------------------------------------------------------------+
bool FTSRootValidateStartedRuntime(string &error_message)
  {
   error_message="";

   if(!g_integration_engine.IsConfigured() ||
      !g_integration_engine.IsInitialized() ||
      !g_integration_engine.IsRunning())
     {
      error_message=
         "Integration lifecycle flags are inconsistent after Start.";
      return(false);
     }

   SFTSSystemIntegrationHealth health;
   health.Reset();

   if(!g_integration_engine.GetHealth(health,error_message))
     {
      error_message=
         "Unable to query post-start Integration health: "+
         error_message;
      return(false);
     }

   string health_error="";
   if(!health.Validate(health_error))
     {
      error_message=
         "Post-start Integration health is invalid: "+
         health_error;
      return(false);
     }

   const bool management_only=
      g_integration_engine.ManagementOnlyMode();

   // Both full-runtime and management-only startup require a valid running
   // lifecycle. The public health "operational" flag represents full-system
   // readiness and is therefore not mandatory in management-only mode.
   if(!health.configured ||
      !health.initialized ||
      !health.running)
     {
      error_message=
         StringFormat(
            "Post-start runtime lifecycle is invalid. configured=%s "
            "initialized=%s running=%s operational=%s mode=%s",
            health.configured ? "true" : "false",
            health.initialized ? "true" : "false",
            health.running ? "true" : "false",
            health.operational ? "true" : "false",
            management_only ? "management-only" : "full-runtime");
      return(false);
     }

   if(!health.scheduling_coordinator_operational ||
      !health.confirmation_scheduler_bound ||
      !health.entry_scheduler_bound)
     {
      error_message=
         "Part 6H scheduler is not operational or engine bindings are incomplete.";
      return(false);
     }

   if(management_only)
     {
      if(!health.recovery_gate_open ||
         !health.portfolio_gate_open ||
         !health.lifecycle_gate_open)
        {
         error_message=
            "Management-only startup lacks Recovery, Portfolio, or Lifecycle authority.";
         return(false);
        }

      if(health.trading_gate_open ||
         health.entries_enabled ||
         health.execution_enabled)
        {
         error_message=
            "Management-only startup exposed new-trading authority.";
         return(false);
        }

      if(!health.position_management_enabled)
        {
         error_message=
            "Management-only startup did not retain Position Management authority.";
         return(false);
        }
     }
   else
     {
      if(!health.recovery_gate_open ||
         !health.portfolio_gate_open ||
         !health.lifecycle_gate_open)
        {
         error_message=
            "Full-runtime startup lacks Recovery, Portfolio, or Lifecycle synchronization.";
         return(false);
        }

      if(!health.operational)
        {
         if(health.trading_gate_open ||
            health.entries_enabled ||
            health.execution_enabled)
           {
            error_message=
               "Warm-up runtime exposed trading authority before operational readiness.";
            return(false);
           }

         PrintFormat(
            "[Failure_To_Success] Post-start validation accepted fail-closed warm-up | "
            "operational=false | recovery=%s | portfolio=%s | lifecycle=%s | "
            "health_gate=%s | trading=closed | entries=disabled | execution=disabled",
            health.recovery_gate_open ? "open" : "closed",
            health.portfolio_gate_open ? "open" : "closed",
            health.lifecycle_gate_open ? "open" : "closed",
            health.health_gate_open ? "open" : "closed");
        }
      else
        {
         if(!health.health_gate_open)
           {
            error_message=
               "Operational full-runtime startup has a closed Health Gate.";
            return(false);
           }
        }
     }

   if((health.entries_enabled ||
       health.execution_enabled) &&
      !health.trading_gate_open)
     {
      error_message=
         "Entry or execution authority is enabled while the trading gate is closed.";
      return(false);
     }

   if(health.ai_runtime_enabled)
     {
      error_message=
         "AI runtime is unexpectedly enabled in Failure_To_Success v1.0.";
      return(false);
     }

   if(management_only)
     {
      PrintFormat(
         "[Failure_To_Success] Post-start validation accepted management-only mode | "
         "reason=%s | recovery=%s | portfolio=%s | lifecycle=%s | "
         "position_management=%s | trading=closed | entries=disabled | "
         "execution=disabled",
         g_integration_engine.ManagementOnlyReason(),
         health.recovery_gate_open ? "open" : "closed",
         health.portfolio_gate_open ? "open" : "closed",
         health.lifecycle_gate_open ? "open" : "closed",
         health.position_management_enabled ? "enabled" : "disabled");
     }
   else
     {
      if(health.operational)
        {
         SFTSFinalIntegrationValidation final_validation;
         final_validation.Reset();

         string final_error="";
         if(!g_integration_engine.ValidateFinalIntegration(
               final_validation,
               final_error))
           {
            error_message=
               "Final Integration validation failed: "+
               final_error;
            return(false);
           }

         if(!final_validation.valid ||
            !final_validation.successful ||
            !final_validation.ready_for_runtime)
           {
            error_message=
               StringFormat(
                  "Final Integration validation rejected runtime. "
                  "passed=%d failed=%d runtime_ready=%s trading_ready=%s message=%s",
                  final_validation.checks_passed,
                  final_validation.checks_failed,
                  final_validation.ready_for_runtime ? "true" : "false",
                  final_validation.ready_for_trading ? "true" : "false",
                  final_validation.message);
            return(false);
           }

         PrintFormat(
            "[Failure_To_Success] Final validation | passed=%d | failed=%d | "
            "runtime_ready=%s | trading_ready=%s | message=%s",
            final_validation.checks_passed,
            final_validation.checks_failed,
            final_validation.ready_for_runtime ? "true" : "false",
            final_validation.ready_for_trading ? "true" : "false",
            final_validation.message);
        }
      else
        {
         Print(
            "[Failure_To_Success] Final Integration validation deferred until "
            "closed-bar and health synchronization complete.");
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Append one shutdown error.                                       |
//+------------------------------------------------------------------+
void FTSRootAppendShutdownError(
   string &aggregate_error,
   const string component,
   const string component_error)
  {
   if(StringLen(component_error)==0)
      return;

   if(StringLen(aggregate_error)>0)
      aggregate_error+=" | ";

   aggregate_error+=component;
   aggregate_error+=": ";
   aggregate_error+=component_error;
  }

//+------------------------------------------------------------------+
//| Close root-level runtime authority before teardown begins.       |
//+------------------------------------------------------------------+
void FTSRootCloseRuntimeAuthority()
  {
   g_root_stopping=true;
   g_root_running=false;
   g_event_dispatch_active=false;
  }

//+------------------------------------------------------------------+
//| Write the pre-shutdown lifecycle checkpoint and flush it.        |
//+------------------------------------------------------------------+
bool FTSRootWriteShutdownCheckpoint(
   const string shutdown_source,
   const string shutdown_phase,
   string &error_message)
  {
   error_message="";

   if(!InpWriteShutdownCheckpoint)
      return(true);

   if(StringLen(InpShutdownCheckpointFile)==0)
     {
      error_message="Shutdown checkpoint filename is empty.";
      return(false);
     }

   SFTSSystemIntegrationHealth health;
   health.Reset();

   string health_error="";
   const bool health_available=
      g_integration_engine.GetHealth(
         health,
         health_error);

   SFTSIntegrationDiagnosticsSnapshot diagnostics;
   diagnostics.Reset();

   string diagnostics_error="";
   const bool diagnostics_available=
      g_integration_engine.GetDiagnosticsSnapshot(
         diagnostics,
         diagnostics_error);

   ResetLastError();

   const int file_handle=
      FileOpen(
         InpShutdownCheckpointFile,
         FILE_WRITE|
         FILE_CSV|
         FILE_COMMON|
         FILE_SHARE_READ,
         ';');

   if(file_handle==INVALID_HANDLE)
     {
      error_message=
         StringFormat(
            "FileOpen failed for shutdown checkpoint. error=%d",
            GetLastError());
      return(false);
     }

   FileWrite(
      file_handle,
      "schema",
      "FTS_SHUTDOWN_CHECKPOINT_V1");

   FileWrite(
      file_handle,
      "source",
      shutdown_source);

   FileWrite(
      file_handle,
      "phase",
      shutdown_phase);

   FileWrite(
      file_handle,
      "time",
      TimeToString(
         FTSIntegrationSafeCurrentTime(),
         TIME_DATE|TIME_SECONDS));

   FileWrite(
      file_handle,
      "symbol",
      _Symbol);

   FileWrite(
      file_handle,
      "timeframe",
      EnumToString(FTSRootResolveTimeframe()));

   FileWrite(
      file_handle,
      "root_configured",
      g_root_configured ? "true" : "false");

   FileWrite(
      file_handle,
      "root_initialized",
      g_root_initialized ? "true" : "false");

   FileWrite(
      file_handle,
      "root_running",
      g_root_running ? "true" : "false");

   FileWrite(
      file_handle,
      "health_available",
      health_available ? "true" : "false");

   if(health_available)
     {
      FileWrite(
         file_handle,
         "integration_state",
         FTSIntegrationStateToString(health.state));

      FileWrite(
         file_handle,
         "trading_gate",
         health.trading_gate_open ? "open" : "closed");

      FileWrite(
         file_handle,
         "entries",
         health.entries_enabled ? "enabled" : "disabled");

      FileWrite(
         file_handle,
         "execution",
         health.execution_enabled ? "enabled" : "disabled");

      FileWrite(
         file_handle,
         "latest_scheduled_cycle",
         (long)health.latest_scheduled_cycle_id);
     }
   else
     {
      FileWrite(
         file_handle,
         "health_error",
         health_error);
     }

   FileWrite(
      file_handle,
      "diagnostics_available",
      diagnostics_available ? "true" : "false");

   if(diagnostics_available)
     {
      FileWrite(
         file_handle,
         "tick_events",
         (long)diagnostics.tick_events);

      FileWrite(
         file_handle,
         "new_bar_events",
         (long)diagnostics.new_bar_events);

      FileWrite(
         file_handle,
         "timer_events",
         (long)diagnostics.timer_events);

      FileWrite(
         file_handle,
         "trade_transaction_events",
         (long)diagnostics.trade_transaction_events);

      FileWrite(
         file_handle,
         "capital_safety_vetoes",
         (long)diagnostics.capital_safety_vetoes);

      FileWrite(
         file_handle,
         "downstream_failures",
         (long)diagnostics.downstream_failures);
     }
   else
     {
      FileWrite(
         file_handle,
         "diagnostics_error",
         diagnostics_error);
     }

   ResetLastError();
   FileFlush(file_handle);

   const int flush_error=GetLastError();

   FileClose(file_handle);

   if(flush_error!=0)
     {
      error_message=
         StringFormat(
            "Shutdown checkpoint FileFlush failed. error=%d",
            flush_error);
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Remove only chart objects owned by Failure_To_Success.           |
//+------------------------------------------------------------------+
bool FTSRootCleanupChartObjects(
   int &deleted_object_count,
   string &error_message)
  {
   deleted_object_count=0;
   error_message="";

   if(!InpCleanupChartObjectsOnShutdown)
      return(true);

   ResetLastError();

   const int deleted_primary=
      ObjectsDeleteAll(
         0,
         "FTS_",
         -1,
         -1);

   const int primary_error=GetLastError();

   ResetLastError();

   const int deleted_secondary=
      ObjectsDeleteAll(
         0,
         "Failure_To_Success",
         -1,
         -1);

   const int secondary_error=GetLastError();

   if(deleted_primary>0)
      deleted_object_count+=deleted_primary;

   if(deleted_secondary>0)
      deleted_object_count+=deleted_secondary;

   ChartRedraw(0);

   if(primary_error!=0 ||
      secondary_error!=0)
     {
      error_message=
         StringFormat(
            "Chart object cleanup error. primary=%d secondary=%d",
            primary_error,
            secondary_error);
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Stop and shut down the Integration runtime.                      |
//+------------------------------------------------------------------+
void FTSRootShutdownIntegration(const string shutdown_source)
  {
   g_shutdown_requests++;

   if(g_shutdown_completed)
      return;

   if(g_shutdown_in_progress)
      return;

   g_shutdown_in_progress=true;

   g_latest_shutdown_audit.Reset();
   g_latest_shutdown_audit.shutdown_id=
      g_next_shutdown_id++;

   if(g_next_shutdown_id==0)
      g_next_shutdown_id=1;

   g_latest_shutdown_audit.source=
      shutdown_source;
   g_latest_shutdown_audit.started_time=
      FTSIntegrationSafeCurrentTime();
   g_latest_shutdown_audit.checkpoint_file=
      InpShutdownCheckpointFile;
   g_latest_shutdown_audit.valid=true;

   const bool partial_initialization=
      !g_root_running &&
      (g_root_configured ||
       g_root_initialized ||
       g_integration_engine.IsConfigured() ||
       g_integration_engine.IsInitialized());

   g_latest_shutdown_audit.partial_initialization_rollback=
      partial_initialization;

   bool successful=true;
   string aggregate_error="";

   // Stage 1: stop the MT5 timer before changing any other runtime state.
   // This prevents another maintenance callback from being admitted while
   // event routing and engine authority are being closed.
   if(g_timer_active)
     {
      ResetLastError();
      EventKillTimer();

      const int timer_error=GetLastError();

      if(timer_error!=0)
        {
         successful=false;

         FTSRootAppendShutdownError(
            aggregate_error,
            "Timer shutdown",
            StringFormat(
               "EventKillTimer error=%d",
               timer_error));
        }

      g_timer_active=false;
     }

   g_latest_shutdown_audit.timer_stopped=
      !g_timer_active;

   // Stage 2: close root callback admission and trading-event routing.
   FTSRootCloseRuntimeAuthority();
   g_latest_shutdown_audit.gates_closed=
      g_root_stopping &&
      !g_root_running &&
      !g_event_dispatch_active;

   if(!g_latest_shutdown_audit.gates_closed)
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Root routing closure",
         "Root runtime authority or event dispatch remained active.");
     }

   // Stage 3: persist and flush the pre-stop lifecycle checkpoint.
   string checkpoint_error="";

   if(!FTSRootWriteShutdownCheckpoint(
         shutdown_source,
         partial_initialization ?
            "partial-initialization-rollback" :
            "pre-stop",
         checkpoint_error))
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Persistence flush",
         checkpoint_error);
     }
   else
     {
      g_latest_shutdown_audit.persistence_flushed=true;
      g_latest_shutdown_audit.lifecycle_checkpoint_written=true;
     }

   // Stage 4: stop Integration runtime processing using actual engine
   // state, not only root-cached lifecycle flags.
   if(g_integration_engine.IsRunning())
     {
      SFTSSystemIntegrationOperationResult stop_result;
      stop_result.Reset();

      string stop_error="";

      if(!g_integration_engine.Stop(
            stop_result,
            stop_error))
        {
         successful=false;

         FTSRootAppendShutdownError(
            aggregate_error,
            "Integration stop",
            stop_error);
        }

      FTSRootPrintOperation(
         "Stop",
         stop_result);
     }

   g_latest_shutdown_audit.integration_stopped=
      !g_integration_engine.IsRunning();

   if(!g_latest_shutdown_audit.integration_stopped)
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Integration stop verification",
         "Integration Engine remained running after Stop().");
     }

   // Stage 5: always invoke Integration shutdown. Its shutdown contract is
   // idempotent and owns reverse-order cleanup for both complete and
   // partially initialized lifecycles.
   SFTSSystemIntegrationOperationResult shutdown_result;
   shutdown_result.Reset();

   string shutdown_error="";

   if(!g_integration_engine.Shutdown(
         shutdown_result,
         shutdown_error))
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Integration shutdown",
         shutdown_error);
     }

   FTSRootPrintOperation(
      "Shutdown",
      shutdown_result);

   g_latest_shutdown_audit.integration_shutdown=
      !g_integration_engine.IsRunning() &&
      !g_integration_engine.IsInitialized();

   if(!g_latest_shutdown_audit.integration_shutdown)
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Integration shutdown verification",
         "Integration lifecycle remained running or initialized after Shutdown().");
     }

   // Stage 6: verify the Runtime Context and Event Bus were actually
   // released by Integration shutdown. This is the restart-safety
   // postcondition required before a subsequent OnInit may proceed.
   g_latest_shutdown_audit.handles_released=
      g_integration_engine.SharedInfrastructureReleased();

   if(!g_latest_shutdown_audit.handles_released)
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Shared infrastructure verification",
         "Runtime Context or Event Bus remained initialized after Integration shutdown.");
     }

   // Stage 7: clean only chart objects owned by this EA.
   int deleted_objects=0;
   string object_cleanup_error="";

   if(!FTSRootCleanupChartObjects(
         deleted_objects,
         object_cleanup_error))
     {
      successful=false;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Object cleanup",
         object_cleanup_error);
     }
   else
     {
      g_latest_shutdown_audit.objects_cleaned=true;
      g_latest_shutdown_audit.deleted_chart_objects=
         deleted_objects;
     }

   // Stage 8: reset every root lifecycle flag regardless of component
   // outcome. Failures remain visible in the audit and log, while the
   // root cannot accidentally retain callback or trading authority.
   g_root_running=false;
   g_root_initialized=false;
   g_root_configured=false;
   g_timer_active=false;
   g_event_dispatch_active=false;
   g_root_stopping=false;

   g_latest_health_log_time=0;
   g_latest_logged_state=
      FTS_INTEGRATION_STATE_CREATED;
   g_latest_logged_trading_gate=false;

   g_latest_shutdown_audit.completed_time=
      FTSIntegrationSafeCurrentTime();
   g_latest_shutdown_audit.successful=
      successful;

   if(!successful)
     {
      g_shutdown_failures++;
      g_latest_shutdown_audit.error_message=
         aggregate_error;
     }

   string audit_validation_error="";

   if(!g_latest_shutdown_audit.Validate(
         audit_validation_error))
     {
      successful=false;
      g_shutdown_failures++;

      FTSRootAppendShutdownError(
         aggregate_error,
         "Shutdown audit",
         audit_validation_error);

      g_latest_shutdown_audit.successful=false;
      g_latest_shutdown_audit.error_message=
         aggregate_error;
     }

   g_shutdown_in_progress=false;
   g_shutdown_completed=true;

   PrintFormat(
      "[Failure_To_Success] Root cleanup completed | source=%s | "
      "success=%s | partial_rollback=%s | gates=%s | timer=%s | "
      "checkpoint=%s | stopped=%s | shutdown=%s | handles=%s | "
      "objects=%s | deleted_objects=%d | shutdown_requests=%I64u | "
      "shutdown_failures=%I64u | ticks=%I64u | timers=%I64u | "
      "transactions=%I64u | chart_events=%I64u | "
      "routing_failures=%I64u | error=%s",
      shutdown_source,
      successful ? "true" : "false",
      partial_initialization ? "true" : "false",
      g_latest_shutdown_audit.gates_closed ? "closed" : "not-closed",
      g_latest_shutdown_audit.timer_stopped ? "stopped" : "active",
      g_latest_shutdown_audit.persistence_flushed ? "flushed" : "failed",
      g_latest_shutdown_audit.integration_stopped ? "true" : "false",
      g_latest_shutdown_audit.integration_shutdown ? "true" : "false",
      g_latest_shutdown_audit.handles_released ? "released" : "not-released",
      g_latest_shutdown_audit.objects_cleaned ? "cleaned" : "failed",
      g_latest_shutdown_audit.deleted_chart_objects,
      g_shutdown_requests,
      g_shutdown_failures,
      g_tick_events_routed,
      g_timer_events_routed,
      g_transaction_events_routed,
      g_chart_events_routed,
      g_event_routing_failures,
      aggregate_error);
  }

//+------------------------------------------------------------------+
//| Expert initialization.                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   // A new MT5 initialization cycle must never inherit live shared
   // infrastructure from the preceding parameter set.
   if(!g_integration_engine.SharedInfrastructureReleased())
     {
      Print(
         "[Failure_To_Success] OnInit rejected: shared infrastructure "
         "was not released by the preceding lifecycle.");

      FTSRootShutdownIntegration(
         "OnInit stale-infrastructure rollback");

      if(!g_integration_engine.SharedInfrastructureReleased())
        {
         Print(
            "[Failure_To_Success] OnInit failed closed: Runtime Context "
            "or Event Bus is still initialized.");

         return(INIT_FAILED);
        }
     }

   g_root_configured=false;
   g_root_initialized=false;
   g_root_running=false;
   g_root_stopping=false;
   g_timer_active=false;
   g_event_dispatch_active=false;

   g_latest_health_log_time=0;
   g_latest_logged_state=FTS_INTEGRATION_STATE_CREATED;
   g_latest_logged_trading_gate=false;

   g_tick_events_routed=0;
   g_timer_events_routed=0;
   g_transaction_events_routed=0;
   g_chart_events_routed=0;
   g_event_routing_failures=0;

   g_shutdown_in_progress=false;
   g_shutdown_completed=false;
   g_shutdown_requests=0;
   g_shutdown_failures=0;

   g_latest_shutdown_audit.Reset();
   g_next_shutdown_id=1;

   string error_message="";

   if(!FTSRootValidateInputs(error_message))
     {
      PrintFormat(
         "[Failure_To_Success] Root input validation failed: %s",
         error_message);
      return(INIT_PARAMETERS_INCORRECT);
     }

   SFTSValidationHarnessConfig validation_configuration;
   validation_configuration.Reset();
   validation_configuration.enabled=InpEnableInstitutionalValidation;
   validation_configuration.write_csv_report=InpValidationWriteCsvReport;
   validation_configuration.use_common_files=InpValidationUseCommonFiles;
   validation_configuration.enable_fault_injection=InpEnableControlledFaultInjection;
   validation_configuration.inject_tick_failure_after=InpInjectTickFailureAfter;
   validation_configuration.inject_timer_failure_after=InpInjectTimerFailureAfter;
   validation_configuration.inject_transaction_failure_after=InpInjectTransactionFailureAfter;
   validation_configuration.report_file=InpValidationReportFile;
   validation_configuration.persistence_probe_file=InpValidationPersistenceProbeFile;
   validation_configuration.valid=true;

   if(!g_validation_harness.Configure(validation_configuration,error_message))
     {
      PrintFormat("[Failure_To_Success] Validation harness configuration failed: %s",error_message);
      return(INIT_PARAMETERS_INCORRECT);
     }

   SFTSStrategyTesterQualificationConfig tester_configuration;
   tester_configuration.Reset();
   tester_configuration.enabled=InpEnableStrategyTesterQualification;
   tester_configuration.require_timer_activity=InpTesterRequireTimerActivity;
   tester_configuration.require_closed_bar_activity=InpTesterRequireClosedBarActivity;
   tester_configuration.require_health_observation=InpTesterRequireHealthObservation;
   tester_configuration.require_zero_routing_failures=InpTesterRequireZeroRoutingFailures;
   tester_configuration.minimum_ticks=InpTesterMinimumTicks;
   tester_configuration.minimum_closed_bars=InpTesterMinimumClosedBars;
   tester_configuration.minimum_timer_events=InpTesterMinimumTimerEvents;
   tester_configuration.report_file=InpTesterQualificationReportFile;
   tester_configuration.use_common_files=InpValidationUseCommonFiles;
   tester_configuration.valid=true;

   if(!g_tester_qualification.Configure(tester_configuration,error_message))
     {
      PrintFormat("[Failure_To_Success] Strategy Tester qualification configuration failed: %s",error_message);
      return(INIT_PARAMETERS_INCORRECT);
     }

   SFTSSystemIntegrationConfig configuration;
   configuration.Reset();

   if(!FTSRootBuildConfiguration(configuration,error_message))
     {
      PrintFormat(
         "[Failure_To_Success] Configuration build failed: %s",
         error_message);
      return(INIT_PARAMETERS_INCORRECT);
     }

   SFTSSystemIntegrationOperationResult configure_result;
   configure_result.Reset();

   if(!g_integration_engine.Configure(
         configuration,
         configure_result,
         error_message))
     {
      FTSRootPrintOperation("Configure",configure_result);
      PrintFormat(
         "[Failure_To_Success] Integration configuration failed: %s",
         error_message);
      return(INIT_FAILED);
     }

   g_root_configured=true;
   FTSRootPrintOperation("Configure",configure_result);
   g_validation_harness.RecordLifecycle(FTS_VALIDATION_CHECK_CONFIGURE,true,"Integration configured.");

   SFTSSystemIntegrationOperationResult initialize_result;
   initialize_result.Reset();
   error_message="";

   if(!g_integration_engine.Initialize(
         initialize_result,
         error_message))
     {
      FTSRootPrintOperation("Initialize",initialize_result);
      PrintFormat(
         "[Failure_To_Success] Integration initialization failed: %s",
         error_message);
      FTSRootShutdownIntegration("OnInit initialization rollback");
      return(INIT_FAILED);
     }

   g_root_initialized=true;
   FTSRootPrintOperation("Initialize",initialize_result);
   g_validation_harness.RecordLifecycle(FTS_VALIDATION_CHECK_INITIALIZE,true,"Integration initialized.");

   SFTSSystemIntegrationOperationResult start_result;
   start_result.Reset();
   error_message="";

   if(!g_integration_engine.Start(start_result,error_message))
     {
      FTSRootPrintOperation("Start",start_result);
      PrintFormat(
         "[Failure_To_Success] Integration startup failed: %s",
         error_message);
      FTSRootShutdownIntegration("OnInit startup rollback");
      return(INIT_FAILED);
     }

   g_root_running=true;
   FTSRootPrintOperation("Start",start_result);
   g_validation_harness.RecordLifecycle(FTS_VALIDATION_CHECK_START,true,"Integration started.");

   error_message="";
   if(!g_validation_harness.Start(error_message))
     {
      PrintFormat("[Failure_To_Success] Validation harness startup failed: %s",error_message);
      FTSRootShutdownIntegration("OnInit validation harness rollback");
      return(INIT_FAILED);
     }

   if(!FTSRootValidateStartedRuntime(error_message))
     {
      PrintFormat(
         "[Failure_To_Success] Post-start readiness validation failed: %s",
         error_message);
      FTSRootShutdownIntegration("OnInit readiness rollback");
      return(INIT_FAILED);
     }

   if(configuration.enable_timer_maintenance)
     {
      const int timer_interval=
         configuration.timer_interval_seconds;

      ResetLastError();

      if(!EventSetTimer(timer_interval))
        {
         const int timer_error=GetLastError();

         PrintFormat(
            "[Failure_To_Success] EventSetTimer(%d) failed. Error=%d",
            timer_interval,
            timer_error);

         FTSRootShutdownIntegration("OnInit timer rollback");
         return(INIT_FAILED);
        }

      g_timer_active=true;
     }

   FTSRootReportHealth(true);

   error_message="";
   if(!g_tester_qualification.Start(true,error_message))
     {
      PrintFormat("[Failure_To_Success] Strategy Tester qualification startup failed: %s",error_message);
      FTSRootShutdownIntegration("OnInit tester qualification rollback");
      return(INIT_FAILED);
     }

   PrintFormat(
      "[Failure_To_Success] EA initialized | symbol=%s | timeframe=%s | "
      "magic=%I64d | strategy_id=%I64u | version=%s | "
      "scheduler=operational | permit_ttl=%d | trading_gate=%s | "
      "visualization=%s | timer=%s | mode=%s | events=tick,timer,transaction,chart-change",
      configuration.symbol,
      EnumToString(configuration.chart_timeframe),
      configuration.magic_number,
      configuration.strategy_id,
      g_integration_engine.Version(),
      configuration.scheduling_permit_ttl_seconds,
      g_integration_engine.TradingGateOpen() ? "open" : "closed",
      g_integration_engine.VisualizationOperational() ?
         "operational" : "not-operational",
      g_timer_active ? "active" : "disabled",
      g_integration_engine.ManagementOnlyMode() ?
         "management-only" : "full-runtime");

   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Tick event: position management and closed-bar detection only.   |
//+------------------------------------------------------------------+
void OnTick()
  {
   if(!FTSRootBeginEventDispatch())
      return;

   g_tick_events_routed++;

   if(g_validation_harness.ShouldInjectTickFailure())
     {
      g_validation_harness.RecordInjectedFailure(FTS_VALIDATION_CHECK_TICK,"Tick routing intentionally suppressed.");
      FTSRootEndEventDispatch();
      return;
     }

   bool new_bar=false;
   datetime closed_bar_time=0;

   SFTSPositionManagementCycleResult position_results[];
   ArrayFree(position_results);

   int position_result_count=0;
   string error_message="";

   const bool processed=
      g_integration_engine.ProcessTick(
         new_bar,
         closed_bar_time,
         position_results,
         position_result_count,
         error_message);

   if(!processed)
     {
      FTSRootEndEventDispatch();

      PrintFormat(
         "[Failure_To_Success] Tick routing failed | new_bar=%s | "
         "closed_bar=%s | positions=%d | ticks=%I64u",
         new_bar ? "true" : "false",
         closed_bar_time>0 ?
            TimeToString(
               closed_bar_time,
               TIME_DATE|TIME_MINUTES|TIME_SECONDS) :
            "not-set",
         position_result_count,
         g_tick_events_routed);

      FTSRootRecordRoutingFailure("Tick",error_message);
      return;
     }

   if(new_bar)
     {
      SFTSConfirmationSchedulePermit confirmation_permit;
      confirmation_permit.Reset();

      SFTSEntrySchedulePermit entry_permit;
      entry_permit.Reset();

      string permit_error="";

      const bool permit_state_available=
         g_integration_engine.GetLatestSchedulingPermits(
            confirmation_permit,
            entry_permit,
            permit_error);

      PrintFormat(
         "[Failure_To_Success] Closed-bar cycle completed | bar=%s | "
         "positions=%d | trading=%s | entries=%s | execution=%s | "
         "confirmation_permit=%d | entry_permit=%d | permits=%s | ticks=%I64u",
         TimeToString(
            closed_bar_time,
            TIME_DATE|TIME_MINUTES|TIME_SECONDS),
         position_result_count,
         g_integration_engine.TradingGateOpen() ? "open" : "closed",
         g_integration_engine.EntriesEnabled() ? "enabled" : "disabled",
         g_integration_engine.ExecutionEnabled() ? "enabled" : "disabled",
         confirmation_permit.valid ? (int)confirmation_permit.state : 0,
         entry_permit.valid ? (int)entry_permit.state : 0,
         permit_state_available ? "available" : permit_error,
         g_tick_events_routed);

      FTSRootReportHealth(false);
     }

   g_tester_qualification.ObserveTick(new_bar);
   FTSRootEndEventDispatch();
  }

//+------------------------------------------------------------------+
//| Timer event: portfolio, recovery, health, and diagnostics only.  |
//+------------------------------------------------------------------+
void OnTimer()
  {
   if(!InpEnableTimerMaintenance ||
      !g_timer_active)
      return;

   if(!FTSRootBeginEventDispatch())
      return;

   g_timer_events_routed++;

   if(g_validation_harness.ShouldInjectTimerFailure())
     {
      g_validation_harness.RecordInjectedFailure(FTS_VALIDATION_CHECK_TIMER,"Timer routing intentionally suppressed.");
      FTSRootEndEventDispatch();
      return;
     }

   SFTSPortfolioRefreshResult portfolio_result;
   portfolio_result.Reset();

   SFTSRecoveryRunResult recovery_result;
   recovery_result.Reset();

   SFTSAnalyticsCalculationResponse analytics_result;
   analytics_result.Reset();

   string error_message="";

   const bool processed=
      g_integration_engine.ProcessTimer(
         portfolio_result,
         recovery_result,
         analytics_result,
         error_message);

   if(!processed)
     {
      FTSRootEndEventDispatch();

      PrintFormat(
         "[Failure_To_Success] Timer routing failed | "
         "portfolio_valid=%s | recovery_valid=%s | analytics_valid=%s | "
         "timers=%I64u",
         portfolio_result.valid ? "true" : "false",
         recovery_result.valid ? "true" : "false",
         analytics_result.valid ? "true" : "false",
         g_timer_events_routed);

      FTSRootRecordRoutingFailure("Timer",error_message);
      return;
     }

   string visualization_error="";

   if(!g_integration_engine.RefreshVisualizationDashboard(
         visualization_error))
     {
      PrintFormat(
         "[Failure_To_Success] Timer dashboard refresh failed | "
         "timers=%I64u | error=%s",
         g_timer_events_routed,
         visualization_error);
     }

   SFTSIntegrationDiagnosticsSnapshot diagnostics;
   diagnostics.Reset();

   string diagnostics_error="";

    if(g_integration_engine.GetDiagnosticsSnapshot(
          diagnostics,
          diagnostics_error))
      {
       // Keep every timer/qualification observation; throttle only routine output.
       static datetime last_diagnostics_time=0;
       static ulong last_diagnostics_issues=0;
       const datetime diagnostics_time=TimeCurrent();
       const ulong diagnostics_issues=diagnostics.scheduling_failures+
                                      diagnostics.downstream_failures+
                                      diagnostics.capital_safety_vetoes;
       if(last_diagnostics_time<=0 || diagnostics_time<last_diagnostics_time ||
          diagnostics_time-last_diagnostics_time>=InpHealthCheckIntervalSeconds ||
          diagnostics_issues!=last_diagnostics_issues)
         {
       PrintFormat(
          "[Failure_To_Success] Diagnostics | ticks=%I64u | bars=%I64u | "
          "timers=%I64u | transactions=%I64u | avg_tick_us=%.2f | "
          "avg_bar_us=%.2f | avg_timer_us=%.2f | safety_vetoes=%I64u | "
          "scheduler_failures=%I64u | downstream_failures=%I64u",
          diagnostics.tick_events,
          diagnostics.new_bar_events,
          diagnostics.timer_events,
          diagnostics.trade_transaction_events,
          diagnostics.average_tick_microseconds,
          diagnostics.average_new_bar_microseconds,
          diagnostics.average_timer_microseconds,
          diagnostics.capital_safety_vetoes,
          diagnostics.scheduling_failures,
          diagnostics.downstream_failures);
          last_diagnostics_time=diagnostics_time;
          last_diagnostics_issues=diagnostics_issues;
         }
      }

   FTSRootReportHealth(false);

   SFTSSystemIntegrationHealth validation_health;
   validation_health.Reset();
   string validation_error="";
   if(g_integration_engine.GetHealth(validation_health,validation_error))
      g_validation_harness.ObserveHealth(validation_health);

   SFTSFVGProvenanceValidationSnapshot fvg_provenance;
   fvg_provenance.Reset();
   string fvg_provenance_error="";
   const bool fvg_provenance_passed=
      g_integration_engine.GetLatestFVGProvenanceValidation(
         fvg_provenance,
         fvg_provenance_error);

   // Record both PASS and FAIL snapshots. The getter deliberately returns
   // false on a provenance mismatch, but still supplies a valid diagnostic
   // snapshot; therefore observation must not be gated only by its return.
   if(fvg_provenance.valid)
     {
      g_validation_harness.ObserveFVGProvenance(fvg_provenance);

      // Emit at most once for each analysis cycle/status combination so the
      // one-second timer cannot flood the Experts log.
      if(fvg_provenance.cycle_id!=g_last_logged_fvg_provenance_cycle ||
         fvg_provenance_passed!=g_last_logged_fvg_provenance_passed)
        {
         PrintFormat(
            "[Failure_To_Success] FVG End-to-End Provenance | "
            "result=%s | cycle=%I64u | confirmation_id=%I64u | "
            "candidate_id=%I64u | context_valid=%s | "
            "confirmation_permit_valid=%s | confirmation_audit_valid=%s | "
            "entry_permit_required=%s | entry_permit_valid=%s | "
            "entry_evidence_required=%s | entry_evidence_valid=%s | "
            "fingerprints_match=%s | authoritative=%s | "
            "context=%s | confirmation_permit=%s | confirmation_audit=%s | "
            "entry_permit=%s | entry_evidence=%s | error=%s",
            fvg_provenance_passed ? "PASS" : "FAIL",
            fvg_provenance.cycle_id,
            fvg_provenance.confirmation_id,
            fvg_provenance.entry_candidate_id,
            fvg_provenance.confirmation_context_valid ? "true" : "false",
            fvg_provenance.confirmation_permit_valid ? "true" : "false",
            fvg_provenance.confirmation_audit_valid ? "true" : "false",
            fvg_provenance.entry_permit_required ? "true" : "false",
            fvg_provenance.entry_permit_valid ? "true" : "false",
            fvg_provenance.entry_evidence_required ? "true" : "false",
            fvg_provenance.entry_evidence_valid ? "true" : "false",
            fvg_provenance.fingerprints_match ? "true" : "false",
            fvg_provenance.authoritative_fingerprint,
            fvg_provenance.confirmation_context_fingerprint,
            fvg_provenance.confirmation_permit_fingerprint,
            fvg_provenance.confirmation_audit_fingerprint,
            fvg_provenance.entry_permit_fingerprint,
            fvg_provenance.entry_evidence_fingerprint,
            fvg_provenance_error);

         g_last_logged_fvg_provenance_cycle=fvg_provenance.cycle_id;
         g_last_logged_fvg_provenance_passed=fvg_provenance_passed;
        }
     }

   g_validation_harness.ObserveRuntimeResults(
      g_integration_engine.LatestRiskRuntimeResult(),
      g_integration_engine.LatestExecutionRuntimeResult(),
      g_integration_engine.LatestPositionManagementRuntimeResult(),
      g_integration_engine.LatestRecoveryRuntimeResult());

   g_validation_harness.RecordLifecycle(
      FTS_VALIDATION_CHECK_TIMER,true,"Timer cycle routed.");

   g_tester_qualification.ObserveTimer();
   g_tester_qualification.ObserveHealth(
      validation_health.valid,
      validation_health.operational,
      validation_health.unhealthy_engine_count);
   g_tester_qualification.ObserveRuntimeEvidence(
      g_integration_engine.LatestRiskRuntimeResult().valid,
      g_integration_engine.LatestExecutionRuntimeResult().valid,
      g_integration_engine.LatestPositionManagementRuntimeResult().valid,
      g_integration_engine.LatestRecoveryRuntimeResult().valid);

   FTSRootEndEventDispatch();
  }

//+------------------------------------------------------------------+
//| Authoritative broker transaction event. No OnTrade duplicate.    |
//+------------------------------------------------------------------+
void OnTradeTransaction(
   const MqlTradeTransaction &transaction,
   const MqlTradeRequest &request,
   const MqlTradeResult &result)
  {
   if(!FTSRootBeginEventDispatch())
      return;

   g_transaction_events_routed++;
   g_tester_qualification.ObserveTransaction();

   if(g_validation_harness.ShouldInjectTransactionFailure())
     {
      g_validation_harness.RecordInjectedFailure(FTS_VALIDATION_CHECK_TRANSACTION,"Trade transaction routing intentionally suppressed.");
      FTSRootEndEventDispatch();
      return;
     }

   SFTSPositionTransactionEvent position_event;
   position_event.Reset();

   SFTSTradeLifecycleIntegratedResult lifecycle_result;
   lifecycle_result.Reset();

   SFTSPortfolioRefreshResult portfolio_result;
   portfolio_result.Reset();

   string error_message="";

   const bool processed=
      g_integration_engine.ProcessTradeTransaction(
         transaction,
         request,
         result,
         position_event,
         lifecycle_result,
         portfolio_result,
         error_message);

   if(!processed)
     {
      FTSRootEndEventDispatch();

      PrintFormat(
         "[Failure_To_Success] Trade transaction routing failed | "
         "type=%d | order=%I64u | deal=%I64u | position=%I64u | "
         "retcode=%u | transactions=%I64u",
         (int)transaction.type,
         transaction.order,
         transaction.deal,
         transaction.position,
         result.retcode,
         g_transaction_events_routed);

      FTSRootRecordRoutingFailure(
         "TradeTransaction",
         error_message);
      return;
     }

   string visualization_error="";

   if(!g_integration_engine.RefreshVisualizationDashboard(
         visualization_error))
     {
      PrintFormat(
         "[Failure_To_Success] Post-transaction dashboard refresh failed | "
         "transactions=%I64u | error=%s",
         g_transaction_events_routed,
         visualization_error);
     }

   FTSRootReportHealth(false);
   FTSRootEndEventDispatch();
  }

//+------------------------------------------------------------------+
//| Chart event.                                                     |
//| Only chart changes are required by the current system.           |
//+------------------------------------------------------------------+
void OnChartEvent(
   const int id,
   const long &lparam,
   const double &dparam,
   const string &sparam)
  {
   // The production EA does not use mouse, keyboard, object, or custom
   // chart events. Ignoring them prevents unnecessary runtime routing.
   if(id!=CHARTEVENT_CHART_CHANGE)
      return;

   if(!FTSRootBeginEventDispatch())
      return;

   g_chart_events_routed++;

   string error_message="";

   if(!g_integration_engine.ProcessChartEvent(
         id,
         lparam,
         dparam,
         sparam,
         error_message))
     {
      FTSRootEndEventDispatch();

      PrintFormat(
         "[Failure_To_Success] Chart-change routing failed | "
         "chart_events=%I64u",
         g_chart_events_routed);

      FTSRootRecordRoutingFailure(
         "ChartChange",
         error_message);
      return;
     }

   FTSRootReportHealth(false);
   FTSRootEndEventDispatch();
  }

//+------------------------------------------------------------------+
//| Expert deinitialization.                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   g_root_stopping=true;
   g_root_running=false;
   g_event_dispatch_active=false;

   PrintFormat(
      "[Failure_To_Success] Deinitialization requested | reason=%d | "
      "configured=%s | initialized=%s | running=%s | timer=%s",
      reason,
      g_root_configured ? "true" : "false",
      g_root_initialized ? "true" : "false",
      g_integration_engine.IsRunning() ? "true" : "false",
      g_timer_active ? "active" : "inactive");

   if((g_root_configured ||
       g_integration_engine.IsConfigured()) &&
      !g_shutdown_in_progress &&
      !g_shutdown_completed)
      FTSRootReportHealth(true);

   g_tester_qualification.ObserveShutdown();
   FTSRootShutdownIntegration("OnDeinit");

   PrintFormat(
      "[Failure_To_Success] EA deinitialization completed | "
      "reason=%d | shutdown_completed=%s | shutdown_failures=%I64u",
      reason,
      g_shutdown_completed ? "true" : "false",
      g_shutdown_failures);
  }

//+------------------------------------------------------------------+
//| Strategy Tester final qualification score.                       |
//+------------------------------------------------------------------+
double OnTester()
  {
   string summary="";
   double score=0.0;
   const bool qualified=g_tester_qualification.Evaluate(summary,score);
   PrintFormat("[Failure_To_Success] Strategy Tester qualification | %s",summary);
   return(qualified ? score : -score);
  }

//+------------------------------------------------------------------+
//| Strategy Tester campaign initialization.                         |
//+------------------------------------------------------------------+
int OnTesterInit()
  {
   Print("[Failure_To_Success] Strategy Tester qualification campaign initialized.");
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Strategy Tester campaign completion.                             |
//+------------------------------------------------------------------+
void OnTesterDeinit()
  {
   Print("[Failure_To_Success] Strategy Tester qualification campaign completed.");
  }
//+------------------------------------------------------------------+
