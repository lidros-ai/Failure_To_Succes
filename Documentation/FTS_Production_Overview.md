# Failure_To_Success (FTS) Production Overview

**Document class:** Authoritative Engineering Handbook  
**Platform:** MetaTrader 5 / MQL5  
**Release scope:** FTS v1.0 deterministic institutional trading platform  
**Status:** Active development; Phase 26 System Integration and runtime stabilization  
**AI runtime:** Explicitly excluded from v1.0

> This document defines what FTS is, why it exists, the principles that govern it, and the conditions under which it may be considered production ready. The companion document, FTS_Production_Implementation.md, defines how the repository implements these principles.

## Document Authority and Scope

This handbook is the governing product and architecture specification for the Failure_To_Success platform. It is intended for long-term development, team onboarding, architecture review, code review, validation, maintenance, certification, and future AI preparation. The active repository remains the executable source of truth for exact signatures; this handbook is the source of truth for intent, ownership, safety, and acceptance.

| Authority rule | Required interpretation |
| --- | --- |
| Active repository | The user-designated current repository is authoritative. At the time of this document, that baseline is Failure_To_Success(8).zip. |
| Generated variants | Part-numbered or corrected files are candidates until installed, compiled through the root EA, and proven in runtime logs. |
| Compiler truth | MetaEditor output is authoritative for compile status; target is 0 errors and 0 warnings. |
| Runtime truth | Experts/Journal logs, Strategy Tester outputs, and broker state are authoritative for runtime behavior. |
| Performance truth | No win-rate, drawdown, profit factor, or robustness claim is valid without an actual supplied test result. |

# Executive Summary

Failure_To_Success is an institutional-grade trading platform implemented as a MetaTrader 5 Expert Advisor and a large set of specialized MQL5 engines, coordinators, adapters, snapshots, registries, and validation components. It is intentionally not a single-file strategy and not a visual indicator with order logic attached. The platform separates market observation, Smart Money Concepts analysis, confirmation, entry construction, capital risk, broker execution, position management, lifecycle persistence, portfolio protection, recovery, analytics, diagnostics, visualization, and system integration.

The core product outcome is a deterministic BUY, SELL, or NO TRADE decision accompanied—when actionable—by an Entry price, Stop Loss, TP1, TP2, TP3, risk decision, approved volume, immutable trade plan, broker execution provenance, managed-position state, lifecycle record, portfolio impact, recovery state, analytics, and institutional-quality chart rendering.

FTS v1.0 is designed to fail closed. New trading remains disabled unless Recovery, Portfolio, Lifecycle, Health, Market Analysis, Entry, Risk, and Execution authorities are current and open. Existing-position management may remain active in a controlled management-only mode when new trading is vetoed, because protecting existing capital has priority over generating new exposure.

# Vision

Create a production-certified, deterministic trading platform that expresses institutional Smart Money Concepts as explicit, testable, auditable state transitions rather than discretionary labels. FTS should be capable of operating on valid broker symbols and MT5 timeframes, survive restarts and partial failures, explain every rejection and approval, and provide a trustworthy baseline for future research without sacrificing capital safety.

# Project Objectives

The project objectives are to: provide consistent multi-timeframe market analysis; classify market structure and liquidity; identify and manage order blocks and fair value gaps; form deterministic trade decisions; compute complete trade geometry; preserve risk and execution authority boundaries; manage positions and lifecycle; enforce portfolio-level controls; reconcile broker and repository state after restart; produce complete diagnostics and analytics; render a professional dashboard and chart; and achieve a staged production certification through compile, unit, integration, tester, robustness, regression, forward and production-readiness gates.

# Design Philosophy

FTS is designed around separation of concerns, explicit ownership, immutable evidence, transactional commits, and bounded state. Each engine owns one coherent domain. Cross-engine data travels through validated structures, snapshots, events, adapters, and coordinators. No consumer may infer authority from an upstream engine merely being healthy; authority is granted only by a valid committed result in the current symbol/timeframe/cycle/reference domain.

# Trading Philosophy

The trading philosophy is selective participation rather than constant exposure. Market data must first establish valid structure and liquidity context. Order blocks, fair value gaps, premium/discount and previous period levels are confluence—not isolated signals. Confirmation must produce directional coherence and pass mandatory evidence thresholds. Entry must produce complete geometry. Risk and Portfolio may veto an otherwise attractive setup. NO TRADE is a first-class correct outcome.

