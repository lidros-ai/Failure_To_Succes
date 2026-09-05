# Failure_To_Success (FTS) Production Implementation

**Document class:** Authoritative Technical Implementation Specification  
**Companion:** `FTS_Production_Overview.md`    
**Scope:** FTS v1.0 deterministic platform; no runtime AI

> This document explains how FTS is implemented: component ownership, data, dependencies, APIs, state machines, events, snapshots, algorithms, validation, failure, recovery, performance, tests and acceptance. It intentionally contains no MQL5 implementation code.

# Repository Baseline and Composition

The reviewed repository contains 70 MQL5 source/include files and approximately 370,737 lines. It is organized under `Failure_To_Success/` with a single root Expert Advisor and specialized folders for Core, Config, Domain, market-analysis, trading, lifecycle, assurance and Integration.

> **Inventory regenerated 2026-07-22** (core-foundation-contracts Phase 04 closeout). The previous
> table below was stale: it omitted two files (`Core/FTS_VisualizationRenderContext.mqh`,
> `Core/FTS_VisualizationSnapshotCoordinator.mqh`, both now present) and several other files had grown
> materially since it was last generated (e.g. `FairValueGap/FTS_FairValueGapEngine.mqh` was recorded at
> 1,699 lines and is now 6,166 after Phase 01's EventBus wiring; `TimeframeEngine/FTS_TimeframeEngine.mqh`
> grew from 9,871 to 9,980 lines after Phase 05's Previous-Period-Levels activation). All figures below
> were recomputed directly from the current files, not carried forward.

### Complete Repository Inventory

| Path | Lines | Bytes | SHA-256 prefix |
| --- | --- | --- | --- |
| Analytics/FTS_AnalyticsEngine.mqh | 20725 | 508470 | 204c92e2a0b0 |
| Config/FTS_Configuration.mqh | 1055 | 36606 | adb5717a4a06 |
| Confirmation/FTS_ConfirmationEngine.mqh | 18778 | 500496 | b21b90ef0585 |
| Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh | 708 | 27885 | 1874ae3d0a7e |
| Core/FTS_ApprovedTradePlan.mqh | 1653 | 45366 | f93b34b51e9f |
| Core/FTS_BreakEvenStateBindingCoordinator.mqh | 1101 | 43171 | 8113f508e13b |
| Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh | 823 | 34184 | a9644714776c |
| Core/FTS_ClosedBarCoordinator.mqh | 1001 | 27688 | 39a59c670488 |
| Core/FTS_ClosedBarRuntimeCoordinator.mqh | 2570 | 92191 | 8d93602d1f10 |
| Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh | 1853 | 53387 | 78ce39c5d2c0 |
| Core/FTS_DurablePersistenceFoundation.mqh | 463 | 16614 | 61f9549dc90c |
| Core/FTS_EffectivePolicy.mqh | 304 | 10174 | a74cd88b9abc |
| Core/FTS_EntryCandidateRiskAdapter.mqh | 1982 | 57177 | c34ea48a2038 |
| Core/FTS_Error.mqh | 1271 | 35249 | ff48c7beb79e |
| Core/FTS_EventBus.mqh | 2293 | 65265 | 2f754ff6f588 |
| Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh | 1416 | 58368 | 7fa0db6a5d70 |
| Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh | 1156 | 46519 | aad85b1d8065 |
| Core/FTS_ExecutionPlanIntegrity.mqh | 1498 | 45115 | 3324c90a5a7f |
| Core/FTS_FinalClosureIntegrationCoordinator.mqh | 1430 | 55001 | 6a73fd9310ee |
| Core/FTS_InstitutionalValidationHarness.mqh | 325 | 10480 | ce50b07db334 |
| Core/FTS_LifecycleGateCommitCoordinator.mqh | 2116 | 62223 | c97415903997 |
| Core/FTS_Logger.mqh | 991 | 27149 | edcbaf36f24f |
| Core/FTS_MarketAnalysisRoutingCoordinator.mqh | 3083 | 96634 | a9b95321314f |
| Core/FTS_ModuleManager.mqh | 2080 | 59461 | 3b1d60278253 |
| Core/FTS_OperationResult.mqh | 1450 | 47986 | 5ec0f412236d |
| Core/FTS_OrphanTransactionHandlingCoordinator.mqh | 1449 | 51996 | 3d0a3796de4b |
| Core/FTS_PartialCloseTransactionBindingCoordinator.mqh | 1300 | 51295 | 745b0644f54d |
| Core/FTS_Performance.mqh | 837 | 24952 | c888293acbb7 |
| Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh | 1061 | 37742 | 410b6f9be1c1 |
| Core/FTS_PortfolioGateCommitCoordinator.mqh | 2021 | 56007 | 6f6c5ef012c2 |
| Core/FTS_PositionRegistrationIntegrationCoordinator.mqh | 1442 | 53078 | d41dea450d7d |
| Core/FTS_PostExecutionRecoveryContract.mqh | 401 | 18085 | 83c15e33f9ad |
| Core/FTS_RecoveryGateCommitCoordinator.mqh | 1531 | 42987 | 33b666e2d74d |
| Core/FTS_RecoveryHandoffRegistrationAdapter.mqh | 874 | 32808 | 5770c6eb317a |
| Core/FTS_RecoveryReconciliationCoordinator.mqh | 2161 | 58723 | 50d61710bda6 |
| Core/FTS_RestartRecoveryReconciliation.mqh | 1633 | 46790 | 18fde07a8364 |
| Core/FTS_RiskDecisionApprovedPlanAdapter.mqh | 953 | 37695 | d01630dfba93 |
| Core/FTS_RuntimeContext.mqh | 2091 | 54644 | b2d570ea0b68 |
| Core/FTS_RuntimeHealthGateCommitCoordinator.mqh | 2489 | 71916 | 698f7c1d5bd2 |
| Core/FTS_SnapshotCurrency.mqh | 1749 | 50336 | a52df3972d00 |
| Core/FTS_StrategyTesterQualification.mqh | 256 | 7931 | 6f7ceae3e85e |
| Core/FTS_TPLadderBindingCoordinator.mqh | 1130 | 41243 | b3e6c5fd6d72 |
| Core/FTS_TradePlanPersistence.mqh | 2378 | 69291 | d0ee73adf36e |
| Core/FTS_TradeTransactionAuthoritativeRouter.mqh | 1508 | 53720 | 9f7a490daf58 |
| Core/FTS_TradingAuthorityGateCommitCoordinator.mqh | 2332 | 67870 | e2db96cec5fb |
| Core/FTS_TrailingStopStateBindingCoordinator.mqh | 1101 | 43351 | d88516d487a8 |
| Core/FTS_Types.mqh | 95 | 2804 | bbbc4df4b556 |
| Core/FTS_VisualizationRenderContext.mqh | 2129 | 60677 | c8f9df993e3c |
| Core/FTS_VisualizationSnapshotCoordinator.mqh | 366 | 14852 | 6ef28ae26c9c |
| Domain/FTS_Domain.mqh | 803 | 22061 | 14fa9f8f9f75 |
| Entry/FTS_EntryEngine.mqh | 13389 | 341323 | 7f5a5a55558d |
| Execution/FTS_TradeExecutionEngine.mqh | 14465 | 367715 | b2e0fb5c82d0 |
| Failure_To_Success.mq5 | 2523 | 74728 | 77eba677a621 |
| FairValueGap/FTS_FairValueGapEngine.mqh | 6166 | 196916 | d1b05d1754aa |
| IndicatorEngine/FTS_IndicatorEngine.mqh | 10558 | 280929 | 23e4b0f3906a |
| Integration/FTS_SystemIntegrationEngine.mqh | 23262 | 746411 | 5ae39b6adf10 |
| Lifecycle/FTS_TradeLifecycleEngine.mqh | 19555 | 507342 | c7ca9a8bacb3 |
| Liquidity/FTS_LiquidityEngine.mqh | 17034 | 438364 | 00623992cb7e |
| MarketContext/FTS_MarketContextEngine.mqh | 1355 | 39102 | bc107fc8ba0d |
| MarketData/FTS_MarketDataEngine.mqh | 2222 | 59853 | b9f6a981eaaf |
| MarketStructure/FTS_MarketStructureEngine.mqh | 12393 | 334298 | 8524d11153a0 |
| Optimization/FTS_OptimizationEngine.mqh | 17758 | 447074 | 6b54f1643c0b |
| OrderBlock/FTS_OrderBlockEngine.mqh | 23060 | 626409 | bab5c052964a |
| Portfolio/FTS_PortfolioEngine.mqh | 16588 | 421164 | be69d6e5ba9f |
| Position/FTS_PositionManagementEngine.mqh | 23601 | 599023 | 387759f94f40 |
| Recovery/FTS_RecoveryEngine.mqh | 24038 | 574570 | 8c2aa93a0ba4 |
| Risk/FTS_RiskManagementEngine.mqh | 14133 | 359428 | ca4ab80a9a2e |
| TimeframeEngine/FTS_PreviousPeriodLevels.mqh | 762 | 20337 | 9292b2b77b80 |
| TimeframeEngine/FTS_TimeframeEngine.mqh | 9980 | 260440 | 968a067ed3a1 |
| Visualization/FTS_VisualizationEngine.mqh | 11680 | 347809 | b4d7c789ec44 |

# Dependency and Ownership Model

```mermaid
flowchart LR
    Root[Failure_To_Success.mq5] --> Integration
    Integration --> Foundation[Core / Domain / Config / Runtime]
    Integration --> Observation[MarketData / Timeframe / Indicator]
    Integration --> Analysis[Structure / Liquidity / OB / FVG / Context]
    Integration --> Decision[Confirmation / Entry]
    Integration --> Capital[Risk / Portfolio]
    Integration --> Broker[Execution]
    Integration --> PostTrade[Position / Lifecycle / Recovery]
    Integration --> Assurance[Analytics / Diagnostics / Optimization / Visualization]
    Analysis -. snapshots/events .-> Decision
    Decision -. candidate .-> Capital
    Capital -. approved plan .-> Broker
    Broker -. transactions .-> PostTrade
    PostTrade -. state .-> Capital
    PostTrade -. snapshots .-> Assurance
```

Solid arrows represent composition/lifecycle calls owned by Integration. Dotted arrows represent validated data flow. No dotted data-flow relationship grants control over the producer.

# Complete Trade Decision Pipeline

```mermaid
flowchart TD
    A[Market Data] --> B[Timeframe]
    B --> C[Indicators]
    C --> D[Market Structure]
    D --> E[Liquidity]
    E --> F[Order Blocks]
    B --> G[Fair Value Gaps]
    D --> H[Market Context]
    F --> I[Confirmation]
    G --> I
    H --> I
    I --> J[Entry]
    J --> K[Risk]
    K --> L[Execution]
    L --> M[Position Management]
    M --> N[Trade Lifecycle]
    N --> O[Portfolio]
    N --> P[Recovery]
    O --> Q[Analytics]
    P --> Q
    Q --> R[Visualization and Dashboard]
```

| Stage | Commit requirement | Failure behavior |
| --- | --- | --- |
| Market Data | Valid synchronized completed-bar data. | Pipeline pending/failed; no analysis. |
| Timeframe | Required contexts current as-of reference. | Required missing context blocks confirmation. |
| Indicators | Required values calculated and fresh. | Component unavailable or stage failure. |
| Structure | Transactional pivot/break snapshot committed. | Liquidity and downstream stages remain pending. |
| Liquidity | Pools/events committed in same cycle. | OB/Confirmation cannot consume partial state. |
| OB/FVG/Context | Valid zone/context snapshots. | Confluence absent or stage fails if required. |
| Confirmation | Actionable BUY/SELL or explicit NO TRADE committed. | No permit on rejection/failure. |
| Entry | Complete candidate with Entry/SL/TP1-TP3 and valid TTL. | Rejected; no Risk request. |
| Risk | Approved decision and immutable plan. | Veto; no execution request. |
| Execution | Broker check/send and transaction provenance. | Typed reject/retry/recovery handoff. |
| Position/Lifecycle | Position and transactions registered. | Reconciliation required; gates close. |
| Portfolio/Recovery | Current safe committed state. | New trading closed; management-only where safe. |

# 1. Core and Domain Foundation

| Attribute | Specification |
| --- | --- |
| Primary files | Core/FTS_Types.mqh; Domain/FTS_Domain.mqh; Core/FTS_OperationResult.mqh; Core/FTS_SnapshotCurrency.mqh |
| Purpose | Define the common language of the platform: identifiers, directions, states, operation outcomes, immutable snapshot identity, currency/freshness and cross-engine validation semantics. |
| Owned data | Shared type definitions, domain IDs, operation metadata, snapshot generation/reference-time/fingerprint values. |
| Inputs | No market logic. Receives values from callers for validation and construction. |
| Outputs | Typed structures and validation outcomes consumed by every engine. |
| Dependencies | MQL5 built-in types only; it must remain at the base of the include graph. |

## Responsibilities

- Own canonical enums and lightweight shared types.
- Define operation-result and snapshot-currency contracts.
- Prevent ambiguous state transfer between engines.
- Provide reset/validate/fingerprint conventions used throughout the repository.

## Public API

Reset(), Validate(), state-to-string helpers, fingerprint/currency validation, operation-result construction and comparison helpers.

## Lifecycle

Static definitions and value objects; no independent runtime lifecycle.

## State Machine

Value objects move from reset/unset to populated/valid, then remain immutable for the owning cycle.

## Events Published

No runtime events. Types are embedded in all published payloads.

## Events Consumed

None.

## Snapshot Structures

Snapshot-currency records include producer identity, symbol, timeframe, cycle/generation, reference time, capture time, validity and fingerprint.

## Algorithms

Canonical validation, deterministic hashing, reference-time ordering and identity comparison.

## Validation

Reject zero IDs, invalid times, inconsistent symbols/timeframes, non-monotonic generations and fingerprint mismatches.

## Failure Modes

Invalid objects must not be accepted by downstream gates or adapters.

## Recovery

Value objects are reconstructed from durable records or current engine snapshots.

## Performance

O(1) value validation and hashing per object.

## Testing

Reset/validate, deterministic fingerprint, equality/inequality, stale/future reference and serialization round-trip.

## Acceptance Criteria

No engine may introduce a competing direction/state/identity type when a canonical type exists.

# 2. Configuration and Effective Policy

| Attribute | Specification |
| --- | --- |
| Primary files | Config/FTS_Configuration.mqh; Core/FTS_EffectivePolicy.mqh |
| Purpose | Translate user inputs and environment constraints into one validated, explicit runtime policy. |
| Owned data | Core, market-data, session, signal, risk, execution, visualization and diagnostics configuration structures; effective policy snapshot. |
| Inputs | Root EA inputs, terminal state, broker properties and project defaults. |
| Outputs | Validated configuration and effective policy consumed by Integration and engines. |
| Dependencies | Core/Domain and MQL5 terminal/symbol properties. |

## Responsibilities

- Own defaults and configuration validation.
- Separate raw user input from effective policy.
- Resolve symbol/timeframe/session/risk/execution/visualization rules.
- Report configuration issues with severity and source.

## Public API

SetDefaults(), ValidateCore(), ValidateMarketData(), ValidateSession(), ValidateSignalPolicy(), ValidateRiskPolicy(), ValidateExecutionPolicy(), ValidateVisualization(), report methods and policy translation.

## Lifecycle

Created during OnInit; validated before engine Configure; immutable after startup except approved chart/symbol/timeframe reconfiguration.

## State Machine

Unresolved -> Validating -> Valid or Rejected -> Committed effective policy.

## Events Published

Configuration validation diagnostics may be logged; no market events.

## Events Consumed

Root input values and runtime context.

## Snapshot Structures

Validation report and effective policy contain issue counts, severity, resolved values and source attribution.

## Algorithms

Range checks, cross-field checks, session-window normalization, broker-aware policy resolution.

## Validation

No negative limits, impossible session windows, invalid percentages/scores, unsupported execution modes or contradictory safety flags.

## Failure Modes

Any critical configuration issue blocks initialization; warnings may permit degraded non-trading startup only when explicitly allowed.

## Recovery

Recompute effective policy on restart from inputs and current broker environment.

## Performance

O(number of configuration fields), startup-only.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

All engines receive policy from Integration; no engine silently invents broker or risk defaults.

# 3. Logger, Error, Performance and Module Manager

| Attribute | Specification |
| --- | --- |
| Primary files | Core/FTS_Logger.mqh; Core/FTS_Error.mqh; Core/FTS_Performance.mqh; Core/FTS_ModuleManager.mqh |
| Purpose | Provide institutional observability, consistent error propagation, bounded telemetry and module lifecycle inventory. |
| Owned data | Log configuration/counters, error records/history, performance samples/statistics, module records/readiness. |
| Inputs | Messages, operation contexts, elapsed times, module state transitions. |
| Outputs | Experts/Journal logs, diagnostics snapshots, health/readiness records. |
| Dependencies | Core/Domain only. |

## Responsibilities

- Structured logging by component and severity.
- Typed error registration and propagation.
- Microsecond timing and threshold reporting.
- Module registration, dependency order and health aggregation.

## Public API

Configure/Initialize/Start/Stop/Shutdown where applicable; Log/Print/RecordError; timing start/stop/record; RegisterModule/UpdateState/GetHealth/CopyRecords.

## Lifecycle

Initialized before analytical/trading engines and stopped after them.

## State Machine

Unconfigured -> Configured -> Initialized -> Running -> Stopped -> Shutdown; error/performance registries are bounded.

## Events Published

Health, error and performance events through Event Bus when available.

## Events Consumed

All engine operation outcomes.

## Snapshot Structures

Logger statistics, error snapshots, performance aggregates and module readiness snapshots.

## Algorithms

Severity filtering, duplicate suppression, bounded ring/array storage, latency aggregation and dependency-health calculation.

## Validation

Reject empty component IDs, invalid severity, negative elapsed time and illegal module transitions.

## Failure Modes

Observability failure must not authorize trading; critical logger failure is reported through fallback Print paths.

## Recovery

Counters reset or restored according to policy; no trading state is reconstructed from logs.

## Performance

Logging is bounded and should avoid per-tick verbose output; timing is O(1).

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Every critical operation exposes result, elapsed time and error; 0 warnings is the compile target.

# 4. Event Bus

| Attribute | Specification |
| --- | --- |
| Primary files | Core/FTS_EventBus.mqh |
| Purpose | Provide bounded, typed, decoupled event publication and consumption without transferring ownership of engine state. |
| Owned data | Subscriber registry, event queue/history, event statistics and bus lifecycle state. |
| Inputs | Typed events from Integration and producer engines. |
| Outputs | Dispatched event payloads to registered consumers. |
| Dependencies | Core types, logger, error and performance. |

## Responsibilities

- Register subscribers.
- Publish runtime and domain events.
- Dispatch safely with bounded queues/capacity.
- Prevent publication before initialization and after shutdown.

## Public API

Configure(), Initialize(), Start(), Publish(), Dispatch()/Process(), Subscribe()/Register(), Stop(), Shutdown(), Snapshot()/Statistics().

## Lifecycle

Must be configured, initialized and started before any market-analysis engine can publish committed events.

## State Machine

Unconfigured -> Configured -> Initialized -> Running -> Stopping -> Stopped -> Shutdown/Failed.

## Events Published

Bus lifecycle and dispatch diagnostics.

## Events Consumed

Runtime, module, structure, liquidity, order-block, execution and health events.

## Snapshot Structures

Bus health, queue depth, published/dispatched/dropped counts and last error.

## Algorithms

Bounded registry lookup, event validation, deterministic dispatch order and reentrancy protection.

## Validation

Reject unknown event type, invalid payload identity, null consumer, overflow and publication outside running state.

## Failure Modes

Publication failure closes the affected commit path; it must never be silently ignored for required events.

## Recovery

Bus is reinitialized before engine restart; queued transient events are not treated as durable state.

## Performance

O(subscribers for event type); capacity must be bounded.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Initial closed-bar analysis cannot begin until Event Bus is operational.

# 5. Runtime Context

| Attribute | Specification |
| --- | --- |
| Primary files | Core/FTS_RuntimeContext.mqh |
| Purpose | Own the current terminal, account, symbol, chart, timeframe and permission context used by every runtime engine. |
| Owned data | Runtime identity, symbol metadata, timeframe, account/terminal permissions, timestamps and context generation. |
| Inputs | MT5 terminal/account/symbol/chart properties and effective policy. |
| Outputs | Current context and health consumed by all engines and Integration. |
| Dependencies | Core, configuration, logger/error/performance and MT5 environment APIs. |

## Responsibilities

- Resolve symbol/timeframe and terminal environment.
- Track connection, synchronization and trading permissions.
- Publish immutable runtime context snapshots.
- Detect symbol/timeframe/chart changes.

## Public API

Configure(), Initialize(), Start(), Refresh(), Validate(), GetSnapshot(), HealthCheck(), Stop(), Shutdown(), symbol/timeframe/accessors.

## Lifecycle

First operational dependency after core services; refreshed on timer and chart changes.

## State Machine

Configured -> Initialized -> Running/Synchronized -> Degraded/Disconnected -> Stopped.

## Events Published

Runtime initialized, started, changed, degraded and stopped events.

## Events Consumed

OnInit, OnTimer and OnChartEvent environment changes.

## Snapshot Structures

Symbol/timeframe, digits/point, connection, trade permissions, account mode and freshness.

## Algorithms

Property acquisition, synchronization checks, permission matrix and generation tracking.

## Validation

Reject missing symbol, invalid timeframe, unsynchronized series when required, disconnected terminal under strict policy and disallowed trading.

## Failure Modes

Context failure keeps dependent gates closed; management-only behavior may remain if broker position access is safe.

## Recovery

Rebuild from current terminal state on restart or chart reconfiguration.

## Performance

O(1) property reads; throttle full refresh on timer.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

No engine caches a contradictory symbol/timeframe identity outside the context generation contract.

# 6. Market Data Engine

| Attribute | Specification |
| --- | --- |
| Primary files | MarketData/FTS_MarketDataEngine.mqh |
| Purpose | Provide authoritative, validated tick and bar data for the execution symbol/timeframe. |
| Owned data | Market-data cache, usable-bar range, market-data snapshot and statistics. |
| Inputs | Runtime context, effective market-data configuration, CopyRates/SymbolInfoTick data. |
| Outputs | Bars, rates, counts, shift mappings and freshness metadata. |
| Dependencies | Runtime Context, logger, error, performance. |

## Responsibilities

- Acquire and cache MqlRates and normalized SFTSBar records.
- Distinguish forming and completed bars.
- Provide bar lookup, copying and time-to-shift mapping.
- Track cache freshness and history synchronization.

## Public API

Configure(), Initialize(), Start(), Refresh(), ReloadHistory(), GetBar(), GetRate(), CopyCachedRates(), CopyBars(), FindBarShift(), Snapshot(), Statistics(), Stop(), Shutdown().

## Lifecycle

Warm-up during startup; refresh on tick/new bar/timer according to policy.

## State Machine

Unconfigured -> Configured -> Initialized -> Running/Synchronized -> Stale/Degraded -> Stopped.

## Events Published

Market-data refreshed, new-bar or health events through Integration/Event Bus.

## Events Consumed

Runtime tick and timer routes.

## Snapshot Structures

Cache count, first usable shift, latest bar/tick, synchronization and validity.

## Algorithms

Bounded CopyRates, normalization, chronological consistency and cache replacement.

## Validation

OHLC validity, time monotonicity, finite prices, positive symbol point, expected count and closed-bar semantics.

## Failure Modes

Insufficient or stale data blocks closed-bar analysis; it never produces synthetic prices.

## Recovery

Reload history and seed last committed bar after reconnect/restart.

## Performance

O(requested bars) on refresh; O(1) indexed access; no full refresh every tick unless policy requires.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

All downstream analysis uses cached, validated bars from a committed market-data cycle.

# 7. Timeframe Engine and Previous Period Levels

| Attribute | Specification |
| --- | --- |
| Primary files | TimeframeEngine/FTS_TimeframeEngine.mqh; TimeframeEngine/FTS_PreviousPeriodLevels.mqh |
| Purpose | Provide multi-timeframe as-of data, mapping, new-bar detection and completed daily/weekly/monthly reference levels. |
| Owned data | Timeframe registry, per-timeframe caches, mapping cycles, synchronization state and previous-period snapshots. |
| Inputs | Market Data, Runtime Context and MT5 timeseries APIs. |
| Outputs | SFTSTimeframeBar, ranges, mapping results, new-bar results, previous D/W/M levels. |
| Dependencies | Market Data, Runtime Context, logger/error/performance. |

## Responsibilities

- Register timeframe contexts.
- Warm and refresh bounded caches.
- Map source bars to target timeframes without future leakage.
- Detect new bars.
- Publish previous completed period highs/lows.

## Public API

RegisterTimeframe(), RefreshContext(), RefreshTimeframe(), RefreshAll(), GetBar(), CopyBars(), MapByTime(), MapSourceBar(), Snapshot(), PreviousLevels.Refresh()/Get...Levels().

## Lifecycle

Register dependencies before warm-up; start after Market Data; refresh on relevant new bars or timer.

## State Machine

Registry configured -> contexts registered -> synchronized/running; individual caches can be stale/degraded.

## Events Published

Timeframe registered, refreshed, new-bar and synchronization events.

## Events Consumed

Base-market refresh and Confirmation multi-timeframe requests.

## Snapshot Structures

Context descriptors, bar caches, refresh/mapping cycles, freshness, required/optional status and previous-level fingerprint.

## Algorithms

As-of mapping by bar open time, closed-bar policy, cache freshness and period boundary calculation.

## Validation

No target bar may open after the committed reference time; previous levels use completed periods only.

## Failure Modes

Missing required timeframe history blocks required confluence; optional contexts degrade without false authority.

## Recovery

Re-register and warm contexts; seed committed bar identities.

## Performance

O(contexts × refreshed bars) at warm-up; bounded incremental refresh thereafter.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Capacity supports the configured timeframe set and never silently drops a required context.

# 8. Indicator Engine

| Attribute | Specification |
| --- | --- |
| Primary files | IndicatorEngine/FTS_IndicatorEngine.mqh |
| Purpose | Own reusable indicator handles, buffer mappings, values and freshness without owning trading decisions. |
| Owned data | Indicator registry, handles, buffer metadata, cached values, refresh cycle and statistics. |
| Inputs | Runtime Context, Market Data, Timeframe and indicator configuration. |
| Outputs | SFTSIndicatorValue and indicator snapshot/health. |
| Dependencies | Market Data, Timeframe, Runtime Context, logger/error/performance. |

## Responsibilities

- Register/ensure indicator requests.
- Create and release handles.
- Refresh buffers by policy/cycle.
- Serve typed values by buffer slot or semantic role.

## Public API

Configure(), Initialize(), Start(), RegisterIndicator(), EnsureIndicator(), RefreshIndicator(), RefreshAll(), GetValueBySlot(), GetValueByRole(), MarkAllStale(), Snapshot(), Stop(), Shutdown().

## Lifecycle

Handles created during initialization/registration and released during shutdown.

## State Machine

Requested -> Registered -> HandleReady -> Calculated/Fresh -> Stale/Failed -> Released.

## Events Published

Indicator readiness/refresh diagnostics; no trade events.

## Events Consumed

Market/timer refresh policy.

## Snapshot Structures

Indicator count, handle state, calculated bars, freshness and error.

## Algorithms

Handle-key deduplication, BarsCalculated checks, CopyBuffer and bounded value cache.

## Validation

Valid symbol/timeframe, supported indicator type, finite values and sufficient calculated bars.

## Failure Modes

A required indicator failure blocks its consuming analysis stage; optional indicators contribute no score.

## Recovery

Recreate invalid handles after reconnect or reconfiguration.

## Performance

Copy only required buffers/counts; no per-tick full-history buffer copy.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Indicator values are evidence, never direct order authority.

# 9. Market Structure Engine

| Attribute | Specification |
| --- | --- |
| Primary files | MarketStructure/FTS_MarketStructureEngine.mqh |
| Purpose | Produce deterministic internal and swing structure, pivot classifications, protected levels and close-confirmed break events. |
| Owned data | Swing/internal pivot registries, structure states, protected pivots, break-event history, snapshots and statistics. |
| Inputs | Closed-bar Timeframe data and optional Indicator evidence. |
| Outputs | SFTSSwingPoint, SFTSStructureBreakEvent, protected pivots, structure snapshots and committed events. |
| Dependencies | Market Data, Timeframe, Indicator, Runtime Context, Event Bus and closed-bar coordinator. |

## Responsibilities

- Detect internal pivots and swing pivots independently.
- Classify HH, HL, LH and LL.
- Maintain bullish/bearish/neutral structure state.
- Detect BOS and CHoCH.
- Track protected, strong and weak highs/lows.
- Publish committed structure events bound to a closed-bar cycle.

## Public API

Configure(), Initialize(), Start(), Refresh(), FullReconstructionRefresh(), RequestReconstruction(), Get/CopyInternalPivots(), Get/CopySwings(), Get/CopyBreaks(), GetProtectedHigh/Low(), StructureState(), Snapshot(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Warm reconstruction at startup; incremental closed-bar updates thereafter; reconstruction only on explicit invalidation.

## State Machine

Uninitialized -> Reconstructing -> Synchronized -> Incremental Running -> Reconstruction Required/Degraded -> Stopped.

## Events Published

Committed structure break events, state changes and diagnostics.

## Events Consumed

Closed-bar cycle identity and market/timeframe refresh.

## Snapshot Structures

Internal/swing state, pivot counts, latest breaks, protected levels, cycle/generation/fingerprint.

## Algorithms

Pivot fractal/leg detection, alternating swing confirmation, directional classification and close-confirmed break evaluation.

## Validation

No duplicate pivot time/ownership, chronological order, valid price, break after pivot, same cycle/reference and non-repainting confirmation.

## Failure Modes

Failed commit rolls back stage and prevents Liquidity/OB/Confirmation from consuming partial state.

## Recovery

Reconstruct from cached historical bars; compare generation/fingerprint before publication.

## Performance

Initial reconstruction O(bars); incremental update O(new bars plus bounded pivot window), suitable at bar close.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Internal and swing structures remain independent and every BOS/CHoCH carries pivot and confirmation geometry.

# 10. Liquidity Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Liquidity/FTS_LiquidityEngine.mqh |
| Purpose | Model institutional liquidity pools and events derived from validated price and structure. |
| Owned data | Liquidity records, pools, event history, lifecycle state, snapshot and statistics. |
| Inputs | Market Structure pivots/breaks, Timeframe bars and closed-bar identity. |
| Outputs | Liquidity levels/events/context for OB, Confirmation and Visualization. |
| Dependencies | Market Structure, Market Data, Timeframe, Runtime Context, Event Bus. |

## Responsibilities

- Detect equal highs/equal lows and buy-side/sell-side pools.
- Classify sweeps, grabs, reclaims, breakouts and invalidation.
- Track active/consumed/expired liquidity.
- Publish cycle-bound liquidity events.

## Public API

Configure(), Initialize(), Start(), Refresh()/Analyze(), begin/commit/rollback closed-bar cycle, query/copy levels/events, Snapshot(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Historical warm-up followed by incremental closed-bar lifecycle evaluation.

## State Machine

Candidate -> Active Pool -> Swept/Grabbed/Reclaimed/Broken -> Consumed/Invalidated/Expired.

## Events Published

Liquidity committed, swept, reclaimed, invalidated and health events.

## Events Consumed

Committed structure and closed-bar data.

## Snapshot Structures

Active pools, event counts, latest liquidity event, reference/cycle and fingerprint.

## Algorithms

Tolerance-based clustering, penetration/rejection tests, displacement and close-location classification.

## Validation

Pool members must share ownership/timeframe and valid tolerance; event bar cannot precede pool; no duplicate event identity.

## Failure Modes

A stage failure rolls back unpublished events and blocks dependent confirmation evidence.

## Recovery

Rebuild pools/events from committed structure and bars or durable snapshot.

## Performance

Bounded active-pool scan per closed bar; cleanup prevents unbounded growth.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Equal levels and sweeps are evidence only; they never directly authorize execution.

# 11. Order Block Engine

| Attribute | Specification |
| --- | --- |
| Primary files | OrderBlock/FTS_OrderBlockEngine.mqh |
| Purpose | Identify, score and manage bullish/bearish internal and swing order-block zones associated with valid structural displacement. |
| Owned data | Order-block records, event arrays, lifecycle transactions, snapshots, statistics and provenance. |
| Inputs | Market Structure, Liquidity, Timeframe bars, closed-bar cycle and optional FVG/displacement context. |
| Outputs | Active/mitigated/invalidated/consumed OB zones and evidence. |
| Dependencies | Structure, Liquidity, Market Data/Timeframe, Event Bus and snapshot currency. |

## Responsibilities

- Create OB candidates from causal candles and break/displacement context.
- Separate internal and swing ownership.
- Score quality, freshness and targetability.
- Track mitigation, invalidation, expiration and consumption.
- Publish committed OB events.

## Public API

Configure(), Initialize(), Start(), Analyze/Refresh(), cycle Begin/Commit/Rollback, query/copy active blocks/events, mark mitigation/consumption, Snapshot(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Candidate -> Validated -> Active -> Partially Mitigated/Mitigated -> Consumed or Invalidated/Expired.

## State Machine

Engine lifecycle plus per-zone lifecycle with immutable origin/provenance.

## Events Published

OB created/committed/mitigated/invalidated/consumed events.

## Events Consumed

Committed structure/liquidity and closed-bar data.

## Snapshot Structures

Zone geometry, direction, ownership, origin/break IDs, score, lifecycle state, generation/fingerprint.

## Algorithms

Causal-candle search, displacement validation, range normalization, overlap/duplicate resolution and lifecycle evaluation.

## Validation

Valid zone geometry, causal ordering, direction consistency, upstream commit currency and no orphan transaction.

## Failure Modes

Commit is transactional; partial candidate/event mutations are rolled back.

## Recovery

Rebuild active zones from deterministic history and durable records; validate provenance fingerprints.

## Performance

Historical search bounded by lookback; active-zone update O(active zones) at bar close.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

No OB exists without explicit structural provenance and closed-bar ownership.

# 12. Fair Value Gap Engine

| Attribute | Specification |
| --- | --- |
| Primary files | FairValueGap/FTS_FairValueGapEngine.mqh |
| Purpose | Detect and maintain bullish/bearish three-candle imbalances as bounded, provenance-aware zones. |
| Owned data | FVG records, zone lifecycle, snapshot and statistics. |
| Inputs | Timeframe closed bars and committed analysis reference. |
| Outputs | Active/terminal FVG zones and directional evidence. |
| Dependencies | Timeframe/Market Data, Runtime Context and Integration snapshot currency. |

## Responsibilities

- Detect FVG geometry.
- Track active, partially filled, filled and invalidated states.
- Publish snapshots for Confirmation and Visualization.
- Prevent duplicate or future-data gaps.

## Public API

Configure(), Initialize(), Start(), Refresh/Analyze(), query/copy gaps, Snapshot(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Detected -> Active -> Partially Filled -> Filled or Invalidated/Expired.

## State Machine

Engine state and per-gap lifecycle.

## Events Published

FVG created/state-change diagnostics when routed by Integration.

## Events Consumed

Closed-bar analysis cycle.

## Snapshot Structures

Zone bounds, direction, origin bars, fill percentage/state, cycle and fingerprint.

## Algorithms

Three-bar imbalance test, minimum-size filter, overlap/deduplication and fill tracking.

## Validation

Ordered origin bars, valid upper/lower bounds, same symbol/timeframe and no forming/future bar.

## Failure Modes

Invalid snapshot does not enter Confirmation or Visualization.

## Recovery

Recompute from bounded historical bars and compare fingerprints.

## Performance

O(lookback) warm-up and O(active gaps) incremental update.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

FVG is contextual evidence, never a standalone entry trigger.

# 13. Market Context Engine

| Attribute | Specification |
| --- | --- |
| Primary files | MarketContext/FTS_MarketContextEngine.mqh |
| Purpose | Translate committed dealing-range structure into premium, equilibrium and discount context. |
| Owned data | Dealing-range and context snapshot. |
| Inputs | Market Structure protected/swing levels and current reference price/bar. |
| Outputs | Context classification and zone boundaries. |
| Dependencies | Market Structure, Timeframe/Market Data and Runtime Context. |

## Responsibilities

- Select a valid dealing range.
- Compute premium/equilibrium/discount zones.
- Expose directional compatibility and context freshness.

## Public API

Configure(), Initialize(), Start(), Refresh(), GetSnapshot()/GetContext(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Refresh after committed structure; remains stale until a valid range is available.

## State Machine

Unavailable -> Valid Range -> Updated -> Invalidated/Stale.

## Events Published

Context updated/invalidated diagnostics.

## Events Consumed

Structure commits and closed-bar cycles.

## Snapshot Structures

Range high/low, midpoint, zone bounds, classification, reference/cycle and fingerprint.

## Algorithms

Range selection, midpoint/zone partitioning and price-location classification.

## Validation

High > low, range provenance current, no future swing and finite values.

## Failure Modes

Unavailable context contributes no confluence and cannot fabricate direction.

## Recovery

Recompute from current structure snapshot.

## Performance

O(1) after range selection.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Premium/discount is a filter/context component, not independent trade authority.

# 14. Confirmation Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Confirmation/FTS_ConfirmationEngine.mqh; Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh |
| Purpose | Convert current, directionally coherent multi-engine evidence into BUY, SELL or NO TRADE and issue bounded one-time permits for Entry. |
| Owned data | Confirmation config, evidence collection, score components, rejection history, result history, snapshot, permits and statistics. |
| Inputs | Committed snapshots from Structure, Liquidity, OB, FVG/Context/Previous Levels/Timeframe and current closed-bar reference. |
| Outputs | SFTSConfirmationResult, diagnostic report, engine snapshot, upstream commit and scheduling permits. |
| Dependencies | Timeframe, Structure, Liquidity, OB, Market Context, previous levels, snapshot currency and scheduler. |

## Responsibilities

- Collect structure/liquidity/OB/context/MTF evidence.
- Align up to configured MT5 timeframes as-of one committed reference.
- Score evidence by component and direction.
- Apply hard rejections/vetoes.
- Classify confidence/actionability.
- Reserve and publish Confirmation/Entry scheduling permits.

## Public API

Configure(), Initialize(), Start(), RegisterTimeframeDependency(), Analyze/Evaluate(), GetLatestResult(), GetSnapshot(), diagnostic/query facades, reserve/copy/consume permits, HealthCheck(), Stop(), Shutdown().

## Lifecycle

Dependencies registered -> synchronized -> evidence collection -> scoring -> accepted/rejected commit -> permit reservation -> consumed/expired.

## State Machine

Unconfigured -> Configured -> Initialized -> Running -> Evaluating -> Committed/Rejected -> Degraded/Stopped.

## Events Published

Confirmation committed/rejected and permit lifecycle events through Integration.

## Events Consumed

Committed upstream analysis snapshots and closed-bar cycle.

## Snapshot Structures

Direction, score, confidence, component scores, evidence, rejection list, reference time, generation and fingerprint.

## Algorithms

Directional evidence normalization, weighted scoring, threshold and mandatory-component checks, MTF freshness/alignment and deterministic tie/no-trade rules.

## Validation

Every evidence item must be committed, current, same symbol/cycle/reference or valid as-of mapping; execution bar uses canonical MT5 bar-open identity.

## Failure Modes

Any required stale/missing/contradictory evidence results in NO TRADE or stage failure; no permit is issued.

## Recovery

No unconsumed historical permit survives beyond TTL without durable identity validation.

## Performance

O(configured timeframe contexts + bounded evidence arrays) per closed bar, not per tick.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

No BUY/SELL result without a valid committed result and scheduler permit.

# 15. Entry Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Entry/FTS_EntryEngine.mqh; Core/FTS_EntryCandidateRiskAdapter.mqh |
| Purpose | Transform a reserved actionable Confirmation into a precise, validated entry candidate with entry, stop and TP ladder. |
| Owned data | Entry config, candidate registry/history, rejection records, expiration/permit state, snapshot and statistics. |
| Inputs | Confirmation result/permit, current price/bar, structure/liquidity/OB/FVG/context and symbol constraints. |
| Outputs | SFTSEntryCandidate and Risk adapter request. |
| Dependencies | Confirmation scheduler, Structure/Liquidity/OB/context, Runtime Context and Timeframe. |

## Responsibilities

- Consume a valid Entry permit.
- Select entry model and reference price.
- Derive structurally valid SL.
- Construct TP1/TP2/TP3.
- Calculate distances and R:R.
- Reject untradeable or stale candidates.
- Adapt candidate into Risk request.

## Public API

Configure(), Initialize(), Start(), Begin/Build/Evaluate candidate, RefreshExpiration(), GetLatestCandidate(), CopyCandidates/Rejections(), GetSnapshot(), HealthCheck(), Stop(), Shutdown().

## Lifecycle

Permit reserved -> Candidate building -> Valid/Rejected -> Reserved for Risk -> Consumed/Expired/Invalidated.

## State Machine

Idle -> Evaluating -> CandidateReady -> Rejected/Expired -> Consumed.

## Events Published

Entry candidate ready/rejected diagnostics via Integration.

## Events Consumed

Entry scheduling permit and committed Confirmation.

## Snapshot Structures

Candidate ID, direction, entry, SL, TP1-TP3, distances, R:R, score, expiry, provenance and fingerprint.

## Algorithms

Price-model selection, structural stop placement, target ladder calculation, broker-distance preliminary checks and deterministic quality filters.

## Validation

Correct BUY/SELL geometry, finite normalized prices, SL not on wrong side, monotonic targets, minimum R:R and valid TTL/permit identity.

## Failure Modes

Candidate rejection returns NO TRADE; it cannot be sent directly to Execution.

## Recovery

Pending candidates are invalidated on restart unless explicitly durable and still current.

## Performance

O(1) plus bounded structural queries per permit.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Every candidate is complete with Entry/SL/TP1/TP2/TP3 or explicitly rejected.

# 16. Risk Management Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Risk/FTS_RiskManagementEngine.mqh; Core/FTS_RiskDecisionApprovedPlanAdapter.mqh; Core/FTS_ApprovedTradePlan.mqh |
| Purpose | Exercise final structural and capital-risk authority before any broker execution request exists. |
| Owned data | Risk config, account/broker/exposure snapshots, budgets, decisions/history, rejection records, approved plans and statistics. |
| Inputs | Validated Entry candidate, account/equity/free margin, symbol constraints, Portfolio/Recovery/Lifecycle/Health authority. |
| Outputs | SFTSRiskDecision and immutable SFTSApprovedTradePlan. |
| Dependencies | Entry adapter, Runtime Context, Portfolio state, broker/account APIs and Approved Plan builder/validator. |

## Responsibilities

- Validate account and broker state.
- Calculate risk budget and position size.
- Evaluate margin, loss limits and exposure.
- Apply duplicate approval and structural veto.
- Approve/reject with reasons.
- Build immutable Approved Trade Plan.

## Public API

Configure(), Initialize(), Start(), Evaluate/Assess(), GetDecision()/GetSnapshot(), diagnostics, plan adapter Build(), plan Validate()/VerifyFingerprint(), Stop(), Shutdown().

## Lifecycle

Risk request -> Data collection -> Budget/sizing -> Validation -> Approved/Rejected -> Plan committed/consumed/invalidated.

## State Machine

Idle -> Evaluating -> Approved or Rejected -> Historical.

## Events Published

Risk approved/rejected and capital-safety diagnostics.

## Events Consumed

Entry candidate and gate states.

## Snapshot Structures

Account/broker/exposure state, budget, size, margin/loss checks, rejection list, decision and plan fingerprint.

## Algorithms

Risk-money calculation, stop-distance monetary conversion, volume-step normalization, margin estimation, loss/exposure limits and deterministic veto precedence.

## Validation

Positive equity/risk budget, valid tick value/size, volume min/max/step, margin sufficiency, R:R, plan identity and no duplicate approval.

## Failure Modes

Any uncertainty or structural violation rejects; no fallback sizing bypass.

## Recovery

Approved but unconsumed plans are reconciled through persistence/execution integrity; stale plans are invalidated.

## Performance

O(1) account/symbol calculations per candidate.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Execution cannot accept an Entry candidate; it accepts only a verified Approved Trade Plan-derived request.

# 17. Trade Execution Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Execution/FTS_TradeExecutionEngine.mqh; Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh; Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh; Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh; Core/FTS_ExecutionPlanIntegrity.mqh |
| Purpose | Be the sole broker-order authority and execute a verified risk-approved plan atomically and auditably. |
| Owned data | Execution config, broker constraints, requests/intents, validation/check results, submission attempts, outcomes, history, statistics and consumption receipts. |
| Inputs | Verified Approved Trade Plan, current tick, broker symbol properties and open gate authority. |
| Outputs | Execution result with request/order/deal/position IDs and lifecycle registration payload. |
| Dependencies | Risk/Approved Plan, Runtime Context, broker APIs, integrity and ownership coordinators. |

## Responsibilities

- Adapt plan to execution request/intent.
- Resolve broker filling and submission mode.
- Normalize volume/prices/stops.
- OrderCheck before OrderSend.
- Map trade-server result.
- Prevent duplicate consumption.
- Publish execution provenance for lifecycle registration.

## Public API

Configure(), Initialize(), Start(), BuildExecutionRequest(), BuildExecutionIntent(), Check/Execute/Submit(), ProcessTradeTransaction(), GetLatestResult()/Snapshot()/Statistics(), Stop(), Shutdown().

## Lifecycle

Plan available -> Request built -> Intent normalized -> Checked -> Submitted -> Accepted/Rejected/Partial/Pending -> Finalized -> Consumed.

## State Machine

Idle -> Preparing -> Checking -> Submitting -> Awaiting Transaction -> Completed/Failed/Retryable.

## Events Published

Execution submitted/accepted/rejected/filled and transaction events.

## Events Consumed

Risk-approved plan and broker trade transactions.

## Snapshot Structures

Plan/request/intent IDs, normalized geometry, retcodes, tickets, fill and error.

## Algorithms

Broker property resolution, directional price validation, stop/freeze checks, OrderCheck/OrderSend, retry classification and transaction matching.

## Validation

All gates open, plan fingerprint valid, not consumed, current symbol, volume/price normalized, trade permission, filling mode and stop constraints.

## Failure Modes

No silent retry; typed failure/retry policy; uncertain partial commit is handed to Recovery/Lifecycle.

## Recovery

Persistent handoff records unresolved submissions and reconciles broker orders/deals/positions after restart.

## Performance

O(1) per execution; broker network latency dominates; never called per tick without an approved plan.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Only this engine invokes broker order APIs, and every call is traceable to a unique approved plan.

# 18. Position Management Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Position/FTS_PositionManagementEngine.mqh; Core/FTS_BreakEvenStateBindingCoordinator.mqh; Core/FTS_TrailingStopStateBindingCoordinator.mqh; Core/FTS_PartialCloseTransactionBindingCoordinator.mqh; Core/FTS_FinalClosureIntegrationCoordinator.mqh |
| Purpose | Safely manage live FTS positions after entry while preserving broker and lifecycle provenance. |
| Owned data | Managed-position registry, broker snapshots, action intents/requests/results, retry state, history, management snapshot and statistics. |
| Inputs | Broker positions/ticks, Approved Plan/lifecycle state, management configuration and trade transactions. |
| Outputs | SL modifications, partial/full closes, state-binding receipts and lifecycle updates. |
| Dependencies | Execution/broker APIs, Trade Lifecycle, Portfolio/Recovery gates and binding coordinators. |

## Responsibilities

- Discover/register managed positions.
- Evaluate break-even, trailing and partial-exit rules.
- Prepare/check/execute position actions.
- Bind confirmed transactions to state.
- Archive outcomes and final closure.

## Public API

Configure(), Initialize(), Start(), Register/AdoptPosition(), ProcessTick()/Manage(), ProcessTradeTransaction(), query/copy managed positions/actions, GetSnapshot()/Statistics(), Stop(), Shutdown().

## Lifecycle

Registered -> Active -> BreakEvenEligible/Applied -> Trailing -> PartialExit(s) -> Closing -> Closed/Recovered/Failed.

## State Machine

Engine lifecycle plus per-position and per-action state machines.

## Events Published

Position action requested/confirmed/rejected, partial close, protection improved and final closure.

## Events Consumed

Execution/lifecycle registration, ticks and trade transactions.

## Snapshot Structures

Position identity, direction, volume, entry/SL/TP, management flags, action history and broker mapping.

## Algorithms

Threshold evaluation, protection-only stop movement, volume normalization, action deduplication, retry and transaction confirmation.

## Validation

Never worsen stop protection unless explicitly emergency-authorized; respect freeze/stops level; partial volume valid; position identity exact.

## Failure Modes

Action failure does not corrupt managed state; unresolved transaction is routed to Recovery.

## Recovery

Adopt existing strategy positions and reconstruct management state from plan/lifecycle/broker history.

## Performance

O(active strategy positions) per tick; no historical scan in hot path.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Management-only startup keeps this engine active while new Entry/Execution remain disabled.

# 19. Trade Lifecycle Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Lifecycle/FTS_TradeLifecycleEngine.mqh; Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh; Core/FTS_PositionRegistrationIntegrationCoordinator.mqh; Core/FTS_TradeTransactionAuthoritativeRouter.mqh; Core/FTS_TradePlanPersistence.mqh |
| Purpose | Maintain the authoritative durable lifecycle of every plan, order, deal and position. |
| Owned data | Lifecycle registry, records, transaction journal, order/deal/position mappings, persistence/checkpoints, snapshot and statistics. |
| Inputs | Approved plans, execution results, MqlTradeTransaction, position actions and broker/history reconciliation. |
| Outputs | Lifecycle records, operational snapshot, persistence receipts and recovery handoff. |
| Dependencies | Execution, Position, persistence foundation, transaction router, logger/error/performance. |

## Responsibilities

- Register execution/position provenance.
- Route trade transactions authoritatively.
- Track lifecycle transitions and partial commits.
- Checkpoint/persist plans and records.
- Publish operational snapshots for gates and Recovery.

## Public API

Configure(), Initialize(), Start(), Register..., ProcessTradeTransaction(), GetSnapshot()/GetHealth(), checkpoint/flush, query/copy records, Stop(), Shutdown().

## Lifecycle

PlanApproved -> ExecutionRequested -> Order/Deal/PositionRegistered -> Active -> Modified/PartiallyClosed -> Closed -> Archived/Reconciled.

## State Machine

Engine running/synchronized/operational plus per-trade lifecycle states.

## Events Published

Lifecycle registered/transitioned/checkpointed/reconciliation-required events.

## Events Consumed

Execution and position transaction flows.

## Snapshot Structures

Configured/initialized/running/operational, analytics synchronized, reconciliation/capital warning, record counts, generation/fingerprint.

## Algorithms

Ticket/identifier mapping, idempotent transaction processing, monotonic state transitions, checkpoint commit and snapshot throttling.

## Validation

No orphan transaction, no backwards terminal transition, exact plan/position identity, durable commit symmetry and snapshot currency.

## Failure Modes

Uncertain/partial commit sets reconciliation required and closes Lifecycle/Trading authority.

## Recovery

Primary source for expected state; rebuilt/reconciled against broker and durable storage.

## Performance

O(1) or bounded registry lookup per transaction; snapshot reads are throttled and cached by Integration.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Every live FTS position is represented by one authoritative lifecycle record.

# 20. Portfolio Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Portfolio/FTS_PortfolioEngine.mqh; Core/FTS_PortfolioGateCommitCoordinator.mqh |
| Purpose | Protect the account and aggregate strategy portfolio independently of individual trade quality. |
| Owned data | Portfolio registry, account/exposure/margin states, limit evaluations, snapshot, health and statistics. |
| Inputs | AccountInfo, broker positions, strategy/lifecycle records and portfolio configuration. |
| Outputs | Portfolio refresh result, snapshot, limit findings, primary veto reason and gate commit. |
| Dependencies | Runtime Context, Position/Lifecycle/Recovery records and account APIs. |

## Responsibilities

- Refresh account state.
- Aggregate symbol/direction/gross/net exposure.
- Evaluate margin usage, free margin, drawdown and concentration.
- Issue warnings, breaches and vetoes.
- Commit Portfolio Gate authority.

## Public API

Configure(), Initialize(), Start(), Refresh(), injected refresh/testing APIs, GetSnapshot()/GetHealth(), copy positions/exposures/findings, statistics, Stop(), Shutdown().

## Lifecycle

Configured -> Running -> Refreshing -> Healthy/Warning/Vetoed/ReconciliationRequired -> Stopped.

## State Machine

Account, exposure, limit coordinator and engine states.

## Events Published

Portfolio warning/breach/veto/recovered diagnostics.

## Events Consumed

Timer, startup and position/lifecycle changes.

## Snapshot Structures

Balance/equity/margin/free margin/margin level/drawdown, gross/net exposure, concentration, evaluations and vetoes.

## Algorithms

Account snapshot, exposure aggregation, percentage calculations, threshold precedence and primary-reason attribution.

## Validation

Finite account values, consistent position totals, threshold ordering and complete refresh components.

## Failure Modes

Capital-safety veto blocks new Entries/Execution; management-only startup may remain active.

## Recovery

Refresh from broker and reconciled lifecycle; do not restore unsafe cached account values.

## Performance

O(open positions + configured limits) per refresh, timer/startup only.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Portfolio veto attribution names the exact source and observed/warning/limit values.

# 21. Recovery Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Recovery/FTS_RecoveryEngine.mqh; Core/FTS_RecoveryReconciliationCoordinator.mqh; Core/FTS_RestartRecoveryReconciliation.mqh; Core/FTS_RecoveryGateCommitCoordinator.mqh; Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh; Core/FTS_RecoveryHandoffRegistrationAdapter.mqh; Core/FTS_OrphanTransactionHandlingCoordinator.mqh |
| Purpose | Reconcile broker truth, durable repository truth and expected lifecycle state after startup, partial commit or runtime inconsistency. |
| Owned data | Broker/expected registries, recovery items, decisions, findings, reconstruction/execution records, snapshot, health and statistics. |
| Inputs | Broker positions/orders/deals/history, lifecycle/persistence expected state and recovery policy. |
| Outputs | Recovery run result, reconstructed records, safety findings and Recovery Gate commit. |
| Dependencies | Runtime Context, Lifecycle, Position, Portfolio, persistence and broker history APIs. |

## Responsibilities

- Discover broker positions.
- Load expected positions.
- Map and classify matched/missing/unexpected/duplicate items.
- Build reconstruction plans.
- Execute or validate recovery actions.
- Open/close Recovery Gate.

## Public API

Configure(), Initialize(), Start(), LoadExpectedPositions(), AnalyzeCurrentState(), RecoverFromBroker(), RecoverInjected(), GetSnapshot()/Health/LatestResults(), copy registries/findings/plans, ClearRecoveryState(), Stop(), Shutdown().

## Lifecycle

Discover -> Map -> Decide -> Reconstruct -> Execute/Validate -> Safety Evaluate -> Commit Recovery Gate.

## State Machine

Idle -> Scanning -> Mapping -> Deciding -> Reconstructing -> Executing -> Completed/Warning/Failed.

## Events Published

Recovery started/completed/warning/failure/reconciliation-required events.

## Events Consumed

Startup, timer, orphan/partial transaction and lifecycle mismatch triggers.

## Snapshot Structures

Broker/expected counts, item statuses, decisions, findings, operational/gate state, cycle and fingerprint.

## Algorithms

Deterministic matching by symbol/magic/tickets/plan provenance, duplicate detection, missing-position policy and idempotent reconstruction.

## Validation

Exact account/symbol/magic, unique mapping, no destructive action without evidence, complete component outcomes.

## Failure Modes

Recovery Gate remains closed; new trading disabled; existing positions may be managed only under safe management-only policy.

## Recovery

This engine is the recovery mechanism; repeated runs are throttled and idempotent.

## Performance

O(broker positions × bounded expected records) with indexing/registries; startup/timer only.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

A clean empty account/repository is a valid completed recovery, and every non-empty mismatch is explicitly classified.

# 22. Analytics and Diagnostics

| Attribute | Specification |
| --- | --- |
| Primary files | Analytics/FTS_AnalyticsEngine.mqh; Core/FTS_InstitutionalValidationHarness.mqh; Core/FTS_StrategyTesterQualification.mqh |
| Purpose | Collect operational and trading evidence for review, certification and later research without becoming trading authority. |
| Owned data | Sample registries, calculation responses, reports, dashboard rows, snapshots, health and statistics. |
| Inputs | Lifecycle/Execution/Risk/Recovery/Portfolio outcomes and timer triggers. |
| Outputs | Reports, aggregates, diagnostics summaries, CSV records and tester qualification evidence. |
| Dependencies | Core, Lifecycle, Portfolio and Integration; no order authority. |

## Responsibilities

- Collect trade/equity/execution/risk/recovery samples.
- Calculate performance, drawdown and quality aggregates.
- Build dashboard/report rows and export text/CSV.
- Support validation/test qualification.

## Public API

Configure(), Initialize(), Start(), Add...Sample(), Calculate()/CalculatePeriod()/OnTimer(), GetLatestReport()/Snapshot()/Health(), CopyDashboardRows()/Samples(), summary/CSV and statistics methods, Stop(), Shutdown().

## Lifecycle

Configured -> Initialized -> Running -> Collecting -> Calculating -> Reporting -> Stopped.

## State Machine

Engine and calculation/report states; registries bounded.

## Events Published

Analytics calculation/report/health diagnostics.

## Events Consumed

Trade and runtime outcomes.

## Snapshot Structures

Collection health, counts, period aggregates, report generation and operational state.

## Algorithms

Bounded sample collection, period filtering, aggregate calculations and report generation.

## Validation

Finite values, chronological sample times, unique IDs and consistent outcome enums.

## Failure Modes

Analytics failure must not create trading authority; whether it is required for Health Gate must be explicit policy.

## Recovery

Rebuild from durable samples if configured; otherwise restart collection cleanly.

## Performance

O(samples in reporting window), timer/offline; no expensive calculation every tick.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

No fabricated metrics; reports state sample count and period, and Strategy Tester remains authoritative.

# 23. Optimization Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Optimization/FTS_OptimizationEngine.mqh |
| Purpose | Provide offline deterministic parameter/candidate optimization and experiment governance. |
| Owned data | Optimization config, candidates, runs, metrics, rankings, snapshots and statistics. |
| Inputs | Historical/tester outcomes and explicitly defined objective data. |
| Outputs | Ranked parameter candidates and reproducible optimization reports. |
| Dependencies | Analytics/tester data and Core; no live execution dependency. |

## Responsibilities

- Register parameter spaces and candidates.
- Evaluate objectives and constraints.
- Track runs, rankings and diagnostics.
- Remain disabled in normal live runtime.

## Public API

Configure(), Initialize(), Start/Run/Evaluate(), query/copy candidates/results, Snapshot()/Statistics(), Stop(), Shutdown().

## Lifecycle

Experiment configured -> Candidate generated -> Evaluated -> Ranked -> Archived.

## State Machine

Offline idle/running/completed/failed.

## Events Published

Optimization diagnostics only.

## Events Consumed

Tester/analytics results.

## Snapshot Structures

Experiment identity, parameters, metrics, constraints and result ranking.

## Algorithms

Deterministic search/ranking according to configured strategy; no self-modifying live policy.

## Validation

Parameter ranges, objective direction, reproducible seed and minimum sample evidence.

## Failure Modes

No live policy change; failed runs are archived with reason.

## Recovery

Resume only from explicit durable experiment state.

## Performance

Offline and potentially expensive; never in OnTick/OnTimer live path.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Runtime Integration keeps optimization disabled unless operating in an approved tester/offline mode.

# 24. Visualization and Dashboard

| Attribute | Specification |
| --- | --- |
| Primary files | Visualization/FTS_VisualizationEngine.mqh |
| Purpose | Render committed read-only system state into institutional chart objects and a concise operational dashboard. |
| Owned data | Visualization config/theme/layout, object registry, displayed IDs, refresh state and rendering statistics. |
| Inputs | Committed visualization context/snapshots supplied by Integration; chart events. |
| Outputs | MT5 chart objects and dashboard rows only. |
| Dependencies | Read-only Core/Integration visualization data and chart APIs. |

## Responsibilities

- Own all chart object creation/update/deletion.
- Render market structure, liquidity, OB, FVG, context and previous levels.
- Render Entry/SL/TP1-TP3 and risk/reward.
- Render runtime/dashboard/position lifecycle.
- Bound retention and clean legacy objects.

## Public API

Configure(), Initialize(), Start(), UpsertLabel/HorizontalLine/StructureSegment/ChartText/Rectangle/TradeLevelSegment(), RenderPart6GContext(), RenderMarketAnalysis(), RenderTradePlan(), RenderRuntimeDashboard(), RenderPositionLifecycle(), Clear..., ProcessChartEvent(), Stop(), Shutdown().

## Lifecycle

Configured -> Initialized -> Running -> Rendering/Refreshing -> Clearing -> Stopped/Shutdown.

## State Machine

Engine health plus per-object registry state and displayed candidate/analysis IDs.

## Events Published

Rendering diagnostics only.

## Events Consumed

Committed snapshots and chart changes.

## Snapshot Structures

Object records, dashboard status, displayed IDs, health and result counts.

## Algorithms

Deterministic object naming, upsert-by-logical-key, changed-object updates, geometry validation, bounded cleanup and z-order/style application.

## Validation

Finite price/time geometry, current symbol/chart, unique logical key, role-appropriate object type and no analytical mutation.

## Failure Modes

Rendering failure never authorizes or changes trading; stale/invalid contexts are cleared or marked unavailable.

## Recovery

On reattach/timeframe change, clear/rebuild owned objects from current committed context.

## Performance

O(changed objects) per render; avoid recreate-all and per-tick redraw.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Only this engine owns chart objects; dashboard values must come from authoritative snapshots, never local analysis.

# 25. System Integration Engine

| Attribute | Specification |
| --- | --- |
| Primary files | Integration/FTS_SystemIntegrationEngine.mqh and Core coordinators/adapters |
| Purpose | Compose all engines into one deterministic, fail-closed runtime and own cross-engine orchestration without stealing engine responsibilities. |
| Owned data | Integration config/state/results, engine instances, dependency/readiness audits, gate state, runtime routing statistics, latest committed pipeline/provenance and shutdown state. |
| Inputs | Root EA events, effective configuration, all engine snapshots/results and MT5 transactions. |
| Outputs | System operation results, gate state, runtime health, committed downstream plans, visualization contexts and logs. |
| Dependencies | All project modules; it is the composition root beneath Failure_To_Success.mq5. |

## Responsibilities

- Dependency injection and lifecycle order.
- Closed-bar pipeline orchestration.
- Tick/timer/transaction/chart routing.
- Snapshot/adaptor/coordinator handoffs.
- Recovery/Portfolio/Lifecycle/Health/Trading gates.
- Management-only startup.
- Rollback and shutdown.
- Diagnostics and visualization context assembly.

## Public API

Configure(), Initialize(), Start(), ProcessTick(), ProcessTimer(), ProcessTradeTransaction(), ProcessChartEvent(), Stop(), Shutdown(), GetHealth()/Statistics()/Diagnostics(), gate/status accessors, visualization render methods and final validation.

## Lifecycle

Configure -> Initialize dependencies in order -> Start core/engines -> startup Portfolio/Recovery/Lifecycle commit -> synchronize foundational gates -> runtime -> Stop -> reverse-order Shutdown.

## State Machine

Unconfigured -> Configured -> Initializing -> Initialized -> Starting -> Running/ManagementOnly/Degraded -> Stopping -> Stopped -> Shutdown/Failed.

## Events Published

System lifecycle, gate, health, closed-bar, confirmation/entry/risk/execution and diagnostics events/logs.

## Events Consumed

All MT5 root events and engine outcomes.

## Snapshot Structures

Integration health/statistics, readiness, route audit, closed-bar result, downstream audit, diagnostics and gate commits.

## Algorithms

Dependency order, reentrancy guards, new-bar scheduling, transactional closed-bar stages, adapters, gate conjunction, cache/throttle policy, rollback and idempotent shutdown.

## Validation

No stage consumes uncommitted/stale upstream state; no new trading unless every required gate opens; no double processing of same cycle/transaction.

## Failure Modes

Close affected gates, record typed failure, preserve existing-position safety when allowed, rollback partial startup and never leave broker order ambiguity unhanded.

## Recovery

Coordinates startup/runtime Recovery and persistent handoff; can enter management-only mode under selected Portfolio veto.

## Performance

Tick path O(active positions) plus O(1) guards; full analysis at closed bar; timer tasks throttled.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

One compile-clean integration file, deterministic startup/shutdown, no duplicate ownership, no false routing failures for no-op events.

# 26. Failure_To_Success.mq5 Root Expert Advisor

| Attribute | Specification |
| --- | --- |
| Primary files | Failure_To_Success.mq5 |
| Purpose | Expose the MT5 Expert Advisor event surface and delegate every substantive responsibility to System Integration. |
| Owned data | Root inputs, Integration instance, timer/reentrancy/shutdown counters and minimal root status. |
| Inputs | MT5 lifecycle/events and user parameters. |
| Outputs | Delegated operation calls and concise root logs. |
| Dependencies | System Integration, institutional validation harness and strategy tester qualification. |

## Responsibilities

- Declare user inputs and build root configuration.
- Own CFTSSystemIntegrationEngine instance.
- Route OnInit, OnTick, OnTimer, OnTradeTransaction, OnChartEvent and OnDeinit.
- Start/kill timer.
- Perform root-level rollback and cleanup.
- Expose tester qualification hooks where defined.

## Public API

MT5 event handlers only; no public project API.

## Lifecycle

OnInit constructs/configures/initializes/starts; events route while running; OnDeinit closes gates, stops timer, flushes/checkpoints and shuts down.

## State Machine

Detached -> Initializing -> Active -> Deinitializing -> Detached.

## Events Published

No domain events directly except through Integration.

## Events Consumed

MT5 client-terminal events.

## Snapshot Structures

Root cleanup/runtime counters for diagnostics.

## Algorithms

Thin delegation with reentrancy, error checking and idempotent cleanup.

## Validation

Do not run events when Integration is not running; do not leak timer/objects/handles on failed OnInit.

## Failure Modes

Return INIT_FAILED and execute partial-initialization rollback; never continue trading with incomplete startup.

## Recovery

Reattachment invokes normal Integration recovery flow.

## Performance

O(1) delegation overhead.

## Testing

Lifecycle, validation, negative-path, idempotency, snapshot-currency, failure-injection and integration tests are required.

## Acceptance Criteria

Contains no market-analysis, risk-sizing or broker-order logic.

# Smart Money Concepts Production Specification

| Concept | Production definition | Owner | Validation | Output |
| --- | --- | --- | --- | --- |
| Internal Structure | Shorter-horizon pivot and leg hierarchy maintained independently of swing structure. Used for early transition, internal BOS/CHoCH and execution refinement. | Market Structure Engine | Confirmed closed bars; bounded pivot window; ownership INTERNAL. | Internal state, pivots and break events. |
| Swing Structure | Higher-order pivot hierarchy representing major dealing-range structure. | Market Structure Engine | Confirmed swing pivots and close-confirmed breaks; ownership SWING. | Swing state, pivots, protected levels and break events. |
| HH | Confirmed high above the previous comparable high in the same ownership hierarchy. | Market Structure Engine | Chronological pivot comparison with tolerance and validity. | Bullish continuation evidence. |
| HL | Confirmed low above the previous comparable low. | Market Structure Engine | Alternating pivot sequence and price relationship. | Bullish structure/protected low evidence. |
| LH | Confirmed high below the previous comparable high. | Market Structure Engine | Alternating pivot sequence and price relationship. | Bearish structure/protected high evidence. |
| LL | Confirmed low below the previous comparable low. | Market Structure Engine | Chronological pivot comparison. | Bearish continuation evidence. |
| BOS | Continuation break of a valid structural pivot in the prevailing direction. | Market Structure Engine | Close-confirmed break after pivot; direction and ownership consistent. | Committed break event with pivot/break geometry. |
| CHoCH | Change-of-character break against the current structural state, indicating potential transition. | Market Structure Engine | Opposing close-confirmed break of protected/structural pivot. | Transition event; confirmation evidence, not automatic trade. |
| Equal High | Cluster of highs within configured price tolerance representing buy-side liquidity. | Liquidity Engine | Minimum members, tolerance, chronological ordering, active lifecycle. | EQH/buy-side pool. |
| Equal Low | Cluster of lows within tolerance representing sell-side liquidity. | Liquidity Engine | Minimum members, tolerance, chronological ordering. | EQL/sell-side pool. |
| Liquidity Sweep | Price penetrates a pool/level and rejects/reclaims according to configured close/wick rules. | Liquidity Engine | Event bar after pool creation; valid penetration and rejection. | Directional sweep/grab/reclaim evidence. |
| Strong High | High considered structurally protected because price displaced lower and/or confirmed bearish structure from it. | Market Structure with Liquidity context | Current committed structure provenance. | Resistance/liquidity context. |
| Weak High | High likely to be targeted because bullish structure suggests buy-side liquidity remains vulnerable. | Market Structure with Liquidity context | Direction and protected-level model. | Target/context evidence. |
| Strong Low | Low protected by bullish displacement/structure. | Market Structure with Liquidity context | Current committed structure provenance. | Support/liquidity context. |
| Weak Low | Low likely to be targeted under bearish structure. | Market Structure with Liquidity context | Direction and protected-level model. | Target/context evidence. |
| Order Block | Causal bullish/bearish candle zone associated with valid displacement and structural break. | Order Block Engine | Causal ordering, zone geometry, upstream structure/liquidity commit and lifecycle. | Active/mitigated/consumed/invalidated OB evidence. |
| Fair Value Gap | Three-candle imbalance zone where directional displacement leaves non-overlap. | FVG Engine | Completed bars, minimum size and valid origin geometry. | Active/partial/filled/invalidated FVG evidence. |
| Premium | Upper portion of a valid dealing range; generally favorable context for sells, not a standalone signal. | Market Context Engine | Valid high/low range and current price. | Context classification and zone. |
| Discount | Lower portion of a valid dealing range; generally favorable context for buys. | Market Context Engine | Valid high/low range and current price. | Context classification and zone. |
| Equilibrium | Mid-range zone separating premium and discount. | Market Context Engine | Valid range midpoint and configured band. | Neutral/context zone. |
| Multi-Timeframe Levels | As-of structure, liquidity, previous D/W/M levels and evidence from registered timeframes. | Timeframe/Previous Levels/Confirmation | No target bar after committed reference; required/optional policy. | Alignment, confluence and rejection evidence. |
| Confluence | Weighted, directionally coherent combination of independent committed evidence. | Confirmation Engine | Current evidence, mandatory components, no hard veto. | Score, confidence and actionability. |
| Trade Decision | BUY, SELL or NO TRADE based on Confirmation plus Entry and Risk contracts. | Confirmation, Entry, Risk | Actionable confirmation permit; complete candidate; risk approval and all gates. | Approved immutable plan or explicit rejection. |

# Trade Decision Scoring and Rejection Model

Confirmation normalizes each component into direction, strength, freshness, provenance and validity. Weighted scores are accumulated independently for BUY and SELL. Mandatory evidence and vetoes are evaluated before a result is actionable. A high numeric score cannot override stale evidence, conflicting required structure, invalid reference currency, missing required timeframe or a safety gate.

```mermaid
flowchart TD
    E[Committed Evidence] --> V{All required evidence valid and current?}
    V -- No --> N[NO TRADE / rejection reasons]
    V -- Yes --> B[Build BUY component scores]
    V -- Yes --> S[Build SELL component scores]
    B --> M{Mandatory BUY components pass?}
    S --> K{Mandatory SELL components pass?}
    M -- No --> N
    K -- No --> N
    M -- Yes --> T{BUY score >= threshold and dominates?}
    K -- Yes --> U{SELL score >= threshold and dominates?}
    T -- Yes --> BUY[Commit BUY confirmation]
    U -- Yes --> SELL[Commit SELL confirmation]
    T -- No --> N
    U -- No --> N
    BUY --> P[Reserve Entry permit]
    SELL --> P
```

# Safety Gates and Authorities

| Gate | Owner | Open condition | Close condition |
| --- | --- | --- | --- |
| Recovery Gate | Recovery Engine + RecoveryGateCommitCoordinator | Current reconciliation completed and safe. | Missing/unexpected/duplicate/uncertain state. |
| Portfolio Gate | Portfolio Engine + PortfolioGateCommitCoordinator | Account/exposure/safety/health evaluation completed without new-trade veto. | Margin, free margin, drawdown, concentration, exposure or reconciliation breach. |
| Lifecycle Gate | Trade Lifecycle + LifecycleGateCommitCoordinator | Startup commit valid and runtime lifecycle operational/current. | Reconciliation required, unsafe snapshot, stopped/unhealthy engine or hard-stale cache. |
| Health Gate | RuntimeHealthGateCommitCoordinator | Required engines configured, initialized, running, synchronized/operational as policy requires. | Required unhealthy/dependency failure. |
| Market Analysis Gate | ClosedBarRuntime/MarketAnalysisRouting + committed Confirmation | Required closed-bar stages committed for current reference. | Stage pending/failed/stale/no actionable confirmation. |
| Entry Gate | Entry Engine + scheduler permit | Valid current candidate and unexpired one-time permit. | Rejected/expired/consumed candidate. |
| Risk Gate | Risk Engine | Risk authority operational and current decision path available. | Risk veto/unhealthy/stale account or broker state. |
| Execution Gate | Execution Engine | Execution operational, broker constraints and permissions valid. | Broker restriction, invalid plan/intent or unavailable execution. |
| Trading Gate | TradingAuthorityGateCommitCoordinator | Conjunction of all required gate commits and current plan authority. | Any constituent closes. |

Startup success and Trading Gate success are intentionally different. The runtime may start safely with Recovery, Portfolio, Lifecycle and Health open while Trading remains closed pending the first committed market-analysis/confirmation cycle.

# Startup, Rollback, Shutdown and Management-Only Operation

```mermaid
sequenceDiagram
    participant Root
    participant Integration
    participant Core
    participant Engines
    participant Safety as Portfolio/Recovery/Lifecycle
    Root->>Integration: Configure
    Integration->>Core: configure core services
    Integration->>Engines: configure in dependency order
    Root->>Integration: Initialize
    Integration->>Core: initialize/start Event Bus and Runtime Context
    Integration->>Engines: initialize engines
    Root->>Integration: Start
    Integration->>Engines: start runtime engines
    Integration->>Safety: startup portfolio refresh and recovery
    Safety-->>Integration: committed gate evidence
    Integration->>Safety: lifecycle startup snapshot commit/adoption
    Integration-->>Root: Running pending trading or Management-only
    Note over Root,Integration: Any failure triggers reverse-order partial rollback
    Root->>Integration: Stop / Shutdown on OnDeinit
    Integration->>Safety: close gates, flush persistence, checkpoint lifecycle
    Integration->>Engines: stop and shutdown reverse order
    Integration-->>Root: cleanup complete
```

| Mode | Active capabilities | Disabled capabilities | Entry condition |
| --- | --- | --- | --- |
| Full runtime pending | Analysis, position management, lifecycle, portfolio, recovery, analytics, visualization. | New trading until all gates/current confirmation. | Foundational startup gates open. |
| Trading ready | All capabilities. | None beyond normal strategy filters. | All gates open and current committed analysis. |
| Management-only | Existing-position management, lifecycle, portfolio, recovery, diagnostics, visualization. | New Entry and Execution. | Selected capital-safety veto with safe existing-position controls. |
| Fail-closed stopped | Cleanup/recovery diagnostics only. | All trading and runtime processing. | Critical dependency/startup/recovery failure. |

# Visualization and Dashboard Implementation

| Rendered element | Authoritative source | Geometry / update rule |
| --- | --- | --- |
| HH/HL/LH/LL | Market Structure snapshot | Labels anchored at confirmed pivot time/price; bounded recent history. |
| BOS/CHoCH | Structure break events | Finite segment from broken pivot time to confirming break time; label centered; no infinite ray. |
| Liquidity/EQH/EQL | Liquidity snapshot | Horizontal level/finite zone with lifecycle style; clear invalidated/expired items. |
| Order Blocks | OB snapshot | Rectangle from origin time through configured extension/current validity; opacity and lifecycle style. |
| FVG | FVG snapshot | Rectangle with active/partial/filled/invalidated styling. |
| Premium/Discount/Equilibrium | Market Context snapshot | Range-based rectangles/bands only when valid current dealing range exists. |
| Previous D/W/M levels | PreviousPeriodLevels snapshot | Horizontal levels from completed periods. |
| Entry/SL/TP1-TP3 | Entry/Risk/Approved Plan/Position snapshot | Finite trade-level segments and labels; geometry validated; no guessed values. |
| Risk/reward box | Approved plan | Between entry/SL and targets; updated on plan/position change. |
| Dashboard | Integration runtime status and engine snapshots | Screen-coordinate labels/rectangles; update changed rows only. |

Required dashboard rows include runtime state, all gate states, Entries/Execution enabled, Direction, confidence/score, Entry, SL, TP1, TP2, TP3, volume, risk percentage, R-multiple, position/lifecycle, Portfolio and Recovery. Missing values are displayed as unavailable and traced back to the producer.

# Testing and Certification Implementation

| Test layer | Scope | Target |
| --- | --- | --- |
| Value-object/unit tests | Reset, Validate, fingerprints, time ordering, enum/state transitions. | Every public structure and deterministic helper. |
| Engine lifecycle tests | Configure/Initialize/Start/Stop/Shutdown and illegal transitions. | Every engine. |
| Algorithm tests | Known bars/evidence produce expected pivots, breaks, pools, zones, scores and decisions. | Analysis and decision engines. |
| Negative/failure tests | Stale/future data, missing dependency, invalid geometry, broker constraints, cache expiry, publication failure. | All critical paths. |
| Integration tests | Initialization order, fail-closed startup, clean recovery, existing-position recovery, management-only startup, end-to-end pipeline. | System Integration and root EA. |
| Strategy Tester | Tick model, timers, trade transactions, visualization, broker/account mode and multi-timeframe history. | Complete EA. |
| Regression tests | Golden fingerprints/log contracts, compile, API and deterministic outcomes. | Every accepted release candidate. |
| Backtest | Multi-symbol/timeframe/regime historical behavior. | No optimization on test data. |
| Walk-forward | Parameter and rule stability across rolling train/test windows. | Approved robustness thresholds. |
| Monte Carlo | Trade sequence, spread/slippage/latency and parameter perturbation. | Tail-risk thresholds. |
| Forward test | Demo/controlled small capital with monitoring and restart tests. | Operational stability and broker compatibility. |
| Production validation | Runbook, incident response, rollback, version/config hashes and sign-off. | Release certification board/user approval. |

# Performance Requirements by Runtime Route

| Route | Allowed complexity | Prohibited behavior |
| --- | --- | --- |
| OnTick | O(active FTS positions) plus O(1) guards/state checks. | Full historical analysis, multi-timeframe warm-up, verbose repeated logs. |
| New closed bar | O(bounded lookback + active structures/zones + timeframe contexts). | Unbounded registry growth or duplicate cycle processing. |
| OnTimer | Throttled Portfolio/Recovery/Health/Analytics and cache refresh. | Repeated snapshot calls inside producer throttle windows. |
| OnTradeTransaction | O(1) or bounded registry/ticket lookup. | History-wide scan for every transaction. |
| OnChartEvent | O(1) configuration/refresh routing. | Analytical ownership or broker actions. |
| Visualization refresh | O(changed/visible objects). | Delete/recreate all objects every tick. |
| Startup warm-up | O(configured contexts × bounded history). | Silent indefinite wait or unbounded memory. |

# Failure Taxonomy and Required Response

| Failure class | Examples | Required response |
| --- | --- | --- |
| Expected no-op | Tick without new bar, no position action due. | Return success/no-action; do not increment failure counters. |
| Pending synchronization | History loading, first closed-bar analysis, optional context pending. | Remain running with relevant trading gates closed; retry by policy. |
| Degraded optional | Optional analytics/timeframe unavailable. | Log warning; no false authority; continue if policy permits. |
| Safety veto | Portfolio margin limit, Risk rejection, Recovery mismatch. | Block new trading; management-only where explicitly safe. |
| Transactional stage failure | Structure/OB event publication or commit failure. | Rollback stage/cycle; downstream pending; record error. |
| Broker rejection | Invalid stops/filling/permission or server retcode. | Map typed result; no blind retry; lifecycle/recovery handoff if ambiguous. |
| Critical dependency failure | Runtime Context/Event Bus/required engine unhealthy. | Close gates, stop/rollback as required. |
| Partial commit/orphan | Order/deal/position uncertain after interruption. | Set reconciliation required and invoke Recovery. |
| Rendering failure | Object creation/geometry problem. | Log/clear affected rendering; trading state unchanged. |

# Current Known Issues and Required Owners

| Issue | Owner | Required resolution |
| --- | --- | --- |
| Lifecycle cache candidate validation | Integration | Compile/install Part 8C.8.6.1 candidate; verify `[BUILD 8C.8.6.1]`; confirm no throttle-driven gate collapse. |
| Event Bus startup ordering | Integration/Event Bus | Bus must be running before initial committed Structure/Liquidity/OB publications. |
| No-op routing classification | Integration/root | Tick/timer no-action must be success, not routing failure. |
| Analytics lifecycle inconsistency | Analytics/Integration | Prevent configured=false with initialized/running=true; define optional/required health policy. |
| Duplicate source variants | Repository control | Inventory paths/hashes; archive obsolete variants outside active includes. |
| Confirmation timestamp-domain activation | Confirmation/Integration | Verify active file compares bar-open identity to committed reference and old error text is absent. |
| All-timeframe availability policy | Timeframe/Confirmation/Config | Decide required vs optional contexts relative to execution timeframe and broker history. |
| Visualization data mapping | Integration/Visualization | Supply authoritative Direction, Volume, Risk %, R, TP2/TP3 and complete market-analysis context. |
| BOS/CHoCH geometry | Structure/Visualization | Ensure event payload includes pivot/break times and renderer uses finite segments. |
| Phase/header drift | Repository documentation | Normalize Phase 26/27 labels after consolidation. |

# Repository Change-Control Rules

- Before modifying any production file, audit the entire authoritative repository: include graph, ownership, public APIs, lifecycle, events, snapshots, integration points, safety and compile impact.
- Obtain or confirm the current authoritative file; never patch an older generated copy silently.
- Name every upstream/downstream dependency affected by the change.
- Keep changes within the responsible owner; propose, do not silently add, cross-cutting features.
- Present design and safety review before implementation.
- Deliver complete files and compile/test acceptance evidence.
- Use build markers for transitional candidates and remove them during final consolidation.
- Update both production documents when a public contract, gate, lifecycle, persistence format or architectural decision changes.

# Final Production Acceptance Matrix

| Area | Minimum acceptance evidence |
| --- | --- |
| Architecture | No duplicate responsibility; include graph and ownership review approved. |
| Compilation | Root EA 0 errors, 0 warnings on supported MetaEditor build. |
| Lifecycle | All engines legal transitions; partial startup rollback and idempotent shutdown. |
| Market analysis | Closed-bar non-repainting outputs and current provenance across all stages. |
| Decision | BUY/SELL/NO TRADE deterministic with reasons and complete candidate geometry. |
| Risk/Portfolio | All veto scenarios and position sizing validated against account/symbol properties. |
| Execution | OrderCheck/OrderSend, transaction routing and duplicate-consumption tests pass. |
| Position/Lifecycle | Break-even/trailing/partial/final closure and provenance tests pass. |
| Recovery | Clean, existing, missing, unexpected, duplicate, orphan and partial-commit scenarios pass. |
| Visualization | Correct geometry/data, bounded object count, timeframe/symbol change and cleanup. |
| Performance | Route latency and memory/object growth within approved thresholds. |
| Empirical | Tester, backtest, walk-forward, Monte Carlo, regression and forward test approved. |
| Operations | Version/config hashes, deployment/rollback/runbook and monitoring ready. |


# Appendix A — Code-Derived Repository Contract Index

This appendix is generated from the reviewed authoritative repository and records the principal include relationships, classes, structures, enumerations and callable method names. It is a maintenance index, not a substitute for source review.

## `Analytics/FTS_AnalyticsEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSAnalyticsEngine`
- `CFTSAnalyticsEquitySampleRegistry`
- `CFTSAnalyticsExecutionSampleRegistry`
- `CFTSAnalyticsOperationalCalculator`
- `CFTSAnalyticsPerformanceCalculator`
- `CFTSAnalyticsRecoverySampleRegistry`
- `CFTSAnalyticsReportingCoordinator`
- `CFTSAnalyticsRiskSampleRegistry`
- `CFTSAnalyticsSampleCollector`
- `CFTSAnalyticsTradeSampleRegistry`

**Structures**

- `SFTSAnalyticsCalculationRequest`
- `SFTSAnalyticsCalculationResponse`
- `SFTSAnalyticsCollectionHealth`
- `SFTSAnalyticsCollectionStatistics`
- `SFTSAnalyticsConfig`
- `SFTSAnalyticsDashboardRow`
- `SFTSAnalyticsDrawdownAggregate`
- `SFTSAnalyticsEngineHealth`
- `SFTSAnalyticsEngineStatistics`
- `SFTSAnalyticsEquitySample`
- `SFTSAnalyticsExecutionAggregate`
- `SFTSAnalyticsExecutionSample`
- `SFTSAnalyticsHealth`
- `SFTSAnalyticsOperationalCalculationResult`
- `SFTSAnalyticsOperationalCalculatorStatistics`
- `SFTSAnalyticsPerformanceAggregate`
- `SFTSAnalyticsPerformanceCalculationResult`
- `SFTSAnalyticsPerformanceCalculatorStatistics`
- `SFTSAnalyticsPeriodWindow`
- `SFTSAnalyticsRecoveryAggregate`
- `SFTSAnalyticsRecoverySample`
- `SFTSAnalyticsRegistryOperationResult`
- `SFTSAnalyticsReport`
- `SFTSAnalyticsReportingStatistics`
- `SFTSAnalyticsRiskAggregate`
- `SFTSAnalyticsRiskSample`
- `SFTSAnalyticsSampleRegistryStatistics`
- `SFTSAnalyticsSnapshot`
- `SFTSAnalyticsTradeSample`

**Enumerations**

- `ENUM_FTS_ANALYTICS_DASHBOARD_SECTION`
- `ENUM_FTS_ANALYTICS_DIRECTION`
- `ENUM_FTS_ANALYTICS_ENGINE_STATE`
- `ENUM_FTS_ANALYTICS_EXECUTION_OUTCOME`
- `ENUM_FTS_ANALYTICS_HEALTH_STATE`
- `ENUM_FTS_ANALYTICS_METRIC_SEVERITY`
- `ENUM_FTS_ANALYTICS_PERIOD`
- `ENUM_FTS_ANALYTICS_RECOVERY_OUTCOME`
- `ENUM_FTS_ANALYTICS_REGISTRY_RESULT`
- `ENUM_FTS_ANALYTICS_REPORT_FORMAT`
- `ENUM_FTS_ANALYTICS_RESULT`
- `ENUM_FTS_ANALYTICS_SAMPLE_TYPE`
- `ENUM_FTS_ANALYTICS_SOURCE`
- `ENUM_FTS_ANALYTICS_TRADE_OUTCOME`
- `ENUM_FTS_ANALYTICS_VALUE_TYPE`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `CalculationSuccessRatePercent`, `AverageCalculationMicroseconds`, `FTSAnalyticsSafeCurrentTime`, `FTSAnalyticsSafeDivide`, `FTSAnalyticsSafePercent`
- `FTSAnalyticsIsValidPercent`, `FTSAnalyticsIsFinite`, `FTSAnalyticsEngineStateToString`, `FTSAnalyticsResultToString`, `FTSAnalyticsSourceToString`, `FTSAnalyticsPeriodToString`, `FTSAnalyticsTradeOutcomeToString`, `FTSAnalyticsHealthStateToString`
- `FTSValidateAnalyticsConfig`, `FTSValidateAnalyticsTradeSample`, `FTSValidateAnalyticsEquitySample`, `FTSValidateAnalyticsExecutionSample`, `FTSValidateAnalyticsRiskSample`, `FTSValidateAnalyticsRecoverySample`, `FTSValidateAnalyticsPerformanceAggregate`, `FTSValidateAnalyticsExecutionAggregate`
- `FTSValidateAnalyticsRiskAggregate`, `FTSValidateAnalyticsRecoveryAggregate`, `FTSValidateAnalyticsHealth`, `FTSValidateAnalyticsSnapshot`, `FTSValidateAnalyticsEngineStatistics`, `AcceptanceRatePercent`, `FTSAnalyticsRegistryResultToString`, `FTSAnalyticsSampleTypeToString`
- `FTSValidateAnalyticsRegistryOperationResult`, `FTSValidateAnalyticsSampleRegistryStatistics`, `FTSValidateAnalyticsCollectionStatistics`, `FTSValidateAnalyticsCollectionHealth`, `RecordLatency`, `FindSampleIndex`, `SourceIdentityExists`, `ResolveInsertionIndex`
- `InsertIntoArray`, `UpdateLatestTimes`, `Initialize`, `AddSample`, `AddSamples`, `CopySamples`, `GetSampleById`, `GetLatestSample`
- `GetStatistics`, `Count`, `HasSamples`, `IsInitialized`, `Clear`, `Shutdown`, `UpdateTimes`, `InsertChronologically`
- `RunIdentityExists`, `RecordAcceptedSample`, `RecordRejectedSample`, `UpdateGlobalSampleTimes`, `AddTradeSample`, `AddEquitySample`, `AddExecutionSample`, `AddRiskSample`
- `AddRecoverySample`, `CopyTradeSamples`, `CopyEquitySamples`, `CopyExecutionSamples`, `CopyRiskSamples`, `CopyRecoverySamples`, `GetLatestTradeSample`, `GetLatestEquitySample`
- `GetLatestExecutionSample`, `GetLatestRiskSample`, `GetLatestRecoverySample`, `GetHealthState`, `TradeSampleCount`, `EquitySampleCount`, `ExecutionSampleCount`, `RiskSampleCount`
- `RecoverySampleCount`, `HasAnySamples`, `FTSAnalyticsStartOfDay`, `FTSAnalyticsStartOfMonth`, `FTSAnalyticsStartOfQuarter`, `FTSAnalyticsStartOfYear`, `FTSAnalyticsStartOfWeek`, `FTSValidateAnalyticsPeriodWindow`
- `FTSResolveAnalyticsPeriodWindow`, `FTSAnalyticsTimestampInWindow`, `FTSValidateAnalyticsDrawdownAggregate`, `FTSValidateAnalyticsPerformanceCalculationResult`, `FTSValidateAnalyticsPerformanceCalculatorStatistics`, `RecordPeriod`, `BuildEmptyPerformance`, `CalculatePerformance`
- `BuildEmptyDrawdown`, `CalculateDrawdown`, `Calculate`, `CalculateCustom`, `GetLatestPerformance`, `GetLatestDrawdown`, `GetLatestResult`, `HasCalculation`
- `FTSValidateAnalyticsOperationalCalculationResult`, `FTSValidateAnalyticsOperationalCalculatorStatistics`

## `Config/FTS_Configuration.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Domain/FTS_Domain.mqh`

**Classes**

- `CFTSConfiguration`

**Structures**

- `SFTSConfigIssue`
- `SFTSConfigValidationReport`
- `SFTSCoreConfig`
- `SFTSDiagnosticsConfig`
- `SFTSExecutionPolicyConfig`
- `SFTSMarketDataConfig`
- `SFTSRiskPolicyConfig`
- `SFTSSessionConfig`
- `SFTSSignalPolicyConfig`
- `SFTSVisualizationConfig`

**Enumerations**

- `ENUM_FTS_CONFIG_ISSUE_SEVERITY`
- `ENUM_FTS_EXECUTION_MODE`
- `ENUM_FTS_PROCESSING_MODE`

**Callable method/function names observed**

- `Reset`, `Add`, `IsValid`, `TotalIssues`, `SeverityToString`, `PrintReport`, `SetDefaults`, `SessionStartMinuteOfDay`
- `SessionEndMinuteOfDay`, `KillZoneStartMinuteOfDay`, `KillZoneEndMinuteOfDay`, `IsHourValid`, `IsMinuteValid`, `IsPercentageValid`, `IsScoreValid`, `ValidateCore`
- `ValidateMarketData`, `ValidateSession`, `ValidateSignalPolicy`, `ValidateRiskPolicy`, `ValidateExecutionPolicy`, `ValidateVisualization`, `ValidateDiagnostics`, `HashString`
- `ConfigureCore`, `ConfigureMarketData`, `ConfigureSession`, `ConfigureSignalPolicy`, `ConfigureRiskPolicy`, `ConfigureExecutionPolicy`, `ConfigureVisualization`, `ConfigureDiagnostics`
- `Core`, `MarketData`, `Session`, `SignalPolicy`, `RiskPolicy`, `ExecutionPolicy`, `Visualization`, `Diagnostics`
- `Validate`, `Fingerprint`, `Summary`

## `Confirmation/FTS_ConfirmationEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`
- `Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh`
- `Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh`
- `Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh`
- `Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh`
- `Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh`
- `Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`

**Classes**

- `CFTSConfirmationDiagnosticsFacade`
- `CFTSConfirmationEngine`
- `CFTSConfirmationEvidenceCollector`
- `CFTSConfirmationLiquidityAdapter`
- `CFTSConfirmationOrderBlockAdapter`
- `CFTSConfirmationQueryFacade`
- `CFTSConfirmationScoringEngine`
- `CFTSConfirmationStructureAdapter`
- `CFTSConfirmationTimeframeAlignmentEngine`

**Structures**

- `SFTSConfirmationComponentScore`
- `SFTSConfirmationContextEvidence`
- `SFTSConfirmationDiagnosticReport`
- `SFTSConfirmationEngineConfig`
- `SFTSConfirmationEngineSnapshot`
- `SFTSConfirmationEvidenceCollectionResult`
- `SFTSConfirmationHistory`
- `SFTSConfirmationLiquidityContextEvidence`
- `SFTSConfirmationLiquidityEvidence`
- `SFTSConfirmationOrderBlockEvidence`
- `SFTSConfirmationRejection`
- `SFTSConfirmationResult`
- `SFTSConfirmationScheduledEvaluationAudit`
- `SFTSConfirmationScoreBreakdown`
- `SFTSConfirmationScoringInput`
- `SFTSConfirmationScoringOperationResult`
- `SFTSConfirmationStateResult`
- `SFTSConfirmationStatistics`
- `SFTSConfirmationStructureEvidence`
- `SFTSConfirmationTimeframeAlignment`
- `SFTSConfirmationTimeframeAlignmentResult`
- `SFTSConfirmationTimeframeEvidence`
- `SFTSConfirmationTimeframeInput`

**Enumerations**

- `ENUM_FTS_CONFIRMATION_ALIGNMENT`
- `ENUM_FTS_CONFIRMATION_COMPONENT`
- `ENUM_FTS_CONFIRMATION_CONFIDENCE`
- `ENUM_FTS_CONFIRMATION_DIRECTION`
- `ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION`
- `ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION`
- `ENUM_FTS_CONFIRMATION_REJECTION_REASON`
- `ENUM_FTS_CONFIRMATION_STATE`

**Callable method/function names observed**

- `Reset`, `FTSValidateConfirmationLiquidityContextEvidence`, `Validate`, `DirectionallyCompatible`, `IsActionable`, `IsBuy`, `IsSell`, `SetDefaults`
- `SuccessRatePercent`, `AverageScore`, `FTSConfirmationDirectionToString`, `FTSConfirmationConfidenceToString`, `FTSConfirmationAlignmentToString`, `FTSConfirmationComponentToString`, `FTSConfirmationEvidenceDirectionToString`, `FTSConfirmationRejectionReasonToString`
- `FTSConfirmationStateToString`, `FTSResolveConfirmationConfidence`, `FTSValidateConfirmationRejection`, `FTSValidateConfirmationComponentScore`, `FTSValidateConfirmationStructureEvidence`, `FTSValidateConfirmationLiquidityEvidence`, `FTSValidateConfirmationOrderBlockEvidence`, `FTSValidateConfirmationTimeframeEvidence`
- `FTSValidateConfirmationTimeframeAlignment`, `FTSValidateConfirmationScoreBreakdown`, `FTSValidateConfirmationResult`, `FTSConfirmationComponentScoreToString`, `FTSConfirmationResultToString`, `FTSCalculateConfirmationEvidenceAgeBars`, `FTSConfirmationDirectionFromMarketTrend`, `FTSConfirmationDirectionFromBreak`
- `FTSConfirmationDirectionFromOrderBlock`, `FTSConfirmationDirectionFromEvidence`, `FTSConfirmationEvidenceIsStale`, `ValidateState`, `FindLatestConfirmedBreak`, `IsExternalBreak`, `ResolveContradiction`, `Initialize`
- `Shutdown`, `BuildEvidence`, `IsInitialized`, `FindLatestConfirmedEvent`, `ResolveDirection`, `ResolveCommittedDirection`, `IsAcceptedBlock`, `FindStrongestAcceptedBlock`
- `FindNearestAcceptedBlock`, `ResolveZoneTolerance`, `IsCommittedEventTerminal`, `LifecycleStatesCompatible`, `ValidateCommittedJoin`, `IsNewerCommittedEvent`, `FindLatestCommittedEventIndex`, `BuildFromCommittedBlock`
- `BuildFromBlock`, `BuildStrongestEvidence`, `BuildNearestEvidence`, `MinimumOrderBlockScore`, `FTSValidateConfirmationTimeframeInput`, `FTSValidateConfirmationTimeframeAlignmentResult`, `FTSConfirmationTimeframeInputToString`, `FTSConfirmationTimeframeAlignmentToString`
- `FTSConfirmationTimeframeAlignmentResultToString`, `SafeCurrentTime`, `FindConfiguredTimeframeIndex`, `FindInputIndex`, `ValidateInputs`, `BuildEvidenceRecord`, `AccumulateWeights`, `ResolveDominantDirection`
- `ClassifyEvidenceRecords`, `CalculateAlignmentScore`, `ResolveAlignmentClass`, `BuildAlignment`, `BuildConfiguredAlignment`, `TimeframeCount`, `GetConfiguredTimeframe`, `Symbol`
- `ExecutionTimeframe`, `FTSValidateConfirmationScoringInput`, `FTSValidateConfirmationScoringOperationResult`, `FTSConfirmationScoringOperationResultToString`, `ClampScore`, `InitializeComponent`, `AppendRejection`, `ScoreStructure`
- `ScoreLiquidity`, `ScoreOrderBlock`, `ScoreTimeframeAlignment`, `DirectionsConflict`, `CountCrossComponentContradictions`, `ScoreContradictions`, `AccumulateDirectionalScore`, `FinalizeBreakdown`
- `ResolveFinalDecision`, `BuildSummary`, `ResolveEvidenceTime`, `Evaluate`, `Timeframe`, `NextConfirmationId`, `FTSConfirmationOrderBlockSelectionToString`, `FTSValidateConfirmationEvidenceCollectionResult`
- `FTSConfirmationEvidenceCollectionResultToString`, `ValidateDependencies`, `CopyLatestClosedBar`, `ResolveMarketPrice`, `GetCommittedStructureEvent`, `GetCommittedLiquidityEvent`, `CopyLiquidityPools`, `CopyOrderBlocks`
- `CopyCommittedOrderBlockEvents`, `ValidateTimeframeInputs`, `CollectStructure`, `CollectLiquidityContext`, `CollectLiquidity`, `CollectOrderBlockContext`, `CollectOrderBlock`, `CollectTimeframeAlignment`
- `SetOrderBlockSelection`, `Collect`, `CollectConfigured`, `OrderBlockSelection`, `RecordPerformance`, `RecordFailure`, `PublishResultEvent`, `IsDuplicateResult`
- `AssignPersistentId`, `UpdateResultStatistics`, `CommitResult`, `LatestResultIndex`, `UpdateSnapshot`, `LogResult`, `Name`

## `Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`
- `Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh`

**Classes**

- `CFTSApprovedPlanExecutionRequestAdapter`

**Structures**

- `SFTSApprovedPlanExecutionAdapterPolicy`
- `SFTSApprovedPlanExecutionAdapterResult`
- `SFTSApprovedPlanExecutionRequest`

**Enumerations**

- `ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE`
- `ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE`

**Callable method/function names observed**

- `FTSApprovedPlanExecutionAdapterStateToString`, `FTSApprovedPlanExecutionAdapterIssueToString`, `Reset`, `Validate`, `SetDefaults`, `IsBuilt`, `NextOperationId`, `NextRequestId`
- `BuildOperation`, `Reject`, `Configure`, `BeginCycle`, `BuildExecutionRequest`, `InvalidateCycle`, `IsConfigured`, `RequestBuilt`
- `BuiltPlanId`, `State`

## `Core/FTS_ApprovedTradePlan.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`

**Classes**

- `CFTSApprovedTradePlanBuilder`
- `CFTSApprovedTradePlanValidator`

**Structures**

- `SFTSApprovedTradePlan`
- `SFTSApprovedTradePlanComparison`
- `SFTSApprovedTradePlanInput`
- `SFTSApprovedTradeTarget`

**Enumerations**

- `ENUM_FTS_APPROVED_ORDER_STYLE`
- `ENUM_FTS_APPROVED_PLAN_STATE`
- `ENUM_FTS_APPROVED_TRADE_DIRECTION`

**Callable method/function names observed**

- `FTSApprovedDirectionToString`, `FTSApprovedOrderStyleToString`, `FTSApprovedPlanStateToString`, `FTSApprovedPlanTrimText`, `FTSApprovedPlanPositiveDouble`, `FTSApprovedPlanNearlyEqual`, `FTSApprovedPlanHashByte`, `FTSApprovedPlanHashString`
- `FTSApprovedPlanHashToString`, `FTSApprovedPlanDoubleText`, `Reset`, `Validate`, `HasTarget`, `TargetCount`, `IsExecutable`, `NextPlanId`
- `SafeTime`, `CalculateFingerprintInternal`, `CalculateFingerprint`, `Build`, `VerifyFingerprint`, `CompareExecutionPlan`, `FTSValidateApprovedTradePlan`

## `Core/FTS_BreakEvenStateBindingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`

**Classes**

- `CFTSBreakEvenStateBindingCoordinator`

**Structures**

- `SFTSBEBindPolicy`
- `SFTSBEBindResult`
- `SFTSBEBindingReceipt`

**Enumerations**

- `ENUM_FTS_BE_BIND_ISSUE`
- `ENUM_FTS_BE_BIND_STATE`

**Callable method/function names observed**

- `FTSBEBindStateToString`, `FTSBEBindIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsBound`, `NextOperationId`, `NextBindingId`
- `FindActionIndex`, `AppendBinding`, `BuildOperation`, `Reject`, `PartialCommit`, `ProtectionImproved`, `MarketSafe`, `Configure`
- `BeginCycle`, `BindConfirmedBreakEven`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh`
- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`

**Classes**

- `CFTSBrokerConstraintExecutionIntentAdapter`

**Structures**

- `SFTSBrokerIntentAdapterPolicy`
- `SFTSBrokerIntentAdapterResult`

**Enumerations**

- `ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE`
- `ENUM_FTS_BROKER_INTENT_ADAPTER_STATE`

**Callable method/function names observed**

- `FTSBrokerIntentAdapterStateToString`, `FTSBrokerIntentAdapterIssueToString`, `FTSBrokerIntentTrimText`, `Reset`, `SetDefaults`, `Validate`, `IsBuilt`, `NextOperationId`
- `NextIntentId`, `BuildOperation`, `Reject`, `ResolveDirection`, `ResolveSubmissionType`, `NormalizeVolumeDown`, `PriceAligned`, `ValidateStopLevel`
- `Configure`, `BeginCycle`, `BuildExecutionIntent`, `InvalidateCycle`, `IsConfigured`, `IntentBuilt`, `BuiltRequestId`, `State`

## `Core/FTS_ClosedBarCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`

**Classes**

- `CFTSClosedBarCoordinator`

**Structures**

- `SFTSClosedBarCoordinatorConfig`
- `SFTSClosedBarCoordinatorSnapshot`

**Enumerations**

- `ENUM_FTS_CLOSED_BAR_COORDINATOR_STATE`
- `ENUM_FTS_CLOSED_BAR_OBSERVATION`

**Callable method/function names observed**

- `Reset`, `SetDefaults`, `Validate`, `SafeTime`, `NextOperationId`, `ClearPending`, `BuildNoAction`, `Configure`
- `SeedCommittedBar`, `Observe`, `BeginAttempt`, `CommitSuccess`, `CommitFailure`, `CancelPending`, `Snapshot`, `IsConfigured`
- `HasPendingBar`, `IsProcessing`, `RetryDue`, `AttemptsExhausted`, `PendingBarTime`, `LastCommittedBarTime`, `LatestObservedBarTime`, `CurrentAttempt`
- `LastError`

## `Core/FTS_ClosedBarRuntimeCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`

**Classes**

- `CFTSClosedBarRuntimeCoordinator`

**Structures**

- `SFTSClosedBarCommitReceipt`
- `SFTSClosedBarEngineStageResult`
- `SFTSClosedBarIdentity`
- `SFTSClosedBarRuntimePolicy`
- `SFTSClosedBarRuntimeResult`
- `SFTSClosedBarSnapshotManifest`

**Enumerations**

- `ENUM_FTS_CLOSED_BAR_ISSUE`
- `ENUM_FTS_CLOSED_BAR_STAGE`
- `ENUM_FTS_CLOSED_BAR_STATE`

**Callable method/function names observed**

- `FTSClosedBarStateToString`, `FTSClosedBarStageToString`, `FTSClosedBarIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsCommitted`, `NextOperationId`
- `NextCycleId`, `NextSnapshotGeneration`, `NextCommitId`, `StageIndex`, `IsRequiredStage`, `PreviousRequiredStage`, `ClearActiveCycle`, `BuildOperation`
- `Reject`, `CycleTimedOut`, `Configure`, `Initialize`, `DetectPendingCycle`, `BeginPendingCycle`, `CaptureSnapshots`, `MarkStageCompleted`
- `PrepareCommit`, `CommitCycle`, `RejectCycle`, `InvalidateRuntime`, `GetPendingIdentity`, `GetSnapshotManifest`, `GetStageResult`, `GetLastCommit`
- `BindPendingStructureEventSummary`, `BindPendingLiquiditySummary`, `BindPendingContextSummary`, `BindPendingOrderBlockSummary`, `IsConfigured`, `IsInitialized`, `HasPendingCycle`, `HasCommittedCycle`
- `PendingCycleId`, `CommittedCycleId`, `CommittedSnapshotGeneration`, `LastCommittedBarTime`, `State`

## `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSConfirmationEntrySchedulingCoordinator`

**Structures**

- `SFTSCommittedConfirmationScheduleInput`
- `SFTSConfirmationEntrySchedulerConfig`
- `SFTSConfirmationSchedulePermit`
- `SFTSConfirmationUpstreamCommit`
- `SFTSEntrySchedulePermit`
- `SFTSSchedulingCycleIdentity`
- `SFTSSchedulingResult`
- `SFTSSchedulingStatistics`

**Enumerations**

- `ENUM_FTS_SCHEDULER_STATE`
- `ENUM_FTS_SCHEDULE_DECISION`
- `ENUM_FTS_SCHEDULE_PERMIT_STATE`
- `ENUM_FTS_SCHEDULE_REJECTION_REASON`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsTerminal`, `IsExpired`, `FTSBuildSchedulingCycleFingerprint`, `FTSBuildConfirmationPermitFingerprint`, `FTSBuildEntryPermitFingerprint`
- `IsOperational`, `SetFailure`, `ValidateCycleAgainstConfig`, `AppendConfirmationPermit`, `AppendEntryPermit`, `FindConfirmationPermitIndex`, `FindEntryPermitIndex`, `ConfirmationDuplicateExists`
- `EntryDuplicateExists`, `BuildResult`, `Configure`, `Initialize`, `Start`, `Stop`, `Shutdown`, `IssueConfirmationPermit`
- `ReserveConfirmationPermit`, `ConsumeConfirmationPermit`, `IssueEntryPermit`, `ReserveEntryPermit`, `ConsumeEntryPermit`, `GetConfirmationPermit`, `GetEntryPermit`, `ConfirmationPermitCount`
- `EntryPermitCount`, `State`, `IsRunning`, `Statistics`, `Describe`

## `Core/FTS_DurablePersistenceFoundation.mqh`

**Direct includes**

- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh`
- `Failure_To_Success/Core/FTS_PostExecutionRecoveryContract.mqh`

**Classes**

- `CFTSBrokerPositionSnapshotAuthority`
- `CFTSDurablePersistenceFoundation`

**Structures**

- `SFTSBrokerPositionSnapshotAuthorityConfig`

**Callable method/function names observed**

- `Reset`, `Validate`, `SelectByExecutionIdentity`, `BuildSelectedSnapshot`, `Configure`, `CaptureForExecution`, `IsConfigured`, `SaveAndVerify`
- `ConfigurePartialCommitStore`, `SavePartialCommit`, `LoadPartialCommit`, `DiscoverPartialCommits`, `CompletePartialCommit`, `Exists`

## `Core/FTS_EffectivePolicy.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSEffectivePolicyBuilder`

**Structures**

- `SFTSEffectivePolicySnapshot`

**Callable method/function names observed**

- `FTSEffectivePolicySafeCurrentTime`, `Reset`, `Validate`, `Build`

## `Core/FTS_EntryCandidateRiskAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`

**Classes**

- `CFTSEntryCandidateRiskAdapter`

**Structures**

- `SFTSEntryCandidateRiskInput`
- `SFTSEntryCandidateTarget`
- `SFTSEntryRiskAdapterPolicy`
- `SFTSEntryRiskAdapterResult`
- `SFTSRiskEvaluationRequest`
- `SFTSRiskRequestTarget`

**Enumerations**

- `ENUM_FTS_ENTRY_RISK_ADAPTER_ISSUE`
- `ENUM_FTS_ENTRY_RISK_ADAPTER_STATE`
- `ENUM_FTS_RISK_REQUEST_DIRECTION`
- `ENUM_FTS_RISK_REQUEST_ORDER_STYLE`

**Callable method/function names observed**

- `FTSEntryRiskAdapterStateToString`, `FTSEntryRiskAdapterIssueToString`, `FTSEntryRiskTrimText`, `Reset`, `Validate`, `SetDefaults`, `IsBuilt`, `NextOperationId`
- `NextRequestId`, `BuildFingerprint`, `BuildOperation`, `Reject`, `ValidateCandidate`, `Configure`, `BeginCycle`, `BuildRiskRequest`
- `InvalidateCycle`, `IsConfigured`, `RequestBuilt`, `CandidateConsumed`, `State`

## `Core/FTS_Error.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`

**Classes**

- `CFTSCircuitBreaker`
- `CFTSErrorHandler`
- `CFTSRetryManager`

**Structures**

- `SFTSCircuitBreakerConfig`
- `SFTSErrorContext`
- `SFTSErrorHandlingConfig`
- `SFTSErrorRecord`
- `SFTSErrorStatistics`
- `SFTSRetryPolicy`

**Enumerations**

- `ENUM_FTS_CIRCUIT_STATE`
- `ENUM_FTS_ERROR_SEVERITY`
- `ENUM_FTS_ERROR_SOURCE`
- `ENUM_FTS_RECOVERABILITY`
- `ENUM_FTS_RECOVERY_ACTION`
- `ENUM_FTS_RETRY_STRATEGY`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsValid`, `FTSErrorSourceToString`, `FTSErrorSeverityToString`, `FTSRecoveryActionToString`, `ClampDelay`
- `Configure`, `CanRetry`, `CalculateDelayMilliseconds`, `RetryAction`, `SafeCurrentTime`, `OpenCircuit`, `State`, `ConsecutiveFailures`
- `RefreshState`, `AllowOperation`, `RecordFailure`, `RecordSuccess`, `ForceOpen`, `ForceClose`, `OpenedTime`, `ClassifySeverity`
- `ClassifyRecoverability`, `SelectAction`, `SeverityToLogLevel`, `SourceToLogCategory`, `CountSeverity`, `CountAction`, `LogRecord`, `Initialize`
- `Shutdown`, `IsInitialized`, `ProcessError`, `ProcessLastError`, `CircuitState`, `ForceOpenCircuit`, `ForceCloseCircuit`, `Statistics`
- `StatisticsSummary`

## `Core/FTS_EventBus.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`

**Classes**

- `CFTSEventBus`
- `CFTSEventSubscriber`

**Structures**

- `SFTSEvent`
- `SFTSEventBusConfig`
- `SFTSEventBusStatistics`
- `SFTSEventSubscription`
- `SFTSSubscriberStatistics`

**Enumerations**

- `ENUM_FTS_EVENT_DISPATCH_MODE`
- `ENUM_FTS_EVENT_PRIORITY`
- `ENUM_FTS_EVENT_TYPE`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsValid`, `SuccessRatePercent`, `DeliverySuccessRatePercent`, `SubscriberName`, `OnEvent`
- `SafeCurrentTime`, `EventTypeToString`, `FindSubscriberIndex`, `FindSubscriptionIndex`, `ActiveSubscriptionCount`, `PrepareEvent`, `ReportSubscriberFailure`, `SortSubscriptionIndices`
- `DispatchSynchronously`, `LogPublication`, `Initialize`, `Shutdown`, `IsInitialized`, `RegisterSubscriber`, `UnregisterSubscriber`, `Subscribe`
- `Unsubscribe`, `SetSubscriptionEnabled`, `Publish`, `QueueEvent`, `ProcessQueue`, `ClearQueue`, `GetSubscriberStatistics`, `Statistics`
- `SummaryText`, `QueueSize`, `SubscriberCount`, `SubscriptionCount`, `PublishCommittedStructureEvent`, `PublishCommittedLiquidityEvent`, `PublishCommittedOrderBlockEvent`, `PublishCommittedContextEvent`
- `ContainsSubscriber`, `ContainsSubscription`

## `Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`
- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`

**Classes**

- `CFTSExecutionLifecycleRegistrationAdapter`

**Structures**

- `SFTSExecutionLifecyclePolicy`
- `SFTSExecutionLifecycleRegistrationResult`
- `SFTSPersistentLifecycleRegistration`
- `SFTSPostExecutionPartialCommit`

**Enumerations**

- `ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE`
- `ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE`
- `ENUM_FTS_POST_EXECUTION_STAGE`

**Callable method/function names observed**

- `FTSExecutionLifecycleStateToString`, `FTSExecutionLifecycleIssueToString`, `Reset`, `SetDefaults`, `Validate`, `FTSPostExecutionStageToString`, `BuildFingerprint`, `IsRegistered`
- `NextOperationId`, `NextRegistrationId`, `BuildOperation`, `Reject`, `DirectionMatchesPlan`, `ValidateInputs`, `BuildPersistenceRecord`, `BuildPendingLifecycleContract`
- `Configure`, `BeginCycle`, `RegisterExecutionLifecycle`, `ResumeLifecycleRegistration`, `GetPendingPartialCommit`, `HasPendingPartialCommit`, `InvalidateCycle`, `IsConfigured`
- `State`

## `Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`
- `Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh`
- `Failure_To_Success/Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh`
- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`

**Classes**

- `CFTSExecutionOwnershipConsumptionCoordinator`

**Structures**

- `SFTSExecutionOwnershipPolicy`
- `SFTSExecutionOwnershipReceipt`
- `SFTSExecutionOwnershipResult`

**Enumerations**

- `ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE`
- `ENUM_FTS_EXECUTION_OWNERSHIP_STATE`

**Callable method/function names observed**

- `FTSExecutionOwnershipStateToString`, `FTSExecutionOwnershipIssueToString`, `FTSExecutionOwnershipTrimText`, `Reset`, `SetDefaults`, `Validate`, `IsActive`, `IsConsumed`
- `IsBound`, `NextOperationId`, `NextBindingToken`, `BuildOperation`, `Reject`, `DirectionMatches`, `ValidateBindingContracts`, `Configure`
- `BeginCycle`, `BindExecutionIntent`, `CommitConsumption`, `RollbackBinding`, `InvalidateCycle`, `IsConfigured`, `HasActiveBinding`, `ActiveBindingToken`
- `State`

## `Core/FTS_ExecutionPlanIntegrity.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`

**Classes**

- `CFTSExecutionPlanIntegrityValidator`

**Structures**

- `SFTSExecutionPlanIntegrityInput`
- `SFTSExecutionPlanIntegrityPolicy`
- `SFTSExecutionPlanIntegrityResult`

**Enumerations**

- `ENUM_FTS_EXECUTION_PLAN_INTEGRITY_STATE`
- `ENUM_FTS_EXECUTION_PLAN_MISMATCH`

**Callable method/function names observed**

- `FTSExecutionPlanIntegrityStateToString`, `FTSExecutionPlanMismatchToString`, `FTSExecutionPlanTrimText`, `Reset`, `Validate`, `IsApproved`, `RequiresGateClosure`, `CanConstructBrokerRequest`
- `NextOperationId`, `BuildRejection`, `RiskGeometryIsNotWeakened`, `BuildInvalidResult`, `FTSValidateExecutionPlanIntegrityPolicy`, `FTSValidateExecutionPlanIntegrityInput`, `FTSValidateExecutionPlanIntegrityResult`

## `Core/FTS_FinalClosureIntegrationCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`
- `Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh`
- `Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh`

**Classes**

- `CFTSFinalClosureIntegrationCoordinator`

**Structures**

- `SFTSFinalBrokerClosureEvidence`
- `SFTSFinalClosureDashboardStatus`
- `SFTSFinalClosureJournalRecord`
- `SFTSFinalClosurePolicy`
- `SFTSFinalClosureRecoveryUpdate`
- `SFTSFinalClosureResult`

**Enumerations**

- `ENUM_FTS_FINAL_CLOSE_CLASS`
- `ENUM_FTS_FINAL_CLOSE_ISSUE`
- `ENUM_FTS_FINAL_CLOSE_STATE`

**Callable method/function names observed**

- `FTSFinalCloseStateToString`, `FTSFinalCloseIssueToString`, `Reset`, `Validate`, `SetDefaults`, `IsComplete`, `NextOperationId`, `NextRecoveryUpdateId`
- `ClosingDealProcessed`, `AppendClosingDeal`, `BuildOperation`, `Reject`, `PartialCommit`, `ClosingDirectionValid`, `ClassifyClosure`, `MapLifecycleCloseClass`
- `AnalyticsOutcome`, `Configure`, `BeginCycle`, `FinalizeConfirmedClosure`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_InstitutionalValidationHarness.mqh`

**Classes**

- `CFTSInstitutionalValidationHarness`

**Structures**

- `SFTSValidationCheckState`
- `SFTSValidationHarnessConfig`

**Enumerations**

- `ENUM_FTS_VALIDATION_CHECK`

**Callable method/function names observed**

- `Reset`, `Validate`, `FileFlags`, `Append`, `Configure`, `Start`, `RunPersistenceProbe`, `RecordLifecycle`
- `ObserveHealth`, `ObserveFVGProvenance`, `ObserveRuntimeResults`, `ShouldInjectTickFailure`, `ShouldInjectTimerFailure`, `ShouldInjectTransactionFailure`, `RecordInjectedFailure`, `Summary`

## `Core/FTS_LifecycleGateCommitCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh`

**Classes**

- `CFTSLifecycleGateCommitCoordinator`

**Structures**

- `SFTSLifecycleGateCommitResult`
- `SFTSLifecycleGatePolicy`
- `SFTSLifecycleGateSnapshot`
- `SFTSLifecycleProvenanceSnapshot`

**Enumerations**

- `ENUM_FTS_LIFECYCLE_GATE_ISSUE`
- `ENUM_FTS_LIFECYCLE_GATE_STATE`

**Callable method/function names observed**

- `FTSLifecycleGateStateToString`, `FTSLifecycleGateIssueToString`, `FTSLifecycleGateTrimText`, `Reset`, `Validate`, `SetDefaults`, `LifecycleGateOpen`, `HealthEvaluationEligible`
- `IsCommitted`, `RequiresGateClosure`, `DownstreamTradingAuthorityDisabled`, `NextOperationId`, `CloseLifecycleAndDownstream`, `CopySnapshot`, `BuildOperation`, `BuildResult`
- `Reject`, `ValidateProvenance`, `Configure`, `BeginLifecycleCycle`, `CommitLifecycleProvenance`, `InvalidateLifecycleCommit`, `Snapshot`, `ActiveLifecycleCycleId`
- `CommittedLifecycleCycleId`, `State`

## `Core/FTS_Logger.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSLogger`
- `CFTSOperationTimer`

**Structures**

- `SFTSDiagnosticCounters`
- `SFTSErrorSnapshot`
- `SFTSLogConfiguration`
- `SFTSLogRecord`

**Enumerations**

- `ENUM_FTS_LOG_CATEGORY`
- `ENUM_FTS_LOG_SINK`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `Capture`, `HasError`, `LevelToString`, `CategoryToString`, `CountLevel`
- `UsesTerminalSink`, `UsesFileSink`, `IsRateLimited`, `IsDuplicate`, `UpdateLastMessage`, `FormatRecord`, `WriteToFile`, `OpenLogFile`
- `Initialize`, `Shutdown`, `IsInitialized`, `ShouldLog`, `Log`, `Debug`, `Info`, `Warn`
- `Error`, `Fatal`, `LogLastError`, `Flush`, `Counters`, `CountersSummary`, `Configure`, `Start`
- `Stop`, `IsRunning`, `ElapsedMicroseconds`

## `Core/FTS_MarketAnalysisRoutingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ClosedBarRuntimeCoordinator.mqh`

**Classes**

- `CFTSMarketAnalysisRoutingCoordinator`

**Structures**

- `SFTSMarketAnalysisCommitPackage`
- `SFTSMarketAnalysisRouteIdentity`
- `SFTSMarketAnalysisRoutingPolicy`
- `SFTSMarketAnalysisRoutingResult`
- `SFTSMarketAnalysisStagePublication`

**Enumerations**

- `ENUM_FTS_ANALYSIS_ROUTE_COMPONENT`
- `ENUM_FTS_ANALYSIS_ROUTE_ISSUE`
- `ENUM_FTS_ANALYSIS_ROUTE_STATE`

**Callable method/function names observed**

- `FTSAnalysisRouteStateToString`, `FTSAnalysisRouteComponentToString`, `FTSAnalysisRouteIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsComplete`, `NextOperationId`
- `NextPublicationId`, `NextPackageId`, `ComponentIndex`, `PreviousComponent`, `ClosedBarStage`, `ClearCycle`, `BuildOperation`, `Reject`
- `ValidatePublicationAgainstCycle`, `PublishComponent`, `BuildClosedBarStageResult`, `Configure`, `Initialize`, `BeginCycle`, `ProcessMarketData`, `ProcessTimeframe`
- `ProcessIndicators`, `ProcessMarketStructure`, `ProcessLiquidity`, `ProcessOrderBlocks`, `ProcessConfirmation`, `ProcessEntry`, `ValidateCompletePipeline`, `PublishToClosedBarRuntime`
- `RejectCycle`, `InvalidateRuntime`, `IsConfigured`, `IsInitialized`, `HasActiveCycle`, `CurrentCycleId`, `LastCompletedComponent`, `PipelineComplete`
- `State`

## `Core/FTS_ModuleManager.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`

**Classes**

- `CFTSModule`
- `CFTSModuleManager`

**Structures**

- `SFTSModuleManagerConfig`
- `SFTSModuleManagerStatistics`
- `SFTSModuleSnapshot`

**Enumerations**

- `ENUM_FTS_MODULE_HEALTH`
- `ENUM_FTS_MODULE_MANAGER_STATE`
- `ENUM_FTS_MODULE_STATE`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `Name`, `Initialize`, `Start`, `Stop`, `Shutdown`
- `HealthCheck`, `SafeCurrentTime`, `ModuleStateToString`, `ModuleHealthToString`, `FindModuleIndex`, `DependsOn`, `SetModuleState`, `RecordFailure`
- `RecordPerformance`, `ValidateDependencyExistence`, `VisitForCycle`, `ValidateDependencyCycles`, `BuildLifecycleOrder`, `DependenciesReady`, `InitializeModuleAtIndex`, `StartModuleAtIndex`
- `StopModuleAtIndex`, `ShutdownModuleAtIndex`, `RegisterModule`, `ValidateDependencies`, `InitializeAll`, `StartAll`, `StopAll`, `ShutdownAll`
- `HealthCheckAll`, `ResetAll`, `GetModuleSnapshot`, `Statistics`, `SummaryText`, `State`, `ModuleCount`, `ContainsModule`

## `Core/FTS_OperationResult.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Structures**

- `SFTSOperationResult`

**Enumerations**

- `ENUM_FTS_OPERATION_COMMIT_STATE`
- `ENUM_FTS_OPERATION_COMPONENT`
- `ENUM_FTS_OPERATION_OUTCOME`
- `ENUM_FTS_OPERATION_RETRY_STATE`
- `ENUM_FTS_OPERATION_SEVERITY`

**Callable method/function names observed**

- `FTSOperationSafeCurrentTime`, `FTSOperationElapsedMicroseconds`, `FTSOperationTrimText`, `FTSOperationOutcomeToString`, `FTSOperationSeverityToString`, `FTSOperationCommitStateToString`, `FTSOperationRetryStateToString`, `FTSOperationComponentToString`
- `Reset`, `IsSuccess`, `IsNormalNoAction`, `IsRejection`, `IsSafetyRejection`, `IsRetryable`, `IsCriticalFailure`, `HasCommittedCoreState`
- `RequiresGateClosure`, `Validate`, `FTSInitializeOperationResult`, `FTSFinalizeOperationResult`, `FTSBuildSuccessActionResult`, `FTSBuildSuccessNoActionResult`, `FTSBuildStrategyRejectionResult`, `FTSBuildSafetyRejectionResult`
- `FTSBuildBrokerRejectionResult`, `FTSBuildDuplicateSuppressedResult`, `FTSBuildStaleInputResult`, `FTSBuildRetryRequiredResult`, `FTSBuildCoreCommittedResult`, `FTSBuildAncillaryFailureResult`, `FTSBuildEngineFailureResult`, `FTSValidateOperationResult`

## `Core/FTS_OrphanTransactionHandlingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradeTransactionAuthoritativeRouter.mqh`

**Classes**

- `CFTSOrphanTransactionHandlingCoordinator`

**Structures**

- `SFTSOrphanOwnershipEvidence`
- `SFTSOrphanRecoveryRequest`
- `SFTSOrphanResolutionReceipt`
- `SFTSOrphanTransactionIncident`
- `SFTSOrphanTransactionPolicy`
- `SFTSOrphanTransactionResult`

**Enumerations**

- `ENUM_FTS_ORPHAN_RESOLUTION`
- `ENUM_FTS_ORPHAN_TX_CLASS`
- `ENUM_FTS_ORPHAN_TX_ISSUE`
- `ENUM_FTS_ORPHAN_TX_STATE`

**Callable method/function names observed**

- `FTSOrphanTxStateToString`, `FTSOrphanTxIssueToString`, `FTSOrphanTxClassToString`, `FTSOrphanResolutionToString`, `Reset`, `SetDefaults`, `Validate`, `HasCompleteKnownProvenance`
- `NextOperationId`, `NextIncidentId`, `NextRecoveryRequestId`, `NextResolutionId`, `BuildOperation`, `Reject`, `BuildIncidentFingerprint`, `FindIncidentByFingerprint`
- `FindIncidentById`, `Classify`, `AppendIncident`, `Configure`, `BeginRuntime`, `HandleUnexpectedTransaction`, `RegisterResolution`, `GetIncident`
- `InvalidateRuntime`, `IsConfigured`, `IsRunning`, `IncidentCount`, `UnresolvedIncidentCount`, `HasUnresolvedIncidents`, `TradingAuthorityBlocked`, `State`

## `Core/FTS_PartialCloseTransactionBindingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`

**Classes**

- `CFTSPartialCloseTransactionBindingCoordinator`

**Structures**

- `SFTSPartialCloseBindPolicy`
- `SFTSPartialCloseBindResult`
- `SFTSPartialCloseBindingReceipt`
- `SFTSPartialCloseDealEvidence`

**Enumerations**

- `ENUM_FTS_PC_BIND_ISSUE`
- `ENUM_FTS_PC_BIND_STATE`

**Callable method/function names observed**

- `FTSPartialCloseBindStateToString`, `FTSPartialCloseBindIssueToString`, `Reset`, `Validate`, `SetDefaults`, `IsBound`, `NextOperationId`, `NextBindingId`
- `DealAlreadyProcessed`, `AppendDeal`, `BuildOperation`, `Reject`, `PartialCommit`, `ClosingDirectionValid`, `Configure`, `BeginCycle`
- `BindConfirmedPartialClose`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_Performance.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`

**Classes**

- `CFTSPerformanceMonitor`
- `CFTSPerformanceTimer`

**Structures**

- `SFTSMetricSnapshot`
- `SFTSPerformanceConfig`
- `SFTSPerformanceSummary`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `AverageMicroseconds`, `FailureRatePercent`, `IsValid`, `SafeCurrentTime`, `FindMetricIndex`
- `IsThresholdBreached`, `LogThresholdBreach`, `Initialize`, `Shutdown`, `IsInitialized`, `RegisterMetric`, `SetMetricEnabled`, `Record`
- `ResetMetric`, `ResetAll`, `GetMetric`, `MetricCount`, `Summary`, `MetricText`, `SummaryText`, `WritePeriodicSummary`
- `WriteMetricReport`, `Configure`, `Start`, `Stop`, `IsRunning`, `ElapsedMicroseconds`

## `Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh`

**Classes**

- `CFTSPersistentLifecycleRecoveryHandoff`

**Structures**

- `SFTSLifeCommitPolicy`
- `SFTSLifeCommitResult`
- `SFTSLifeSaveReceipt`
- `SFTSLifeSaveRequest`
- `SFTSRecoveryHandoff`

**Enumerations**

- `ENUM_FTS_LIFE_COMMIT_ISSUE`
- `ENUM_FTS_LIFE_COMMIT_STATE`

**Callable method/function names observed**

- `FTSLifeCommitStateToString`, `FTSLifeCommitIssueToString`, `FTSLifeCommitTrim`, `Reset`, `SetDefaults`, `Validate`, `IsCommitted`, `IsHandoffReady`
- `NextOperationId`, `NextSaveRequestId`, `NextHandoffId`, `BuildRegistrationFingerprint`, `BuildStorageKey`, `BuildOperation`, `Reject`, `Configure`
- `BeginCycle`, `StageSave`, `ConfirmSave`, `BuildRecoveryHandoff`, `InvalidateCycle`, `IsConfigured`, `SavePending`, `PersistenceCommitted`
- `HandoffReady`, `State`

## `Core/FTS_PortfolioGateCommitCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh`

**Classes**

- `CFTSPortfolioGateCommitCoordinator`

**Structures**

- `SFTSPortfolioGateCommitResult`
- `SFTSPortfolioGateExposureSnapshot`
- `SFTSPortfolioGatePolicy`
- `SFTSPortfolioGateSnapshot`

**Enumerations**

- `ENUM_FTS_PORTFOLIO_GATE_ISSUE`
- `ENUM_FTS_PORTFOLIO_GATE_STATE`

**Callable method/function names observed**

- `FTSPortfolioGateStateToString`, `FTSPortfolioGateIssueToString`, `FTSPortfolioGateTrimText`, `FTSPortfolioFiniteNonNegative`, `Reset`, `Validate`, `SetDefaults`, `PortfolioGateOpen`
- `LifecycleEvaluationEligible`, `IsCommitted`, `RequiresGateClosure`, `DownstreamTradingAuthorityDisabled`, `NextOperationId`, `ClosePortfolioAndDownstream`, `CopySnapshot`, `BuildOperation`
- `BuildResult`, `Reject`, `ValidateExposure`, `Configure`, `BeginPortfolioCycle`, `CommitPortfolioExposure`, `InvalidatePortfolioCommit`, `Snapshot`
- `ActivePortfolioCycleId`, `CommittedPortfolioCycleId`, `State`

## `Core/FTS_PositionRegistrationIntegrationCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`
- `Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh`
- `Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh`

**Classes**

- `CFTSPositionRegistrationIntegrationCoordinator`

**Structures**

- `SFTSPosRegIntPolicy`
- `SFTSPosRegIntResult`

**Enumerations**

- `ENUM_FTS_POS_REG_INT_ISSUE`
- `ENUM_FTS_POS_REG_INT_STATE`

**Callable method/function names observed**

- `FTSPosRegIntStateToString`, `FTSPosRegIntIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsComplete`, `NextOperationId`, `NextPortfolioPositionId`
- `ContainsULong`, `AppendULong`, `BuildOperation`, `Reject`, `PartialCommit`, `ValidateInput`, `BuildPortfolioPosition`, `BuildPersistedRecord`
- `BuildAnalyticsSample`, `Configure`, `BeginCycle`, `RegisterConfirmedPosition`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_PostExecutionRecoveryContract.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh`

**Classes**

- `CFTSDurablePartialCommitStore`

**Structures**

- `SFTSDurablePartialCommitRecord`
- `SFTSDurablePartialCommitStoreConfig`

**Callable method/function names observed**

- `Reset`, `BuildFingerprint`, `Validate`, `FTSBuildDurablePartialCommitRecord`, `SetDefaults`, `Path`, `IndexPath`, `ArchivePath`
- `CommonFlag`, `RecordWriteFlags`, `ReadFlags`, `LoadIndex`, `SaveIndex`, `AddIndexId`, `RemoveIndexId`, `Configure`
- `IsConfigured`, `SaveAndVerify`, `Load`, `Discover`, `HighestRecordId`, `ArchiveCompletion`, `Remove`

## `Core/FTS_RecoveryGateCommitCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_RecoveryReconciliationCoordinator.mqh`

**Classes**

- `CFTSRecoveryGateCommitCoordinator`

**Structures**

- `SFTSRecoveryGateCommitPolicy`
- `SFTSRecoveryGateCommitResult`
- `SFTSRecoveryGateSnapshot`

**Enumerations**

- `ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE`
- `ENUM_FTS_RECOVERY_GATE_COMMIT_STATE`

**Callable method/function names observed**

- `FTSRecoveryGateCommitStateToString`, `FTSRecoveryGateCommitIssueToString`, `FTSRecoveryGateCommitTrimText`, `Reset`, `SetDefaults`, `Validate`, `RecoveryGateOpen`, `DownstreamEvaluationEligible`
- `IsCommitted`, `RequiresGateClosure`, `TradingAuthorityDisabled`, `NextOperationId`, `CloseAllRepresentedGates`, `CopySnapshot`, `BuildOperationResult`, `BuildResult`
- `Reject`, `ValidateRecoveryResultForCommit`, `Configure`, `BeginRecoveryCycle`, `CommitRecoveryCompletion`, `InvalidateRecoveryCommit`, `Snapshot`, `ActiveRecoveryCycleId`
- `CommittedRecoveryCycleId`, `State`

## `Core/FTS_RecoveryHandoffRegistrationAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Core/FTS_RestartRecoveryReconciliation.mqh`
- `Failure_To_Success/Core/FTS_RecoveryReconciliationCoordinator.mqh`
- `Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh`

**Classes**

- `CFTSRecoveryHandoffRegistrationAdapter`

**Structures**

- `SFTSRecHandoffPolicy`
- `SFTSRecHandoffResult`

**Enumerations**

- `ENUM_FTS_REC_HANDOFF_ISSUE`
- `ENUM_FTS_REC_HANDOFF_STATE`

**Callable method/function names observed**

- `FTSRecHandoffStateToString`, `FTSRecHandoffIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsCommitted`, `NextOperationId`, `ContainsULong`
- `ContainsString`, `AppendULong`, `AppendString`, `BuildOperation`, `Reject`, `ValidateLink`, `Configure`, `BeginCycle`
- `RegisterHandoff`, `AddBrokerPosition`, `MatchAndReconcile`, `ConfirmPersistenceSaved`, `FinalizeAndCommitGate`, `InvalidateCycle`, `IsConfigured`, `RecoveryGateOpen`
- `DownstreamEligible`, `State`

## `Core/FTS_RecoveryReconciliationCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Core/FTS_RestartRecoveryReconciliation.mqh`

**Classes**

- `CFTSRecoveryReconciliationCoordinator`

**Structures**

- `SFTSRecoveryBrokerOutcome`
- `SFTSRecoveryCoordinatorPolicy`
- `SFTSRecoveryCoordinatorResult`
- `SFTSRecoveryRecordOutcome`

**Enumerations**

- `ENUM_FTS_RECOVERY_COORDINATOR_ISSUE`
- `ENUM_FTS_RECOVERY_COORDINATOR_STATE`
- `ENUM_FTS_RECOVERY_GATE_DECISION`
- `ENUM_FTS_RECOVERY_MATCH_STATE`

**Callable method/function names observed**

- `FTSRecoveryCoordinatorStateToString`, `FTSRecoveryMatchStateToString`, `FTSRecoveryGateDecisionToString`, `FTSRecoveryCoordinatorIssueToString`, `FTSRecoveryCoordinatorTrim`, `Reset`, `Validate`, `IsResolved`
- `CanOpenRecoveryGate`, `SafeTime`, `NextOperationId`, `IsClosedRecord`, `SetFailure`, `BrokerMatchesRecord`, `ValidateInventoryDuplicates`, `BuildCoordinatorOperation`
- `HasPendingSaves`, `HasFailedSaves`, `Configure`, `BeginCycle`, `AddPersistedRecord`, `AddBrokerPosition`, `BuildMatches`, `ReconcileMatches`
- `GetUpdatedRecord`, `ConfirmPersistenceSaved`, `FinalizeCycle`, `Snapshot`, `IsConfigured`, `IsWaitingForSaves`, `State`, `LastError`
- `PersistedRecordCount`, `BrokerPositionCount`

## `Core/FTS_RestartRecoveryReconciliation.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`

**Classes**

- `CFTSRestartRecoveryReconciler`

**Structures**

- `SFTSRestartBrokerPositionSnapshot`
- `SFTSRestartReconciliationPolicy`
- `SFTSRestartReconciliationResult`

**Enumerations**

- `ENUM_FTS_RESTART_RECONCILIATION_ISSUE`
- `ENUM_FTS_RESTART_RECONCILIATION_STATE`
- `ENUM_FTS_RESTART_SL_RELATION`

**Callable method/function names observed**

- `FTSRestartReconciliationStateToString`, `FTSRestartReconciliationIssueToString`, `FTSRestartSLRelationToString`, `FTSRestartTrimText`, `FTSRestartNearlyEqual`, `Reset`, `Validate`, `IsReconciled`
- `CanResumeManagement`, `CanOpenRecoveryGate`, `RequiresPersistenceSave`, `RequiresManualIntervention`, `NextOperationId`, `DetermineStopLossRelation`, `BuildSafetyFailure`, `BuildInvalidFailure`
- `BuildSuccess`, `Reconcile`

## `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`
- `Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh`

**Classes**

- `CFTSRiskDecisionApprovedPlanAdapter`

**Structures**

- `SFTSRiskPlanAdapterPolicy`
- `SFTSRiskPlanAdapterResult`

**Enumerations**

- `ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE`
- `ENUM_FTS_RISK_PLAN_ADAPTER_STATE`

**Callable method/function names observed**

- `FTSRiskPlanAdapterStateToString`, `FTSRiskPlanAdapterIssueToString`, `FTSRiskPlanTrimText`, `Reset`, `SetDefaults`, `Validate`, `IsBuilt`, `NextOperationId`
- `BuildOperation`, `Reject`, `ResolveDirection`, `ResolveOrderStyle`, `DirectionMatches`, `ValidateContracts`, `Configure`, `BeginCycle`
- `BuildApprovedTradePlan`, `InvalidateCycle`, `IsConfigured`, `PlanBuilt`, `RiskDecisionConsumed`, `State`

## `Core/FTS_RuntimeContext.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`

**Classes**

- `CFTSRuntimeContext`

**Structures**

- `SFTSAccountContext`
- `SFTSExposureContext`
- `SFTSRuntimeContextConfig`
- `SFTSRuntimeContextSnapshot`
- `SFTSRuntimeContextStatistics`
- `SFTSSymbolContext`
- `SFTSTerminalContext`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsValid`, `SuccessRatePercent`, `SafeCurrentTime`, `ReportFailure`, `PublishHealthWarning`
- `PublishTickEvent`, `PublishNewBarEvent`, `RefreshTerminal`, `RefreshSymbolProperties`, `RefreshTick`, `RefreshBarState`, `RefreshAccount`, `RefreshExposure`
- `BuildSnapshotValidity`, `Configure`, `Name`, `Initialize`, `Start`, `Stop`, `Shutdown`, `HealthCheck`
- `Refresh`, `RefreshInternal`, `RecordPerformance`, `IsInitialized`, `IsRunning`, `IsShutdownInProgress`, `IsRefreshActive`, `Snapshot`
- `Symbol`, `Account`, `Terminal`, `Exposure`, `Statistics`, `SummaryText`, `StatisticsText`

## `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_LifecycleGateCommitCoordinator.mqh`

**Classes**

- `CFTSRuntimeHealthGateCommitCoordinator`

**Structures**

- `SFTSRuntimeHealthGateCommitResult`
- `SFTSRuntimeHealthGatePolicy`
- `SFTSRuntimeHealthGateSnapshot`
- `SFTSRuntimeHealthSnapshot`

**Enumerations**

- `ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE`
- `ENUM_FTS_RUNTIME_HEALTH_GATE_STATE`

**Callable method/function names observed**

- `FTSRuntimeHealthGateStateToString`, `FTSRuntimeHealthGateIssueToString`, `FTSRuntimeHealthTrimText`, `Reset`, `Validate`, `SetDefaults`, `HealthGateOpen`, `TradingEvaluationEligible`
- `IsCommitted`, `RequiresGateClosure`, `TradingAuthorityDisabled`, `NextOperationId`, `CloseHealthAndDownstream`, `CopySnapshot`, `BuildOperation`, `BuildResult`
- `Reject`, `ValidateUpstream`, `ValidateHealth`, `Configure`, `BeginHealthCycle`, `CommitRuntimeHealth`, `InvalidateHealthCommit`, `Snapshot`
- `ActiveHealthCycleId`, `CommittedHealthCycleId`, `State`

## `Core/FTS_SnapshotCurrency.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`

**Classes**

- `CFTSSnapshotCurrencyValidator`

**Structures**

- `SFTSSnapshotCurrencyMetadata`
- `SFTSSnapshotCurrencyPolicy`
- `SFTSSnapshotCurrencyResult`

**Enumerations**

- `ENUM_FTS_SNAPSHOT_CACHE_REASON`
- `ENUM_FTS_SNAPSHOT_CURRENCY_STATE`
- `ENUM_FTS_SNAPSHOT_DOMAIN`
- `ENUM_FTS_SNAPSHOT_REFERENCE_POLICY`

**Callable method/function names observed**

- `FTSSnapshotDomainToString`, `FTSSnapshotCurrencyStateToString`, `FTSSnapshotCacheReasonToString`, `FTSSnapshotReferencePolicyToString`, `FTSSnapshotTrimText`, `FTSSnapshotAgeSeconds`, `Reset`, `Validate`
- `SetClosedBarAuthorityDefaults`, `SetOperationalDefaults`, `IsCurrent`, `IsUsable`, `RequiresGateClosure`, `IsIdentityMatch`, `IsReferenceMatch`, `NextOperationId`
- `DomainToComponent`, `ReferenceMatches`, `BuildFailureOperation`, `FinalizeFailure`, `FTSValidateSnapshotCurrencyMetadata`, `FTSValidateSnapshotCurrencyPolicy`, `FTSValidateSnapshotCurrencyResult`

## `Core/FTS_StrategyTesterQualification.mqh`

**Classes**

- `CFTSStrategyTesterQualification`

**Structures**

- `SFTSStrategyTesterQualificationConfig`

**Callable method/function names observed**

- `Reset`, `Validate`, `FileFlags`, `WriteReport`, `Configure`, `Start`, `ObserveTick`, `ObserveTimer`
- `ObserveTransaction`, `ObserveRoutingFailure`, `ObserveHealth`, `ObserveRuntimeEvidence`, `ObserveShutdown`, `Evaluate`

## `Core/FTS_TPLadderBindingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`

**Classes**

- `CFTSTPLadderBindingCoordinator`

**Structures**

- `SFTSTPBindPolicy`
- `SFTSTPBindResult`
- `SFTSTPBindingReceipt`
- `SFTSTPBoundLevel`

**Enumerations**

- `ENUM_FTS_TP_BIND_ISSUE`
- `ENUM_FTS_TP_BIND_STATE`

**Callable method/function names observed**

- `FTSTPBindStateToString`, `FTSTPBindIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsBound`, `NextOperationId`, `NextBindingId`
- `ContainsPosition`, `ContainsFingerprint`, `AppendBindingIdentity`, `BuildOperation`, `Reject`, `MapRuntimeState`, `IsRuntimeRegression`, `DirectionMatches`
- `CalculateTrigger`, `Configure`, `BeginCycle`, `BindLadder`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_TradePlanPersistence.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh`

**Classes**

- `CFTSTradePlanPersistenceBuilder`
- `CFTSTradePlanPersistenceRepository`

**Structures**

- `SFTSPersistedTargetState`
- `SFTSPersistedTradePlanRecord`
- `SFTSTradePlanPersistenceConfig`

**Enumerations**

- `ENUM_FTS_PERSISTED_PLAN_STATE`
- `ENUM_FTS_PERSISTED_TARGET_STATE`

**Callable method/function names observed**

- `FTSPersistedPlanStateToString`, `FTSPersistedTargetStateToString`, `FTSPersistenceSanitizeText`, `FTSPersistenceNonNegativeDouble`, `FTSPersistenceNearlyEqual`, `FTSPersistenceHashByte`, `FTSPersistenceHashString`, `FTSPersistenceHashToString`
- `FTSPersistenceDoubleText`, `FTSPersistenceULongText`, `FTSPersistenceLongText`, `FTSPersistenceStringToULong`, `Reset`, `Validate`, `EnabledTargetCount`, `SetDefaults`
- `NextRecordId`, `CalculateFingerprintInternal`, `CalculateFingerprint`, `VerifyFingerprint`, `BuildFromApprovedPlan`, `RefreshFingerprint`, `MarkExecutionPending`, `MarkOrderPlaced`
- `MarkPositionOpen`, `MarkTargetReached`, `MarkTargetCompleted`, `UpdatePositionState`, `MarkClosed`, `MarkReconciliationRequired`, `FileFlags`, `BuildFileName`
- `WriteRecord`, `ReadRecord`, `Configure`, `Save`, `Load`, `Exists`, `Delete`

## `Core/FTS_TradeTransactionAuthoritativeRouter.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`

**Classes**

- `CFTSTradeTransactionAuthoritativeRouter`

**Structures**

- `SFTSTradeTransactionActionCorrelation`
- `SFTSTradeTransactionEvent`
- `SFTSTradeTransactionEvidence`
- `SFTSTradeTransactionIdentity`
- `SFTSTradeTransactionPolicy`
- `SFTSTradeTransactionRoutingResult`

**Enumerations**

- `ENUM_FTS_TRADE_TX_ACTION_KIND`
- `ENUM_FTS_TRADE_TX_EVENT_TYPE`
- `ENUM_FTS_TRADE_TX_ROUTER_ISSUE`
- `ENUM_FTS_TRADE_TX_ROUTER_STATE`
- `ENUM_FTS_TRADE_TX_ROUTE_TARGET`

**Callable method/function names observed**

- `FTSTradeTxEventToString`, `FTSTradeTxRouterIssueToString`, `FTSTradeTxRouteToString`, `Reset`, `SetDefaults`, `Validate`, `HasAuthoritativeEvent`, `NextOperationId`
- `NextSequenceNumber`, `BuildOperation`, `Reject`, `RetcodeAccepted`, `RetcodeRejected`, `IsClosingDeal`, `IsOpeningDeal`, `IsOrderTerminalCancelled`
- `IsOrderExpired`, `ResolveSymbol`, `ResolvePositionIdentifier`, `SelectPositionByIdentity`, `FindCorrelation`, `BuildFingerprint`, `FingerprintProcessed`, `RememberFingerprint`
- `EnrichEvidence`, `RouteForEvent`, `Classify`, `Configure`, `BeginRuntime`, `RegisterActionCorrelation`, `RetireActionCorrelation`, `RouteTransaction`
- `InvalidateRuntime`, `IsConfigured`, `IsRunning`, `LastSequenceNumber`, `ProcessedTransactionCount`, `SuppressedTransactionCount`, `State`

## `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_LifecycleGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_RuntimeHealthGateCommitCoordinator.mqh`

**Classes**

- `CFTSTradingAuthorityGateCommitCoordinator`

**Structures**

- `SFTSTradingAuthorityGateCommitResult`
- `SFTSTradingAuthorityGatePolicy`
- `SFTSTradingAuthorityGateSnapshot`
- `SFTSTradingAuthorityPolicySnapshot`

**Enumerations**

- `ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE`
- `ENUM_FTS_TRADING_AUTHORITY_GATE_STATE`

**Callable method/function names observed**

- `FTSTradingAuthorityGateStateToString`, `FTSTradingAuthorityGateIssueToString`, `FTSTradingAuthorityTrimText`, `Reset`, `Validate`, `SetDefaults`, `TradingGateOpen`, `EntryEvaluationEligible`
- `IsCommitted`, `RequiresGateClosure`, `DownstreamExecutionAuthorityDisabled`, `NextOperationId`, `CloseTradingAndDownstream`, `CopySnapshot`, `BuildOperation`, `BuildResult`
- `Reject`, `ValidateUpstream`, `ValidateAuthority`, `Configure`, `BeginAuthorityCycle`, `CommitTradingAuthority`, `InvalidateTradingAuthority`, `Snapshot`
- `ActiveAuthorityCycleId`, `CommittedAuthorityCycleId`, `State`

## `Core/FTS_TrailingStopStateBindingCoordinator.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_OperationResult.mqh`
- `Failure_To_Success/Core/FTS_TradePlanPersistence.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`

**Classes**

- `CFTSTrailingStopStateBindingCoordinator`

**Structures**

- `SFTSTrailingBindPolicy`
- `SFTSTrailingBindResult`
- `SFTSTrailingBindingReceipt`

**Enumerations**

- `ENUM_FTS_TS_BIND_ISSUE`
- `ENUM_FTS_TS_BIND_STATE`

**Callable method/function names observed**

- `FTSTrailingBindStateToString`, `FTSTrailingBindIssueToString`, `Reset`, `SetDefaults`, `Validate`, `IsBound`, `NextOperationId`, `NextBindingId`
- `FindActionIndex`, `AppendBinding`, `BuildOperation`, `Reject`, `PartialCommit`, `ProtectionImproved`, `MarketSafe`, `Configure`
- `BeginCycle`, `BindConfirmedTrailingStop`, `InvalidateCycle`, `IsConfigured`, `IsCycleActive`, `State`

## `Core/FTS_Types.mqh`

**Structures**

- `SFTSResult`
- `SFTSRuntimeMetrics`

**Enumerations**

- `ENUM_FTS_LOG_LEVEL`
- `ENUM_FTS_OPERATION_STATUS`
- `ENUM_FTS_RUNTIME_STATE`

**Callable method/function names observed**

- `Reset`, `IsSuccess`, `AverageTickProcessingMicroseconds`

## `Domain/FTS_Domain.mqh`

**Structures**

- `SFTSConfluenceScore`
- `SFTSPriceRange`
- `SFTSRiskDecision`
- `SFTSScoreComponent`
- `SFTSSignalReason`
- `SFTSTradeLevels`
- `SFTSTradePlan`

**Enumerations**

- `ENUM_FTS_BIAS`
- `ENUM_FTS_DIRECTION`
- `ENUM_FTS_ENTRY_TYPE`
- `ENUM_FTS_LIQUIDITY_TYPE`
- `ENUM_FTS_MARKET_REGIME`
- `ENUM_FTS_RISK_DECISION`
- `ENUM_FTS_RISK_VETO_REASON`
- `ENUM_FTS_SIGNAL_STATE`
- `ENUM_FTS_STRUCTURE_EVENT`
- `ENUM_FTS_ZONE_TYPE`

**Callable method/function names observed**

- `FTSClampScore`, `FTSNormalizePrice`, `FTSIsExecutableDirection`, `FTSDirectionToString`, `FTSBiasToString`, `FTSSignalStateToString`, `FTSRiskVetoToString`, `Reset`
- `IsValid`, `Height`, `Midpoint`, `Contains`, `WeightedValue`, `Calculate`, `AllRequiredConditionsPassed`, `PricesAreValid`
- `RiskDistance`, `RewardDistance`, `RewardRiskRatio`, `IsExpired`, `IsConsistent`, `IsApproved`

## `Entry/FTS_EntryEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`
- `Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh`
- `Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh`
- `Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh`
- `Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh`
- `Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`

**Classes**

- `CFTSEntryCandidateBuilder`
- `CFTSEntryConfirmationAdapter`
- `CFTSEntryDiagnosticsFacade`
- `CFTSEntryDuplicateDetector`
- `CFTSEntryEngine`
- `CFTSEntryExpirationEngine`
- `CFTSEntryPriceCalculator`
- `CFTSEntryQualityEvaluator`
- `CFTSEntryQueryFacade`
- `CFTSEntryRiskCalculator`
- `CFTSEntryStopLossCalculator`
- `CFTSEntryTakeProfitCalculator`

**Structures**

- `SFTSEntryCandidate`
- `SFTSEntryConfirmationEvidence`
- `SFTSEntryDiagnosticReport`
- `SFTSEntryEngineConfig`
- `SFTSEntryEngineSnapshot`
- `SFTSEntryHistory`
- `SFTSEntryPriceResult`
- `SFTSEntryQualityResult`
- `SFTSEntryRejection`
- `SFTSEntryRiskResult`
- `SFTSEntryScheduledEvaluationAudit`
- `SFTSEntryStateResult`
- `SFTSEntryStatistics`
- `SFTSEntryStopLossResult`
- `SFTSEntryTakeProfitResult`
- `SFTSEntryTakeProfitTarget`

**Enumerations**

- `ENUM_FTS_ENTRY_CANDIDATE_STATE`
- `ENUM_FTS_ENTRY_DIRECTION`
- `ENUM_FTS_ENTRY_ENGINE_STATE`
- `ENUM_FTS_ENTRY_EXPIRATION_REASON`
- `ENUM_FTS_ENTRY_ORDER_STYLE`
- `ENUM_FTS_ENTRY_PRICE_METHOD`
- `ENUM_FTS_ENTRY_QUALITY`
- `ENUM_FTS_ENTRY_REJECTION_REASON`
- `ENUM_FTS_ENTRY_STOP_LOSS_METHOD`
- `ENUM_FTS_ENTRY_TAKE_PROFIT_METHOD`

**Callable method/function names observed**

- `Reset`, `SetDefaults`, `Validate`, `IsRiskEligible`, `IsBuy`, `IsSell`, `AverageQualityScore`, `FTSEntryDirectionToString`
- `FTSEntryCandidateStateToString`, `FTSEntryQualityToString`, `FTSEntryEngineStateToString`, `FTSEntryRejectionReasonToString`, `FTSResolveEntryQuality`, `FTSValidateEntryRejection`, `FTSValidateEntryPriceResult`, `FTSValidateEntryStopLossResult`
- `FTSValidateEntryTakeProfitTarget`, `FTSValidateEntryTakeProfitResult`, `FTSValidateEntryRiskResult`, `FTSValidateEntryConfirmationEvidence`, `FTSValidateEntryQualityResult`, `FTSEntryCandidateToString`, `FTSEntrySymbolDigits`, `FTSEntrySymbolPoint`
- `FTSNormalizeEntryPrice`, `FTSEntryDirectionFromConfirmation`, `FTSIsValidEntryDirection`, `ValidateState`, `Initialize`, `Shutdown`, `BuildEvidence`, `IsInitialized`
- `BullishProximal`, `BullishDistal`, `BearishProximal`, `BearishDistal`, `ResolveRawPrice`, `Calculate`, `PointSize`, `ResolveStructuralLevel`
- `IsDirectionalTargetValid`, `ResolveRiskRewardTarget`, `ResolveStructureTarget`, `ResolveLiquidityTarget`, `ResolveTargetPrice`, `ClampScore`, `ScoreConfirmation`, `ScoreLocation`
- `ScoreStop`, `ScoreRiskReward`, `ScoreFreshness`, `Evaluate`, `FTSCalculateEntryAgeBars`, `FTSResolveEntryExpirationTime`, `FTSValidateEntryCandidate`, `PricesEqual`
- `IsComparable`, `IsDuplicate`, `ApplyExpiration`, `SafeCurrentTime`, `AppendRejection`, `RejectCandidate`, `BuildSummary`, `Build`
- `RefreshExpiration`, `NextCandidateId`, `ValidateDependencies`, `RecordPerformance`, `RecordFailure`, `ResolveMarketPrice`, `ResolveConfirmationAgeBars`, `LatestCandidateIndex`
- `CommitCandidate`, `UpdateCandidateStatistics`, `PublishCandidateEvent`, `LogCandidate`, `UpdateSnapshot`, `Name`, `Configure`, `Start`
- `Stop`, `BindSchedulingCoordinator`, `EvaluateScheduled`, `EvaluateLatestScheduled`, `EvaluateLatest`, `RefreshActiveCandidates`, `GetCandidate`, `GetLatestCandidate`
- `GetLatestRiskEligibleCandidate`, `GetLatestBuyCandidate`, `GetLatestSellCandidate`, `CopyCandidates`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`
- `CandidateCount`, `EvaluationCycle`, `State`, `IsRunning`, `IsValid`, `SummaryText`, `HasCandidate`, `FTSValidateEntryEngineConfiguration`
- `FTSValidateEntryStatistics`, `FTSValidateEntryEngineSnapshot`, `FTSValidateEntryCandidateHistory`, `FTSValidateEntryHistoryContract`, `FTSValidateEntryCapitalSafety`, `FTSIsUsableEntryCandidate`, `GetState`, `CopyHistory`
- `BuildReport`, `ReportText`

## `Execution/FTS_TradeExecutionEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Entry/FTS_EntryEngine.mqh`
- `Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh`
- `Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh`

**Classes**

- `CFTSBrokerExecutionConstraintsProvider`
- `CFTSBrokerExecutionValidator`
- `CFTSExecutionDuplicateGuard`
- `CFTSExecutionEventJournal`
- `CFTSExecutionFillResolver`
- `CFTSExecutionHistory`
- `CFTSExecutionIntentAdapter`
- `CFTSExecutionLifecycleCoordinator`
- `CFTSExecutionOrderChecker`
- `CFTSExecutionRecoveryScanner`
- `CFTSExecutionResultInterpreter`
- `CFTSExecutionRetryController`
- `CFTSExecutionStatisticsEngine`
- `CFTSExecutionTransactionSynchronizer`
- `CFTSTradeExecutionDiagnosticsFacade`
- `CFTSTradeExecutionEngine`
- `CFTSTradeExecutionQueryFacade`
- `CFTSTradeExecutor`
- `CFTSTradeRequestBuilder`

**Structures**

- `SFTSBrokerExecutionConstraints`
- `SFTSExecutionAuthorization`
- `SFTSExecutionCheckResult`
- `SFTSExecutionDiagnosticsSnapshot`
- `SFTSExecutionIntent`
- `SFTSExecutionLifecycleEvent`
- `SFTSExecutionReconciliationRecord`
- `SFTSExecutionRecord`
- `SFTSExecutionRecoveryItem`
- `SFTSExecutionRecoverySnapshot`
- `SFTSExecutionRejection`
- `SFTSExecutionRequestRecord`
- `SFTSExecutionResult`
- `SFTSExecutionRetryDecision`
- `SFTSTradeExecutionConfig`
- `SFTSTradeExecutionSnapshot`
- `SFTSTradeExecutionStatistics`

**Enumerations**

- `ENUM_FTS_EXECUTION_ENGINE_STATE`
- `ENUM_FTS_EXECUTION_EVENT_TYPE`
- `ENUM_FTS_EXECUTION_FILL_POLICY`
- `ENUM_FTS_EXECUTION_OUTCOME`
- `ENUM_FTS_EXECUTION_RECONCILIATION_STATE`
- `ENUM_FTS_EXECUTION_RECOVERY_SOURCE`
- `ENUM_FTS_EXECUTION_REJECTION_REASON`
- `ENUM_FTS_EXECUTION_RETRY_POLICY`
- `ENUM_FTS_EXECUTION_STATE`
- `ENUM_FTS_EXECUTION_SUBMISSION_TYPE`

**Callable method/function names observed**

- `Reset`, `SetDefaults`, `Validate`, `ValidateForIntent`, `SuccessRatePercent`, `AverageLatencyMicroseconds`, `AverageFilledVolume`, `AverageAbsoluteSlippagePoints`
- `FTSExecutionEngineStateToString`, `FTSExecutionStateToString`, `FTSExecutionOutcomeToString`, `FTSExecutionRejectionReasonToString`, `FTSValidateExecutionRejection`, `FTSValidateBrokerExecutionConstraints`, `FTSValidateExecutionIntent`, `FTSValidateExecutionRequestRecord`
- `FTSValidateExecutionResult`, `FTSValidateExecutionRecord`, `FTSValidateTradeExecutionStatistics`, `FTSValidateTradeExecutionSnapshot`, `FTSExecutionSafeCurrentTime`, `FTSExecutionIncrementDigits`, `FTSExecutionNormalizePrice`, `FTSExecutionIsPriceAligned`
- `FTSExecutionNormalizeVolumeDown`, `FTSExecutionIsVolumeAligned`, `FTSExecutionOrderModeSupported`, `FTSExecutionSupportsFOK`, `FTSExecutionSupportsIOC`, `FTSExecutionSupportsBOC`, `FTSExecutionResolveSubmissionType`, `FTSExecutionResolveFirstTakeProfit`
- `Initialize`, `Capture`, `Shutdown`, `IsInitialized`, `ValidateIdentity`, `ValidateRiskAuthorization`, `Build`, `NextIntentId`
- `ResolveExplicit`, `Resolve`, `FTSExecutionPriceDistancePoints`, `FTSExecutionResolveOrderType`, `FTSExecutionResolveReferencePrice`, `FTSExecutionBuildComment`, `SetRejection`, `ValidatePermissions`
- `ValidateSubmission`, `ValidateVolume`, `ValidateEntryGeometry`, `ValidateProtectiveGeometry`, `ValidateFillingType`, `FTSExecutionRetcodeAccepted`, `FTSExecutionRetcodeIsFullFill`, `FTSExecutionRetcodeIsPartialFill`
- `FTSExecutionRetcodeIsPendingPlacement`, `FTSExecutionClassifyRetcode`, `FTSExecutionReasonIsTransient`, `FTSExecutionRetryPolicyPermits`, `FTSExecutionRetcodeDescription`, `FTSExecutionBuildRetcodeRejection`, `FTSValidateExecutionRetryDecision`, `Check`
- `Evaluate`, `ResolvePositionTicket`, `Interpret`, `NextExecutionId`, `FTSExecutionRepresentativeRetcode`, `FTSExecutionNormalizeFailedBrokerResult`, `FTSExecutionBuildPreflightBrokerResult`, `ElapsedMicroseconds`
- `TimeoutReached`, `FinalizeRetryRejection`, `InterpretPreflightFailure`, `Execute`, `IsExecuting`, `FTSExecutionResultIsCompleted`, `FTSExecutionBuildAuditSummary`, `FTSExecutionBuildFailureRequestRecord`
- `FTSExecutionBuildFailureResult`, `ContainsRiskDecision`, `ContainsSuccessfulCandidate`, `Append`, `GetLatest`, `FindByRiskDecision`, `Copy`, `CopyForGuard`
- `Clear`, `RecordCount`, `Register`, `Get`, `SetFailure`, `BuildRecord`, `ArchiveRejection`, `Configure`
- `Start`, `ExecuteCandidate`, `ExecuteAuthorizedIntent`, `CaptureBrokerConstraints`, `Stop`, `GetLatestExecution`, `CopyExecutionHistory`, `GetStatistics`
- `ResetStatistics`, `GetSnapshot`, `State`, `IsConfigured`, `IsRunning`, `IsOperational`, `ExecutionCycle`, `ExecutionRecordCount`
- `LastError`, `FTSExecutionEventTypeToString`, `FTSExecutionReconciliationStateToString`, `FTSValidateExecutionLifecycleEvent`, `FTSValidateExecutionReconciliationRecord`, `Publish`, `EventCount`, `ResolveEventType`
- `ResolveState`, `ResolveMagicNumber`, `Process`, `HasUnmatchedTransactions`, `AppendItem`, `Scan`, `GetLatestReconciliation`, `GetLatestEvent`

## `Failure_To_Success.mq5`

**Direct includes**

- `Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh`
- `Failure_To_Success/Core/FTS_InstitutionalValidationHarness.mqh`
- `Failure_To_Success/Core/FTS_StrategyTesterQualification.mqh`

**Structures**

- `SFTSRootShutdownAudit`

**Enumerations**

- `ENUM_FTS_ROOT_VISUAL_THEME`

**Callable method/function names observed**

- `Reset`, `Validate`, `FTSRootReportHealth`, `FTSRootShutdownIntegration`, `FTSRootCanDispatchEvent`, `FTSRootBeginEventDispatch`, `FTSRootEndEventDispatch`, `FTSRootRecordRoutingFailure`
- `FTSRootResolveTimeframe`, `FTSRootResolveTimerInterval`, `FTSRootValidateInputs`, `FTSRootBuildConfiguration`, `FTSRootPrintOperation`, `FTSRootValidateStartedRuntime`, `FTSRootAppendShutdownError`, `FTSRootCloseRuntimeAuthority`
- `FTSRootWriteShutdownCheckpoint`, `FTSRootCleanupChartObjects`, `OnInit`, `OnTick`, `OnTimer`, `OnTradeTransaction`, `OnChartEvent`, `OnDeinit`
- `OnTester`, `OnTesterInit`, `OnTesterDeinit`

## `FairValueGap/FTS_FairValueGapEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSFairValueGapEngine`

**Structures**

- `SFTSFairValueGap`
- `SFTSFairValueGapConfig`
- `SFTSFairValueGapEvent`
- `SFTSFairValueGapSnapshot`
- `SFTSFairValueGapSource`
- `SFTSFairValueGapStatistics`

**Enumerations**

- `ENUM_FTS_FVG_DIRECTION`
- `ENUM_FTS_FVG_ENGINE_STATE`
- `ENUM_FTS_FVG_EVENT_TYPE`
- `ENUM_FTS_FVG_FILL_MODE`
- `ENUM_FTS_FVG_STATE`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsTerminal`, `IsActionable`, `FTSBuildFVGSnapshotFingerprint`, `FTSFVGDirectionToString`, `FTSFVGStateToString`
- `FTSBuildFVGFingerprint`, `FTSBuildFVGEventFingerprint`, `IsOperational`, `NormalizePrice`, `LoadClosedRates`, `CalculateAutomaticThreshold`, `HasFingerprint`, `AddEvent`
- `AddZone`, `DetectAtShift`, `ResolveFillPrice`, `UpdateZoneLifecycle`, `RebuildSnapshot`, `Configure`, `Initialize`, `Start`
- `Stop`, `Shutdown`, `WarmUp`, `Refresh`, `State`, `IsRunning`, `ZoneCount`, `EventCount`
- `GetZone`, `GetEvent`, `GetSnapshot`, `FindZoneById`, `FindNearestActionable`, `Statistics`, `LastProcessedClosedBar`, `Describe`

## `IndicatorEngine/FTS_IndicatorEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`

**Classes**

- `CFTSIndicatorBufferManager`
- `CFTSIndicatorDiagnosticsFacade`
- `CFTSIndicatorEngine`
- `CFTSIndicatorHandleFactory`
- `CFTSIndicatorHandleRegistry`
- `CFTSTypedIndicatorFacade`

**Structures**

- `SFTSADXValues`
- `SFTSAlligatorValues`
- `SFTSBandsValues`
- `SFTSEnvelopesValues`
- `SFTSFractalValues`
- `SFTSIchimokuValues`
- `SFTSIndicatorBufferCache`
- `SFTSIndicatorDiagnosticReport`
- `SFTSIndicatorEngineConfig`
- `SFTSIndicatorEngineSnapshot`
- `SFTSIndicatorEngineStatistics`
- `SFTSIndicatorHandleRecord`
- `SFTSIndicatorKey`
- `SFTSIndicatorParameters`
- `SFTSIndicatorRefreshResult`
- `SFTSIndicatorRequest`
- `SFTSIndicatorValue`
- `SFTSIndicatorValueRange`
- `SFTSTwoLineIndicatorValues`

**Enumerations**

- `ENUM_FTS_INDICATOR_BUFFER_ROLE`
- `ENUM_FTS_INDICATOR_HANDLE_STATE`
- `ENUM_FTS_INDICATOR_HEALTH`
- `ENUM_FTS_INDICATOR_REFRESH_POLICY`
- `ENUM_FTS_INDICATOR_TYPE`

**Callable method/function names observed**

- `SetDefaults`, `ReadinessMaximumWaitMilliseconds`, `CopyMaximumWaitMilliseconds`, `Validate`, `Reset`, `Equals`, `IsStructurallyValid`, `ToText`
- `HasValue`, `HasUsableHandle`, `RegistrationSuccessRatePercent`, `HandleCreationSuccessRatePercent`, `RefreshSuccessRatePercent`, `CacheReadSuccessRatePercent`, `FTSIndicatorTypeToString`, `FTSIndicatorHandleStateToString`
- `FTSBuildIndicatorKey`, `FTSExpectedIndicatorBufferCount`, `FTSIndicatorBufferRole`, `FTSValidatePositivePeriod`, `FTSValidateIndicatorRequest`, `Create`, `Release`, `IsValidIndex`
- `ConfigureRecordBuffers`, `Initialize`, `Find`, `Register`, `CreateHandle`, `ReleaseHandle`, `RecreateHandle`, `ReleaseAll`
- `Shutdown`, `UpdateBuffer`, `GetBufferValue`, `MarkRefreshResult`, `MarkPendingCalculation`, `ClearRecordError`, `MarkAllBuffersStale`, `SetState`
- `HandleAt`, `GetKey`, `StateAt`, `HealthAt`, `BufferCountAt`, `CacheValuesAt`, `NativeBufferIndex`, `BufferRole`
- `FindBufferSlotByRole`, `GetRecordDiagnostics`, `Count`, `Capacity`, `IsInitialized`, `CountByState`, `TotalBufferCount`, `ValidBufferCount`
- `SafeCurrentTime`, `RetryDelay`, `IsEmptyValue`, `IsSparseIndicatorType`, `ResolveCopyStartPosition`, `ValidateCopiedValues`, `WaitForCalculationReadiness`, `CopyBufferWithRetry`
- `RefreshBuffer`, `RefreshRecord`, `RefreshAll`, `GetValueBySlot`, `GetValueByRole`, `MarkAllStale`, `ResetCycleTracking`, `LastRefreshCycle`
- `ReadinessRetryAttempts`, `ReadinessRetryDelayMilliseconds`, `CopyRetryAttempts`, `CopyRetryDelayMilliseconds`, `RecordPerformance`, `PublishEvent`, `ReportFailure`, `ValidateDependencies`
- `ValidateEngineRequest`, `UpdateSnapshot`, `CreateRecordHandle`, `EnsureRecordHandle`, `RefreshRecordInternal`, `ReleaseAllHandles`, `Configure`, `Name`
- `Start`, `Stop`, `RegisterIndicator`, `EnsureIndicator`, `RefreshIndicator`, `RefreshIndicatorInCycle`, `ProcessRefreshPolicy`, `RefreshFromMarketState`
- `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`, `IndicatorCount`, `RefreshCycle`, `IsRunning`, `IsValid`
- `SummaryText`, `StatisticsText`, `FTSInitializeIndicatorRequest`, `FTSBuildMARequest`, `FTSBuildATRRequest`, `FTSBuildRSIRequest`, `FTSBuildADXRequest`, `FTSBuildMACDRequest`
- `FTSBuildStochasticRequest`, `FTSBuildCCIRequest`, `FTSBuildMomentumRequest`, `FTSBuildWPRRequest`, `FTSBuildMFIRequest`, `FTSBuildOBVRequest`, `FTSBuildStdDevRequest`, `FTSBuildBandsRequest`
- `FTSBuildEnvelopesRequest`, `FTSBuildIchimokuRequest`, `FTSBuildFractalsRequest`, `FTSBuildAlligatorRequest`, `FTSBuildAORequest`, `FTSBuildACRequest`, `ValidateState`, `PrepareIndicator`
- `GetSingleBufferValue`, `GetMA`, `GetATR`, `GetRSI`, `GetADX`, `GetMACD`, `GetStochastic`, `GetCCI`
- `GetMomentum`, `GetWPR`, `GetMFI`, `GetOBV`, `GetStdDev`, `GetBands`, `GetEnvelopes`, `GetIchimoku`
- `GetFractals`, `GetAlligator`, `GetAO`, `GetAC`, `FTSIndicatorBufferRoleToString`, `FTSIndicatorHealthToString`, `FTSModuleHealthToString`, `FTSIndicatorRefreshPolicyToString`
- `FTSValidateIndicatorStatisticsAccounting`, `FTSValidateIndicatorRetryAccounting`, `FTSValidateClosedBarIndicatorValue`, `FTSIndicatorValueToText`, `FTSIndicatorConfigurationToText`, `ValidateRangeRequest`, `CopyValuesBySlot`, `CopyValuesByRole`

## `Integration/FTS_SystemIntegrationEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Core/FTS_EffectivePolicy.mqh`
- `Failure_To_Success/Core/FTS_SnapshotCurrency.mqh`
- `Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh`
- `Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`
- `Failure_To_Success/Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`
- `Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh`
- `Failure_To_Success/Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`
- `Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh`
- `Failure_To_Success/Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh`
- `Failure_To_Success/Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh`
- `Failure_To_Success/Core/FTS_DurablePersistenceFoundation.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`
- `Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh`
- `Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh`
- `Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh`
- `Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh`
- `Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh`
- `Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh`
- `Failure_To_Success/Entry/FTS_EntryEngine.mqh`
- `Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh`
- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`
- `Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh`
- `Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh`
- `Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh`
- `Failure_To_Success/Optimization/FTS_OptimizationEngine.mqh`
- `Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh`

**Classes**

- `CFTSAnalyticsRuntimeCoordinator`
- `CFTSDownstreamLifecycleCoordinator`
- `CFTSEntryRuntimeCoordinator`
- `CFTSExecutionRuntimeCoordinator`
- `CFTSMarketAnalysisLifecycleCoordinator`
- `CFTSMarketAnalysisRuntimeCoordinator`
- `CFTSPortfolioRuntimeCoordinator`
- `CFTSPositionManagementRuntimeCoordinator`
- `CFTSRecoveryRuntimeCoordinator`
- `CFTSRiskRuntimeCoordinator`
- `CFTSRuntimeEventCoordinator`
- `CFTSSystemIntegrationEngine`
- `CFTSTradeLifecycleRuntimeCoordinator`
- `does`

**Structures**

- `SFTSAnalyticsRuntimeResult`
- `SFTSDownstreamStateAudit`
- `SFTSEntryRuntimeResult`
- `SFTSExecutionRuntimeResult`
- `SFTSFVGProvenanceValidationSnapshot`
- `SFTSFinalIntegrationValidation`
- `SFTSIntegrationDependencyAudit`
- `SFTSIntegrationDependencyRecord`
- `SFTSIntegrationDiagnosticsSnapshot`
- `SFTSIntegrationEngineReadiness`
- `SFTSMarketAnalysisCycleResult`
- `SFTSMarketAnalysisPipelineAudit`
- `SFTSMarketAnalysisStageReceipt`
- `SFTSPortfolioRuntimeResult`
- `SFTSPositionManagementRuntimeResult`
- `SFTSRecoveryRuntimeResult`
- `SFTSRiskRuntimeResult`
- `SFTSRuntimeRouteAudit`
- `SFTSRuntimeRouteStatistics`
- `SFTSSystemIntegrationConfig`
- `SFTSSystemIntegrationHealth`
- `SFTSSystemIntegrationOperationResult`
- `SFTSSystemIntegrationStatistics`
- `SFTSTradeLifecycleRuntimeResult`

**Enumerations**

- `ENUM_FTS_INTEGRATION_DEPENDENCY_NODE`
- `ENUM_FTS_INTEGRATION_ENGINE_SLOT`
- `ENUM_FTS_INTEGRATION_EVENT_SOURCE`
- `ENUM_FTS_INTEGRATION_HEALTH`
- `ENUM_FTS_INTEGRATION_RESULT`
- `ENUM_FTS_INTEGRATION_STATE`
- `ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE`
- `ENUM_FTS_RUNTIME_ROUTE`

**Callable method/function names observed**

- `Reset`, `Validate`, `FTSIntegrationStateToString`, `FTSIntegrationResultToString`, `FTSIntegrationSafeCurrentTime`, `FTSIntegrationElapsedMicroseconds`, `SetDefaults`, `FTSValidateSystemIntegrationConfig`
- `FTSValidateSystemIntegrationOperationResult`, `FTSValidateIntegrationEngineReadiness`, `FTSValidateSystemIntegrationHealth`, `FTSValidateSystemIntegrationStatistics`, `AppendError`, `ResetState`, `ValidateDependencies`, `InitializePositionManagement`
- `InitializeTradeLifecycle`, `InitializePortfolio`, `InitializeRecovery`, `InitializeAnalytics`, `Initialize`, `Shutdown`, `IsInitialized`, `PositionInitialized`
- `LifecycleInitialized`, `PortfolioInitialized`, `RecoveryInitialized`, `AnalyticsInitialized`, `AnalyticsRequired`, `LastError`, `CloseGates`, `RecordFailure`
- `BuildTransactionKey`, `CacheFresh`, `IsLifecycleThrottle`, `EvaluatePositionHealth`, `EvaluateLifecycleGate`, `EvaluatePortfolioGate`, `EvaluateRecoveryGate`, `EvaluateHealthGate`
- `LoadExpectedRecoveryState`, `RunStartupRecovery`, `ProcessTick`, `ProcessTradeTransaction`, `ProcessTimer`, `EvaluateGates`, `ExpectedRecoveryStateLoaded`, `RecoveryGateOpen`
- `PortfolioGateOpen`, `LifecycleGateOpen`, `HealthGateOpen`, `TickCount`, `NewBarCount`, `TimerCount`, `TransactionCount`, `DuplicateBarCount`
- `DuplicateTransactionCount`, `FailedOperationCount`, `SafeCurrentTime`, `ConfigureMarketData`, `ConfigureTimeframe`, `ConfigureIndicator`, `ConfigureStructure`, `ConfigureLiquidity`
- `ConfigureOrderBlock`, `ConfigureFairValueGap`, `ConfigureConfirmation`, `ConfigureAll`, `RegisterConfirmationTimeframeDependencies`, `InitializeAll`, `UpdateOperationalState`, `Start`
- `Stop`, `RefreshOperationalState`, `IsConfigured`, `IsRunning`, `IsOperational`, `MarketDataOperational`, `TimeframeOperational`, `IndicatorOperational`
- `StructureOperational`, `LiquidityOperational`, `OrderBlockOperational`, `FairValueGapOperational`, `ConfirmationOperational`, `Symbol`, `Timeframe`, `ConfigurationTime`
- `InitializationTime`, `StartTime`, `StopTime`, `ShutdownTime`, `LastFailureTime`, `Elapsed`, `BuildPipelineFingerprint`, `BuildStageFingerprint`
- `StartPipelineStage`, `CompletePipelineStage`, `FinalizePipelineAudit`, `Fail`, `ResolveAlignedClosedBars`, `BuildAlignmentInputs`, `Configure`, `ProcessClosedBar`
- `LastProcessedClosedBarTime`, `LatestResult`, `LatestPipelineAudit`, `IsNormalEntryRejection`, `ProcessConfirmation`, `ResolveDirection`, `ResolveOrderStyle`, `BuildAuthoritySnapshot`
- `BuildCandidateInput`, `ProcessCandidate`, `BuildIntegrityInput`, `BuildAuthorization`, `ProcessApprovedPlan`, `ProcessExecution`, `ProcessManagedPosition`, `ProcessPositionResult`
- `ProcessPortfolioResult`

## `Lifecycle/FTS_TradeLifecycleEngine.mqh`

**Direct includes**

- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`

**Classes**

- `CFTSTradeLifecycleAnalyticsCoordinator`
- `CFTSTradeLifecycleAnalyticsEngine`
- `CFTSTradeLifecycleDistributionEngine`
- `CFTSTradeLifecycleEngine`
- `CFTSTradeLifecycleRegistrationCoordinator`
- `CFTSTradeLifecycleRegistry`
- `CFTSTradeLifecycleStateMachine`
- `CFTSTradeLifecycleTransactionSynchronizer`
- `CFTSTradeLifecycleTransitionCoordinator`
- `distribution`
- `from`
- `to`

**Structures**

- `SFTSTradeLifecycle`
- `SFTSTradeLifecycleAnalyticsRecord`
- `SFTSTradeLifecycleAnalyticsResult`
- `SFTSTradeLifecycleAnalyticsSnapshot`
- `SFTSTradeLifecycleAnalyticsStatistics`
- `SFTSTradeLifecycleCombinedAnalyticsSnapshot`
- `SFTSTradeLifecycleConfig`
- `SFTSTradeLifecycleDealSnapshot`
- `SFTSTradeLifecycleDistributionConfig`
- `SFTSTradeLifecycleDistributionSnapshot`
- `SFTSTradeLifecycleDistributionStatistics`
- `SFTSTradeLifecycleEngineConfig`
- `SFTSTradeLifecycleEngineSnapshot`
- `SFTSTradeLifecycleEngineStatistics`
- `SFTSTradeLifecycleEvent`
- `SFTSTradeLifecycleHealth`
- `SFTSTradeLifecycleIntegratedResult`
- `SFTSTradeLifecycleObservation`
- `SFTSTradeLifecycleRegistrationResult`
- `SFTSTradeLifecycleRegistrationStatistics`
- `SFTSTradeLifecycleSnapshot`
- `SFTSTradeLifecycleStatistics`
- `SFTSTradeLifecycleTransactionRecord`
- `SFTSTradeLifecycleTransactionResult`
- `SFTSTradeLifecycleTransactionStatistics`
- `SFTSTradeLifecycleTransitionRequest`
- `SFTSTradeLifecycleTransitionResult`
- `SFTSTradeLifecycleTransitionStatistics`

**Enumerations**

- `ENUM_FTS_TRADE_LIFECYCLE_ANALYTICS_RESULT`
- `ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS`
- `ENUM_FTS_TRADE_LIFECYCLE_DURATION_BUCKET`
- `ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE`
- `ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE`
- `ENUM_FTS_TRADE_LIFECYCLE_HEALTH`
- `ENUM_FTS_TRADE_LIFECYCLE_OPERATION`
- `ENUM_FTS_TRADE_LIFECYCLE_OUTCOME`
- `ENUM_FTS_TRADE_LIFECYCLE_PROFIT_BUCKET`
- `ENUM_FTS_TRADE_LIFECYCLE_RECONCILIATION_STATE`
- `ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT`
- `ENUM_FTS_TRADE_LIFECYCLE_R_BUCKET`
- `ENUM_FTS_TRADE_LIFECYCLE_STATE`
- `ENUM_FTS_TRADE_LIFECYCLE_TRANSACTION_RESULT`
- `ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON`
- `ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `ClosureRatePercent`, `AverageClosedVolume`, `AverageRealizedProfit`, `FTSTradeLifecycleSafeCurrentTime`, `FTSTradeLifecycleEngineStateToString`
- `FTSTradeLifecycleStateToString`, `FTSTradeLifecycleEventTypeToString`, `FTSTradeLifecycleReasonToString`, `FTSTradeLifecycleCloseClassToString`, `FTSTradeLifecycleStateIsActive`, `FTSTradeLifecycleStateIsTerminal`, `FTSValidateTradeLifecycleTransition`, `FTSValidateTradeLifecycle`
- `FTSValidateTradeLifecycleEvent`, `FTSValidateTradeLifecycleStatistics`, `FTSValidateTradeLifecycleSnapshot`, `FTSResolveTradeLifecycleState`, `FTSBuildTradeLifecycleFromManagedPosition`, `AcceptanceRatePercent`, `RejectionRatePercent`, `FTSTradeLifecycleRegistrationResultToString`
- `FTSValidateTradeLifecycleRegistrationResult`, `FTSValidateTradeLifecycleRegistrationStatistics`, `FindIndexByLifecycleIdInternal`, `FindIndexByManagedPositionIdInternal`, `FindIndexByPositionTicketInternal`, `FindIndexByExecutionRecordIdInternal`, `FindIndexByExecutionIdInternal`, `MatchesFilter`
- `CopyFiltered`, `Initialize`, `Register`, `Update`, `FindByLifecycleId`, `FindByManagedPositionId`, `FindByPositionTicket`, `FindByExecutionRecordId`
- `FindByExecutionId`, `ContainsLifecycleId`, `ContainsManagedPositionId`, `ContainsPositionTicket`, `ContainsExecutionRecordId`, `ContainsExecutionId`, `CopyAll`, `CopyActive`
- `CopyClosed`, `CopyArchived`, `LifecycleCount`, `ActiveCount`, `ClosedCount`, `ArchivedCount`, `Shutdown`, `IsInitialized`
- `IncrementRejectionStatistic`, `RejectRegistration`, `RegisterManagedPosition`, `UpdateLifecycle`, `GetByLifecycleId`, `GetByManagedPositionId`, `GetByPositionTicket`, `GetByExecutionRecordId`
- `GetByExecutionId`, `GetRegistrationStatistics`, `SuccessRatePercent`, `FTSTradeLifecycleTransitionResultToString`, `FTSResolveTradeLifecycleEventType`, `FTSResolveTradeLifecycleCloseClass`, `FTSValidateTradeLifecycleTransitionReason`, `FTSValidateTradeLifecycleTransitionRequest`
- `FTSValidateTradeLifecycleTransitionResult`, `FTSValidateTradeLifecycleTransitionStatistics`, `HasAppliedPartialExit`, `ResolveStateFromManagedPosition`, `BuildTransitionRequest`, `ApplyTransition`, `RejectTransition`, `IncrementDestinationStatistic`
- `SynchronizeManagedPosition`, `TransitionExplicitly`, `GetTransitionStatistics`, `ProcessingRatePercent`, `FTSTradeLifecycleTransactionResultToString`, `FTSResolveLifecycleReasonFromDealReason`, `FTSValidateTradeLifecycleDealSnapshot`, `FTSValidateTradeLifecycleTransactionResult`
- `FTSValidateTradeLifecycleTransactionStatistics`, `IsDealTransaction`, `ContainsDealTicket`, `CaptureDeal`, `ArchiveRecord`, `PopulateResultBase`, `IncrementClosureStatistic`, `ProcessTradeTransaction`
- `CopyTransactionHistory`, `GetSynchronizationStatistics`, `TransactionRecordCount`, `WinRatePercent`, `LossRatePercent`, `BreakevenRatePercent`, `AverageNetProfit`, `AverageWinningTrade`
- `AverageLosingTrade`, `ProfitFactor`, `Expectancy`, `AverageRMultiple`, `AverageMFER`, `AverageMAER`, `AverageDurationSeconds`, `FTSTradeLifecycleOutcomeToString`
- `FTSTradeLifecycleAnalyticsResultToString`, `FTSResolveTradeLifecycleOutcome`, `FTSValidateTradeLifecycleObservation`, `FTSValidateTradeLifecycleAnalyticsRecord`, `FTSValidateTradeLifecycleAnalyticsResult`, `FTSValidateTradeLifecycleAnalyticsStatistics`, `FTSValidateTradeLifecycleAnalyticsSnapshot`, `FindObservationIndex`
- `FindRecordIndex`, `IncrementCloseClassStatistic`, `UpdateStreaks`, `RejectProcessing`, `ApplyObservationToRecord`, `ApplyRecordToStatistics`, `ObserveLifecycle`, `ProcessClosedLifecycle`
- `GetObservation`, `GetRecord`, `CopyRecords`, `GetStatistics`, `GetSnapshot`, `ObservationCount`, `RecordCount`

## `Liquidity/FTS_LiquidityEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`
- `Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`
- `Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh`

**Classes**

- `CFTSEqualLiquidityDetector`
- `CFTSLiquidityDiagnosticsFacade`
- `CFTSLiquidityEngine`
- `CFTSLiquidityPoolDetector`
- `CFTSLiquidityQueryFacade`
- `CFTSLiquidityScoringEngine`
- `CFTSLiquiditySweepDetector`

**Structures**

- `SFTSCommittedLiquidityEvent`
- `SFTSCommittedLiquiditySnapshot`
- `SFTSEqualLiquidityCluster`
- `SFTSEqualLiquidityDetectionResult`
- `SFTSLiquidityDiagnosticReport`
- `SFTSLiquidityEngineConfig`
- `SFTSLiquidityEngineSnapshot`
- `SFTSLiquidityEventHistory`
- `SFTSLiquidityPool`
- `SFTSLiquidityPoolDetectionResult`
- `SFTSLiquidityPoolHistory`
- `SFTSLiquidityPoolLifecycleUpdate`
- `SFTSLiquidityScoreBreakdown`
- `SFTSLiquidityScoredPool`
- `SFTSLiquidityScoringResult`
- `SFTSLiquiditySourceReference`
- `SFTSLiquidityStateResult`
- `SFTSLiquidityStatistics`
- `SFTSLiquiditySweep`
- `SFTSLiquiditySweepDetectionResult`

**Enumerations**

- `ENUM_FTS_LIQUIDITY_COMMIT_STATE`
- `ENUM_FTS_LIQUIDITY_CONFIRMATION_MODE`
- `ENUM_FTS_LIQUIDITY_ENGINE_STATE`
- `ENUM_FTS_LIQUIDITY_EVENT_TYPE`
- `ENUM_FTS_LIQUIDITY_POOL_STATE`
- `ENUM_FTS_LIQUIDITY_SCOPE`
- `ENUM_FTS_LIQUIDITY_SIDE`
- `ENUM_FTS_LIQUIDITY_SOURCE_TYPE`
- `ENUM_FTS_LIQUIDITY_STRENGTH`

**Callable method/function names observed**

- `Reset`, `ContainsPrice`, `ZoneWidth`, `IsTargetable`, `Validate`, `FTSBuildLiquidityEventFingerprint`, `SetDefaults`, `ScanSuccessRatePercent`
- `SweepConfirmationRatePercent`, `FTSLiquiditySideToString`, `FTSLiquiditySourceTypeToString`, `FTSLiquidityScopeToString`, `FTSLiquidityPoolStateToString`, `FTSLiquidityEventTypeToString`, `FTSLiquidityConfirmationModeToString`, `FTSLiquidityStrengthToString`
- `FTSLiquidityEngineStateToString`, `FTSValidateLiquiditySourceReference`, `FTSValidateLiquidityPool`, `FTSValidateLiquiditySweep`, `FTSLiquidityPoolToString`, `FTSLiquiditySweepToString`, `HasPool`, `FTSValidateLiquidityPoolDetectionResult`
- `FTSLiquidityPoolDetectionResultToString`, `SafeCurrentTime`, `NormalizeToTickSize`, `ValidateInputSwings`, `ResolveLiquiditySide`, `ResolveSourceType`, `ResolveScope`, `IsScopeEnabled`
- `IsSourceEnabled`, `BuildSourceReference`, `BuildPool`, `ContainsDuplicatePool`, `AppendPool`, `CountPool`, `Initialize`, `Shutdown`
- `Detect`, `IsInitialized`, `Symbol`, `PointSize`, `TickSize`, `EqualityTolerancePrice`, `ZoneHalfWidthPrice`, `NextPoolId`
- `HasTouch`, `HasSupersededPoolIndex`, `FTSValidateEqualLiquidityCluster`, `FTSValidateEqualLiquidityDetectionResult`, `FTSEqualLiquidityDetectionResultToString`, `ResolveSide`, `IsSideEnabled`, `AppendClusterIndex`
- `BuildCluster`, `MarkClusterAssigned`, `BuildEqualPool`, `ContainsDuplicateEqualPool`, `AppendSupersededIndex`, `FindSupersededPools`, `HasEvent`, `HasPoolUpdate`
- `FTSValidateLiquidityPoolLifecycleUpdate`, `FTSValidateLiquiditySweepDetectionResult`, `FTSLiquiditySweepDetectionResultToString`, `ValidateInputs`, `IsTerminalPool`, `BarTouchesPool`, `BarPenetratesPool`, `BarClosesThroughPool`
- `BarClosesBackInside`, `ResolvePenetrationPrice`, `ResolvePenetrationDistance`, `ResolveRejectionDistance`, `PoolBreakDirection`, `PoolReversalDirection`, `FindStructureConfirmation`, `ClassifyPenetration`
- `BuildEvent`, `ApplyEventToPool`, `ApplyExpiry`, `BuildExpiryEvent`, `ContainsDuplicateEvent`, `AppendEvent`, `SortEventsChronologically`, `CountEvent`
- `SweepTolerancePrice`, `CloseRejectionPrice`, `NextEventId`, `HasScoredPool`, `IsAccepted`, `FTSValidateLiquidityScoreBreakdown`, `FTSValidateLiquidityScoredPool`, `FTSValidateLiquidityScoringResult`
- `FTSLiquidityScoreBreakdownToString`, `FTSLiquidityScoringResultToString`, `ClampScore`, `ScoreScope`, `ScoreEqualLevel`, `ScoreTouches`, `ScoreSourceStructure`, `ScoreLifecycle`
- `ScoreAge`, `ScoreProximity`, `ScoreTrendAlignment`, `ScoreTerminalPenalty`, `ResolveStrength`, `ScorePool`, `CountStrength`, `Score`
- `GetStrongestAcceptedPool`, `MinimumAcceptedScore`, `ResolveMarketPrice`, `RecordFailure`, `RecordPerformance`, `QueuePendingLiquidityEvent`, `FindPoolById`, `PublishLiquidityEvent`
- `ValidateDependencies`, `IsSupersededPoolIndex`, `AppendCandidatePool`, `CandidatePoolComesAfter`, `SortCandidatePoolsChronologically`, `MergeCandidatePools`, `FindPersistentPoolIndex`, `FindPersistentEventIndex`
- `AssignPersistentPoolIds`, `CommitPools`, `CommitEvents`, `RebuildLifecycleStatistics`, `UpdateSnapshot`, `Name`, `Configure`, `Start`
- `Stop`, `Refresh`, `GetPool`, `GetEvent`, `GetLatestEvent`, `GetStrongestPool`

## `MarketContext/FTS_MarketContextEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSMarketContextEngine`

**Structures**

- `SFTSDealingRange`
- `SFTSMarketContextConfig`
- `SFTSMarketContextEvent`
- `SFTSMarketContextSnapshot`
- `SFTSMarketContextStatistics`

**Enumerations**

- `ENUM_FTS_DEALING_RANGE_DIRECTION`
- `ENUM_FTS_MARKET_CONTEXT_ENGINE_STATE`
- `ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE`
- `ENUM_FTS_MARKET_CONTEXT_LOCATION`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `FTSMarketContextLocationToString`, `FTSDealingRangeDirectionToString`, `FTSBuildDealingRangeFingerprint`, `FTSBuildMarketContextEventFingerprint`, `NormalizePrice`
- `IsOperational`, `AddEvent`, `ResolveLocation`, `RebuildSnapshot`, `Configure`, `Initialize`, `Start`, `Stop`
- `Shutdown`, `BindClosedBarCycle`, `BindCommittedDealingRange`, `InvalidateActiveRange`, `Refresh`, `State`, `IsRunning`, `EventCount`
- `GetActiveRange`, `GetSnapshot`, `GetEvent`, `Statistics`, `Describe`

## `MarketData/FTS_MarketDataEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`

**Classes**

- `CFTSMarketDataEngine`

**Structures**

- `SFTSBar`
- `SFTSMarketDataConfig`
- `SFTSMarketDataSnapshot`
- `SFTSMarketDataStatistics`

**Callable method/function names observed**

- `SetDefaults`, `Validate`, `Reset`, `IsBullish`, `IsBearish`, `IsDoji`, `Range`, `Body`
- `UpperWick`, `LowerWick`, `MedianPrice`, `TypicalPrice`, `WeightedPrice`, `BodyPercent`, `UpperWickPercent`, `LowerWickPercent`
- `RefreshSuccessRatePercent`, `FullLoadSuccessRatePercent`, `SafeCurrentTime`, `RecordPerformance`, `ReportFailure`, `ValidateRuntimeContext`, `PrepareSymbol`, `ValidateRawRate`
- `ValidateHistory`, `UpdateSnapshot`, `PublishMarketDataEvent`, `LoadFullHistory`, `UpdateCurrentBar`, `BuildBar`, `Configure`, `Name`
- `Initialize`, `Start`, `Stop`, `Shutdown`, `HealthCheck`, `Refresh`, `ReloadHistory`, `GetBar`
- `GetRate`, `CopyCachedRates`, `CopyBars`, `FindBarShift`, `HasBar`, `BarCount`, `UsableBarCount`, `FirstUsableShift`
- `IsInitialized`, `IsRunning`, `IsValid`, `Snapshot`, `Statistics`, `SummaryText`, `StatisticsText`

## `MarketStructure/FTS_MarketStructureEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`
- `Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`

**Classes**

- `CFTSMarketStructureDiagnosticsFacade`
- `CFTSMarketStructureEngine`
- `CFTSMarketStructureQueryFacade`
- `CFTSStructureBreakDetector`
- `CFTSStructureClassifier`
- `CFTSSwingDetector`

**Structures**

- `SFTSCommittedStructureEvent`
- `SFTSMarketStructureBreakHistory`
- `SFTSMarketStructureConfig`
- `SFTSMarketStructureDiagnosticReport`
- `SFTSMarketStructureEngineSnapshot`
- `SFTSMarketStructureRuntimeOptimization`
- `SFTSMarketStructureSnapshot`
- `SFTSMarketStructureStateResult`
- `SFTSMarketStructureStatistics`
- `SFTSMarketStructureSwingHistory`
- `SFTSProtectedPivot`
- `SFTSStructureBreak`
- `SFTSStructureBreakDetectionResult`
- `SFTSStructureBreakEvent`
- `SFTSStructureClassificationResult`
- `SFTSStructureStateMachine`
- `SFTSStructureVisualizationGeometry`
- `SFTSSwingDetectionResult`
- `SFTSSwingPoint`

**Enumerations**

- `ENUM_FTS_BREAK_DIRECTION`
- `ENUM_FTS_BREAK_TYPE`
- `ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE`
- `ENUM_FTS_MARKET_STRUCTURE_UPDATE_MODE`
- `ENUM_FTS_MARKET_TREND`
- `ENUM_FTS_PIVOT_OWNERSHIP`
- `ENUM_FTS_PROTECTED_PIVOT_STATE`
- `ENUM_FTS_STRUCTURE_CLASSIFICATION`
- `ENUM_FTS_STRUCTURE_EVENT_COMMIT_STATE`
- `ENUM_FTS_STRUCTURE_GEOMETRY_TYPE`
- `ENUM_FTS_STRUCTURE_POINT_TYPE`

**Callable method/function names observed**

- `Reset`, `SetDefaults`, `Validate`, `HasSwing`, `FTSPivotOwnershipToString`, `FTSStructurePointTypeToString`, `FTSStructureClassificationToString`, `FTSMarketTrendToString`
- `FTSStructureBreakTypeToString`, `FTSValidateSwingPoint`, `FTSSwingPointToString`, `FTSValidateSwingDetectionResult`, `SafeCurrentTime`, `ValidateInputBars`, `IsConfirmedSwingHigh`, `IsConfirmedSwingLow`
- `BuildSwingPoint`, `AppendSwing`, `Initialize`, `Shutdown`, `Detect`, `DetectCandidate`, `IsInitialized`, `SwingStrength`
- `Ownership`, `MinimumRequiredBars`, `FTSValidateStructureClassificationResult`, `FTSStructureClassificationResultToString`, `NormalizeToTickSize`, `ComparePrice`, `ValidateInput`, `ClassifyHigh`
- `ClassifyLow`, `InferTrend`, `CountClassification`, `Classify`, `Symbol`, `TickSize`, `EqualityTolerancePrice`, `EqualPointTolerance`
- `FTSStructureGeometryToString`, `HasBreak`, `FTSBreakDirectionToString`, `FTSBuildStructureEventFingerprint`, `FTSValidateStructureBreakEvent`, `FTSStructureBreakEventToString`, `FTSValidateStructureBreakDetectionResult`, `ValidateInputs`
- `DeriveTrendBeforeSwing`, `IsBullishBreak`, `IsBearishBreak`, `FindFirstBreakBar`, `ClassifyBreakType`, `DirectionToTrend`, `BuildBreakEvent`, `AppendBreak`
- `SortBreaksChronologically`, `ContainsBrokenSwing`, `UsesCloseConfirmation`, `BreakTolerancePrice`, `IsActive`, `IsConsumed`, `FTSValidateProtectedPivot`, `FTSValidateStructureStateMachine`
- `FTSMarketStructureEngineStateToString`, `SymbolTickSize`, `PriceTolerance`, `RecordFailure`, `RecordPerformance`, `PublishStructureEvent`, `ValidateDependencies`, `ContainsPersistentInternalPivot`
- `CountCommittedInternalClassification`, `PublishLiquidityEqualityHandoff`, `CommitInternalPivot`, `ContainsPersistentSwing`, `ContainsPersistentBreak`, `CountCommittedClassification`, `CommitSwing`, `QueuePendingStructureEvent`
- `CommitBreak`, `CommitInternalAnalysis`, `CommitInternalBreaks`, `CommitAnalysis`, `ActivateProtectedPivot`, `ConsumeProtectedPivot`, `ApplyConfirmedPivotToState`, `TransitionBreakType`
- `AppendStateMachineBreak`, `BuildStructureVisualizationGeometry`, `BuildCommittedEventPayload`, `BuildStateMachineBreakEvent`, `RunStructureStateMachine`, `BuildCacheSignature`, `ValidateClosedBarCache`, `CacheRequiresReconstruction`
- `ApplyIncrementalConfirmedPivots`, `ProcessIncrementalStateBar`, `IncrementalRefresh`, `SelectLatestCommittedEvent`, `UpdateSnapshot`, `Name`, `Configure`, `Start`
- `Stop`, `FullReconstructionRefresh`, `Refresh`, `RequestReconstruction`, `RuntimeOptimizationState`, `GetProtectedHigh`, `GetProtectedLow`, `HasProtectedHigh`
- `HasProtectedLow`, `StructureState`, `GetInternalPivot`, `CopyInternalPivots`, `GetSwing`, `GetInternalBreak`, `InternalBreakCount`, `GetBreak`
- `GetLatestSwing`, `GetLatestBreak`, `CopySwings`, `CopyBreaks`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`
- `Trend`, `InternalPivotCount`, `SwingCount`, `BreakCount`, `RefreshCycle`, `State`, `IsRunning`, `IsValid`
- `SummaryText`, `BindClosedBarCycle`, `PendingStructureEventCount`, `GetPendingStructureEvent`, `CopyRuntimeSnapshot`, `CopyCommittedStructureEvents`, `GetLatestConfirmationStructureEvent`, `GetCommittedStructureEvent`
- `CommittedStructureEventCount`, `CommitPendingStructureEvents`, `RejectPendingStructureEvents`, `FTSValidateMarketStructureConfiguration`, `FTSValidateMarketStructureStatistics`, `FTSValidateMarketStructureEngineSnapshot`, `FTSValidateMarketStructureSwingHistory`, `FTSValidateMarketStructureBreakHistory`
- `FTSIsDirectionalMarketStructureTrend`, `FTSIsBullishMarketStructureTrend`, `FTSIsBearishMarketStructureTrend`, `ValidateState`, `GetState`, `GetLatestSwingHigh`

## `Optimization/FTS_OptimizationEngine.mqh`

**Direct includes**

- `Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh`

**Classes**

- `CFTSOptimizationCandidateGenerator`
- `CFTSOptimizationConstraintValidator`
- `CFTSOptimizationEngine`
- `CFTSOptimizationFitnessEvaluator`
- `CFTSOptimizationParameterRegistry`
- `CFTSOptimizationRankingEngine`

**Structures**

- `SFTSOptimizationCandidate`
- `SFTSOptimizationConfig`
- `SFTSOptimizationConstraintFinding`
- `SFTSOptimizationEngineHealth`
- `SFTSOptimizationEngineStatistics`
- `SFTSOptimizationEvaluationHistoryRecord`
- `SFTSOptimizationEvaluationPackage`
- `SFTSOptimizationEvaluatorStatistics`
- `SFTSOptimizationFitness`
- `SFTSOptimizationGeneratorStatistics`
- `SFTSOptimizationOperationResult`
- `SFTSOptimizationParameterDefinition`
- `SFTSOptimizationParameterValue`
- `SFTSOptimizationRankedCandidate`
- `SFTSOptimizationRankingStatistics`
- `SFTSOptimizationRecommendation`
- `SFTSOptimizationRegistryStatistics`
- `SFTSOptimizationValidatorStatistics`

**Enumerations**

- `ENUM_FTS_OPTIMIZATION_CANDIDATE_STATE`
- `ENUM_FTS_OPTIMIZATION_COMPARISON_RESULT`
- `ENUM_FTS_OPTIMIZATION_CONSTRAINT_CATEGORY`
- `ENUM_FTS_OPTIMIZATION_CONSTRAINT_SEVERITY`
- `ENUM_FTS_OPTIMIZATION_ENGINE_STATE`
- `ENUM_FTS_OPTIMIZATION_EVALUATION_STAGE`
- `ENUM_FTS_OPTIMIZATION_GENERATION_MODE`
- `ENUM_FTS_OPTIMIZATION_OBJECTIVE_DIRECTION`
- `ENUM_FTS_OPTIMIZATION_PARAMETER_TYPE`
- `ENUM_FTS_OPTIMIZATION_RECOMMENDATION_STATE`
- `ENUM_FTS_OPTIMIZATION_RESULT`

**Callable method/function names observed**

- `FTSOptimizationEngineStateToString`, `FTSOptimizationResultToString`, `FTSOptimizationParameterTypeToString`, `FTSOptimizationGenerationModeToString`, `FTSOptimizationCandidateStateToString`, `FTSOptimizationEvaluationStageToString`, `FTSOptimizationIsFinite`, `FTSOptimizationClamp`
- `FTSOptimizationSafeDivide`, `FTSOptimizationSafePercent`, `FTSOptimizationNormalize`, `FTSOptimizationAlmostEqual`, `FTSOptimizationRoundToStep`, `FTSOptimizationIsStepAligned`, `FTSOptimizationSafeCurrentTime`, `FTSOptimizationHashString`
- `FTSOptimizationCanonicalDouble`, `Reset`, `SetDefaults`, `TotalObjectiveWeight`, `Validate`, `CanonicalValue`, `FTSValidateOptimizationConfig`, `FTSValidateOptimizationParameterDefinition`
- `FTSValidateOptimizationParameterValue`, `FTSValidateOptimizationCandidate`, `FTSValidateOptimizationConstraintFinding`, `FTSValidateOptimizationEvaluationPackage`, `FTSValidateOptimizationFitness`, `FTSValidateOptimizationRankedCandidate`, `FTSValidateOptimizationRecommendation`, `FTSOptimizationValidateValueAgainstDefinition`
- `FTSOptimizationNormalizeParameterValue`, `FTSOptimizationSortParameterValues`, `FTSOptimizationBuildCandidateFingerprint`, `FTSOptimizationCompareCandidates`, `FTSValidateOptimizationRegistryStatistics`, `FTSValidateOptimizationGeneratorStatistics`, `FTSValidateOptimizationValidatorStatistics`, `FTSValidateOptimizationEvaluatorStatistics`
- `FTSValidateOptimizationRankingStatistics`, `FTSValidateOptimizationEngineStatistics`, `RecordFailure`, `ResolveOperationId`, `FindIndexByIdInternal`, `FindIndexByKeyInternal`, `ValidateDefinitionForRegistration`, `CheckCanonicalDuplicates`
- `BuildSuccessOperationResult`, `BuildFailureOperationResult`, `ResolveElapsedMicroseconds`, `Initialize`, `RegisterParameter`, `RegisterParameters`, `GetParameterById`, `GetParameterByKey`
- `GetParameterByIndex`, `CopyParameters`, `CopyEnabledParameters`, `CopyRiskSensitiveParameters`, `HasParameterId`, `HasParameterKey`, `ParameterCount`, `EnabledParameterCount`
- `RiskSensitiveParameterCount`, `Capacity`, `RemainingCapacity`, `GetStatistics`, `IsInitialized`, `Clear`, `Shutdown`, `RecordLatency`
- `ResolveCandidateIdentity`, `NextRandomValue`, `RandomIndex`, `CopyCandidateInternal`, `ParameterValuesEqual`, `CandidatesEqual`, `FindCandidateIndexByIdInternal`, `FindCandidateIndexByFingerprintInternal`
- `DuplicateExistsInternal`, `FindProvidedValueIndex`, `DefinitionValueCount`, `BuildValueFromDiscreteIndex`, `BuildRandomValue`, `BuildCurrentValue`, `BuildCandidate`, `StoreCandidate`
- `AppendCandidateToOutput`, `GenerateExplicitCandidate`, `GenerateRandomCandidate`, `GenerateRandomCandidates`, `EstimateGridCandidateCount`, `GenerateGridCandidates`, `GenerateHybridCandidates`, `GetCandidateById`
- `GetCandidateByFingerprint`, `CopyCandidates`, `FingerprintExists`, `CandidateCount`, `AddFinding`, `FindDefinitionIndexByKey`, `FindValueIndexById`, `FindValueIndexByKey`
- `GetValueAsDouble`, `ValidateLessThanRule`, `ValidateLessThanOrEqualRule`, `ValidateCrossParameterRules`, `BuildOperationResult`, `ValidateCandidate`, `CopyFindings`, `FindingCount`
- `HasCapitalSafetyVeto`, `SampleRatio`, `CalculateSampleSufficiency`, `ScoreSignedMetric`, `CalculateProfitFactorScore`, `CalculateDrawdownScore`, `CalculateExecutionScore`, `CalculateRiskScore`
- `CalculateRecoveryScore`, `CalculateWeightedScore`, `RecordEvaluationStage`, `EvaluateCandidate`, `GetLatestFitness`, `HasEvaluation`, `FTSCopyOptimizationCandidate`, `FTSValidateOptimizationEvaluationHistoryRecord`
- `FTSValidateOptimizationEngineHealth`, `CandidateEligible`, `RecordTieBreak`, `SwapCandidates`, `RankCandidates`, `BuildRecommendation`, `GetBestCandidate`, `GetCandidateByRank`
- `CopyRankedCandidates`, `GetRecommendation`, `HasRanking`

## `OrderBlock/FTS_OrderBlockEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`
- `Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh`
- `Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh`
- `Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh`

**Classes**

- `CFTSOrderBlockCandidateDetector`
- `CFTSOrderBlockConfirmationEngine`
- `CFTSOrderBlockDiagnosticsFacade`
- `CFTSOrderBlockEngine`
- `CFTSOrderBlockLifecycleEngine`
- `CFTSOrderBlockQueryFacade`
- `CFTSOrderBlockScoringEngine`
- `accounting`
- `is`
- `must`
- `to`

**Structures**

- `SFTSCommittedOrderBlockEvent`
- `SFTSCommittedOrderBlockSnapshot`
- `SFTSOrderBlock`
- `SFTSOrderBlockCandidateDetectionResult`
- `SFTSOrderBlockConfirmationDecision`
- `SFTSOrderBlockConfirmationResult`
- `SFTSOrderBlockDiagnosticReport`
- `SFTSOrderBlockDisplacement`
- `SFTSOrderBlockEngineConfig`
- `SFTSOrderBlockEngineSnapshot`
- `SFTSOrderBlockEvent`
- `SFTSOrderBlockEventHistory`
- `SFTSOrderBlockHistory`
- `SFTSOrderBlockLifecycleResult`
- `SFTSOrderBlockLifecycleUpdate`
- `SFTSOrderBlockLiquidityReference`
- `SFTSOrderBlockOrigin`
- `SFTSOrderBlockScoreBreakdown`
- `SFTSOrderBlockScoredBlock`
- `SFTSOrderBlockScoringResult`
- `SFTSOrderBlockStateResult`
- `SFTSOrderBlockStatistics`
- `SFTSOrderBlockStructureReference`

**Enumerations**

- `ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE`
- `ENUM_FTS_ORDER_BLOCK_CLASS`
- `ENUM_FTS_ORDER_BLOCK_COMMIT_STATE`
- `ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE`
- `ENUM_FTS_ORDER_BLOCK_DIRECTION`
- `ENUM_FTS_ORDER_BLOCK_ENGINE_STATE`
- `ENUM_FTS_ORDER_BLOCK_EVENT_TYPE`
- `ENUM_FTS_ORDER_BLOCK_INVALIDATION_MODE`
- `ENUM_FTS_ORDER_BLOCK_MITIGATION_MODE`
- `ENUM_FTS_ORDER_BLOCK_SCOPE`
- `ENUM_FTS_ORDER_BLOCK_SOURCE_TYPE`
- `ENUM_FTS_ORDER_BLOCK_STATE`
- `ENUM_FTS_ORDER_BLOCK_STRENGTH`

**Callable method/function names observed**

- `Reset`, `ContainsPrice`, `IsTargetable`, `IsTerminal`, `Validate`, `FTSBuildOrderBlockLifecycleFingerprint`, `SetDefaults`, `ScanSuccessRatePercent`
- `CandidateConfirmationRatePercent`, `FTSOrderBlockDirectionToString`, `FTSOrderBlockScopeToString`, `FTSOrderBlockClassToString`, `FTSOrderBlockSourceTypeToString`, `FTSOrderBlockStateToString`, `FTSOrderBlockEventTypeToString`, `FTSOrderBlockStrengthToString`
- `FTSOrderBlockBoundaryModeToString`, `FTSOrderBlockConfirmationModeToString`, `FTSOrderBlockEngineStateToString`, `FTSValidateOrderBlockStructureReference`, `FTSValidateOrderBlockLiquidityReference`, `FTSValidateOrderBlockOrigin`, `FTSValidateOrderBlockDisplacement`, `FTSValidateOrderBlock`
- `FTSValidateOrderBlockEvent`, `FTSOrderBlockToString`, `FTSOrderBlockEventToString`, `HasCandidate`, `FTSValidateOrderBlockCandidateDetectionResult`, `FTSOrderBlockCandidateDetectionResultToString`, `SafeCurrentTime`, `NormalizeToTickSize`
- `ValidateInputs`, `ResolveDirection`, `ResolveClass`, `ResolveScope`, `IsDirectionEnabled`, `IsScopeEnabled`, `IsClassEnabled`, `FindBreakBarIndex`
- `IsOpposingOriginBar`, `EvaluateOriginImpulseCandidate`, `EvaluateBaseReconstructionCandidate`, `FindOriginBarIndex`, `BuildOrigin`, `BuildStructureReference`, `BuildDisplacement`, `RefineExecutableZone`
- `BuildZone`, `BuildCandidate`, `ContainsDuplicateCandidate`, `AppendCandidate`, `CountCandidate`, `Initialize`, `Shutdown`, `Detect`
- `IsInitialized`, `Symbol`, `PointSize`, `TickSize`, `ZonePaddingPrice`, `InvalidationBufferPrice`, `NextCandidateId`, `HasConfirmedBlock`
- `HasDecision`, `HasEvent`, `FTSValidateOrderBlockConfirmationDecision`, `FTSValidateOrderBlockConfirmationResult`, `FTSOrderBlockConfirmationResultToString`, `HasValidStructureConfirmation`, `IsLiquidityDirectionCompatible`, `IsLiquidityTimeCompatible`
- `IsLiquidityStructureCompatible`, `FindBestLiquidityEvent`, `BuildLiquidityReference`, `ResolveRequirements`, `EvaluateConfirmationPolicy`, `BuildDecision`, `BuildConfirmationEvent`, `BuildActivationEvent`
- `ConfirmCandidate`, `AppendConfirmedBlock`, `AppendEvent`, `SortEventsChronologically`, `CountConfirmedBlock`, `Confirm`, `ConfirmationMode`, `NextEventId`
- `HasUpdate`, `FTSValidateOrderBlockLifecycleUpdate`, `FTSValidateOrderBlockLifecycleResult`, `FTSOrderBlockLifecycleResultToString`, `NormalizeLifecycleUpdateTerminalState`, `IsTerminalBlock`, `BarTouchesBlock`, `ResolveMitigationPrice`
- `CalculatePenetratedDepth`, `CalculateMitigationPercent`, `BarInvalidatesBlock`, `ResolveInvalidationPrice`, `BuildEvent`, `ContainsDuplicateEvent`, `AppendUniqueEvent`, `ApplyTouch`
- `ApplyPartialMitigation`, `ApplyFullMitigation`, `ApplyInvalidation`, `ApplyExpiry`, `ApplyArchival`, `CountUpdatedBlockState`, `Process`, `MitigationMode`
- `InvalidationMode`, `HasScoredBlock`, `IsAccepted`, `FTSValidateOrderBlockScoreBreakdown`, `FTSValidateOrderBlockScoredBlock`, `FTSValidateOrderBlockScoringResult`, `FTSOrderBlockScoreBreakdownToString`, `FTSOrderBlockScoringResultToString`
- `ClampScore`, `ScoreStructure`, `ScoreLiquidity`, `ScoreDisplacement`, `ScoreParentBaseQuality`, `ScoreExecutableRefinement`, `ScoreOriginQuality`, `ScoreFreshness`
- `ScoreMitigation`, `ScoreProximity`, `ScoreTrendAlignment`, `ScoreTerminalPenalty`, `ResolveStrength`, `ScoreBlock`, `CountStrength`, `Score`
- `GetStrongestAcceptedBlock`, `GetNearestAcceptedBlock`, `MinimumAcceptedScore`, `EmitStructuralAuditLine`, `LogStructuralAudit`, `LogQualityScoring`, `ResolveMarketPrice`, `RecordFailure`
- `RecordPerformance`, `FindPersistentBlockById`, `QueuePendingOrderBlockEvent`, `PublishOrderBlockEvent`

## `Portfolio/FTS_PortfolioEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`

**Classes**

- `CFTSPortfolioAccountEngine`
- `CFTSPortfolioEngine`
- `CFTSPortfolioExposureEngine`
- `CFTSPortfolioLimitCoordinator`
- `CFTSPortfolioRegistry`
- `from`
- `to`

**Structures**

- `SFTSPortfolioAccountInput`
- `SFTSPortfolioAccountRefreshResult`
- `SFTSPortfolioAccountSnapshot`
- `SFTSPortfolioAccountState`
- `SFTSPortfolioAccountStatistics`
- `SFTSPortfolioConfig`
- `SFTSPortfolioDirectionExposure`
- `SFTSPortfolioExposureBuildResult`
- `SFTSPortfolioExposureSnapshot`
- `SFTSPortfolioExposureState`
- `SFTSPortfolioExposureStatistics`
- `SFTSPortfolioHealth`
- `SFTSPortfolioLimitCoordinatorSnapshot`
- `SFTSPortfolioLimitCoordinatorStatistics`
- `SFTSPortfolioLimitEvaluation`
- `SFTSPortfolioMarginState`
- `SFTSPortfolioPosition`
- `SFTSPortfolioRefreshResult`
- `SFTSPortfolioRegistryOperationResult`
- `SFTSPortfolioRegistrySnapshot`
- `SFTSPortfolioRegistryStatistics`
- `SFTSPortfolioSafetyDecision`
- `SFTSPortfolioSnapshot`
- `SFTSPortfolioStatistics`
- `SFTSPortfolioSymbolExposure`

**Enumerations**

- `ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT`
- `ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE`
- `ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS`
- `ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT`
- `ENUM_FTS_PORTFOLIO_DATA_SOURCE`
- `ENUM_FTS_PORTFOLIO_ENGINE_STATE`
- `ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT`
- `ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS`
- `ENUM_FTS_PORTFOLIO_HEALTH`
- `ENUM_FTS_PORTFOLIO_LIMIT_RESULT`
- `ENUM_FTS_PORTFOLIO_LIMIT_TYPE`
- `ENUM_FTS_PORTFOLIO_MARGIN_CLASS`
- `ENUM_FTS_PORTFOLIO_OPERATION`
- `ENUM_FTS_PORTFOLIO_POSITION_STATE`
- `ENUM_FTS_PORTFOLIO_REFRESH_RESULT`
- `ENUM_FTS_PORTFOLIO_REGISTRY_RESULT`
- `ENUM_FTS_PORTFOLIO_SAFETY_STATUS`

**Callable method/function names observed**

- `FTSPortfolioSafeCurrentTime`, `FTSPortfolioSafePercent`, `FTSPortfolioNonNegative`, `FTSPortfolioEngineStateToString`, `FTSPortfolioHealthToString`, `FTSPortfolioPositionStateToString`, `FTSPortfolioExposureClassToString`, `FTSPortfolioMarginClassToString`
- `FTSPortfolioConcentrationClassToString`, `FTSPortfolioDirectionToString`, `SetDefaults`, `Validate`, `Reset`, `HasLimitBreach`, `AverageRefreshMicroseconds`, `FTSValidatePortfolioPosition`
- `FTSValidatePortfolioAccountState`, `FTSValidatePortfolioSymbolExposure`, `FTSValidatePortfolioDirectionExposure`, `FTSValidatePortfolioExposureState`, `FTSValidatePortfolioMarginState`, `FTSValidatePortfolioLimitEvaluation`, `FTSValidatePortfolioStatistics`, `FTSValidatePortfolioHealth`
- `FTSValidatePortfolioSnapshot`, `RegistrationSuccessRatePercent`, `UpdateSuccessRatePercent`, `FTSPortfolioRegistryResultToString`, `FTSPortfolioPositionStateIsActive`, `FTSPortfolioPositionStateIsTerminal`, `FTSValidatePortfolioPositionTransition`, `FTSValidatePortfolioRegistryOperationResult`
- `FTSValidatePortfolioRegistryStatistics`, `FTSValidatePortfolioRegistrySnapshot`, `FindIndexByPortfolioPositionId`, `FindIndexByManagedPositionId`, `FindIndexByLifecycleId`, `FindIndexByExecutionRecordId`, `FindIndexByPositionTicket`, `AllocateOperationId`
- `IdentityMatches`, `BuildOperationResult`, `UpdatePeakStatistics`, `RejectRegistration`, `ValidateIntegrity`, `Initialize`, `RegisterPosition`, `UpdatePosition`
- `MarkReconciliationRequired`, `MarkClosed`, `ArchivePosition`, `GetByPortfolioPositionId`, `GetByManagedPositionId`, `GetByLifecycleId`, `GetByExecutionRecordId`, `GetByPositionTicket`
- `CopyAll`, `CopyFiltered`, `CopyActive`, `CopyClosed`, `CopyArchived`, `CopyReconciliationRequired`, `CopyBySymbol`, `GetStatistics`
- `GetSnapshot`, `PositionCount`, `ActiveCount`, `ClosedCount`, `ArchivedCount`, `ReconciliationCount`, `IsInitialized`, `Shutdown`
- `BuildSuccessRatePercent`, `AverageBuildMicroseconds`, `FTSPortfolioExposureBuildResultToString`, `FTSResolvePortfolioExposureClass`, `FTSResolvePortfolioConcentrationClass`, `FTSValidatePortfolioExposureBuildResult`, `FTSValidatePortfolioExposureStatistics`, `FTSValidatePortfolioExposureSnapshot`
- `FindSymbolIndex`, `InitializeDirectionCandidate`, `InitializeSymbolCandidate`, `ResolveSignedNotional`, `ValidateSourcePosition`, `AggregateDirection`, `AggregateSymbol`, `FinalizeDirection`
- `FinalizeSymbol`, `RejectBuild`, `RebuildExposure`, `GetPortfolioExposure`, `GetSymbolExposure`, `GetDirectionExposure`, `CopySymbolExposures`, `GrossNotional`
- `NetNotional`, `SignedNetNotional`, `GrossExposurePercent`, `NetExposurePercent`, `SymbolCount`, `ActivePositionCount`, `ReconciliationRequired`, `IsExposureAvailable`
- `RefreshSuccessRatePercent`, `FTSPortfolioAccountRefreshSourceToString`, `FTSPortfolioAccountRefreshResultToString`, `FTSResolvePortfolioMarginClass`, `FTSValidatePortfolioAccountInput`, `FTSValidatePortfolioAccountRefreshResult`, `FTSValidatePortfolioAccountStatistics`, `FTSValidatePortfolioAccountSnapshot`
- `CaptureBrokerInput`, `CalculateDrawdown`, `BuildAccountCandidate`, `BuildMarginCandidate`, `UpdateSuccessfulStatistics`, `RecordRefreshLatency`, `RejectRefresh`, `ProcessInput`
- `RefreshFromBroker`, `RefreshInjected`, `GetAccountState`, `GetMarginState`, `Balance`, `Equity`, `Margin`, `FreeMargin`
- `MarginLevelPercent`, `MarginUsagePercent`, `BalanceDrawdownPercent`, `EquityDrawdownPercent`, `PeakBalance`, `PeakEquity`, `HasMarginLimitBreach`, `HasDrawdownLimitBreach`
- `CapitalSafetyVeto`, `IsStateAvailable`, `SuccessRatePercent`, `AverageEvaluationMicroseconds`, `FTSPortfolioSafetyStatusToString`, `FTSPortfolioCoordinatorResultToString`, `FTSValidatePortfolioSafetyDecision`, `FTSValidatePortfolioLimitCoordinatorStatistics`
- `FTSValidatePortfolioLimitCoordinatorSnapshot`, `RecordLatency`, `WarningThreshold`, `AddEvaluation`, `CountEvaluations`, `ResolvePrimaryReason`, `RecordVetoStatistics`, `CommitEvaluations`
- `RejectEvaluation`, `Evaluate`, `GetLatestDecision`, `CopyLatestEvaluations`, `HasWarning`, `HasBreach`, `HasDecision`

## `Position/FTS_PositionManagementEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh`

**Classes**

- `CFTSBreakEvenEngine`
- `CFTSBrokerPositionSnapshotProvider`
- `CFTSManagedPositionRegistry`
- `CFTSPartialExitEngine`
- `CFTSPositionActionArchiveCoordinator`
- `CFTSPositionActionExecutionCoordinator`
- `CFTSPositionActionExecutor`
- `CFTSPositionActionHistory`
- `CFTSPositionActionOrderChecker`
- `CFTSPositionActionPreparationCoordinator`
- `CFTSPositionActionRecordBuilder`
- `CFTSPositionActionResultInterpreter`
- `CFTSPositionActionRetryController`
- `CFTSPositionBrokerConstraintsProvider`
- `CFTSPositionBrokerSynchronizer`
- `CFTSPositionDuplicateActionGuard`
- `CFTSPositionIdentifierMap`
- `CFTSPositionManagementEngine`
- `CFTSPositionModificationValidator`
- `CFTSPositionReconciliationEngine`
- `CFTSPositionRegistrationAdapter`
- `CFTSPositionRegistryCoordinator`
- `CFTSPositionRequestBuilder`
- `CFTSPositionRuleEvaluationCoordinator`
- `CFTSPositionStateMachine`
- `CFTSPositionStatisticsAggregator`
- `CFTSPositionTradeTransactionSynchronizer`
- `CFTSTrailingStopEngine`

**Structures**

- `SFTSBrokerPositionSnapshot`
- `SFTSManagedPosition`
- `SFTSPositionActionCheckResult`
- `SFTSPositionActionHistorySnapshot`
- `SFTSPositionActionIntent`
- `SFTSPositionActionRecord`
- `SFTSPositionActionRejection`
- `SFTSPositionActionRequest`
- `SFTSPositionActionResult`
- `SFTSPositionActionRetryDecision`
- `SFTSPositionBrokerConstraints`
- `SFTSPositionIdentifierMapRecord`
- `SFTSPositionLatencyStatistics`
- `SFTSPositionManagementConfig`
- `SFTSPositionManagementCycleResult`
- `SFTSPositionManagementSnapshot`
- `SFTSPositionPartialExitConfig`
- `SFTSPositionPartialExitRuntime`
- `SFTSPositionReconciliationItem`
- `SFTSPositionReconciliationReport`
- `SFTSPositionReconciliationStatistics`
- `SFTSPositionRejectionStatistics`
- `SFTSPositionStatistics`
- `SFTSPositionTransactionEvent`
- `SFTSPositionTransactionStatistics`

**Enumerations**

- `ENUM_FTS_BREAK_EVEN_STATE`
- `ENUM_FTS_MANAGED_POSITION_STATE`
- `ENUM_FTS_PARTIAL_EXIT_STATE`
- `ENUM_FTS_POSITION_ACTION_STATE`
- `ENUM_FTS_POSITION_ACTION_TYPE`
- `ENUM_FTS_POSITION_CLOSE_REASON`
- `ENUM_FTS_POSITION_DIRECTION`
- `ENUM_FTS_POSITION_ENGINE_STATE`
- `ENUM_FTS_POSITION_EVENT_TYPE`
- `ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE`
- `ENUM_FTS_POSITION_RECOVERY_STATE`
- `ENUM_FTS_POSITION_REJECTION_REASON`
- `ENUM_FTS_POSITION_RETRY_POLICY`
- `ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE`
- `ENUM_FTS_TRAILING_STATE`

**Callable method/function names observed**

- `Reset`, `Validate`, `SetDefaults`, `SuccessRatePercent`, `AverageActionLatencyMicroseconds`, `FTSPositionEngineStateToString`, `FTSManagedPositionStateToString`, `FTSPositionDirectionToString`
- `FTSPositionActionTypeToString`, `FTSPositionRejectionReasonToString`, `FTSResolvePositionDirection`, `FTSValidateManagedPosition`, `FTSValidatePositionActionIntent`, `FTSValidatePositionActionResult`, `FTSValidatePositionStatistics`, `FTSValidatePositionManagementSnapshot`
- `FTSPositionSafeCurrentTime`, `FTSResolveBrokerPositionDirection`, `FTSValidateBrokerPositionSnapshot`, `Initialize`, `CaptureByTicket`, `CaptureBySymbol`, `Shutdown`, `IsInitialized`
- `Build`, `FindIndexByTicketInternal`, `FindIndexByManagedIdInternal`, `Register`, `Update`, `FindByTicket`, `FindByManagedId`, `ContainsTicket`
- `ContainsExecutionRecord`, `ContainsExecutionId`, `ActiveCount`, `CopyAll`, `CopyActive`, `PositionCount`, `Synchronize`, `MarkBrokerPositionMissing`
- `RegisterExecution`, `RefreshByTicket`, `RefreshAll`, `GetByTicket`, `GetByManagedId`, `FTSPositionFavorableMovePrice`, `FTSPositionCurrentRiskReward`, `FTSPositionStopImprovesProtection`
- `FTSPositionStopImprovementPoints`, `FTSPositionVolumeDigits`, `FTSPositionNormalizeVolumeDown`, `FTSPositionVolumeIsAligned`, `Resolve`, `Apply`, `Evaluate`, `ResolveEligibleIndex`
- `HasLaterEnabledLevel`, `EvaluateBreakEven`, `EvaluateTrailing`, `EvaluatePartialExit`, `RefreshState`, `FTSValidatePositionBrokerConstraints`, `FTSPositionNormalizePrice`, `FTSPositionPriceIsAligned`
- `Capture`, `PricesMatch`, `IsDuplicate`, `Reject`, `ResolveCloseFillingMode`, `BuildComment`, `Prepare`, `FTSValidatePositionActionRequest`
- `FTSPositionRetcodeAccepted`, `FTSPositionRetcodeToString`, `FTSPositionClassifyRetcode`, `FTSPositionReasonIsTransient`, `FTSPositionRetryPolicyPermits`, `FTSValidatePositionActionRetryDecision`, `Check`, `Interpret`
- `ElapsedMicroseconds`, `Execute`, `IsExecuting`, `FTSPositionTransactionEventTypeToString`, `FTSValidatePositionTransactionEvent`, `FindManagedPositionIndex`, `FindManagedPositionIndexByIdentifier`, `ClassifyTransactionType`
- `IsDealTransaction`, `IsOrderTransaction`, `IsHistoryTransaction`, `ReadDealMetadata`, `ResolveDirectionFromDealType`, `ResolveCloseEventType`, `ArchiveEvent`, `UpdateStatistics`
- `Process`, `CopyEvents`, `GetLatestEvent`, `GetStatistics`, `ClearEvents`, `ResetStatistics`, `EventCount`, `FTSPositionReconciliationItemTypeToString`
- `FTSValidatePositionIdentifierMapRecord`, `FTSValidatePositionReconciliationItem`, `FindIndexByIdentifierInternal`

## `Recovery/FTS_RecoveryEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Position/FTS_PositionManagementEngine.mqh`
- `Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh`
- `Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh`
- `Failure_To_Success/Core/FTS_PostExecutionRecoveryContract.mqh`

**Classes**

- `CFTSRecoveryBrokerDiscovery`
- `CFTSRecoveryDecisionEngine`
- `CFTSRecoveryDuplicateDetector`
- `CFTSRecoveryEngine`
- `CFTSRecoveryExecutionCoordinator`
- `CFTSRecoveryMissingPositionCoordinator`
- `CFTSRecoveryPositionMapper`
- `CFTSRecoveryRegistry`
- `CFTSRecoverySafetyCoordinator`
- `CFTSRecoveryStateReconstructor`

**Structures**

- `SFTSRecoveryBrokerPosition`
- `SFTSRecoveryComponentOutcome`
- `SFTSRecoveryConfig`
- `SFTSRecoveryDecisionEvaluationResult`
- `SFTSRecoveryDecisionRecord`
- `SFTSRecoveryDecisionStatistics`
- `SFTSRecoveryDiscoveryResult`
- `SFTSRecoveryDiscoveryStatistics`
- `SFTSRecoveryDuplicateEvaluationResult`
- `SFTSRecoveryDuplicateStatistics`
- `SFTSRecoveryEngineStatistics`
- `SFTSRecoveryExecutionBatchResult`
- `SFTSRecoveryExecutionRecord`
- `SFTSRecoveryExecutionStatistics`
- `SFTSRecoveryExpectedPosition`
- `SFTSRecoveryHealth`
- `SFTSRecoveryItem`
- `SFTSRecoveryMappingResult`
- `SFTSRecoveryMappingStatistics`
- `SFTSRecoveryMissingEvaluationResult`
- `SFTSRecoveryMissingStatistics`
- `SFTSRecoveryReconstructionBuildResult`
- `SFTSRecoveryReconstructionPlan`
- `SFTSRecoveryReconstructionStatistics`
- `SFTSRecoveryRegistryOperationResult`
- `SFTSRecoveryRegistryStatistics`
- `SFTSRecoveryRunResult`
- `SFTSRecoverySafetyEvaluationResult`
- `SFTSRecoverySafetyFinding`
- `SFTSRecoverySafetySnapshot`
- `SFTSRecoverySafetyStatistics`
- `SFTSRecoverySnapshot`
- `SFTSRecoveryStatistics`

**Enumerations**

- `ENUM_FTS_RECOVERY_COMPONENT_RESULT`
- `ENUM_FTS_RECOVERY_DATA_SOURCE`
- `ENUM_FTS_RECOVERY_DECISION`
- `ENUM_FTS_RECOVERY_DECISION_EVALUATION_RESULT`
- `ENUM_FTS_RECOVERY_DISCOVERY_RESULT`
- `ENUM_FTS_RECOVERY_DUPLICATE_RESULT`
- `ENUM_FTS_RECOVERY_ENGINE_STATE`
- `ENUM_FTS_RECOVERY_EXECUTION_BATCH_RESULT`
- `ENUM_FTS_RECOVERY_EXECUTION_RESULT`
- `ENUM_FTS_RECOVERY_HEALTH`
- `ENUM_FTS_RECOVERY_ITEM_STATUS`
- `ENUM_FTS_RECOVERY_ITEM_TYPE`
- `ENUM_FTS_RECOVERY_MAPPING_RESULT`
- `ENUM_FTS_RECOVERY_MATCH_RESULT`
- `ENUM_FTS_RECOVERY_MISSING_RESULT`
- `ENUM_FTS_RECOVERY_MODE`
- `ENUM_FTS_RECOVERY_REASON`
- `ENUM_FTS_RECOVERY_RECONSTRUCTION_ACTION`
- `ENUM_FTS_RECOVERY_RECONSTRUCTION_RESULT`
- `ENUM_FTS_RECOVERY_RECONSTRUCTION_STATUS`
- `ENUM_FTS_RECOVERY_REGISTRY_RESULT`
- `ENUM_FTS_RECOVERY_RESULT`
- `ENUM_FTS_RECOVERY_RUN_RESULT`
- `ENUM_FTS_RECOVERY_RUN_STAGE`
- `ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE`
- `ENUM_FTS_RECOVERY_SAFETY_RESULT`
- `ENUM_FTS_RECOVERY_SAFETY_SEVERITY`
- `ENUM_FTS_RECOVERY_TRIGGER`

**Callable method/function names observed**

- `FTSRecoverySafeCurrentTime`, `FTSRecoverySafePercent`, `FTSRecoveryEngineStateToString`, `FTSRecoveryHealthToString`, `FTSRecoveryModeToString`, `FTSRecoveryItemStatusToString`, `FTSRecoveryDecisionToString`, `FTSRecoveryReasonToString`
- `SetDefaults`, `Validate`, `Reset`, `ScanSuccessRatePercent`, `ReconstructionSuccessRatePercent`, `AverageScanMicroseconds`, `FTSValidateRecoveryConfig`, `FTSValidateRecoveryBrokerPosition`
- `FTSValidateRecoveryExpectedPosition`, `FTSValidateRecoveryItem`, `FTSValidateRecoveryDecisionRecord`, `FTSValidateRecoveryStatistics`, `FTSValidateRecoveryHealth`, `FTSValidateRecoverySnapshot`, `FTSRecoveryRegistryResultToString`, `FTSRecoveryDiscoveryResultToString`
- `FTSRecoveryMappingResultToString`, `FTSValidateRecoveryRegistryOperationResult`, `FTSValidateRecoveryDiscoveryResult`, `FTSValidateRecoveryMappingResult`, `FindExpectedIndexById`, `FindExpectedIndexByTicket`, `FindExpectedIndexByManagedId`, `FindExpectedIndexByLifecycleId`
- `FindExpectedIndexByPortfolioId`, `FindExpectedIndexByExecutionId`, `FindBrokerIndexByDiscoveryId`, `FindBrokerIndexByTicket`, `AllocateOperationId`, `BuildOperationResult`, `UpdatePeaks`, `Initialize`
- `RegisterExpectedPosition`, `RegisterBrokerPosition`, `LoadExpectedPositions`, `LoadBrokerPositions`, `GetExpectedById`, `GetExpectedByTicket`, `GetBrokerByDiscoveryId`, `GetBrokerByTicket`
- `CopyExpectedPositions`, `CopyBrokerPositions`, `GetStatistics`, `ClearExpected`, `ClearBroker`, `ExpectedCount`, `BrokerCount`, `IsInitialized`
- `Shutdown`, `RecordLatency`, `ClassifyOwnership`, `CaptureSelectedPosition`, `ShouldInclude`, `FinalizeResult`, `DiscoverFromBroker`, `DiscoverInjected`
- `ResolvePoint`, `PriceDifferencePoints`, `CountTicketMatches`, `CountFallbackMatches`, `AppendItem`, `BuildComparisonItem`, `BuildUnmatchedBrokerItem`, `BuildDuplicateItem`
- `BuildMissingExpectedItem`, `BuildMappings`, `CopyItems`, `GetItemById`, `ItemCount`, `IsMappingAvailable`, `Clear`, `SuccessRatePercent`
- `AverageEvaluationMicroseconds`, `AverageBuildMicroseconds`, `FTSRecoveryDecisionEvaluationResultToString`, `FTSRecoveryReconstructionActionToString`, `FTSRecoveryReconstructionStatusToString`, `FTSRecoveryReconstructionResultToString`, `FTSValidateRecoveryDecisionEvaluationResult`, `FTSValidateRecoveryReconstructionPlan`
- `FTSValidateRecoveryReconstructionBuildResult`, `FTSValidateRecoveryDecisionStatistics`, `FTSValidateRecoveryReconstructionStatistics`, `ReconstructionModeEnabled`, `BuildDecision`, `AppendCandidateDecision`, `CommitDecisions`, `Evaluate`
- `CopyDecisions`, `GetDecisionById`, `GetDecisionByItemId`, `DecisionCount`, `CapitalSafetyVeto`, `ReconciliationRequired`, `HasDecisions`, `ApplyBrokerRecord`
- `ApplyExpectedRecord`, `ApplyDecisionClassification`, `BuildPlan`, `AppendCandidatePlan`, `CommitPlans`, `BuildPlans`, `CopyPlans`, `GetPlanById`
- `GetPlanByDecisionId`, `PlanCount`, `HasPlans`, `AverageExecutionMicroseconds`, `FTSRecoveryExecutionResultToString`, `FTSRecoveryComponentResultToString`, `FTSRecoveryExecutionBatchResultToString`, `FTSValidateRecoveryComponentOutcome`
- `FTSValidateRecoveryExecutionRecord`, `FTSValidateRecoveryExecutionBatchResult`, `FTSValidateRecoveryExecutionStatistics`, `FindRecordIndexByPlanId`, `FindOutcomeIndex`, `ComponentResultSuccessful`, `BuildDeterministicOutcome`, `ApplyPlanIdentity`
- `BuildExecutionRecord`, `BuildDuplicateRecord`, `AppendCandidateRecord`, `CommitRecords`, `UpdateComponentStatistics`, `ExecutePlans`, `ExecutePlansDeterministic`, `CopyExecutionRecords`
- `GetExecutionRecordById`, `GetExecutionRecordByPlanId`, `ExecutionRecordCount`, `HasExecutionRecords`

## `Risk/FTS_RiskManagementEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/Entry/FTS_EntryEngine.mqh`
- `Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh`

**Classes**

- `CFTSRiskAccountStateProvider`
- `CFTSRiskAccountValidator`
- `CFTSRiskBrokerConstraintsProvider`
- `CFTSRiskBrokerValidator`
- `CFTSRiskBudgetCalculator`
- `CFTSRiskDecisionBuilder`
- `CFTSRiskDecisionEngine`
- `CFTSRiskDiagnosticsFacade`
- `CFTSRiskDuplicateApprovalGuard`
- `CFTSRiskExposureProvider`
- `CFTSRiskExposureValidator`
- `CFTSRiskLossLimitValidator`
- `CFTSRiskManagementEngine`
- `CFTSRiskMarginValidator`
- `CFTSRiskPositionSizer`
- `CFTSRiskQueryFacade`

**Structures**

- `SFTSRiskAccountState`
- `SFTSRiskBrokerConstraints`
- `SFTSRiskBudget`
- `SFTSRiskCurrentState`
- `SFTSRiskDecision`
- `SFTSRiskDecisionHistory`
- `SFTSRiskDiagnosticReport`
- `SFTSRiskEngineConfig`
- `SFTSRiskEngineSnapshot`
- `SFTSRiskExposureState`
- `SFTSRiskLossLimitResult`
- `SFTSRiskMarginResult`
- `SFTSRiskPositionSize`
- `SFTSRiskRejection`
- `SFTSRiskStatistics`

**Enumerations**

- `ENUM_FTS_POSITION_SIZE_METHOD`
- `ENUM_FTS_RISK_BASE`
- `ENUM_FTS_RISK_DECISION`
- `ENUM_FTS_RISK_DECISION_STATE`
- `ENUM_FTS_RISK_ENGINE_STATE`
- `ENUM_FTS_RISK_REJECTION_REASON`
- `ENUM_FTS_RISK_SEVERITY`

**Callable method/function names observed**

- `Reset`, `SetDefaults`, `Validate`, `IsApproved`, `AverageApprovedRiskMoney`, `AverageApprovedVolume`, `FTSRiskEngineStateToString`, `FTSRiskDecisionToString`
- `FTSRiskSeverityToString`, `FTSRiskRejectionReasonToString`, `FTSValidateRiskRejection`, `FTSValidateRiskAccountState`, `FTSValidateRiskBrokerConstraints`, `FTSValidateRiskExposureState`, `FTSValidateRiskBudget`, `FTSValidateRiskPositionSize`
- `FTSValidateRiskMarginResult`, `FTSValidateRiskLossLimitResult`, `FTSValidateRiskDecision`, `FTSRiskDecisionToText`, `FTSRiskSafeCurrentTime`, `FTSRiskTradingDayStart`, `FTSRiskVolumeDigits`, `FTSRiskNormalizeVolumeDown`
- `FTSRiskIsVolumeStepAligned`, `ResetTradingDay`, `UpdatePeaks`, `Initialize`, `Capture`, `SetDailyBaselines`, `SetPeakState`, `GetLatest`
- `Shutdown`, `IsInitialized`, `TradingDayStart`, `LastSnapshotTime`, `ResolveBaseAmount`, `Calculate`, `ValidateCandidate`, `ResolveOrderType`
- `CalculateRiskPerLot`, `CalculateActualRisk`, `FTSRiskSecondsOfDay`, `FTSRiskTimeWithinSession`, `FTSRiskIsTradingSessionOpen`, `SetRejection`, `FTSRiskSymbolsAreCurrencyCorrelated`, `ResolvePositionMarkPrice`
- `CalculatePositionRisk`, `FTSRiskIsActiveApproval`, `HasDuplicateApproval`, `AppendRejection`, `AppendGeneratedRejection`, `ResolveFinalState`, `BuildSummary`, `Build`
- `MarkConsumed`, `NextDecisionId`, `AppendTemporaryRejection`, `CreateRejection`, `Evaluate`, `ConsumeApproval`, `ClearAuthoritativeRequestBinding`, `ValidateAuthoritativeRiskRequest`
- `SafeCurrentTime`, `ValidateDependencies`, `ValidateState`, `RecordPerformance`, `RecordFailure`, `LatestDecisionIndex`, `CommitDecision`, `UpdateDecisionStatistics`
- `PublishDecisionEvent`, `LogDecision`, `UpdateSnapshot`, `Name`, `Configure`, `Start`, `Stop`, `EvaluateBoundCandidateInternal`
- `ConsumeDecision`, `ConsumeLatestApproval`, `GetDecision`, `GetLatestDecision`, `GetLatestApprovedDecision`, `GetLatestVetoedDecision`, `CopyDecisions`, `GetCurrentAccountState`
- `GetCurrentExposureState`, `SetDailyAccountBaselines`, `SetAccountPeakState`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`, `DecisionCount`
- `EvaluationCycle`, `State`, `IsRunning`, `IsValid`, `SummaryText`, `HasDecision`, `FTSValidateRiskEngineConfiguration`, `FTSValidateRiskStatistics`
- `FTSValidateRiskEngineSnapshot`, `FTSValidateRiskDecisionHistoryRecord`, `FTSValidateRiskDecisionHistory`, `FTSValidateRiskHistoryContract`, `FTSValidateRiskCapitalSafety`, `FTSIsUsableRiskApproval`, `GetLatestApproval`, `GetLatestVeto`
- `GetState`, `CopyHistory`, `BuildReport`, `ReportText`

## `TimeframeEngine/FTS_PreviousPeriodLevels.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`

**Classes**

- `CFTSPreviousPeriodLevels`

**Structures**

- `SFTSPreviousPeriodLevel`
- `SFTSPreviousPeriodLevelsSnapshot`

**Enumerations**

- `ENUM_FTS_PREVIOUS_PERIOD_TYPE`

**Callable method/function names observed**

- `Reset`, `Validate`, `FTSPreviousPeriodTypeToString`, `FTSPreviousPeriodTimeframe`, `FTSBuildPreviousPeriodFingerprint`, `FTSBuildPreviousLevelsSnapshotFingerprint`, `EnsureSeriesSynchronized`, `ReadCompletedPeriod`
- `RebuildSnapshot`, `Initialize`, `Shutdown`, `Refresh`, `GetPreviousDailyLevels`, `GetPreviousWeeklyLevels`, `GetPreviousMonthlyLevels`, `GetPreviousPeriodLevelsSnapshot`
- `IsInitialized`, `Symbol`, `Describe`

## `TimeframeEngine/FTS_TimeframeEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/Core/FTS_Logger.mqh`
- `Failure_To_Success/Core/FTS_Error.mqh`
- `Failure_To_Success/Core/FTS_Performance.mqh`
- `Failure_To_Success/Core/FTS_ModuleManager.mqh`
- `Failure_To_Success/Core/FTS_EventBus.mqh`
- `Failure_To_Success/Core/FTS_RuntimeContext.mqh`
- `Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh`

**Classes**

- `CFTSTimeframeCache`
- `CFTSTimeframeCacheRegistry`
- `CFTSTimeframeDiagnosticsFacade`
- `CFTSTimeframeEngine`
- `CFTSTimeframeMapper`
- `CFTSTimeframeNewBarDetector`
- `CFTSTimeframeQueryFacade`
- `CFTSTimeframeSynchronizer`

**Structures**

- `SFTSTimeframeBar`
- `SFTSTimeframeBarComparison`
- `SFTSTimeframeBarRange`
- `SFTSTimeframeCacheMetadata`
- `SFTSTimeframeDescriptor`
- `SFTSTimeframeDiagnosticReport`
- `SFTSTimeframeEngineConfig`
- `SFTSTimeframeEngineSnapshot`
- `SFTSTimeframeEngineStatistics`
- `SFTSTimeframeMappingResult`
- `SFTSTimeframeNewBarResult`
- `SFTSTimeframeNewBarState`
- `SFTSTimeframeRefreshResult`
- `SFTSTimeframeSynchronizationResult`

**Enumerations**

- `ENUM_FTS_TIMEFRAME_BAR_POLICY`
- `ENUM_FTS_TIMEFRAME_CACHE_STATE`
- `ENUM_FTS_TIMEFRAME_ENGINE_STATE`
- `ENUM_FTS_TIMEFRAME_HEALTH`
- `ENUM_FTS_TIMEFRAME_MAPPING_MODE`
- `ENUM_FTS_TIMEFRAME_REFRESH_POLICY`
- `ENUM_FTS_TIMEFRAME_RELATION`
- `ENUM_FTS_TIMEFRAME_SYNC_STATE`

**Callable method/function names observed**

- `Reset`, `FirstUsableShift`, `SetDefaults`, `MaximumSynchronizationWaitMilliseconds`, `Validate`, `Range`, `BodySize`, `UpperWick`
- `LowerWick`, `IsBullish`, `IsBearish`, `IsDoji`, `RegistrationSuccessRatePercent`, `SynchronizationSuccessRatePercent`, `RefreshSuccessRatePercent`, `CacheReadSuccessRatePercent`
- `MappingSuccessRatePercent`, `FTSTimeframeEngineStateToString`, `FTSTimeframeSyncStateToString`, `FTSTimeframeCacheStateToString`, `FTSTimeframeRefreshPolicyToString`, `FTSTimeframeMappingModeToString`, `FTSTimeframeRelationToString`, `FTSTimeframeHealthToString`
- `FTSTimeframeSeconds`, `FTSIsValidTimeframe`, `FTSResolveTimeframe`, `FTSTimeframeRelation`, `FTSIsHigherTimeframe`, `FTSIsLowerTimeframe`, `FTSAlignTimeToTimeframe`, `FTSTimeframeBarCloseTime`
- `FTSValidateTimeframeBar`, `FTSBuildTimeframeBar`, `FTSValidateTimeframeDescriptor`, `FTSBuildTimeframeDescriptor`, `FTSTimeframeBarToString`, `FTSTimeframeConfigurationToString`, `SafeCurrentTime`, `IsValidShift`
- `ValidateTemporaryBars`, `CommitBars`, `MarkRefreshFailure`, `Initialize`, `Refresh`, `GetBar`, `CopyBars`, `FindExactOpenTime`
- `FindNearestOlderOpenTime`, `MarkStale`, `ResetCache`, `Shutdown`, `Descriptor`, `Metadata`, `IsInitialized`, `IsValid`
- `IsFresh`, `Timeframe`, `Count`, `NewestBarTime`, `OldestBarTime`, `NewBarDetected`, `IsValidIndex`, `Find`
- `Register`, `RefreshAt`, `GetBarAt`, `CopyBarsAt`, `FindExactOpenTimeAt`, `FindNearestOlderOpenTimeAt`, `MetadataAt`, `DescriptorAt`
- `MarkAllStale`, `ResetCaches`, `Capacity`, `SynchronizedCount`, `ReadyCount`, `StaleCount`, `FailedCount`, `TotalCachedBars`
- `TotalValidBars`, `RequiredCachesReady`, `AllCachesReady`, `RetryDelay`, `CheckSeriesState`, `Synchronize`, `RetryAttempts`, `RetryDelayMilliseconds`
- `ResolveTargetContext`, `BuildMappingResult`, `MapByTime`, `MapSourceBar`, `SeedContext`, `SeedAll`, `CheckContext`, `CheckAll`
- `LastSeenOpenTime`, `RecordPerformance`, `PublishEvent`, `RecordFailure`, `ValidateDependencies`, `UpdateSnapshot`, `ValidateRegistrationDescriptor`, `RefreshContextInternal`
- `RegisterBaseTimeframe`, `Name`, `Configure`, `Start`, `Stop`, `RegisterTimeframe`, `RefreshContext`, `RefreshTimeframe`
- `RefreshAll`, `ProcessRefreshPolicy`, `RefreshFromMarketState`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`, `RefreshCycle`
- `MappingCycle`, `TimeframeCount`, `ContainsTimeframe`, `State`, `IsRunning`, `SummaryText`, `StatisticsText`, `HasBar`
- `FTSTimeframeBarPolicyToString`, `FTSValidateClosedTimeframeBar`, `FTSValidateTimeframeMappingResult`, `FTSValidateTimeframeStatisticsAccounting`, `FTSValidateTimeframeSynchronizationAccounting`, `FTSValidateTimeframeMappingAccounting`, `FTSValidateTimeframeSnapshot`, `FTSCompareTimeframeBars`
- `ValidateState`, `GetClosedBar`, `GetFormingBar`, `CopyClosedBars`, `MapClosedTime`, `MapClosedBar`, `CompareClosedBars`, `BuildReport`
- `ReportText`

## `Visualization/FTS_VisualizationEngine.mqh`

**Direct includes**

- `Failure_To_Success/Core/FTS_Types.mqh`
- `Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh`
- `Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh`
- `Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh`

**Classes**

- `CFTSVisualizationEngine`

**Structures**

- `SFTSVisualizationConfig`
- `SFTSVisualizationDashboardLayout`
- `SFTSVisualizationDashboardRefreshState`
- `SFTSVisualizationDashboardResult`
- `SFTSVisualizationDashboardTheme`
- `SFTSVisualizationFairValueGapZone`
- `SFTSVisualizationLiquidityLevel`
- `SFTSVisualizationMarketAnalysis`
- `SFTSVisualizationMarketAnalysisResult`
- `SFTSVisualizationObjectRecord`
- `SFTSVisualizationOrderBlockZone`
- `SFTSVisualizationPart6GContext`
- `SFTSVisualizationPart6GResult`
- `SFTSVisualizationPartialCloseRecord`
- `SFTSVisualizationPositionResult`
- `SFTSVisualizationPositionSnapshot`
- `SFTSVisualizationRuntimeStatus`
- `SFTSVisualizationStatistics`
- `SFTSVisualizationStructureMarker`
- `SFTSVisualizationTakeProfit`
- `SFTSVisualizationTradePlan`
- `SFTSVisualizationTradePlanResult`

**Enumerations**

- `ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION`
- `ENUM_FTS_VISUALIZATION_FVG_TYPE`
- `ENUM_FTS_VISUALIZATION_HEALTH`
- `ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE`
- `ENUM_FTS_VISUALIZATION_OBJECT_ROLE`
- `ENUM_FTS_VISUALIZATION_ORDER_BLOCK_TYPE`
- `ENUM_FTS_VISUALIZATION_STATE`
- `ENUM_FTS_VISUALIZATION_STRUCTURE_TYPE`
- `ENUM_FTS_VISUALIZATION_TRADE_DIRECTION`

**Callable method/function names observed**

- `FTSVisualizationStateToString`, `FTSVisualizationSafeCurrentTime`, `Reset`, `SetDefaults`, `Validate`, `ShouldDisplay`, `RecordSynchronizationFailure`, `ValidateMarketAnalysisSynchronization`
- `ValidateTradePlanSynchronization`, `ValidateDashboardSynchronization`, `StructureFingerprintRendered`, `RememberStructureFingerprint`, `LiquidityFingerprintRendered`, `RememberLiquidityFingerprint`, `RequiresFiniteSolidSegment`, `RequiresFilledZone`
- `PurgeForbiddenLegacyRendererObjects`, `ValidateRenderedObjectContracts`, `RecordFailure`, `EffectiveChartId`, `SanitizeKey`, `BuildObjectName`, `FindRecordByName`, `FindRecord`
- `ValidateObjectRegistry`, `CleanupOrphanedOwnedObjects`, `FinalizeObjectRegistry`, `RegisterObject`, `ApplyCommonProperties`, `VisualizationZOrder`, `Redraw`, `RemoveRecordAt`
- `DeleteRecordAt`, `ClampOpacityPercent`, `RuntimeDirectionText`, `BooleanText`, `GateText`, `HealthText`, `MarketBiasText`, `BuildDashboardLayout`
- `DashboardRowY`, `IsDashboardRole`, `ClearRegisteredDashboardObjects`, `PrepareDashboardFramework`, `UpsertDashboardCell`, `UpsertDashboardSection`, `UpsertDashboardField`, `UpsertDashboardPanel`
- `UpsertDashboardRow`, `TradeDirectionText`, `ResolveDigits`, `IsTradePlanRole`, `IsLegacyTradePlanObjectName`, `ClearRegisteredTradePlanObjects`, `CleanupLegacyTradePlanChartObjects`, `ClearTradePlanObjects`
- `StructureMarkerText`, `IsRawSwingLabel`, `IsSignificantSwingLabel`, `IsStructureBreakMarker`, `ActiveStructureMarkerCount`, `ShouldRenderStructureMarker`, `StructureSegmentStartTime`, `StructureSegmentEndTime`
- `StructureSegmentLabelTime`, `IsEqualLiquidity`, `IsLiquidityExpired`, `IsLiquidityDisplayable`, `ShouldRenderLiquidityLevel`, `LiquidityLabelText`, `LiquidityEndTime`, `LiquidityHalfHeight`
- `IsFairValueGapDisplayable`, `ShouldRenderFairValueGap`, `FairValueGapLabelText`, `IsOrderBlockDisplayable`, `ShouldRenderOrderBlock`, `OrderBlockLabelText`, `TradePlanEndTime`, `FurthestEnabledTarget`
- `IsAnalysisRole`, `KeyExistsInAnalysis`, `RemoveStaleAnalysisObjects`, `IsPositionRole`, `ClearPositionObjects`, `PositionObjectExpected`, `PruneStalePositionObjects`, `ValidatePositionSynchronization`
- `PositionDisplayEndTime`, `UpsertPositionLevel`, `UpsertPositionMarker`, `ResetMarketRendererSynchronization`, `RehydrateCachedMarketAnalysis`, `Configure`, `Initialize`, `Start`
- `UpsertLabel`, `UpsertHorizontalLine`, `IsLegacyStructureObjectName`, `ClearRegisteredStructureObjects`, `CleanupLegacyStructureChartObjects`, `PrepareStructureRenderer`, `UpsertStructureSegment`, `UpsertChartText`
- `UpsertRectangle`, `DeleteObject`, `ClearAll`, `IsLegacyLiquidityObjectName`, `ClearLegacyLiquidityObjects`, `IsLegacyOrderBlockObjectName`, `ClearLegacyOrderBlockObjects`, `IsLegacyFairValueGapObjectName`
- `ClearLegacyFairValueGapObjects`, `RenderPart6GContext`, `RenderMarketAnalysis`, `ClearMarketAnalysis`, `DisplayedAnalysisId`, `UpsertTradeLevelSegment`, `ShouldRenderTradePlan`, `TradePlanLifecycleText`
- `TradePlanRMultiple`, `ValidateTradePlanGeometry`, `UpsertTradeLevelLabel`, `RenderTradePlan`, `ClearTradePlan`, `DisplayedCandidateId`, `DashboardPriceText`, `DashboardVolumeText`
- `DashboardPercentText`, `DashboardRMultipleText`, `DeleteDashboardKeys`, `RenderRuntimeDashboard`, `RenderPositionLifecycle`, `ProcessChartEvent`, `Stop`, `Shutdown`
- `IsConfigured`, `IsInitialized`, `IsRunning`, `IsOperational`, `HasCachedMarketAnalysis`, `RehydrationAttempts`, `RehydrationSuccesses`, `RehydrationFailures`
- `State`, `ObjectCount`, `LastError`, `Configuration`, `Statistics`, `CopyObjectRegistry`

# Appendix B — Cross-Engine Responsibility Matrix

| Concern | Producer/Owner | Authorized Consumer | Prohibited Consumer Behavior |
| --- | --- | --- | --- |
| Runtime symbol/timeframe | Runtime Context | All engines | Caching a contradictory identity without generation validation. |
| Price bars/ticks | Market Data / Timeframe | Analysis and management engines | Direct ad-hoc history reads that bypass cache/reference policy. |
| Indicator values | Indicator Engine | Analysis engines | Treating indicator output as order authority. |
| Structure pivots/breaks | Market Structure | Liquidity, OB, Confirmation, Visualization | Reclassifying or mutating producer-owned events. |
| Liquidity pools/events | Liquidity | OB, Confirmation, Visualization | Creating execution signals directly. |
| Order Blocks | Order Block | Confirmation, Entry context, Visualization | Modifying zone lifecycle outside owner. |
| Fair Value Gaps | FVG | Confirmation, Visualization | Treating a gap as a standalone trade. |
| Premium/discount | Market Context | Confirmation, Visualization | Opening a trade from context alone. |
| Confirmation | Confirmation | Scheduler/Entry, Visualization | Entry bypass without permit. |
| Entry candidate | Entry | Risk adapter, Visualization | Direct broker execution. |
| Risk decision/plan | Risk | Execution adapter, Persistence, Visualization | Consumer modification of approved prices/volume. |
| Broker request | Execution | Broker, Lifecycle | Other engines invoking OrderSend. |
| Live position actions | Position Management | Broker, Lifecycle | Analysis engines modifying positions. |
| Trade provenance | Lifecycle | Portfolio, Recovery, Analytics, Visualization | Backward/ambiguous state transition. |
| Account exposure/veto | Portfolio | Integration gates, Risk context, Dashboard | Entry/Execution bypass. |
| Reconciliation | Recovery | Integration gates, Position/Lifecycle | Ignoring mismatches to keep trading open. |
| Chart objects | Visualization | MT5 chart only | Any non-Visualization component creating objects. |
| System gates | Integration coordinators | Root EA and runtime routes | Engines opening their own global trading authority. |

# Appendix C — Standard Engine Lifecycle Contract

Every runtime engine follows the same conceptual lifecycle, even where exact enum names differ.

```mermaid
stateDiagram-v2
    [*] --> Unconfigured
    Unconfigured --> Configured: Configure and validate policy
    Configured --> Initialized: Allocate/register/warm dependencies
    Initialized --> Running: Start
    Running --> Synchronized: Required state current
    Synchronized --> Running: Normal refresh
    Running --> Degraded: Optional or transient issue
    Degraded --> Running: Recovery succeeds
    Running --> Failed: Critical internal failure
    Synchronized --> Failed: Critical validation/commit failure
    Running --> Stopped: Stop
    Synchronized --> Stopped: Stop
    Degraded --> Stopped: Stop
    Failed --> Stopped: Controlled rollback
    Stopped --> Shutdown: Release all resources
    Shutdown --> [*]
```

Lifecycle invariants:

- `Start` is illegal before successful `Initialize`.
- Operational/synchronized is stronger than running.
- A stopped or shutdown engine cannot publish current authority.
- `Shutdown` must be idempotent and release handles, timers, owned memory, files and chart objects.
- Reverse-order shutdown mirrors dependency order.
- A partial initialization failure is rolled back only for components that reached a committed lifecycle state.

# Appendix D — Standard Snapshot Contract

A production snapshot should contain or imply the following fields:

| Field group | Requirement |
| --- | --- |
| Producer identity | Engine/component name and stable producer ID. |
| Market identity | Account where relevant, symbol and timeframe. |
| Cycle identity | Analysis/runtime/recovery/portfolio cycle and generation. |
| Time identity | Canonical reference time and capture/update time. |
| Validity | Reset/default state, populated/valid state, and detailed error/reason. |
| Lifecycle | Configured, initialized, running, synchronized, operational and terminal flags as relevant. |
| Provenance | Upstream commit IDs/fingerprints needed for downstream trust. |
| Data | Immutable copy of the producer's committed externally consumable state. |
| Fingerprint | Deterministic hash over authoritative fields. |

Snapshot consumers must validate before use, never retain authority beyond freshness policy, and never mutate the snapshot into producer state.

# Appendix E — Standard Transactional Commit Contract

Closed-bar analysis, approved-plan handoffs, execution consumption, lifecycle registration and gate commits use the following conceptual pattern:

1. Begin a uniquely identified operation/cycle.
2. Validate prerequisite state and upstream currency.
3. Build candidate changes in temporary or transaction-scoped state.
4. Validate all candidate records and fingerprints.
5. Commit owned state atomically.
6. Publish the committed result/event.
7. Produce a receipt/snapshot for downstream consumption.
8. On any failure before completion, rollback or mark partial commit/reconciliation required.
9. Make repeated processing idempotent through operation/cycle/transaction identity.

# Appendix F — Production Test Scenario Catalogue

| ID | Scenario | Expected result |
| --- | --- | --- |
| CFG-001 | Invalid risk percentage or contradictory configuration | Configure fails; all gates remain closed. |
| RT-001 | Terminal disconnected under strict connection requirement | Startup fails or safely waits according to policy; no new trading. |
| MD-001 | Insufficient bars | Analysis pending/fails with explicit market-data reason. |
| TF-001 | Required timeframe history unavailable | Required confirmation dependency not current; no permit. |
| MS-001 | Same pivot presented twice | Deduplicated or rejected; no duplicate BOS/CHoCH. |
| MS-002 | Break wick without required close | No close-confirmed BOS/CHoCH. |
| LQ-001 | Equal highs inside tolerance | One valid buy-side pool with deterministic membership. |
| LQ-002 | Sweep then reclaim | Correct event lifecycle and direction. |
| OB-001 | Candidate lacks causal break provenance | Rejected; no active OB. |
| OB-002 | Valid OB mitigated/consumed | Monotonic lifecycle and one terminal event. |
| FVG-001 | Three-bar bullish imbalance | Valid bullish FVG with correct bounds. |
| CONF-001 | Stale required evidence | NO TRADE; rejection records freshness reason. |
| CONF-002 | Execution bar open equals committed reference | Temporal validation passes. |
| CONF-003 | Evidence bar opens after reference | Rejected as future evidence. |
| ENTRY-001 | BUY SL above/equal entry | Candidate rejected. |
| ENTRY-002 | TP ladder non-monotonic | Candidate rejected. |
| RISK-001 | Margin/exposure limit exceeded | Risk or Portfolio veto; no execution request. |
| EXEC-001 | Unsupported filling mode | Typed broker-constraint rejection; no blind send. |
| EXEC-002 | Duplicate approved-plan consumption | Second attempt rejected idempotently. |
| POS-001 | Break-even would worsen protection | Action rejected. |
| POS-002 | Partial close below minimum/step | Normalized safely or rejected. |
| LIFE-001 | Duplicate trade transaction | Idempotent; no duplicate lifecycle state. |
| PORT-001 | Margin usage exceeds hard limit | Portfolio veto with observed/warning/limit attribution. |
| REC-001 | Clean account and empty expected state | Recovery completes and gate opens. |
| REC-002 | Existing matching position after restart | Position/lifecycle state reconstructed. |
| REC-003 | Unexpected or duplicate position | Recovery gate closed or management-only policy; explicit finding. |
| INT-001 | Event Bus not running before structure publication | Startup/order corrected; analysis cannot commit until Bus operational. |
| INT-002 | Tick without new bar and no position action | Successful no-op; routing failure count unchanged. |
| INT-003 | Lifecycle snapshot throttled while bounded cache current | Gate remains open using valid cache. |
| INT-004 | Lifecycle cache exceeds hard age and refresh fails | Lifecycle/Trading gates close. |
| VIS-001 | Timeframe/chart change | Owned objects rebuilt without duplicates or stale geometry. |
| SHUT-001 | OnInit fails after partial initialization | Reverse-order cleanup; timer off; no leaked handles/objects. |
| SHUT-002 | Repeated OnDeinit/Shutdown | Idempotent successful cleanup. |

# Appendix G — Release Evidence Package

Every release candidate shall include:

- Canonical source repository archive and file hashes.
- MetaTrader terminal and MetaEditor build numbers.
- Broker/account mode, symbol specifications and execution-mode evidence.
- Effective configuration export and fingerprint.
- Root EA compiler output showing 0 errors and 0 warnings.
- Unit and engine test reports.
- Phase 26 integration test reports and logs.
- Strategy Tester configuration and exported report.
- Backtest, walk-forward, Monte Carlo and regression evidence.
- Forward-test period, incidents and reconciliation results.
- Performance/latency and resource-growth report.
- Known-issue register with severity and disposition.
- Deployment, rollback, recovery and incident runbooks.
- Approved version tag and change log.
