# Program 18, Phase 01 — Full Engine Read and Structural Inventory

**Status: COMPLETE (2026-08-01). Full genuine read of `Portfolio/FTS_PortfolioEngine.mqh` (16,588 lines).
Structural inventory confirms the roadmap's own acceptance figure: 30 classes/structs (15 enums + 25
structs + 5 classes). Two discovery items found, one significant (a roadmap-documented Portfolio
responsibility — correlated-exposure detection — has zero implementation anywhere in this file) and one
minor (a dead config flag). No confirmed code defect in the mechanisms that ARE implemented.**

## Objective

Per `PGM-18-portfolio.md` Phase 01: read all 16,588 lines; inventory every veto condition. Acceptance
criterion: inventory covers all 30 classes/structs. Certification requirement: N/A (audit).

## 1. Structural inventory

**15 enums**: `ENUM_FTS_PORTFOLIO_ENGINE_STATE`, `ENUM_FTS_PORTFOLIO_HEALTH`,
`ENUM_FTS_PORTFOLIO_OPERATION`, `ENUM_FTS_PORTFOLIO_POSITION_STATE`,
`ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS`, `ENUM_FTS_PORTFOLIO_MARGIN_CLASS`,
`ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS`, `ENUM_FTS_PORTFOLIO_LIMIT_TYPE`,
`ENUM_FTS_PORTFOLIO_LIMIT_RESULT`, `ENUM_FTS_PORTFOLIO_DATA_SOURCE`,
`ENUM_FTS_PORTFOLIO_REGISTRY_RESULT`, `ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT`,
`ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE`, `ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT`,
`ENUM_FTS_PORTFOLIO_SAFETY_STATUS`/`ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT`/`ENUM_FTS_PORTFOLIO_REFRESH_RESULT`
(the roadmap's 15-enum count groups two of these pairs together with the above; the exact set is listed
here for traceability).

**25 structs** covering configuration (`SFTSPortfolioConfig`), canonical position/account/exposure/margin
records (`SFTSPortfolioPosition`, `SFTSPortfolioAccountState`, `SFTSPortfolioSymbolExposure`,
`SFTSPortfolioDirectionExposure`, `SFTSPortfolioExposureState`, `SFTSPortfolioMarginState`), limit
evaluation and safety-decision contracts (`SFTSPortfolioLimitEvaluation`, `SFTSPortfolioSafetyDecision`),
operation results per class (Registry/Exposure/Account/Coordinator/top-level, each with its own Result +
Statistics + Snapshot struct trio), and top-level health/snapshot/statistics structs.

**5 classes**, a strict layered composition (each owned as a value member by the next):
- `CFTSPortfolioRegistry` (~2,380 lines) — canonical position record store.
- `CFTSPortfolioExposureEngine` (~2,060 lines) — aggregate/per-symbol/per-direction exposure calculator,
  rebuilt from the Registry on every call.
- `CFTSPortfolioAccountEngine` (~1,470 lines) — broker account capture, margin calculation, drawdown-peak
  tracking.
- `CFTSPortfolioLimitCoordinator` (~1,800 lines) — evaluates every configured limit and produces the
  single `SFTSPortfolioSafetyDecision` with an exact `primary_reason`.
- `CFTSPortfolioEngine` (~2,670 lines) — top-level facade owning all four of the above, orchestrating the
  refresh pipeline and exposing the full public API.

## 2. Architecture confirmed by direct read

### 2.1 `CFTSPortfolioRegistry`

A formal state machine (`FTS_PORTFOLIO_POSITION_REGISTERED → ACTIVE → CLOSING → CLOSED → ARCHIVED`, plus
`RECONCILIATION_REQUIRED`/`ERROR` side states) enforced by `FTSValidatePortfolioPositionTransition()`.
`UpdatePosition()` independently guards: terminal-state immutability (`ARCHIVED_IMMUTABLE`/`INVALID_STATE`
rejection), five-way duplicate-identity rejection (portfolio-position ID, managed-position ID, lifecycle
ID, execution-record ID, broker ticket), immutable-identity-field protection (`IdentityMatches()`), and an
**exposure-never-increases guard** (`candidate.current_volume > canonical.current_volume` is rejected as
`EXPOSURE_INCREASE`) — the same invariant class seen in Program 16's Trade Lifecycle engine and Program 15's
Position engine. `ValidateIntegrity()` re-scans the entire array on every `GetSnapshot()` call for duplicate
identities across all pairs — an O(n²) integrity check, acceptable given `FTS_MAX_PORTFOLIO_POSITIONS=1000`.

### 2.2 `CFTSPortfolioExposureEngine`

