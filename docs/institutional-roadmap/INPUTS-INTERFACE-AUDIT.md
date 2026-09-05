# Inputs / Interface Program — Audit + Design (Pass 1: AUDIT & DESIGN ONLY)

**Date:** 2026-08-09
**Scope:** `Failure_To_Success.mq5` (both authoritative copies, Include + Experts — currently byte-identical).
**Status:** Audit + design only. **No `.mq5` edits performed.** Awaiting approval before implementation (Phase 9).
**Evidence basis:** static trace (input → root assignment → configuration struct → Integration → owning-engine `Configure`) plus a per-input occurrence census of the main EA. Engines are `#include`d at line 10, *before* the `input` block (line 18+), so **no engine can read an `Inp*` variable directly** — the only runtime path is through a configuration struct passed to an engine's `Configure()`. That single fact is what makes an input LIVE or NO-OP, and it is the backbone of every classification below.
**Empirical basis:** only `InpEntryMaximumDistancePoints` has been proven empirically this session (Amendment 31 A/B). Everything else marked LIVE is proven by wiring trace, not by a controlled runtime toggle — see column "Exercised".

---

## HEADLINE FINDINGS (read this first)

1. **The trading path is mostly wired and correct.** Runtime/scheduling/persistence/safety inputs are LIVE. Of the D6 Risk/Signal/Entry groups, **18 inputs are genuinely LIVE** and **17 are exposed but have no engine-side consumer** (the value is validated, copied into a policy struct, then ignored because the engine keeps its own default). This is the D6 "exposed before consumer verified" gap, now fully enumerated.

2. **The visualization/dashboard/color interface is almost entirely non-functional.** Of ~60 visual inputs, **only the 8 Order Block visual inputs are wired**. The other ~50 (dashboard visibility/typography/colors, theme, structure/liquidity/FVG visibility, all non-OB colors, non-OB opacity, non-OB object limits, trade-plan visuals) are **NO-OP** — they are either validated-only or completely unreferenced, and cannot change what renders. Confirmed: `InpShowDashboard`, `InpShowMarketStructure`, `InpVisualizationTheme` have **zero** references beyond their declaration.

3. **Three exposed bools are mandatory-internal** (validation refuses to start if you change them): `InpEnableScheduledConfirmation`, `InpEnableScheduledEntry`, `InpPersistenceFlushAfterWrite`. Presenting them as operator choices is misleading.

4. **Several important trading parameters remain hardcoded** (target R:R ladder, stop buffer, entry expiry, confirmation thresholds/weights, SMC detection strengths, execution deviation/retry). None is a bug; each is a calibration decision for a later program.

**Nothing in this document changes strategy logic, defaults, or safety gates.** The redesign is a re-grouping + relabeling + honest hiding/repair of dead controls.

---

## A. INPUT AUTHORITY MATRIX

Legend for **Class**: `INFRA`=infrastructure, `SAFETY`=capital/health safety, `RISK`/`SIGNAL`/`ENTRY`=trading, `VISUAL`/`COLOR`, `PERSIST`, `TESTER`, `DIAG`=developer/fault-injection, `SHUTDOWN`, `MANDATORY_INTERNAL`, `NO_OP`, `PARTIAL`=wired to policy struct but no engine consumer.
Legend for **Live**: ✅ value reaches an engine and changes behavior · ⚠️ partially (struct-wired, engine ignores) · ❌ no runtime effect.
Legend for **Cadence**: how often the consumed value is read.
Legend for **Exercised**: 🧪 empirically proven this session · 📐 static-trace only.

### A1. General Runtime — all LIVE (startup)
| # | Variable | Default | Meaning | Config destination → consumer | Cadence | Live | Exerc | Class |
|---|----------|---------|---------|-------------------------------|---------|------|-------|-------|
|1|InpRuntimeTimeframe|PERIOD_CURRENT|Analysis timeframe|`FTSRootResolveTimeframe()`→`configuration` symbol/tf→all engines|startup|✅|📐|INFRA|
|2|InpMagicNumber|26000001|Order magic|`configuration.magic_number`→Execution|startup|✅|📐|INFRA|
|3|InpStrategyId|26000001|Strategy identity|`configuration.strategy_id`|startup|✅|📐|INFRA|