# Engineering Philosophy

The engineering philosophy is institutional process over convenience: architecture before code, complete files rather than fragments, one module at a time, explicit assumptions, critical review, deterministic tests, fail-closed behavior, broker-aware validation, performance awareness, and zero fabricated claims. The system must remain understandable months later and maintainable by a team that did not author every engine.

# Institutional Requirements

Institutional quality in this project means provenance, repeatability, traceability, idempotency, bounded resource use, deterministic behavior, explicit state machines, recovery from partial failure, controlled startup/shutdown, separation of trading authorities, complete diagnostics, and evidence-based certification. It does not mean adopting opaque complexity or AI before the deterministic platform is stable.

# Production Goals

The production target is FTS v1.0: a compile-clean, deterministic, broker-aware MT5 Expert Advisor that can be configured, initialized, started, operated, stopped, restarted, tested, and audited without manual code edits or hidden assumptions. Production deployment requires successful Strategy Tester, robustness, regression and forward validation in addition to code completion.

# System Capabilities

| Capability domain | Production capability |
| --- | --- |
| Decision | BUY / SELL / NO TRADE with explicit evidence, score, confidence and rejection reasons. |
| Trade geometry | Entry, Stop Loss, TP1, TP2, TP3, distance, risk/reward and expiry. |
| SMC | Internal/swing structure, HH/HL/LH/LL, BOS, CHoCH, liquidity, sweeps, OB, FVG, premium/equilibrium/discount and previous levels. |
| Multi-timeframe | Registered timeframe caches, as-of mapping, freshness and confluence. |
| Risk | Account/broker/exposure validation, risk budget, position size, margin and loss limits, structural veto. |
| Execution | OrderCheck/OrderSend authority, broker constraints, result mapping and one-time plan consumption. |
| Position | Break-even, trailing, partial/full close and emergency management. |
| Lifecycle | Plan/order/deal/position provenance, transaction routing, checkpointing and durable persistence. |
| Portfolio | Equity, margin usage, margin level, free margin, exposure, concentration and drawdown vetoes. |
| Recovery | Clean restart, existing-position adoption, mismatch detection, reconstruction and reconciliation. |
| Observability | Structured logs, errors, performance timings, engine readiness, analytics and diagnostics. |
| Visualization | Dashboard, SMC geometry and trade-plan rendering with read-only ownership. |

# High-Level Architecture

```mermaid
flowchart TD
    MT5[MetaTrader 5 Events and Broker State] --> ROOT[Failure_To_Success.mq5]
    ROOT --> INT[System Integration Engine]
    INT --> CORE[Core / Domain / Configuration / Runtime]
    CORE --> MD[Market Data]
    MD --> TF[Timeframe and Previous Levels]
    TF --> IND[Indicators]
    IND --> MS[Market Structure]
    MS --> LQ[Liquidity]
    LQ --> OB[Order Blocks]
    TF --> FVG[Fair Value Gaps]
    MS --> MC[Market Context]
    OB --> CONF[Confirmation]
    FVG --> CONF
    MC --> CONF
    CONF --> ENTRY[Entry]
    ENTRY --> RISK[Risk]
    RISK --> EXEC[Execution]
    EXEC --> POS[Position Management]
    POS --> LIFE[Trade Lifecycle]
    LIFE --> PORT[Portfolio]
    LIFE --> REC[Recovery]
    PORT --> INT
    REC --> INT
    INT --> ANA[Analytics and Diagnostics]
    INT --> VIS[Visualization and Dashboard]
```

The architecture is intentionally directional. Analysis engines cannot invoke broker order APIs. Visualization cannot mutate analysis. Execution cannot bypass Risk. Integration composes the platform but does not own market-analysis algorithms.

# Engine Architecture