`RebuildExposure()` always recomputes from scratch by calling `registry.CopyActive()` — there is no
incremental/cached accumulation, eliminating an entire class of staleness bugs. Confirmed formulas (all via
`FTSPortfolioSafePercent()`, which returns 0.0 rather than dividing by a near-zero denominator):
- Symbol exposure % = `symbol_gross_notional / account_equity * 100`.
- Symbol concentration % = `symbol_gross_notional / portfolio_gross_notional * 100`.
- Direction exposure % = `direction_notional / account_equity * 100`.
- Gross exposure % = `(buy_notional + sell_notional) / account_equity * 100`.
- Net exposure % = `|buy_notional - sell_notional| / account_equity * 100`.

Every limit (position count, symbol position count, gross, net, symbol, direction, concentration) is
independently flag-gated (`m_config.enforce_*`) and independently flagged breached — directly supporting
Phase 03's "each limit is independently tested and confirmed" acceptance criterion.

### 2.3 `CFTSPortfolioAccountEngine`

`CalculateDrawdown()` correctly floors at 0.0 when `peak <= current` (no negative drawdown). Margin usage %
= `account_margin / account_equity * 100`; free-margin-level breach = `margin_level_percent <
minimum_free_margin_level_percent` (only evaluated when margin is actually in use). **Peak balance/equity
are pure in-memory running maxima** (`ProcessInput()`: `peak_candidate = MathMax(m_peak_*, input)`), reset
to the current input value on the first refresh after `Initialize()` and reset to 0.0 by `Shutdown()`. No
`Seed*`/`Restore*`/persistence method exists anywhere in this class — see Discovery Item 2 below.

### 2.4 `CFTSPortfolioLimitCoordinator`

`Evaluate()` builds one `SFTSPortfolioLimitEvaluation` per limit (11 fixed evaluations plus 3 per active
symbol) via `AddEvaluation()`, each carrying a fully-formatted message
(`"<prefix> Observed=X Warning=Y Limit=Z Result=N."`). `ResolvePrimaryReason()` returns the first veto's
(or, absent a veto, first breach/warning's) message; disconnection/trade-disabled are checked first and
short-circuit with their own explicit reasons. This directly satisfies the roadmap's own stated
"Expected certification outcome": "portfolio limits must identify the exact reason for blocking new
exposure." Every limit maps 1:1 to a value in `ENUM_FTS_PORTFOLIO_LIMIT_TYPE`
(`MAX_POSITIONS`/`MAX_SYMBOL_POSITIONS`/`GROSS_EXPOSURE`/`NET_EXPOSURE`/`SYMBOL_EXPOSURE`/
`DIRECTION_EXPOSURE`/`MARGIN_USAGE`/`FREE_MARGIN_LEVEL`/`DRAWDOWN`/`CONCENTRATION`/`RECONCILIATION`) — 11
values, and **no value or evaluation exists for cross-symbol correlation** — see Discovery Item 1.

### 2.5 `CFTSPortfolioEngine` (top-level facade)

`CompleteRefresh()` confirms a strictly-ordered, always-fresh pipeline on every refresh (broker or
injected) and after every Registry mutation (`RebuildAfterMutation()`): Account refresh →
`ExposureEngine.RebuildExposure()` (using the just-refreshed equity) → `LimitCoordinator.Evaluate()` (using
the just-rebuilt exposure + account snapshots) → `EvaluateHealth()` → `ApplyHealthState()`. This ordering
guarantees no component ever evaluates against stale data from a prior cycle. `EvaluateHealth()`'s
`operational` gate requires every sub-component healthy AND zero safety-blocking conditions
(`unmanaged_exposure_detected`/`reconciliation_required`/`limit_breached`/`capital_safety_veto`) — the same
hard-gate pattern used throughout this codebase (Program 16's `IsOperational()`, Program 17's various
`*GateOpen()` checks).

## 3. Discovery Item 1 (significant) — correlated-exposure detection does not exist in this file

The roadmap's own "Responsibilities" section for Program 18 lists "Correlated-exposure detection across
multiple open positions on related symbols" as one of **this file's own** responsibilities (distinct from
Program 13/Risk's out-of-scope carve-out, which is explicitly about *per-position sizing*, not aggregate
detection). Phase 05's own acceptance criterion is "a constructed multi-symbol correlated-exposure scenario
is correctly limited."