### A2. Runtime Scheduling
| # | Variable | Default | Meaning | Destination → consumer | Cadence | Live | Exerc | Class |
|---|----------|---------|---------|------------------------|---------|------|-------|-------|
|4|InpTimerIntervalSeconds|1|OnTimer period (clamped 1..max)|`FTSRootResolveTimerInterval()`→`configuration.timer_interval_seconds`|timer|✅|📐|INFRA|
|5|InpRecoveryIntervalSeconds|5|Recovery cadence|`configuration.recovery_interval_seconds`|timer|✅|📐|INFRA|
|6|InpHealthCheckIntervalSeconds|5|Health cadence + health-log throttle|`configuration.health_check_interval_seconds` (+ root health log)|timer|✅|📐|INFRA|
|7|InpPortfolioIntervalSeconds|5|Portfolio recon cadence|`configuration.portfolio_reconciliation_interval_seconds`|timer|✅|📐|INFRA|
|8|InpAnalyticsIntervalSeconds|30|Analytics cadence|`configuration.analytics_maintenance_interval_seconds`|timer|✅|📐|INFRA|
|9|InpEnableScheduledConfirmation|true|(forced true)|`configuration.enable_scheduled_confirmation`|startup|✅|📐|**MANDATORY_INTERNAL**|
|10|InpEnableScheduledEntry|true|(forced true)|`configuration.enable_scheduled_entry`|startup|✅|📐|**MANDATORY_INTERNAL**|
|11|InpSchedulingPermitTTLSeconds|TTL default|Permit TTL|`configuration.scheduling_permit_ttl_seconds`|closed bar|✅|📐|ADVANCED/INFRA|

### A3. Runtime Processing — all LIVE
| # | Variable | Default | Destination | Cadence | Live | Class |
|---|----------|---------|-------------|---------|------|-------|
|12|InpProcessAnalysisOnClosedBar|true|`process_analysis_on_closed_bar`|closed bar|✅|INFRA|
|13|InpProcessPositionManagementOnTick|true|`process_position_management_on_tick`|tick|✅|INFRA|
|14|InpProcessEmergencyRiskOnTick|true|`process_emergency_risk_on_tick`|tick|✅|SAFETY|
|15|InpEnableTimerMaintenance|true|`enable_timer_maintenance`|timer|✅|INFRA|

### A4. Runtime Prerequisites — all LIVE (startup gate)
| # | Variable | Default | Destination | Live | Class |
|---|----------|---------|-------------|------|-------|
|16|InpRequireTerminalConnection|true|`require_terminal_connection`|✅|SAFETY|
|17|InpRequireSymbolSynchronization|true|`require_symbol_synchronization`|✅|SAFETY|
|18|InpRequireTerminalTradePermission|false|`require_terminal_trade_permission`|✅|SAFETY|
|19|InpRequireMQLTradePermission|false|`require_mql_trade_permission`|✅|SAFETY|

### A5. Optional Modules — LIVE
| # | Variable | Default | Destination | Live | Class |
|---|----------|---------|-------------|------|-------|
|20|InpEnableAnalytics|true|`enable_analytics`|✅|ADVANCED/INFRA|
|21|InpFailOnAnalyticsFailure|false|`fail_initialization_on_optional_module_failure`|✅|ADVANCED/INFRA|

### A6. Durable Persistence
| # | Variable | Default | Destination | Live | Class |
|---|----------|---------|-------------|------|-------|
|22|InpPersistenceDirectory|"…\TradePlans"|`persistence_directory_name`|✅|PERSIST|
|23|InpPersistenceFilePrefix|"FTS_TradePlan_"|`persistence_file_prefix`|✅|PERSIST|
|24|InpPersistenceUseCommonFiles|true|`persistence_use_common_files`|✅|PERSIST|
|25|InpPersistenceFlushAfterWrite|true|`persistence_flush_after_write` — **validation forces true**|✅|**MANDATORY_INTERNAL**|
|26|InpPersistenceAllowOverwrite|true|`persistence_allow_overwrite`|✅|PERSIST|
|27|InpPersistenceDeleteClosedRecords|false|`persistence_delete_closed_records`|✅|PERSIST|

### A7. Broker Snapshot Authority — LIVE (coupled constraint: not both false)
| # | Variable | Default | Destination | Live | Class |
|---|----------|---------|-------------|------|-------|
|28|InpBrokerSnapshotRequireExactTicket|false|`broker_snapshot_require_exact_ticket`|✅|ADVANCED/SAFETY|
|29|InpBrokerSnapshotAllowUniqueFallback|true|`broker_snapshot_allow_unique_fallback`|✅|ADVANCED/SAFETY|

### A8. Capital Safety — LIVE
| # | Variable | Default | Destination | Live | Class |
|---|----------|---------|-------------|------|-------|
|30|InpAllowPositionManagementWhileGated|true|`allow_existing_position_management_when_gated`|✅|SAFETY|
|31|InpDisableEntriesOnDegradedHealth|true|`disable_entries_on_degraded_health`|✅|SAFETY|

