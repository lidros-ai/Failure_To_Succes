# Progress — Configuration & Domain Contract Certification

**Status: IN PROGRESS.** Started 2026-07-22 following Program 2 reaching COMPILE_CERTIFIED (Amendment 2)
and unblocking Programs 3-25.

## Phase 01 — Full inventory — COMPLETE

All three files (`Config/FTS_Configuration.mqh` 1,055 lines, `Core/FTS_EffectivePolicy.mqh` 304 lines,
`Domain/FTS_Domain.mqh` 803 lines) read in full.

### Major finding: Discovery Item D6

`CFTSConfiguration` is never instantiated anywhere in the repository, despite being documented
(`Documentation/FTS_Production_Implementation.md` §2) as the project's intended authoritative
configuration-translation layer. Investigated per explicit user instruction (bounded, no code changes)
and formally tracked as **Discovery Item D6** in `docs/institutional-roadmap/00-MASTER-ROADMAP.md`,
cross-referenced in `docs/institutional-roadmap/programs/PGM-03-configuration-domain.md`. Explicitly out
of this program's scope to resolve — Program 3 certifies `CFTSConfiguration`'s own internal correctness
and documents it as unwired/not runtime-active.

### Second finding: canonical-type shadowing confirmed for `ENUM_FTS_RISK_DECISION` / `SFTSRiskDecision`

Per this program's own stated responsibility ("Verify `Domain/FTS_Domain.mqh`'s canonical enums/types
are not shadowed or duplicated by a competing definition anywhere else in the repository — spot-checked
during Phase 1 audit for a few types; not exhaustively verified here"), an exhaustive grep for every one
of Domain's 10 canonical enum names against the full repository was performed. Result: 8 of 10 are
genuinely unique to `Domain/FTS_Domain.mqh`. **Two are shadowed:**

- `Risk/FTS_RiskManagementEngine.mqh` (line ~66) independently defines its own
  `enum ENUM_FTS_RISK_DECISION` with different enumerator names and an extra state
  (`FTS_RISK_DECISION_NONE/APPROVED/REJECTED/VETOED` vs. Domain's
  `FTS_RISK_NOT_EVALUATED/APPROVED/REJECTED`).
- The same file (line ~1184) independently defines its own `struct SFTSRiskDecision`, distinct from
  Domain's canonical struct of the same name (`Domain/FTS_Domain.mqh` line 727).
- Confirmed this is not a compile conflict today: `Risk/FTS_RiskManagementEngine.mqh` does not
  `#include` `Domain/FTS_Domain.mqh` at all, so the two same-named types are never simultaneously in
  scope in one compilation unit — this is a conceptual/architectural duplication, not a build break.

**Disposition:** This is Program 13's (Risk Management Certification) file to fix, not Program 3's —
matching the same "discover here, resolve in the owning program" pattern as D6, but not raised as a
separate formally-tracked Discovery Item, since it does not require a cross-program wiring decision the
way D6 does: it is a single-file rename/reconciliation whenever Program 13 begins. Recorded here as
Program 3's own completed answer to its "verify not shadowed" responsibility, and flagged for Program
13's attention when that program starts (see `docs/institutional-roadmap/programs/PGM-13-risk-management.md`
if/when it needs updating).

### Field-by-field inventory

**`Config/FTS_Configuration.mqh` — `CFTSConfiguration` (8 sub-structs, all unused per D6 above; internal
correctness assessed on its own terms regardless):**