| Layer | Engines | Primary authority |
| --- | --- | --- |
| Foundation | Core, Domain, Configuration, Logger, Error, Performance, Module Manager, Event Bus, Runtime Context | Common contracts and runtime integrity. |
| Observation | Market Data, Timeframe, Previous Period Levels, Indicators | Validated current and historical evidence. |
| SMC Analysis | Market Structure, Liquidity, Order Blocks, Fair Value Gaps, Market Context | Committed market interpretation. |
| Decision | Confirmation, Entry | Actionable direction and complete candidate geometry. |
| Capital and Broker | Risk, Execution | Capital veto and sole broker-order authority. |
| Post-trade | Position Management, Trade Lifecycle, Portfolio, Recovery | Protection, provenance, aggregate safety and restart integrity. |
| Assurance | Analytics, Diagnostics, Optimization, Visualization, Dashboard | Measurement, review, offline research and rendering. |
| Composition | System Integration, Failure_To_Success.mq5 | Lifecycle, routing, gates and MT5 event facade. |

# Runtime Architecture

```mermaid
stateDiagram-v2
    [*] --> Detached
    Detached --> Configuring: OnInit
    Configuring --> Initializing: configuration valid
    Configuring --> Failed: critical configuration failure
    Initializing --> Starting: dependencies initialized
    Initializing --> Failed: dependency failure / rollback
    Starting --> RunningPending: foundational gates open
    Starting --> ManagementOnly: selected portfolio veto with existing-position safety
    Starting --> Failed: recovery/lifecycle/health failure
    RunningPending --> TradingReady: committed analysis + all trading gates
    TradingReady --> RunningPending: market/risk/execution authority closes
    RunningPending --> ManagementOnly: portfolio veto or recovery policy
    ManagementOnly --> RunningPending: veto resolved and synchronization complete
    RunningPending --> Stopping: OnDeinit
    TradingReady --> Stopping: OnDeinit
    ManagementOnly --> Stopping: OnDeinit
    Stopping --> Detached: reverse-order shutdown complete
    Failed --> Detached: partial-initialization cleanup
```

# Data Architecture

FTS data is organized into five categories: configuration/policy, live engine state, immutable snapshots, transactional operation results, and durable lifecycle/recovery records. Mutable internal registries never become downstream authority directly. A consumer receives a validated snapshot, event, adapter result, or coordinator receipt carrying producer identity, current symbol/timeframe, cycle/generation, reference time, capture time, validity and fingerprint.

| Data class | Mutability | Persistence | Use |
| --- | --- | --- | --- |
| Configuration / effective policy | Immutable after commit | Input/config dependent | Controls engine behavior. |
| Internal registry/cache | Mutable by owning engine only | Usually transient; selected lifecycle data durable | Efficient engine operation. |
| Committed snapshot | Immutable to consumers | May be persisted or regenerated | Cross-engine evidence and gates. |
| Operation result | Immutable record of one operation | Diagnostic/history | Success, warning, veto, failure and elapsed time. |
| Approved plan / execution integrity | Immutable and one-time consumable | Durable until resolved | Broker execution provenance. |
| Lifecycle/recovery record | Monotonic state transitions | Durable | Restart and reconciliation authority. |

# Event Architecture

The Event Bus provides typed decoupling but is not durable state. Required events are published only after the producing engine has committed its own transaction. A failed required publication invalidates the corresponding integration stage. Event ordering is deterministic, queue capacity is bounded, and subscribers cannot mutate producer-owned state.

```mermaid
sequenceDiagram
    participant Root as Root EA
    participant Integration
    participant Producer as Analysis Engine
    participant Bus as Event Bus
    participant Consumer as Downstream Consumer
    Root->>Integration: MT5 event
    Integration->>Producer: begin cycle / process
    Producer->>Producer: validate and commit owned state
    Producer-->>Integration: committed snapshot/result
    Integration->>Bus: publish typed committed event
    Bus->>Consumer: dispatch read-only payload
    Consumer-->>Integration: own result in later stage
```

# Smart Money Concepts Philosophy

FTS treats Smart Money Concepts as formal market-state models, not decorative labels. Internal and swing structures are independent. BOS and CHoCH require explicit pivot and confirming break geometry. Liquidity pools and sweeps require tolerance, ordering and lifecycle. Order blocks require causal structure/displacement provenance. Fair value gaps require valid three-bar imbalance and fill lifecycle. Premium, equilibrium and discount provide context only. Every concept is computed on committed bars and must remain non-repainting.

# Market Analysis Philosophy

Market analysis is a closed-bar, transactional pipeline. The same canonical reference time flows through Market Data, Timeframe, Structure, Liquidity, Order Block, FVG, Context and Confirmation. Each stage either commits a valid snapshot or fails; downstream stages cannot consume pending or partially mutated state. Tick events do not rerun the full historical pipeline.