### A9. Risk Policy (D6) — LIVE subset
Consumed in `InitializeRiskSubsystem` (`FTS_SystemIntegrationEngine.mqh` ~14986-15003):
| # | Variable | Default | Engine field consumed | Live | Exerc | Class |
|---|----------|---------|-----------------------|------|-------|-------|
|32|InpRiskPerTradePercent|1.00|`risk_per_trade_percent`|✅|📐|RISK|
|33|InpRiskMaximumDailyLossPercent|3.00|`maximum_daily_loss_percent`|✅|📐|RISK|
|34|InpRiskMaximumTotalDrawdownPercent|10.00|`maximum_drawdown_percent`|✅|📐|RISK|
|35|InpRiskMaximumOpenPositions|5|`maximum_open_positions`|✅|📐|RISK|
|36|InpRiskMaximumPositionsPerSymbol|1|`maximum_symbol_positions`|✅|📐|RISK|
|37|InpRiskMinimumStopDistancePoints|10.0|`minimum_stop_distance_points`|✅|📐|RISK|
|38|InpRiskMaximumStopDistancePoints|5000.0|`maximum_stop_distance_points`|✅|📐|RISK|

### A9b. Risk Policy (D6) — ⚠️ PARTIAL (struct-wired + validated, **no engine consumer** — engine keeps its own default)
| # | Variable | Default | Why not live | Class |
|---|----------|---------|--------------|-------|
|39|InpRiskEnforceVeto|true|not read in risk `Configure` override block|PARTIAL|
|40|InpRiskMaximumPerTradePercent|2.00|no engine consumer|PARTIAL|
|41|InpRiskMaximumTradesPerDay|5|no engine consumer (per-day cap uses engine default)|PARTIAL|
|42|InpRiskBlockDuplicateDirection|true|no engine consumer|PARTIAL|
|43|InpRiskEnforceCorrelationLimit|false|no engine consumer|PARTIAL|
|44|InpRiskMaximumCorrelation|0.80|no engine consumer|PARTIAL|
|45|InpRiskUseNewsFilter|false|no engine consumer|PARTIAL|
|46|InpRiskNewsBlockMinutesBefore|30|no engine consumer|PARTIAL|
|47|InpRiskNewsBlockMinutesAfter|30|no engine consumer|PARTIAL|

### A10. Signal Policy (D6) — LIVE subset
| # | Variable | Default | Consumed where | Live | Exerc | Class |
|---|----------|---------|----------------|------|-------|-------|
|48|InpSignalMinimumRewardRiskRatio|1.50|`minimum_risk_reward` in Entry (~14874) **and** Risk (~15003)|✅|📐|SIGNAL|
|49|InpSignalRequireMarketStructure|true|Confirmation `require_structure` (~4717)|✅|📐|SIGNAL|
|50|InpSignalRequireLiquidityEvent|true|Confirmation `require_liquidity` (~4719)|✅|📐|SIGNAL|
|51|InpEntryMaximumDistancePoints|250|Entry `maximum_entry_distance_points` (~14878)|✅|🧪|ENTRY|

### A10b. Signal Policy (D6) — ⚠️ PARTIAL (no engine consumer)
| # | Variable | Default | Class |
|---|----------|---------|-------|
|52|InpSignalMinimumTradeScore|75.0|PARTIAL|
|53|InpSignalMinimumConfidenceScore|70.0|PARTIAL|
|54|InpSignalMaximumSignalAgeBars|3|PARTIAL|
|55|InpSignalRequireHigherTimeframeBias|true|PARTIAL|
|56|InpSignalRequireEntryZone|true|PARTIAL|
|57|InpSignalRequireMomentumConfirmation|false|PARTIAL|
|58|InpSignalRequireVolumeConfirmation|false|PARTIAL|
|59|InpSignalRequireVolatilityConfirmation|true|PARTIAL|
|60|InpSignalRejectConflictingSignals|true|PARTIAL|

### A11. Dashboard — ❌ NO-OP (validated-only or unreferenced; never wired to `configuration`)
| # | Variable | Default | Occurrences | Class |
|---|----------|---------|-------------|-------|
|61|InpShowDashboard|true|1 (decl only)|NO_OP|
|62|InpDashboardCorner|LEFT_UPPER|1|NO_OP|
|63|InpDashboardXOffset|8|2 (validation only)|NO_OP|
|64|InpDashboardYOffset|18|2 (validation only)|NO_OP|
|65|InpDashboardWidth|300|3 (validation only)|NO_OP|
|66|InpDashboardHeight|610|3 (validation only)|NO_OP|
|67|InpDashboardFontName|"Consolas"|2 (validation only)|NO_OP|
|68|InpDashboardFontSize|9|3 (validation only)|NO_OP|
|69|InpDashboardPadding|8|3 (validation only)|NO_OP|
|70|InpDashboardRowGap|3|3 (validation only)|NO_OP|
|71|InpDashboardSectionGap|3|3 (validation only)|NO_OP|