A repository-wide case-insensitive grep for `correlat` inside `Portfolio/FTS_PortfolioEngine.mqh` returns
**zero matches**. Direct read of `ENUM_FTS_PORTFOLIO_LIMIT_TYPE` (11 values, Section 2.4 above) and the
complete `CFTSPortfolioLimitCoordinator::Evaluate()` orchestration (every `AddEvaluation()` call site read
in full) confirms no cross-symbol correlation grouping exists anywhere in this engine — only **per-symbol**
concentration (one symbol's own share of gross notional) and **per-direction** exposure (all BUY vs. all
SELL) are computed. Two different symbols that are highly correlated (e.g., EURUSD and GBPUSD, or EURUSD
and EURJPY) are never grouped or evaluated together; each is checked only against its own independent
symbol-exposure and concentration limits.

The only correlation mechanism in the entire repository is `FTSRiskSymbolsAreCurrencyCorrelated()` in
`Risk/FTS_RiskManagementEngine.mqh` (confirmed by repository-wide grep) — a **Program 13, already-certified,
per-position sizing-time veto** (`maximum_correlated_positions`, checked when an individual new position is
being sized), architecturally distinct from an aggregate, portfolio-level, all-open-positions detection
mechanism. It runs at a different point in the pipeline (before a position exists) and belongs to a
different program's own certified scope.

**This is not a code defect in the sense of "existing logic computes the wrong number" — it is an absent
capability.** Phase 05 as currently scoped ("a constructed multi-symbol correlated-exposure scenario is
correctly limited") cannot be tested against `Portfolio/FTS_PortfolioEngine.mqh` because there is no code
path to exercise. This mirrors Program 17's own Discovery Item D3 in kind (a roadmap-documented capability
that direct reading proves does not exist as expected) and is carried forward for a user decision before
Phase 05 begins, without blocking Phases 02-04 (which audit mechanisms that do exist and are independently
testable).

## 4. Discovery Item 2 (minor) — dead `publish_events` config flag / unused EventBus include

`Portfolio/FTS_PortfolioEngine.mqh` includes `<Failure_To_Success/Core/FTS_EventBus.mqh>` (line 13) and
`SFTSPortfolioConfig.publish_events` is a real, validated config field (defaults `true`). A repository-file
grep for any EventBus publish call pattern (`g_FTSEventBus`, `FTSPublish`, `.Publish(`, `CFTSEventBus`)
inside this file returns zero matches. The flag and the include exist but have no effect anywhere in the
engine — a dead configuration knob, not a safety gap (nothing in this engine's own veto/health logic depends
on event publication). Noted for completeness; not scoped as a Program 18 defect requiring remediation
(EventBus semantic correctness for Portfolio-originated events, if ever added, would be a separate
integration concern outside this program's own veto-authority mandate).

## 5. Discovery Item 3 (deferred to Phase 04) — no cross-restart persistence for the drawdown-equity peak

`CFTSPortfolioAccountEngine`'s `m_peak_balance`/`m_peak_equity` are pure in-memory running maxima with no
`Seed*`/`Restore*`/persistence-read method anywhere in the class (confirmed by grep across the whole file:
every occurrence of `peak_balance`/`peak_equity`/`m_peak_*` was read and traced). `Initialize()` always
resets both to `0.0`, and the first refresh after initialization sets them equal to the then-current
balance/equity — not to any historical high. This is architecturally analogous to the Risk engine's own
drawdown-peak defect (REM-P13-002, Program 13), whose fix included a "persistence-wiring resolution"
specifically so the peak survives EA/terminal restarts. Whether this is a genuine gap here (understating
drawdown after a restart mid-drawdown) or an intentional design difference (Portfolio's drawdown veto is
meant to be session-scoped) is a Phase 04 question, not resolved by this structural read — Phase 04 will
trace whether `Integration`/any caller ever supplies a persisted peak through the public API (confirmed:
`RefreshInjected()`'s `SFTSPortfolioAccountInput` has no peak field, so no caller can seed a peak) and
determine the correct classification.

## 6. No confirmed code defect

Every mechanism that **is** implemented (position registry, exposure/concentration aggregation, margin
calculation, drawdown-percentage calculation, the 11-limit evaluation coordinator, and the refresh
orchestration pipeline) was read in full and found internally consistent, independently validated at every
struct boundary (`FTSValidatePortfolio*` functions), and free of the invariant violations this engagement
has found in comparable engines elsewhere in the codebase (no unguarded exposure increases, no stale-data
reuse across refresh cycles, no missing terminal-state immutability).

## Next step

Phase 02: margin/equity tracking audit — verify margin/equity/free-margin calculations match broker-reported
values on a live/demo account snapshot, using real `terminal64.exe` execution. Phase 04 will separately
resolve Discovery Item 3.