# Capital Preservation Philosophy

The first duty of the platform is to avoid unauthorized or unexplained exposure. New trading is disabled by default. Portfolio, Recovery, Lifecycle, Health, Risk and Execution authorities are independent. A valid setup is not sufficient when the account, broker, state provenance or runtime health is unsafe. Existing positions must continue to be protected under management-only operation where policy permits.

# Risk Philosophy

Risk is an authority, not a calculator service. It may veto on structural geometry, account state, margin, exposure, loss limits, volume constraints, duplicate approval or stale plan identity. Position sizing is subordinate to valid Entry/SL geometry and broker tick economics. Risk never adjusts rules merely to permit a trade.

# Trade Lifecycle Philosophy

Every trade is a durable business transaction from approved plan to terminal closure. Orders, deals and positions are different broker entities and must be mapped explicitly. Lifecycle transitions are monotonic and idempotent. Partial commits, missing transactions or restart mismatches set reconciliation required and close trading authority.

# Visualization Philosophy

Visualization is a read-only projection of committed system state. It owns chart objects but owns no analytical facts. It must use deterministic names, finite geometry, bounded retention and changed-object updates. A rendering defect must not change trading behavior; a missing upstream value must be shown as unavailable, not inferred.

# Dashboard Philosophy

The dashboard is an operational control surface, not a marketing overlay. It must expose system state, gates, engine health, market direction, current evidence, candidate geometry, risk, execution, position, lifecycle, portfolio and recovery. Values must be traceable to authoritative snapshots and refreshed without flicker or per-tick object churn.

# Diagnostics Philosophy

Every important operation must say what happened, why, which component owned it, whether it was success/warning/veto/failure, how long it took, and which gates changed. Diagnostics must distinguish expected no-op, pending synchronization, degraded optional capability, safety veto and actual failure.

# Testing Philosophy

Testing proceeds from value-object validation through engine tests, integration tests, Strategy Tester, regression, walk-forward, Monte Carlo, forward testing and production certification. Compilation is necessary but insufficient. Runtime logs are necessary but insufficient. No production claim exists until broker-model and robustness testing pass.

# Performance Philosophy

The hot path is intentionally small. Tick routing performs bounded position management and state checks. Historical and multi-timeframe analysis runs on closed bars or controlled warm-up. Timer tasks are throttled. Caches are bounded and freshness-aware. Visualization updates only changed objects. Performance is measured in microseconds and reviewed by route.

# Safety Philosophy

Safety is implemented through fail-closed startup, independent gates, transactional commits, immutable plans, one-time consumption, broker validation, idempotent transaction routing, bounded caches, recovery reconciliation, management-only mode and reverse-order shutdown. Uncertainty closes authority rather than being converted into a trade.

# Production Standards

| Standard | Requirement |
| --- | --- |
| Compilation | Root EA compiles with 0 errors and 0 warnings. |
| Completeness | No placeholder, TODO, omitted branch or manual merge requirement. |
| Determinism | Same validated inputs and state produce the same decision and fingerprints. |
| Traceability | Every order maps to one approved plan and one lifecycle record. |
| Fail closed | Missing/stale/unsafe required evidence prevents new trading. |
| Broker awareness | Symbol, account, filling, stop, freeze, volume and permissions are validated. |
| Recovery | Restart and partial-commit paths are tested and idempotent. |
| Performance | Hot paths are bounded and measured. |
| Documentation | Public contracts, state machines, failure modes and acceptance are documented. |
| Certification | Tester, robustness, regression and forward tests pass before live production. |

# Coding Standards

- Use `#property strict` for root and test programs.
- Use include guards for every `.mqh` file.
- Expose explicit `Reset()` and `Validate()` behavior for public structures.
- Use typed enums for states, outcomes, reasons and roles.
- Return explicit success/failure plus typed result and error text; do not hide failures.
- Keep private mutable registries inside their owner; expose copies or immutable snapshots.
- Use deterministic IDs/fingerprints and bounded arrays/registries.
- Do not perform full-history scans or verbose logging on every tick.
- Release indicator handles, timers and chart objects deterministically.
- Do not include AI runtime or external-network dependencies in FTS v1.0.

# Documentation Standards