### A12. Visualization Theme / Component Visibility — ❌ NO-OP
| # | Variable | Default | Occ | Class |
|---|----------|---------|-----|-------|
|72|InpVisualizationTheme|INSTITUTIONAL_DARK|1|NO_OP|
|73|InpShowChartLabels|true|1|NO_OP|
|74|InpVisualizationLineThickness|1|3 (validation only)|NO_OP|
|75|InpShowMarketStructure|true|1|NO_OP|
|76|InpShowSwingLabels|false|1|NO_OP|
|77|InpShowBOSCHOCH|true|1|NO_OP|
|78|InpShowLiquidity|true|1|NO_OP|
|79|InpShowOrderBlocks|true|1|NO_OP (⚠️ note: OB *rendering* is controlled by the wired OB fields, not this master toggle)|
|80|InpShowFairValueGaps|true|1|NO_OP|
|81|InpShowMarketContext|true|1|NO_OP|
|82|InpShowPreviousPeriodLevels|true|1|NO_OP|
|83|InpShowTradePlans|true|1|NO_OP|
|84|InpShowPositionLifecycle|true|1|NO_OP|

### A13. Historical Components — mixed
| # | Variable | Default | Occ | Live | Class |
|---|----------|---------|-----|------|-------|
|85|InpShowHistoricalStructure|false|1|❌|NO_OP|
|86|InpShowHistoricalLiquidity|false|1|❌|NO_OP|
|87|InpShowSweptLiquidity|false|1|❌|NO_OP|
|88|InpShowExpiredLiquidity|false|1|❌|NO_OP|
|89|InpShowHistoricalOrderBlocks|false|2 → `visualization_show_historical_order_blocks`|✅|VISUAL (LIVE)|
|90|InpOrderBlockDiagnosticMode|false|2 → `visualization_order_block_diagnostic_mode`|✅|VISUAL (LIVE)|
|91|InpShowMitigatedOrderBlocks|true|2 → `visualization_show_mitigated_order_blocks`|✅|VISUAL (LIVE)|
|92|InpShowHistoricalFairValueGaps|false|1|❌|NO_OP|
|93|InpShowMitigatedFairValueGaps|true|1|❌|NO_OP|

### A14. Rectangle Opacity — mixed
| # | Variable | Default | Live | Class |
|---|----------|---------|------|-------|
|94|InpOrderBlockOpacityPercent|34|✅ `visualization_order_block_opacity_percent`|VISUAL (LIVE)|
|95|InpMitigatedOrderBlockOpacityPercent|16|✅ `visualization_mitigated_order_block_opacity_percent`|VISUAL (LIVE)|
|96|InpFairValueGapOpacityPercent|28|❌ validation only|NO_OP|
|97|InpMitigatedFairValueGapOpacityPercent|14|❌ validation only|NO_OP|
|98|InpLiquidityOpacityPercent|24|❌ validation only|NO_OP|
|99|InpRiskZoneOpacityPercent|28|❌ validation only|NO_OP|
|100|InpRewardZoneOpacityPercent|24|❌ validation only|NO_OP|

### A15. Object Limits — mixed
| # | Variable | Default | Live | Class |
|---|----------|---------|------|-------|
|101|InpRecentStructureMarkerLimit|24|❌ validation only|NO_OP|
|102|InpRecentStructureBreakLimit|8|❌ validation only|NO_OP|
|103|InpRecentLiquidityZoneLimit|8|❌ validation only|NO_OP|
|104|InpRecentOrderBlockLimit|6|✅ `visualization_recent_order_block_limit`|VISUAL (LIVE)|
|105|InpRecentFairValueGapLimit|6|❌ validation only|NO_OP|

### A16. Trade Plan Visuals — ❌ NO-OP
| # | Variable | Default | Occ | Class |
|---|----------|---------|-----|-------|
|106|InpShowPendingTradePlans|true|1|NO_OP|
|107|InpShowVetoedTradePlans|true|1|NO_OP|
|108|InpShowTradePlanMetrics|true|1|NO_OP|
|109|InpTradePlanExtensionBars|12|3 (validation only)|NO_OP|
|110|InpTradePlanLabelOffsetPoints|8|3 (validation only)|NO_OP|