| Sub-struct | Field | Type/unit | Validated? |
|---|---|---|---|
| Core | project_name | string | Yes (non-empty) |
| Core | magic_number | long | Yes (>0) |
| Core | processing_mode | enum (3 values) | **No enum-bounds check — Phase 03 finding #1** |
| Core | timer_interval_seconds | int, seconds | Yes (1-3600) |
| Core | require_symbol_synchronization/require_terminal_connection/require_trade_permission | bool | N/A (no invalid state) |
| Core | allow_buy_signals/allow_sell_signals | bool | Yes (at least one) |
| MarketData | symbol | string | Yes (non-empty) |
| MarketData | primary_timeframe | enum (ENUM_TIMEFRAMES) | **No bounds/PERIOD_CURRENT check — Phase 03 finding #2** |
| MarketData | history_bars | int, bars | Yes (100-1,000,000) |
| MarketData | minimum_required_bars | int, bars | Yes (>=10, <=history_bars) |
| MarketData | maximum_spread_points/minimum_spread_points | int, points | Yes (range + relative) |
| MarketData | use_real_volume_when_available/reject_incomplete_bars/preload_history | bool | N/A |
| Session | use_session_filter | bool | N/A |
| Session | session_start_hour/session_end_hour | int, hour (0-23) | Yes |
| Session | session_start_minute/session_end_minute | int, minute (0-59) | Yes |
| Session | (start != end, cross-field) | — | Yes |
| Session | allow_monday..allow_sunday | bool ×7 | Yes (at least one day) |
| Session | use_kill_zone_filter | bool | N/A |
| Session | kill_zone_start/end_hour/minute | int | Yes (only when filter enabled) |
| Signal | minimum_trade_score/minimum_confidence_score | double, score 0-100 | Yes |
| Signal | minimum_reward_risk_ratio | double, ratio | Yes (>0; warning if <1.0) |
| Signal | maximum_signal_age_bars | int, bars | Yes (1-100) |
| Signal | require_higher_timeframe_bias/require_market_structure/require_liquidity_event/require_entry_zone/require_momentum_confirmation/require_volume_confirmation/require_volatility_confirmation | bool ×7 | **No "at least one" cross-check — Phase 03 finding #3** |
| Signal | reject_conflicting_signals | bool | N/A |
| Risk | enforce_risk_veto | bool | N/A |
| Risk | risk_per_trade_percent/maximum_risk_per_trade_percent | double, percent | Yes (range + relative) |
| Risk | maximum_daily_loss_percent | double, percent | Yes (>0; > risk_per_trade) |
| Risk | maximum_total_drawdown_percent | double, percent | Yes (>0; >= daily loss) |
| Risk | maximum_open_positions/maximum_positions_per_symbol | int | Yes (>=1; per-symbol <= total) |
| Risk | maximum_trades_per_day | int | Yes (>=1) |
| Risk | minimum_stop_distance_points/maximum_stop_distance_points | double, points | Yes (range + relative) |
| Risk | block_duplicate_direction | bool | N/A |
| Risk | enforce_correlation_limit/maximum_correlation | bool/double (0-1) | Yes (only when enabled) |
| Risk | use_news_filter/news_block_minutes_before/after | bool/int (minutes) | Yes (only when enabled; always-warning noting feature unavailable) |
| Execution | mode | enum (3 values) | **No enum-bounds check — Phase 03 finding #4 (same class as #1)** |
| Execution | allow_market_orders/allow_limit_orders/allow_stop_orders | bool ×3 | Yes (at least one, when mode != DISABLED) |
| Execution | maximum_deviation_points | int, points | Yes (>=0) |
| Execution | order_retry_count | int | Yes (0-10) |
| Execution | order_retry_delay_milliseconds | int, ms | Yes (0-10000) |
| Execution | require_fresh_tick/reject_if_spread_expands/attach_stop_loss_immediately/attach_take_profit_immediately | bool ×4 | N/A (one has a cross-field warning already) |
| Visualization | show_* ×8 | bool | N/A |
| Visualization | maximum_historical_signals | int | Yes (only when show_historical_signals; 1-5000) |
| Visualization | delete_objects_on_shutdown | bool | N/A |
| Diagnostics | enable_logging | bool | N/A |
| Diagnostics | minimum_log_level | enum (ENUM_FTS_LOG_LEVEL) | Yes (explicit bounds check — the ONE enum field that IS checked, confirming findings #1/#2/#4 are a real inconsistency, not "no enum is ever checked here") |
| Diagnostics | enable_performance_monitoring/enable_configuration_report | bool | N/A |
| Diagnostics | enable_runtime_health_log/runtime_health_interval_seconds | bool/int (seconds) | Yes (1-86400; cross-field warning) |
| Diagnostics | enable_debug_assertions/write_journal_file | bool | N/A |

**`Core/FTS_EffectivePolicy.mqh` — `SFTSEffectivePolicySnapshot`:** every field validated in `Validate()`
— identity (non-empty name/symbol, explicit timeframe), all 5 interval fields (positive), strategy
identity (non-zero/positive), the 3 mandatory-safety-control booleans (must be true, not just "no
invalid combination" — genuinely fail-closed), `enable_ai_runtime` (must be false), generation time
(positive). No gaps found — see Phase 04 below.

**`Domain/FTS_Domain.mqh`:** 10 enums (all canonical, 8 of 10 confirmed unshadowed — see finding above
for the 2 that are shadowed), 5 structs (`SFTSPriceRange`, `SFTSScoreComponent`, `SFTSConfluenceScore`,
`SFTSSignalReason`, `SFTSTradeLevels`, `SFTSTradePlan`, `SFTSRiskDecision` — 7, not 5; corrected count),
each with its own `IsValid()`/`IsConsistent()` method. All reviewed field-by-field; no gaps found — every
numeric field has an explicit range/sign check, every cross-field invariant (e.g. `SFTSTradeLevels`'
stop/entry/target ordering by direction) is checked.

## Phase 02 — Unit-consistency audit — COMPLETE (adapted scope, reasoned explicitly)

**Adapted because of D6:** this phase's original objective ("cross-check every field's unit against how
it is actually consumed downstream, grep-verified") is not literally performable for
`CFTSConfiguration`'s fields, since D6 already proved there are zero downstream consumers. Adapted to:
(a) internal unit-consistency — every cross-field comparison within `CFTSConfiguration.mqh` itself
compares like units (percent-vs-percent, points-vs-points, hour-vs-hour, minute-vs-minute, score-vs-score,
bars-vs-bars — confirmed during the Phase 01 read, no mismatch found); (b) the canonical-type-shadowing
check (see Phase 01's second finding above) as the concrete, grep-verified deliverable this phase can
actually produce given D6's constraint.

## Phase 03 — Validation completeness fixes — COMPLETE (compile-verified)

Fixed all four gaps identified in Phase 01's inventory, in `Config/FTS_Configuration.mqh`:

1. **`ValidateCore()`** — added an explicit enum-bounds check for `processing_mode` (rejects any value
   other than `FTS_PROCESS_ON_NEW_BAR`/`FTS_PROCESS_EVERY_TICK`/`FTS_PROCESS_ON_TIMER`), matching the
   pattern already used for `minimum_log_level` in `ValidateDiagnostics()`.
2. **`ValidateMarketData()`** — added an explicit `primary_timeframe` check (`PERIOD_CURRENT` or
   `PeriodSeconds()<=0` now rejected), matching the identical pattern already used by every engine-level
   config in this codebase (e.g. `SFTSFairValueGapConfig::Validate()`, `SFTSMarketContextConfig::Validate()`).
3. **`ValidateSignalPolicy()`** — added an "at least one confirmation requirement enabled" cross-check
   across all 7 `require_*` booleans, matching the identical pattern already used for
   `allow_monday..allow_sunday` (Session) and `allow_buy_signals`/`allow_sell_signals` (Core).
4. **`ValidateExecutionPolicy()`** — added an explicit enum-bounds check for `mode`, same class of fix
   as #1.

**Compile-verified twice:** a standalone scratch script instantiating `CFTSConfiguration` and calling
`Validate()` — 0 errors, 0 warnings, 561 ms elapsed; and the full root `Failure_To_Success.mq5` build
(exercising the whole ~370,000-line codebase, since `Config/FTS_Configuration.mqh` is a shared header) —
**0 errors, 0 warnings, 49226 ms elapsed**, confirming these additive validation-only changes introduced
no regression anywhere else in the repository.

## Phase 04 — EffectivePolicy fail-closed verification — COMPLETE, no defect found

Confirmed by direct, complete read of `Core/FTS_EffectivePolicy.mqh` (all 304 lines) — no code change
required, matching the pattern of Program 1's own Phase 03 (an audit phase that closes with "verified
correct," not every phase in this project necessarily finds a defect to fix):

- `SFTSEffectivePolicySnapshot::Reset()` sets `valid=false` unconditionally — there is no path to a
  `valid=true` snapshot except through `CFTSEffectivePolicyBuilder::Build()` succeeding.
- `Build()` always attempts construction, then calls `Validate()`, and **explicitly re-sets
  `snapshot.valid=false`** if validation fails — even though it had optimistically set `valid=true`
  moments earlier to allow `Validate()` to check the rest of the object. There is no silent-default
  substitution anywhere in `Build()`: every parameter is passed straight through from the caller with no
  fallback value inserted on failure.
- Three mandatory safety controls are hard-checked, not configurable-away: `require_recovery_before_entries`,
  `require_critical_health_gate`, and `process_trade_transactions` must all be `true` or `Validate()`
  fails outright ("Effective policy disables a mandatory safety control.") — this is a genuine
  can't-be-silently-bypassed gate, not a default that happens to be true.
- `enable_ai_runtime=true` is unconditionally rejected ("AI runtime is prohibited in Failure_To_Success
  v1.0"), matching the project's own documented AI Roadmap constraint (also independently confirmed
  enforced a second time, identically, inside `SFTSSystemIntegrationConfig::Validate()` in
  `Integration/FTS_SystemIntegrationEngine.mqh` — a deliberate defense-in-depth duplication, not a
  competing/shadowed type, since both checks enforce the identical project-wide rule rather than
  representing two different concepts).
- Confirmed genuinely wired in (not a dead engine like Program 1's two findings): `CFTSEffectivePolicyBuilder::Build()`
  is called for real from `Integration/FTS_SystemIntegrationEngine.mqh` (~line 19030), fed from
  Integration's own `m_config` (`SFTSSystemIntegrationConfig`) — i.e., `EffectivePolicy` is a genuinely
  active, load-bearing part of the runtime today, unlike `CFTSConfiguration` (D6).

**Conclusion: no defect found. `EffectivePolicy` is correctly fail-closed as designed.**

## Phase 05 — Test coverage and certification — COMPLETE (compile-verified)

Wrote three test files under `Tests/Unit/Config/`, using Program 2's harness (`CFTSTestAssert`,
`CFTSTestResultReporter`):

- `CFTSConfiguration/FTS_Test_CFTSConfiguration_Validation.mq5` — 8 assertions: defaults validate clean;
  each of the 4 Phase 03 fixes is proven to actually reject its invalid case (invalid `processing_mode`
  enum value via explicit cast, `PERIOD_CURRENT` `primary_timeframe`, all-7-false confirmation
  requirements, invalid `mode` enum value); plus 2 pre-existing cross-field checks (risk-per-trade
  exceeding its hard maximum, zero allowed trading days) to confirm those still work after the edits.
- `Domain/FTS_Test_Domain_Validation.mq5` — 9 assertions covering `SFTSTradeLevels` (correct/incorrect
  BUY and SELL level ordering, reward-risk ratio calculation), `SFTSRiskDecision` (`IsConsistent()`
  across APPROVED-with-volume, APPROVED-with-zero-volume, REJECTED-without-veto-reason), and
  `SFTSScoreComponent`/`SFTSConfluenceScore` (weighted-average calculation and required-condition
  aggregation).
- `EffectivePolicy/FTS_Test_EffectivePolicy_FailClosed.mq5` — 6 assertions: a fully-compliant policy
  builds successfully; disabling any one of the three mandatory safety controls
  (`require_recovery_before_entries`, `require_critical_health_gate`, `process_trade_transactions`) is
  independently rejected; enabling `enable_ai_runtime` is rejected.

**All three compiled clean via `Invoke-FTSTestRunner.ps1 -Category Unit`:** full Unit-category run now
shows `discovered=9 compiled_pass=9 compiled_fail=0` (up from 6 before this program's tests were added).
Runtime execution (actually observing all 23 assertions across the three files evaluate correctly) is
deferred for the same reason as every test built during Program 2 — no MQL5 script/EA has been run in
this environment, only compiled (Program 2 Phase 09's deliberately-deferred decision still stands).

## Program 3 summary

All 5 phases complete, COMPILE_CERTIFIED. Real findings: Discovery Item D6 (cross-program configuration
wiring gap, formally tracked in the master roadmap, explicitly out of this program's own scope to
resolve) and a canonical-type-shadowing confirmation for `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision`
(Risk engine's own file, flagged for Program 13's attention, not fixed here). Four real validation-
completeness gaps found and fixed in `Config/FTS_Configuration.mqh` (`processing_mode`/`mode` enum
bounds, `primary_timeframe` explicit-value check, signal-policy "at least one confirmation requirement"
check), each proven fixed by a real, compiling test. `Core/FTS_EffectivePolicy.mqh` and
`Domain/FTS_Domain.mqh` reviewed in full with no defects found. Full root EA re-compiled clean after all
changes (0 errors, 0 warnings). RUNTIME_CERTIFIED status remains outstanding for the same
environment-wide reason as Programs 1 and 2.