- Every module specification follows Requirements, Architecture, Public API, Algorithm, Safety, Implementation, Code Review, Tests, Performance and Acceptance.
- Every public structure defines ownership, validity and lifecycle.
- Every engine defines inputs, outputs, dependencies, events, snapshots, state machine, failure and recovery.
- Every broker-dependent assumption is stated and configurable or dynamically resolved.
- Every known issue is recorded with owner, impact and acceptance evidence.
- Diagrams and responsibility matrices must match actual dependency direction.

# Future Roadmap

| Roadmap stage | Objective | Exit condition |
| --- | --- | --- |
| Complete Phase 26 | Stabilize event order, routing, gates, cache, analytics state and visualization data mapping. | Clean compile and deterministic integration tests. |
| Phase 27 End-to-End Validation | Validate one complete signal-to-lifecycle and rejection path. | No ownership, currency or transaction-integrity defects. |
| Strategy Tester Integration | Exercise broker model and historical event behavior. | Tester qualification and reproducible runs. |
| Backtesting | Measure behavior across symbols/timeframes/regimes. | No unsupported performance claims; complete reports. |
| Walk-forward and Monte Carlo | Test parameter stability and sequence robustness. | Predefined robustness thresholds. |
| Regression and Forward Test | Prevent code regressions and validate live data behavior. | Stable demo/controlled forward operation. |
| Production Readiness | Operational runbook, versioning, rollback, monitoring and certification. | Formal release approval. |
| FTS v1.0 Release | Deterministic production baseline. | Tagged, signed, archived release and documentation. |

# AI Roadmap

Artificial Intelligence, machine learning, neural networks and pattern recognition are intentionally postponed until after FTS v1.0. The current repository includes mathematical and optimization capabilities, but live AI authority is disabled. The deterministic platform must first produce clean features, labels, decision provenance, execution outcomes and robust test results.

| AI stage | Allowed activity | Prohibited activity |
| --- | --- | --- |
| v1.0 | Offline feature/label planning, data quality, export schemas and research governance. | No live model inference, adaptive risk, autonomous parameter mutation or gate authority. |
| Post-v1.0 research | Offline model training, leakage tests, benchmark comparison against deterministic baseline. | No production deployment without independent validation. |
| v2.0 candidate | Advisory ranking or probability under deterministic gates. | Model cannot bypass Risk, Portfolio, Recovery, Lifecycle or Execution constraints. |

# Versioning Strategy

- Use semantic release versions for complete products: `major.minor.patch`.
- Use phase/part identifiers only for development work items, not as substitute for repository version.
- Each production candidate must record repository hash, MetaTrader build, broker/account mode, configuration fingerprint and test evidence.
- Generated replacement files must carry an unmistakable build marker until consolidated into the canonical file.
- Archive obsolete variants outside active MQL5 include paths to prevent shadowing.
- Changes to public contracts, persisted formats or gate semantics require explicit migration/version notes.

# Acceptance Criteria

- All required engines configure, initialize, start, stop and shut down in verified order.
- Root EA compiles with 0 errors and 0 warnings.
- All safety gates begin closed and open only from their responsible committed evidence.
- Normal no-op tick/timer events do not register as failures.
- Closed-bar reference time is consistent across all analysis stages.
- BUY/SELL cannot exist without complete Entry/SL/TP1/TP2/TP3 and an approved Risk plan.
- Execution cannot call the broker more than once for one consumed plan.
- Existing positions survive restart and are reconciled or explicitly vetoed.
- Portfolio limits block new exposure and identify the exact reason.
- Visualization renders only authoritative values and cleans all owned objects.
- Unit, integration, tester, regression and forward acceptance suites pass.
- No unreviewed high-severity known issue remains open.

# Production Readiness Definition

FTS is production ready only when software completeness, capital safety, broker compatibility, operational recovery, observability, performance and empirical validation are all demonstrated. Code completion or a successful chart attachment alone is not production readiness.