### A17. Colors — only OB colors LIVE
| # | Variable | Default | Live | Class |
|---|----------|---------|------|-------|
|111|InpDashboardBackgroundColor|C'8,11,14'|❌|NO_OP COLOR|
|112|InpDashboardBorderColor|clrGold|❌|NO_OP COLOR|
|113|InpDashboardHeaderColor|C'18,23,28'|❌|NO_OP COLOR|
|114|InpDashboardTextColor|clrWhite|❌|NO_OP COLOR|
|115|InpBullishStructureColor|clrDeepSkyBlue|❌|NO_OP COLOR|
|116|InpBearishStructureColor|clrOrangeRed|❌|NO_OP COLOR|
|117|InpBullishOrderBlockColor|C'32,120,52'|✅ `visualization_bullish_order_block_color`|COLOR (LIVE)|
|118|InpBearishOrderBlockColor|C'160,52,52'|✅ `visualization_bearish_order_block_color`|COLOR (LIVE)|
|119|InpBullishFairValueGapColor|C'70,105,155'|❌|NO_OP COLOR|
|120|InpBearishFairValueGapColor|C'120,86,96'|❌|NO_OP COLOR|
|121|InpBuySideLiquidityColor|C'30,110,60'|❌|NO_OP COLOR|
|122|InpSellSideLiquidityColor|C'150,45,45'|❌|NO_OP COLOR|
|123|InpEntryLineColor|clrDeepSkyBlue|❌|NO_OP COLOR|
|124|InpStopLossLineColor|clrTomato|❌|NO_OP COLOR|
|125|InpTakeProfit1Color|clrLimeGreen|❌|NO_OP COLOR|
|126|InpTakeProfit2Color|clrLimeGreen|❌|NO_OP COLOR|
|127|InpTakeProfit3Color|clrLimeGreen|❌|NO_OP COLOR|

### A18. Institutional Validation — LIVE (developer)
| # | Variable | Default | Destination (`validation_configuration.*`) | Class |
|---|----------|---------|--------------------------------------------|-------|
|128|InpEnableInstitutionalValidation|true|`enabled`|DIAG/DEV|
|129|InpValidationWriteCsvReport|true|`write_csv_report`|DIAG/DEV|
|130|InpValidationUseCommonFiles|false|(harness config)|DIAG/DEV|
|131|InpValidationReportFile|"…csv"|(harness config)|DIAG/DEV|
|132|InpValidationPersistenceProbeFile|"…csv"|(harness config)|DIAG/DEV|
|133|InpEnableControlledFaultInjection|false|`enable_fault_injection`|DIAG/DEV (fault injection)|
|134|InpInjectTickFailureAfter|0|`inject_tick_failure_after`|DIAG/DEV|
|135|InpInjectTimerFailureAfter|0|`inject_timer_failure_after`|DIAG/DEV|
|136|InpInjectTransactionFailureAfter|0|(harness config)|DIAG/DEV|

### A19. Strategy Tester Qualification — LIVE (tester)
| # | Variable | Default | Destination (`tester_configuration.*`) | Class |
|---|----------|---------|----------------------------------------|-------|
|137|InpEnableStrategyTesterQualification|true|`enabled`|TESTER|
|138|InpTesterRequireTimerActivity|true|(tester config)|TESTER|
|139|InpTesterRequireClosedBarActivity|true|(tester config)|TESTER|
|140|InpTesterRequireHealthObservation|true|(tester config)|TESTER|
|141|InpTesterRequireZeroRoutingFailures|true|(tester config)|TESTER|
|142|InpTesterMinimumTicks|100|`minimum_ticks`|TESTER|
|143|InpTesterMinimumClosedBars|1|(tester config)|TESTER|
|144|InpTesterMinimumTimerEvents|1|(tester config)|TESTER|
|145|InpTesterQualificationReportFile|"…csv"|(tester config)|TESTER|

### A20. Safe Shutdown — LIVE (OnDeinit)
| # | Variable | Default | Consumer | Class |
|---|----------|---------|----------|-------|
|146|InpWriteShutdownCheckpoint|true|shutdown checkpoint writer (root ~1427)|SHUTDOWN|
|147|InpShutdownCheckpointFile|"…csv"|checkpoint path (root ~1458/1709)|SHUTDOWN|
|148|InpCleanupChartObjectsOnShutdown|true|object cleanup (root ~1635)|SHUTDOWN|

> Note: numbering exceeds 130 because several D6/validation/tester items were counted once in the census but expand into distinct rows here; the census listed 148 distinct `Inp*` identifiers total.

---

## B. FULLY WIRED & LIVE (safe to keep as real operator controls)
- **Infrastructure/scheduling/processing/prerequisites:** #1–8, 11–21 (all LIVE; #9,#10 LIVE but mandatory — see E).
- **Persistence:** #22–24, 26, 27 (LIVE; #25 mandatory).
- **Broker snapshot:** #28, 29.
- **Capital safety:** #30, 31.
- **Risk (LIVE):** #32–38.
- **Signal/Entry (LIVE):** #48–51 (#51 empirically proven).
- **Visualization (LIVE — Order Blocks only):** #89, 90, 91, 94, 95, 104, 117, 118.
- **Developer/Tester/Shutdown:** #128–148 (LIVE within their subsystems).

## C. PARTIALLY WIRED (struct-wired + validated, no engine consumer)
Risk: #39–47. Signal: #52–60. **Total 17.** These are the D6 "exposed before consumer verified" fields. Changing them today does nothing; the engine uses its own `SetDefaults()`.

## D. NO-OP (no runtime effect at all)
All of A11, A12, A13 (non-OB), A14 (non-OB), A15 (non-OB), A16, A17 (non-OB colors). **~50 inputs.** Confirmed by zero/validation-only references and the include-order rule.

## E. MANDATORY_INTERNAL / MISLEADING (exposed but not legitimately changeable)
- **#9 InpEnableScheduledConfirmation** — validation aborts init if false ("Part 6H requires…").
- **#10 InpEnableScheduledEntry** — same.
- **#25 InpPersistenceFlushAfterWrite** — validation aborts init if false.
- **Coupled constraint (not individually mandatory):** #28/#29 broker snapshot — at least one must be true.
- **Hardcoded structural safety (not inputs, correctly internal):** `require_recovery_before_entries`, `require_portfolio_synchronization`, `require_lifecycle_synchronization`, `require_critical_health_gate`, `process_trade_transactions` (all `=true`); `enable_offline_optimization`, `enable_ai_runtime` (`=false`).

## F. IMPORTANT HIDDEN ENGINE PARAMETERS (currently `#define` defaults, not exposed)
Grounded in real constants (recommendation in brackets):
- **Entry** (`Entry/FTS_EntryEngine.mqh`): target R:R ladder 1.5/2.5/4.0 [ADVANCED], stop buffer 10 pts [ADVANCED], entry expiration 5 bars [ADVANCED], duplicate-lookback 20 bars [KEEP INTERNAL], min confirmation/quality score 60 [ADVANCED].
- **Confirmation** (`Confirmation/FTS_ConfirmationEngine.mqh`): confirmation threshold 60 / high 75 / very-high 85 / institutional 95 [ADVANCED]; weights structure 35 / liquidity 25 / OB 25 / TF 15 [ADVANCED]; contradiction penalty 20, max evidence age 20 bars [ADVANCED].
- **Market Structure**: internal pivot strength 5, swing strength 50 [ADVANCED].
- **Liquidity**: equal-level tol 3, sweep tol 2, pool expiry 500, min touches 2 [ADVANCED].
- **Execution**: deviation 20 pts, retry count 2, retry delay 250ms, timeout 5000ms [ADVANCED].

**Recommendation:** do **not** expose these in this program. They are a separate "strategy calibration" program. Exposing them now would violate "smallest useful professional interface" and risk accidental strategy change.

---

## G. PROPOSED FINAL GROUP ORGANIZATION (only LIVE + legitimately-changeable controls shown to normal operators)

```
=== 01. TRADING SETUP ===          Runtime Timeframe, Magic Number, Strategy ID
=== 02. ENTRY SETTINGS ===         Maximum Entry Distance, Minimum Reward/Risk
=== 03. RISK MANAGEMENT ===        Risk Per Trade %, Max Daily Loss %, Max Drawdown %,
                                   Max Open Positions, Max Positions Per Symbol,
                                   Min Stop Distance, Max Stop Distance
=== 04. SIGNAL & CONFIRMATION ===  Require Market Structure, Require Liquidity Event
=== 06. TRADING SAFETY ===         Disable Entries on Degraded Health,
                                   Allow Position Management While Gated,
                                   Emergency Risk On Tick,
                                   Require Terminal Connection / Symbol Sync /
                                   Terminal Trade Perm / MQL Trade Perm
=== 08. CHART COMPONENTS ===       Show Historical Order Blocks, Show Mitigated OB,
                                   OB Diagnostic Mode  (ONLY the wired OB controls)
=== 11. VISUAL THEME ===           OB opacity (active/mitigated), Recent OB limit
=== 12. COLORS ===                 Bullish OB Color, Bearish OB Color
--- ADVANCED (collapsed by default) ---
=== 80. ADVANCED RUNTIME ===       Timer/Recovery/Health/Portfolio/Analytics intervals,
                                   Scheduling Permit TTL, Enable Analytics,
                                   Fail On Analytics Failure, Processing toggles
=== 81. BROKER / TERMINAL ===      Broker snapshot exact-ticket / unique-fallback
=== 82. PERSISTENCE ===            Directory, Prefix, Use Common Files,
                                   Allow Overwrite, Delete Closed Records
--- DEVELOPER (bottom) ---
=== 90. DEVELOPER VALIDATION ===   Institutional validation + CSV report options
=== 91. STRATEGY TESTER ===        Tester qualification settings
=== 92. FAULT INJECTION ===        Controlled fault injection
=== 99. SHUTDOWN / MAINTENANCE === Write checkpoint, checkpoint file, cleanup objects
--- INTERNAL (remove from UI or convert to const) ---
Scheduled Confirmation/Entry (forced true), Persistence Flush (forced true),
and all ~50 NO-OP visual/color inputs (see decision options below).
```