| Readiness domain | Required evidence |
| --- | --- |
| Software | Canonical repository, no duplicate active variants, clean compile, complete tests and documentation. |
| Trading correctness | Deterministic decisions, no look-ahead/repaint, complete geometry and rejection traceability. |
| Capital safety | Risk/Portfolio/Lifecycle/Recovery/Health gates and management-only behavior verified. |
| Broker execution | Supported filling/account modes, stops/freeze/volume, transaction mapping and error handling. |
| Recovery | Clean, existing-position, partial-commit, orphan and restart scenarios pass. |
| Performance | Measured hot-path latency and bounded memory/object growth. |
| Validation | Strategy Tester, backtest, walk-forward, Monte Carlo, regression and forward tests satisfy approved thresholds. |
| Operations | Runbook, monitoring, version rollback, configuration control and incident procedure exist. |

# Current Development Baseline

| Phase | Capability | Status | Notes |
| --- | --- | --- | --- |
| Phase 0 | Project Foundation | Substantially implemented | Architecture, naming, directory model, lifecycle and quality constraints. |
| Phase 1 | Core Types and Domain Contracts | Implemented | Shared enums, identifiers, structs, validation and domain semantics. |
| Phase 2 | Configuration and Effective Policy | Implemented | Input validation, resolved runtime policy and broker-aware configuration. |
| Phase 3 | Logging and Error Handling | Implemented | Structured logging, error propagation, severity and diagnostics. |
| Phase 4 | Performance and Module Management | Implemented | Latency accounting, module registry, dependency and health inventory. |
| Phase 5 | Event Bus and Runtime Context | Implemented; integration ordering still under validation | Event publication, terminal/symbol/timeframe context and permissions. |
| Phase 6 | Market Data | Implemented | Closed-bar/tick acquisition, cache and history integrity. |
| Phase 7 | Timeframe and Previous Levels | Implemented | Multi-timeframe cache, mapping, synchronization, previous D/W/M levels. |
| Phase 8 | Indicators | Implemented | Indicator handle registry, buffer refresh and freshness. |
| Phase 9 | Market Structure | Implemented; final institutional certification pending | Internal/swing pivots, BOS, CHoCH, protected/strong/weak levels. |
| Phase 10 | Liquidity | Implemented; final certification pending | Pools, equal highs/lows, sweeps, reclaims, invalidation. |
| Phase 11 | Order Blocks | Implemented; final certification pending | Internal/swing OB lifecycle, scoring, mitigation and consumption. |
| Phase 12 | Fair Value Gaps | Implemented; final certification pending | FVG creation, fill, mitigation and invalidation. |
| Phase 13 | Market Context | Implemented | Premium/equilibrium/discount and dealing-range context. |
| Phase 14 | Confirmation | Implemented; runtime reference/freshness validation active | Evidence adapters, MTF alignment, scoring, rejections and permit scheduling. |
| Phase 15 | Entry | Implemented | Entry price, stop, TP ladder, R:R and candidate lifecycle. |
| Phase 16 | Risk Management | Implemented | Account/broker/exposure checks, sizing and structural veto. |
| Phase 17 | Execution | Implemented | Broker constraints, request validation, send, result and retry. |
| Phase 18 | Position Management | Implemented | Break-even, trailing, partial exits and management actions. |
| Phase 19 | Trade Lifecycle | Implemented | Order/deal/position provenance, state transitions and checkpoints. |
| Phase 20 | Portfolio | Implemented | Account, margin, exposure, concentration, drawdown and capital veto. |
| Phase 21 | Recovery | Implemented | Broker discovery, reconciliation, reconstruction and safety decisions. |
| Phase 22 | Analytics and Diagnostics | Implemented; lifecycle-state consistency still under validation | Operational/trade/equity/risk/execution/recovery analytics. |
| Phase 23 | Optimization | Implemented as offline capability | Deterministic offline parameter and candidate evaluation. |
| Phase 24 | Visualization and Dashboard | Implemented foundation; final geometry/data mapping pending | Chart objects, dashboard, trade plan and market-analysis rendering. |
| Phase 25 | Institutional Validation Foundation | Implemented | Validation harnesses, tester qualification and audit contracts. |
| Phase 26 | System Integration | In progress | Dependency injection, runtime routing, gates, closed-bar orchestration, recovery and shutdown. |
| Phase 27+ | Validation, Tester, Backtest, WFO, Monte Carlo, Regression, Forward, Production | Planned | Not accepted until Phase 26 is compiled and stable. |

Current overall engineering completion is advanced, but production readiness is materially lower because Phase 26 stabilization and all empirical validation phases remain. No percentage in this document should be interpreted as a performance claim.