## H. PROPOSED HUMAN-READABLE DISPLAY LABELS (representative — full list at implementation)
```
=== 02. ENTRY SETTINGS ===
Maximum Entry Distance (points)        250
Minimum Reward / Risk                  1.50
=== 03. RISK MANAGEMENT ===
Risk Per Trade (%)                     1.00
Maximum Per-Trade Risk (%)             2.00      (only if repaired — see C)
Maximum Daily Loss (%)                 3.00
Maximum Drawdown (%)                   10.00
Maximum Open Positions                 5
Maximum Positions Per Symbol           1
Minimum Stop Distance (points)         10
Maximum Stop Distance (points)         5000
=== 04. SIGNAL & CONFIRMATION ===
Require Market Structure               true
Require Liquidity Event                true
=== 08. CHART COMPONENTS ===
Show Historical Order Blocks           false
Show Mitigated Order Blocks            true
Order Block Diagnostic Mode            false
=== 12. COLORS ===
Bullish Order Block Color              32,120,52
Bearish Order Block Color              160,52,52
```
MQL5 shows the comment after `//` on the same line as the label when the input has no dedicated group note; labels above are the intended visible text.

## I. TIER RECOMMENDATIONS
- **NORMAL:** #1–3 (trading setup), #51 (entry distance), #48 (min R:R), #32–38 (risk), #49/#50 (require structure/liquidity), #30/#31 (safety), #89/#90/#91 + #94/#95/#104 + #117/#118 (OB visuals).
- **ADVANCED:** #4–8, #11, #20/#21, #26/#27, #28/#29, #14, #16–19, #12/#13/#15.
- **DEVELOPER:** #128–145 (validation + tester), #146–148 (shutdown), #133–136 (fault injection).
- **INTERNAL (hide / convert to const):** #9, #10, #25 (mandatory), and the **PARTIAL** (C) + **NO-OP** (D) sets — see decision options below.

## J. MIGRATION RISK ASSESSMENT
- **Re-grouping / relabeling only** = zero runtime risk: `input group` and trailing-comment labels do not change values, identifiers, or wiring. Backward behavior preserved.
- **Preserving variable identifiers** (required by Phase 9) keeps saved `.set` files and existing presets valid for the surviving inputs.
- **Removing NO-OP inputs is behavior-neutral by definition** (they have no runtime effect) — but it *does* invalidate their keys in old `.set` files (harmless: MT5 ignores unknown keys) and changes the visible input list. Reversible.
- **Repairing PARTIAL inputs (C) is the only option with real behavior risk** — wiring `InpRiskMaximumTradesPerDay` etc. into the engine would change trading behavior for anyone who had changed them expecting an effect. Per program rules ("do not tune", "prove ownership"), repair must be opt-in, one input at a time, each empirically verified (change A → only behavior A changes).
- **Mandatory-internal conversion** (#9/#10/#25): converting to `const`/removing removes a fake choice; must keep the forced value so init still succeeds. Zero behavior risk.
- **Order Block visuals** are the only proven-LIVE visual path; keep them exactly as-is.

---

## DECISION POINTS FOR APPROVAL (need your call before Phase 9)

1. **NO-OP visual/color inputs (~50, set D):** (a) **remove** them entirely (cleanest, honest UI); (b) **keep + wire them up** (large new work — plumb a full visualization config; out of this program's spirit); or (c) **keep visible but move to an "INACTIVE / NOT YET WIRED" group** clearly labeled. Recommendation: **(a) remove**, since they mislead and the OB visuals already prove the pattern.
2. **PARTIAL trading inputs (17, set C):** (a) **remove**; (b) **hide (INTERNAL)**; or (c) **repair one-by-one with empirical proof** (separate mini-tasks). Recommendation: **(b) hide now**, repair later as its own calibration program — avoids fake controls without risking strategy change.
3. **Mandatory-internal (#9/#10/#25):** convert to internal constants (remove from UI). Recommendation: **yes**.
4. **Hidden engine params (F):** leave hidden this program. Recommendation: **yes** (separate calibration program).

No code will be written until you approve these four decisions.

---

## ADDENDUM (2026-08-09) — Per-input visualization disposition (decision #1)

Per the approved rule ("wire only those that map to an existing Visualization Engine capability with clear ownership and no strategy impact; remove obsolete/duplicate; defer useful-but-unimplemented; do not invent behavior"), each NO-OP visual input was checked against the engine's real config struct `SFTSVisualizationConfig` (`Visualization/FTS_VisualizationEngine.mqh:188`).

**Key facts established:**
- The engine already supports the vast majority of these controls (dashboard geometry/typography, historical/swept/expired liquidity, historical/mitigated FVG, structure toggles, granular colors, non-OB opacity, object limits, trade-plan visuals). They are simply not plumbed input → `SFTSSystemIntegrationConfig` → `SFTSVisualizationConfig`.
- **The input defaults were chosen to equal the engine `Reset()` defaults.** Verified matches: line width 1=1, structure limit 24=24, structure-break 8=8, liquidity limit 8=8, FVG limit 6=6, all non-OB opacity (28/24/14/28/24), all wireable colors, all historical/mitigated toggles, trade-plan extension 12 / offset 8. **Therefore wiring these is behavior-neutral at defaults** — the control only bites when the operator changes it.

### WIRE (≈35 inputs — existing field, clean 1:1 map, backward-compatible at defaults)
- **Dashboard typography:** FontName, FontSize, Padding, RowGap, SectionGap → `dashboard_font_*`/`dashboard_padding`/`dashboard_row_gap`/`dashboard_section_gap`.
- **Dashboard position:** Corner, XOffset, YOffset → `dashboard_corner/x/y` (note: current hardcode is (10,20); engine+input default is (8,18) → a 2px shift, negligible; remove the hardcode overrides).
- **Line thickness:** InpVisualizationLineThickness → `default_line_width` (1=1).
- **Structure:** ShowHistoricalStructure, ShowSwingLabels(→`show_raw_swing_labels`), RecentStructureMarkerLimit, RecentStructureBreakLimit.
- **Liquidity:** ShowHistoricalLiquidity, ShowSweptLiquidity, ShowExpiredLiquidity, RecentLiquidityZoneLimit, LiquidityOpacityPercent.
- **FVG:** ShowHistoricalFairValueGaps, ShowMitigatedFairValueGaps, RecentFairValueGapLimit, FairValueGapOpacityPercent, MitigatedFairValueGapOpacityPercent.
- **Colors (defaults match):** BullishFairValueGapColor, BearishFairValueGapColor, BuySideLiquidityColor, SellSideLiquidityColor, EntryLineColor, StopLossLineColor, TakeProfit1/2/3Color.
- **Opacity:** RiskZoneOpacityPercent, RewardZoneOpacityPercent.
- **Trade plan:** ShowPendingTradePlans, ShowVetoedTradePlans, ShowTradePlanMetrics, TradePlanExtensionBars, TradePlanLabelOffsetPoints.

### DEFER (no engine field, bounds conflict, or no clean map — keep in a documented "deferred" list, do NOT wire, do NOT leave as a live-looking control)
- **Dashboard Width / Height** — input bounds (250-420 / 470-900) conflict with engine clamps (min width 660 / max height 360) and the hardcoded 300×455; needs bounds reconciliation before wiring.
- **Master component toggles** (no `show_*` field exists in the engine — components always render): ShowDashboard, ShowMarketStructure, ShowLiquidity, ShowOrderBlocks, ShowFairValueGaps, ShowMarketContext, ShowPreviousPeriodLevels, ShowTradePlans, ShowPositionLifecycle.
- **VisualizationTheme** — no theme→palette system in the engine (it uses individual colors). Would require new behavior.
- **ShowChartLabels** — no corresponding field.
- **Structure colors** BullishStructureColor / BearishStructureColor — engine uses a 10-color granular structure palette (swing H/L, HH/HL/LH/LL, BOS×2, CHoCH×2); a 2-color abstraction has no clean map. (A future pass could expose the granular palette instead.)
- **Dashboard colors** BackgroundColor, BorderColor, HeaderColor, TextColor — `SFTSVisualizationConfig` has no dashboard color fields.

### REMOVE (no real feature / duplicate / obsolete)
- **None.** Every non-wireable visual input corresponds to a plausible future feature, so all land in DEFER rather than REMOVE. (If you prefer a leaner UI, the master-toggle set or the theme input are the best REMOVE candidates — your call.)

### Plumbing required to WIRE (mechanical, no render-logic change)
1. Add matching fields to `SFTSSystemIntegrationConfig` (Reset/SetDefaults set to engine defaults).
2. Assign inputs → those fields in `FTSRootBuildConfiguration`.
3. Assign those fields → `SFTSVisualizationConfig` in `ConfigureVisualization`, replacing the hardcoded dashboard values.
No new fields are added to the visualization engine and no rendering code changes — only the two-layer config bridge is completed.

### Net interface outcome
- **LIVE trading controls:** unchanged (already wired).
- **PARTIAL trading (17):** hidden (INTERNAL) per decision #2.
- **Mandatory bools (3):** const-ified per decision #3.
- **Visual: ~8 already live + ~35 newly wired = ~43 functional; ~17 deferred (documented), 0 removed.**
- **Engine calibration params:** left hidden per decision #4.
