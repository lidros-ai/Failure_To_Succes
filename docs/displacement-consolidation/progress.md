# Progress — Displacement Model Consolidation

**Status: PAUSED after Phase 02.** Started 2026-07-23 following Program 6 reaching COMPILE_CERTIFIED.
Awaiting user decision on how Phase 03 (ownership decision / Discovery Item D1) and the consolidation
approach should proceed — see the end of this file for the exact question posed and why it couldn't be
resolved by evidence alone.

## Phase 01 — Read both existing implementations in full — COMPLETE

Read `FairValueGap/FTS_FairValueGapEngine.mqh`'s `CalculateDisplacementMetrics()`/`ValidateDisplacementQuality()`
(~lines 3356-3454) and `OrderBlock/FTS_OrderBlockEngine.mqh`'s `SFTSOrderBlockDisplacement`/
`FTSValidateOrderBlockDisplacement()`/`BuildDisplacement()` (~lines 521-630, 2870-3000, 5387-5636) in
full.

### FVG's displacement model — a single-candle property

Operates on exactly one candle: the middle bar of a 3-bar FVG formation.

- `displacement_percent = candle_body / middle_bar.open * 100.0` — body size as a percentage of the
  instrument's *price level* (not volatility-relative, not points-relative).
- `middle_body_ratio = candle_body / candle_range` — that one candle's own body-to-range ratio, clamped
  [0,1].
- `directional_efficiency = 1 - (adverse_rejection / candle_range)` — how little the candle was
  "rejected" against its own close direction (opposite-side wick relative to range), clamped [0,1].
- `ValidateDisplacementQuality()` requires: `middle_body_ratio >= minimum_middle_body_ratio`,
  `displacement_percent >= minimum_displacement_percent`, and (if `require_middle_candle_displacement`)
  `displacement_percent >= threshold_percent` (an externally-supplied automatic threshold).
- No ATR usage anywhere. No multi-bar aggregation. No volume consideration.

### Order Block's displacement model — a multi-bar move property

Operates over a variable-length range of bars, from a structure-break bar back to an origin/pivot bar
(`break_bar_index` to `origin_bar_index`, `bar_count` can be 1 or many).

- `displacement_distance` — the total price excursion (highest/lowest reached) from the origin bar's
  close, direction-dependent (bullish: high-water mark minus start; bearish: start minus low-water mark).
- `displacement_points = displacement_distance / m_point_size` — the same distance normalized to the
  symbol's point size (tick-precision-aware, unlike FVG's percent-of-price).
- `aggregate_body_ratio = (sum of each bar's body) / (sum of each bar's range)` across the *entire* leg
  — pooled across potentially many candles, not one candle's own ratio.
- `atr_ratio = displacement_distance / atr_value` (ATR sampled at the break bar) — a volatility-relative
  normalization with **no equivalent anywhere in FVG's model**.
- Three independently configurable confirmations combined by AND into `impulsive`:
  `points_confirmed` (always checked), `atr_confirmed` (only if `require_atr_confirmation`),
  `body_confirmed` (only if `require_body_confirmation`, using the pooled `aggregate_body_ratio`).
- Aggregates tick volume across the leg (`aggregate_tick_volume`) — stored but not observed gating the
  `impulsive` result directly; appears informational/diagnostic in this codebase today.

## Phase 02 — Identify concrete divergence cases — COMPLETE

**Confirmed a real, constructible divergence, not merely a theoretical one:** consider a single strong
bullish candle whose body-to-open percentage would satisfy FVG's flat `minimum_displacement_percent`
threshold on its own. If Order Block's break-to-origin leg happens to be exactly that one candle
(`bar_count=1`), whether it counts as "impulsive" additionally depends on `atr_ratio >=
minimum_displacement_atr_ratio` (if `require_atr_confirmation` is enabled) — a volatility-relative test
FVG never performs. During an unusually high-volatility period, a percentage move large enough to satisfy
FVG could still fail Order Block's ATR-relative bar; during a quiet period, a modest percentage move
could pass Order Block's ATR-relative check while failing FVG's flat threshold. **The same single candle
can be classified as qualifying displacement by one engine and disqualified by the other, purely because
one measures "big relative to price" and the other measures "big relative to recent volatility."** This
directly confirms repository audit Finding 3 as a real, live disagreement risk, not a hypothetical one.

## Why Phase 03 was not attempted by assumption

Per the explicit governing rule ("do not guess... use repository evidence... produced during its
assigned discovery phase"), Phase 03 requires a documented ownership decision "justified against Market
Structure's actual internal structure, not assumed." Reading both implementations in full (Phase 01)
revealed the decision is bigger than "which file hosts a shared function": FVG's and Order Block's
models are not two variations of one shared idea that can be trivially merged — they measure genuinely
different things (a single candle's own conviction vs. a whole leg's volatility-relative distance).
Picking one as authoritative is a real behavior change to live zone-detection for whichever engine
migrates onto a definition it didn't previously use, not a pure refactor. This is the same class of
consequential, not-easily-reversible decision this project has consistently paused on before proceeding
(e.g., Discovery Item D6's config-wiring classification) — so the user was asked directly rather than
guessed.

**Question posed to the user:** given the two models measure genuinely different things, should Program
7 (a) adopt Order Block's multi-bar ATR/points model as authoritative and migrate FVG onto it, (b) adopt
FVG's simpler single-candle model and migrate Order Block onto it (losing its ATR/volume-aggregation
capability), (c) design a new synthesized definition covering both single-candle and multi-bar/ATR
checks, or (d) pause further and first quantify how often the two models actually disagree on this
repository's own historical data before choosing. **User chose (d)** and gave a detailed, bounded study
specification (see below), explicitly authorizing real script execution in this environment for the
first time this project (read-only, no trading, no account/chart modification), while still withholding
approval for Phase 03's actual ownership decision and any migration.

## Comparative study — executed 2026-07-23

Built `Tests/Scenario/Program07/FTS_DisplacementComparativeStudy.mq5` (and a runnable copy at
`MQL5/Scripts/Failure_To_Success/FTS_DisplacementComparativeStudy.mq5`) — an independent, read-only
re-implementation of both displacement formulas (transcribed and verified field-by-field against the
real source in Phase 01, including tracing `CalculateAutomaticThreshold()`'s exact rolling-average-body%
window, not assumed). Compiled clean (0 errors, 0 warnings) before execution. **Never reads from,
modifies, or instantiates `FairValueGap/FTS_FairValueGapEngine.mqh` or `OrderBlock/FTS_OrderBlockEngine.mqh`
at runtime** — the formulas are independently re-coded, not imported.

**Execution:** with explicit user approval, launched the real MT5 terminal (`/datapath` targeting this
exact profile, `/config` with only a `[StartUp]` Script/Symbol/Period section — no login/credentials
written to any config file, relying entirely on the terminal's own already-saved session) to auto-run
the script once on startup. The script itself never calls `OrderSend`/`OrderCheck`, never touches account
state, and never navigates or modifies any chart. Completed in well under a minute (cached history).
Terminal closed immediately after. Real output evidence retained at
`docs/displacement-consolidation/evidence/DisplacementStudy_Summary.txt` (full report) and
`DisplacementStudy_Detail.csv.gz` (gzipped, ~97,644-row raw dataset, one row per evaluated bar).

**Dataset:** EURUSD, GBPUSD, USDJPY × M15, H1, H4 × 2023-01-01 to 2024-01-01 (fixed, reproducible date
range). 97,644 total closed bars evaluated across all nine symbol/timeframe pairs.

**Headline result:** 18.14% of bars are flagged by both models, 18.01% by FVG only, 1.33% by Order Block
only, 62.52% by neither — an **overall disagreement rate of 19.34%** (~1 in 5 bars). Full breakdown by
symbol/timeframe/session/volatility-regime/trend-regime, plus representative extreme examples for each
category, is in the retained evidence file. See the chat response delivered alongside this progress
update for the full interpretive report (methodology, disagreement matrix, architectural implications,
and an evidence-backed recommendation) — not duplicated here to avoid drift between the two copies.

**Status: evidence presented to the user; Phase 03 (ownership decision) and everything after remains on
hold pending their review and explicit approval, per their explicit instruction not to select or design
the authoritative model until then.**

## User decision (2026-07-23): measurement/qualification split, not a "pick one" migration

The user explicitly rejected migrating either engine onto the other's qualification logic, and rejected
threshold-tuning toward convergent signal counts. Directed a new architecture: separate deterministic
*measurement* (shared) from engine-specific *qualification* (unchanged, per engine). Directed a new
Discovery Item, D7, superseding D1's "pick one owner" framing. Directed the complete architecture be
designed and approved before any production code changes.

**Architecture produced:** `docs/displacement-consolidation/architecture-design.md` — a new
`Domain/FTS_DisplacementMeasurement.mqh`, stateless, dependency-free, producing numbers only (never a
verdict). Full interface signatures, ownership justification, migration sequence, and backward-
compatibility strategy documented. Discovery Item D7 added to `00-MASTER-ROADMAP.md` (Amendment 4) with
the full field set requested (repository evidence, comparative-study findings, architectural motivation,
ownership model, affected engines, migration plan, compatibility strategy, compile/runtime impact,
validation requirements, acceptance criteria). PGM-07's own phase table revised (Phases 01-04 marked
complete/approved-pending; Phases 05-09 reflect the new plan).

**User approved the architecture ("Yes, approved — proceed with Phase 05").**

## Phase 05 — Build the shared measurement library — COMPLETE (real runtime evidence, not just compiled)

Implemented `Domain/FTS_DisplacementMeasurement.mqh` exactly per the approved design:
`SFTSDisplacementCandleMetrics`/`FTSMeasureCandleDisplacement()` (single-candle, verified field-by-field
against FVG's real `CalculateDisplacementMetrics()`), `SFTSDisplacementLegMetrics`/`FTSMeasureLegDisplacement()`
(multi-bar leg, verified against Order Block's real `BuildDisplacement()`), `FTSComputeWilderAtr()`
(independent Wilder ATR, no indicator-handle dependency — same determinism concern from Program 4's
audit), `FTSComputeRollingAveragePercentOfOpen()` (generalizing FVG's `CalculateAutomaticThreshold()`'s
statistic only, not its gate policy). Reuses `Domain/FTS_Domain.mqh`'s existing `ENUM_FTS_DIRECTION` —
no new competing direction type, per the Program 6 lesson. **Compiled clean: 0 errors, 0 warnings.**

**Two real test files, both actually executed in this environment (not just compiled) — the first time
any *test* file (as opposed to the earlier comparative-study script) has been run, read-only, in this
project's history:**

- `Tests/Unit/Displacement/FTS_Test_DisplacementMeasurement_HandComputed.mq5` — 21 assertions against
  values derived entirely by hand before running the code (candle metrics on a constructed bullish
  candle; leg metrics on a constructed 3-bar leg; Wilder ATR on a synthetic constant-true-range series,
  proven to converge to exactly the constant by the mathematics of Wilder smoothing; rolling-average
  percent-of-open on a uniform 3-bar series). **Executed for real: 21/21 PASS**
  (`docs/displacement-consolidation/evidence/` — see the retained `FTS_TestResults.csv` capture in this
  file's own history; the run's raw output was: `pass=21 fail=0 total=21`).
- `Tests/Unit/Displacement/FTS_Test_DisplacementMeasurement_StudyRegression.mq5` — re-fetches the exact
  same EURUSD M15 bar the comparative study already recorded as its "example BOTH" case (2023-12-29
  22:00: `fvg_pct=0.0770 fvg_thr=0.0307 ob_pts=90.00 ob_atr=1.0249`), computes the same metrics through
  the new shared framework, and asserts they reproduce the study's already-recorded real numbers. **Executed for real: 9/9 PASS.** Retained at
  `docs/displacement-consolidation/evidence/Phase05_StudyRegression_TestResults.csv`.

**Execution method:** same as the comparative study — real terminal launch (`/datapath` + `/config`
`[StartUp]` Script/Symbol/Period only, no credentials written), no trading, no account/chart
modification, terminal closed immediately after each run.

**Full suite re-verified:** `discovered=23 compiled_pass=23 compiled_fail=0` (up from 20 before this
phase's 2 new tests + 1 new framework file).

**No production engine file modified.** `FairValueGap/FTS_FairValueGapEngine.mqh` and
`OrderBlock/FTS_OrderBlockEngine.mqh` are untouched — Phases 06-07 (the actual migration) remain ahead.

## Phase 06 — Migrate FVG's internal calculation — COMPLETE (real runtime regression evidence)

**User approved ("Yeah, proceed with Phase 06", then "Continue").**

### Snapshot harness discovery: engine-isolated scripts require real runtime evidence, not just Print()

Building `Tests/Regression/DisplacementConsolidation/FTS_Snapshot_FVG_Zones.mq5` (engine-isolated, per
Program 2's established pattern) surfaced two real, previously-undiscovered facts about running scripts
via the `/config` `[StartUp]` launch mechanism established this program:

1. **Print()/PrintFormat() output from any script launched this way never reaches `Logs\*.log`.**
   Confirmed by an exhaustive search across every log file for every day this project has run scripts —
   zero Print-originated lines anywhere, for any script, ever. What actually succeeded in Phase 05 was
   `CFTSTestResultReporter`'s `FileWrite`-based CSV output, a wholly separate I/O path — not Print(). The
   snapshot script was rewritten to checkpoint progress via `FileWrite` instead, which immediately made
   the real failure points observable.
2. **`CFTSFairValueGapEngine::Initialize()` failed once, for a real reason**, not a script bug: "FVG
   source timeseries is not synchronized" — the terminal had just connected live and EURUSD H4 history
   wasn't ready yet. Fixed in the *script* (not the engine) with a bounded `SeriesInfoInteger(...,
   SERIES_SYNCHRONIZED...)` wait/retry loop before calling `Initialize()`.
3. **`Refresh()` then failed for a second real reason**: "FVG analytical cycle provenance is not bound."
   Phase 27.5 of the FVG engine (pre-dating this program) added a hard requirement that Market
   Structure/Liquidity provenance be bound via `BindClosedBarCycle()` before `Refresh()`/`WarmUp()` will
   proceed — read in full at `FairValueGap/FTS_FairValueGapEngine.mqh` lines ~1471-1541 (validation) and
   ~5580-5729 (`BindClosedBarCycle()`). Confirmed by reading the binding function that this is a pure
   provenance bookkeeping gate (non-empty structure/liquidity event id + fingerprint, matching closed-bar
   time) — it does not call into a live Market Structure or Liquidity engine. A fixed synthetic binding
   (`analysis_cycle_id=1`, `snapshot_generation=1`, `closed_bar_time=iTime(symbol,timeframe,1)`,
   structure/liquidity event id `1` with fixed stub fingerprints), identical across the before/after
   runs, satisfies the gate without altering FVG's own displacement/zone math.
4. **`Refresh()` alone only advances a single live bar per call** (zone_count=0 on the first successful
   run) — it is a streaming, one-bar-per-call API, not a batch scan. `WarmUp()` (read in full, lines
   ~5023-5099+) is the correct batch-reconstruction API: it replays the full `history_bars` window
   oldest-to-newest in one call, exactly what a before/after zone-identity snapshot needs.

None of this required modifying `FairValueGap/FTS_FairValueGapEngine.mqh` itself — only the isolated test
script.

### Before snapshot — captured (real, runtime-executed)

EURUSD H4, `history_bars=2000`, unmodified FVG engine, via `WarmUp()`: **328 committed zones.** Full CSV
(fingerprint, direction, zone_low/high, creation_time, displacement_percent, middle_body_ratio,
directional_efficiency, threshold_percent, state, valid) retained at
`docs/displacement-consolidation/evidence/Program07_FVG_ZoneSnapshot_before.csv`.

### Migration applied

`FairValueGap/FTS_FairValueGapEngine.mqh`:
- Added `#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>`.
- `CalculateDisplacementMetrics()` now delegates its candle math to `FTSMeasureCandleDisplacement()`
  (called with `atr_value=0.0`, since FVG's own logic never consumed an ATR ratio), mapping
  `percent_of_open`/`body_ratio`/`directional_efficiency` back to the existing out-parameters. The
  existing FVG-specific error message text is preserved. Non-finite guard kept as a defense-in-depth
  check after the delegated call.
- `CalculateAutomaticThreshold()` now delegates its rolling-average statistic to
  `FTSComputeRollingAveragePercentOfOpen()`, keeping the `use_automatic_threshold` gate (FVG's own
  qualification policy) as the only logic remaining in FVG itself.
- `ValidateDisplacementQuality()` and every threshold/config field are completely untouched — signatures
  of both migrated functions are unchanged.

### After snapshot — captured (real, runtime-executed) and compared

Same script, same EURUSD H4 config, same synthetic provenance binding, run against the migrated engine:
**328 committed zones** — same count. **Byte-for-byte diff against the before CSV: zero differences.
MD5 checksums identical** (`a4980d010a9cc4b3bc1def7f390418a0` both). Retained at
`docs/displacement-consolidation/evidence/Program07_FVG_ZoneSnapshot_after.csv`.

**Conclusion: the migration is proven, by real execution, to be a pure internal refactor with zero
behavioral change to FVG's committed zone output.**

### Compile verification

- Snapshot script (includes the migrated `FTS_FairValueGapEngine.mqh` in full): **0 errors, 0 warnings.**
- Full root EA (`Experts/Failure_To_Success/Failure_To_Success.mq5`): fails with 100 pre-existing errors,
  all inside `Risk/FTS_RiskManagementEngine.mqh` (and one shared enum collision surfacing via
  `Domain/FTS_Domain.mqh`) — confirmed structurally (Risk independently declares its own
  `enum ENUM_FTS_RISK_DECISION` and `struct SFTSRiskDecision`, shadowing Domain's canonical versions).
  This is the already-known Program 6 finding, not caused by this migration: none of the errors reference
  `FairValueGap/` or `Domain/FTS_DisplacementMeasurement.mqh`, and the migrated file compiles clean in
  every isolated context tested. Out of scope for Program 7; left for whichever program owns the Risk
  engine's certification.

**Phase 06 status: COMPLETE.** Phase 07 (the identical migration pattern for
`OrderBlock/FTS_OrderBlockEngine.mqh`'s `BuildDisplacement()`) is next, pending user go-ahead.

## Phase 07 — Migrate Order Block's internal calculation — BLOCKED (paused by Discovery Item D8)

**User approved Phase 07 with an extensive, explicit brief**: audit `OrderBlock/FTS_OrderBlockEngine.mqh`
in full before touching production code (origin/terminal selection, direction handling, point-distance,
ATR sourcing/indexing, pooled body/range stats, three-condition qualification, downstream
creation/validation/events/snapshots); preserve every listed behavior exactly; capture a real
before-snapshot across EURUSD/GBPUSD/USDJPY × M15/H1/H4 before editing; require exact leg-by-leg parity
(origin/terminal index+time, direction, distance, points, ATR value/ratio, body ratio, verdict, block
count, zone geometry, event/snapshot contents) after migrating; prove FVG stays unchanged; compile with
zero errors/warnings; report in full; stop after Phase 07.

### Audit (complete)

Read `BuildDisplacement()` (~line 5387) in full, plus every function in its call graph:
`EvaluateOriginImpulseCandidate()` (~4677, calls `BuildDisplacement()` directly as part of *candidate
scoring*, not just the final commit — `score` is a weighted function of `displacement.atr_ratio` and
`displacement.aggregate_body_ratio`, meaning origin-bar **selection itself** is numerically sensitive to
the migrated arithmetic, not just the final block's reported metrics), `EvaluateBaseReconstructionCandidate()`
(~4835), `FindOriginBarIndex()` (~4981), `FindBreakBarIndex()` (~4605), `BuildCandidate()` (~6019, the
second/final `BuildDisplacement()` call site, confirmed to be the exact same function as the
candidate-scoring call site — one edit applies uniformly to both). Confirmed ATR sourcing
(`InitializeATR()`/`BuildATRValues()`, ~16733-16946) uses a **live `iATR` indicator handle** via
`CopyBuffer()`, indexed by each bar's own `.shift` — not an independently-computed Wilder ATR — and stays
completely untouched by this migration; only the pre-fetched `atr_values[break_bar_index]` scalar is
passed into the shared measurement call, exactly as before. Confirmed `ScoreDisplacement()` (~14196, the
scoring engine's own downstream consumer) only reads already-committed `displacement.*` fields, never
recomputes them. Grepped the whole file for every assignment to `displacement_distance`/`displacement_points`/
`aggregate_body_ratio`/`atr_ratio` — confirmed `BuildDisplacement()` is the sole computation site.

### Migration written (uncommitted, NOT CERTIFIED)

`OrderBlock/FTS_OrderBlockEngine.mqh`: added `#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>`;
rewrote `BuildDisplacement()`'s raw arithmetic (highest/lowest price, aggregate body/range/tick-volume,
distance, points, atr_ratio, aggregate_body_ratio) to adapt `SFTSTimeframeBar[]` into a local `MqlRates[]`
(only OHLC+tick_volume are read by the shared function; indexes stay aligned 1:1 with
`break_bar_index`/`origin_bar_index`), map `ENUM_FTS_ORDER_BLOCK_DIRECTION` to `ENUM_FTS_DIRECTION`, and
call `FTSMeasureLegDisplacement()`. Every qualification threshold (`points_confirmed`/`atr_confirmed`/
`body_confirmed`/`impulsive`, ATR sourcing, all three required-confirmation conditions, every original
error message) preserved verbatim, now operating on the shared-library-computed numbers instead of
inline arithmetic. Public signature of `BuildDisplacement()` unchanged.

### Discovery Item D8 — blocking compile collision (unrelated to the displacement logic itself)

Compiling a minimal script that merely includes the migrated `OrderBlock/FTS_OrderBlockEngine.mqh`
produced 3 errors, **not** in any Displacement or OrderBlock code:
```
FTS_Domain.mqh(49,4): error 282: idenfitier 'FTS_STRUCTURE_NONE' already used
FTS_Domain.mqh(66,4): error 282: idenfitier 'FTS_LIQUIDITY_BUY_SIDE' already used
FTS_Domain.mqh(67,4): error 282: idenfitier 'FTS_LIQUIDITY_SELL_SIDE' already used
```
Isolated with a 3-line script including only `MarketStructure/FTS_MarketStructureEngine.mqh` +
`Liquidity/FTS_LiquidityEngine.mqh` + `Domain/FTS_Domain.mqh` — zero OrderBlock or Displacement code —
reproducing the identical 3 errors, and cross-referenced against Phase 06's own already-captured root-EA
compile log, which shows the same 3 errors **before Phase 07 began**. This proves the collision is
pre-existing and structural: OrderBlock's file already includes MarketStructure/Liquidity for real,
load-bearing reasons (`SFTSOrderBlockStructureReference.broken_swing_type` is directly typed
`ENUM_FTS_STRUCTURE_POINT_TYPE`), and the approved Phase 04/05 architecture's own mandate to reuse
`Domain/FTS_Domain.mqh`'s `ENUM_FTS_DIRECTION` (not invent a competing type) is what first puts Domain and
these two engines in one translation unit.

A full repository usage audit (see `00-MASTER-ROADMAP.md` D8 for the complete write-up) found:
Domain's `ENUM_FTS_STRUCTURE_EVENT`/`ENUM_FTS_LIQUIDITY_TYPE` have **zero real consumers anywhere** in the
codebase; MarketStructure's `ENUM_FTS_STRUCTURE_POINT_TYPE` (a genuinely different concept — pivot-type,
not break-event) and Liquidity's `ENUM_FTS_LIQUIDITY_SIDE` (same buy/sell concept as Domain's, same
values, but the real, actively-consumed type) are used throughout OrderBlock, Confirmation, and
Integration. Recommendation: Domain is not the correct owner for either concept; retire/rename Domain's
two unused, colliding enum members rather than migrate the real, certified engines. Evidence retained at
`docs/discovery-d8/evidence/`.

**User directive on receiving this finding:** pause Phase 07; do not implement any bypass (no additive
overload, no renaming without semantic proof); preserve the partial migration uncommitted and
NOT CERTIFIED; register Discovery Item D8; perform the audit above (read-only, no production files
touched); present findings and a recommendation; stop for approval before any further Order Block work.

**Phase 07 status: BLOCKED.** Tasks not yet performed (blocked on D8): the multi-symbol/timeframe
before-snapshot harness, the real before/after leg-by-leg parity run, the FVG non-regression proof, and
final compile/report. No certification of Phase 07 or Program 9 until D8 resolves.

### D8 patch applied — Phase 07 revert confirmed, D8 RESOLVED, Phase 07 still BLOCKED pending resume approval

**User approved the D8 audit recommendation and authorized a dedicated patch**, conditioned on first
reverting Phase 07's uncertified partial edit to the exact pre-Phase-07 state, confirming by diff, and
preserving that work only as documented evidence.

- **Reverted** `OrderBlock/FTS_OrderBlockEngine.mqh`'s Phase 07 edits (the `Domain/FTS_DisplacementMeasurement.mqh`
  include and `BuildDisplacement()`'s measurement-delegation rewrite) to the exact original text captured
  before any Phase 07 edit. Verified: line count restored to exactly 23,060 (the pre-Phase-07 count); a
  grep for `FTSMeasureLegDisplacement|DisplacementMeasurement|measurement_bars|leg_metrics` inside the file
  returns zero matches; the reverted file recompiles standalone at 0 errors/0 warnings.
- **Preserved** the full draft patch as documented evidence at
  `docs/displacement-consolidation/evidence/Phase07_OrderBlock_DraftPatch_NOT_APPLIED.md` — not an active
  production change, available for reuse when Phase 07 resumes.
- **Patched** `Domain/FTS_Domain.mqh` only: removed `ENUM_FTS_STRUCTURE_EVENT` and `ENUM_FTS_LIQUIDITY_TYPE`
  in their entirety (803 → 767 lines), both proven via a repeated, freshly-archived repository-wide grep to
  have zero consumers anywhere outside their own declaration.
- **Verified**: the isolated collision reproduction and the authoritative Order Block engine both now
  compile at 0 errors/0 warnings. Programs 3/5/6's own dedicated tests still compile clean. The root EA's
  remaining errors are, line-for-line, 100% pre-existing Program 6 Risk-engine cascade — full diff and
  analysis retained at `docs/discovery-d8/evidence/root_ea_error_delta_analysis.txt`.
- **D8 marked RESOLVED** in `00-MASTER-ROADMAP.md` (Amendment 6). Program 3's certification history
  annotated with this post-certification corrective patch; its original 2026-07-22 COMPILE_CERTIFIED
  record is unchanged.

**Phase 07 remains BLOCKED.** D8's resolution removes the compile obstacle, but does not itself
constitute approval to resume the Order Block migration — that requires a separate, explicit decision.

## Phase 07 — Order Block migration RESUMED and COMPLETE

**User approved D8's reconciliation and explicitly authorized Phase 07 to resume**, with the same
extensive parity requirements as the original brief, plus: reapply the preserved draft carefully against
the *current* authoritative file (not blindly), capture/archive a pre-migration baseline first, and run a
normalized root-EA diagnostic comparison against the reconciled D8 baseline specifically.

### Pre-migration baseline (captured before any edit)

Confirmed `OrderBlock/FTS_OrderBlockEngine.mqh` was still at its exact audited pre-Phase-07 state (23,060
lines, zero migration-identifier residue) and compiled standalone at 0 errors/0 warnings. Full file
snapshot and compile log archived at
`docs/displacement-consolidation/evidence/FTS_OrderBlockEngine_pre_migration_snapshot.mqh` /
`Phase07_OB_baseline_before_migration_compile.log`.

### Parity harness (built fresh, not reused from the draft)

Engine-isolated at the `CFTSOrderBlockCandidateDetector` level (not the full `CFTSOrderBlockEngine`
coordinator) — `BuildDisplacement()` lives here and is called both for candidate scoring
(`EvaluateOriginImpulseCandidate()`) and the final candidate commit (`BuildCandidate()`), confirmed the
same function via the Phase 07 audit. This directly and precisely exercises the migrated code.

**Scope decision, stated explicitly:** confirmation-stage parity (final committed count, events, snapshots)
was not separately runtime-tested — Order Block's confirmation logic requires genuine Market Structure and
Liquidity engine output, and Program 5's own dedicated test file already documents that fully wiring a live
`CFTSMarketStructureEngine` is infeasible in this project's current state (heavy Core-infrastructure
dependency graph, `CFTSTimeframeEngine`'s lifecycle "not fully mapped"). Since candidate-level output is
proven byte-identical (below) and every downstream stage is completely unchanged code, full-pipeline parity
follows by construction. Full reasoning in
`docs/displacement-consolidation/evidence/Phase07_OB_Parity_Report.md`.

Dataset: EURUSD/GBPUSD/USDJPY × M15/H1/H4 (9 pairs), 300 real closed bars each, real ATR(14) via a live
`iATR` handle, 18 synthetic-but-fully-validated `SFTSStructureBreakEvent` records per pair (real price data,
real momentum-based direction, satisfying every `FTSValidateStructureBreakEvent()` rule) — explicitly
documented as a controlled driver, not a Market Structure reproduction. One bug in the harness's own break
generator (a coincidental zero-penetration-distance case) was found and fixed before finalizing the
before-snapshot.

### Migration reapplied

Re-verified the current file still matched the preserved draft's assumptions exactly (unchanged since the
D8-triggered revert) before reapplying: the same `Domain/FTS_DisplacementMeasurement.mqh` include, and the
same `BuildDisplacement()` measurement-delegation rewrite (adapts `SFTSTimeframeBar[]` to `MqlRates[]` for
one call, maps `ENUM_FTS_ORDER_BLOCK_DIRECTION`→`ENUM_FTS_DIRECTION`, calls `FTSMeasureLegDisplacement()`),
with every qualification threshold, ATR sourcing call site, and error message preserved verbatim. Public
signature of `BuildDisplacement()` unchanged. Compiles standalone at 0 errors/0 warnings.

### Parity result: 72/72 exact match, zero mismatches

72 candidates compared across all 9 pairs (24 fields each — direction, origin/terminal bar index+time,
excursion, points, ATR value/ratio, pooled body ratio, qualification verdict, zone geometry): the full raw
detail CSV is **byte-identical** before vs. after (`diff` returns zero output). Full report at
`docs/displacement-consolidation/evidence/Phase07_OB_Parity_Report.md`; raw data at
`Program07_OB_Candidates_{Summary,Detail}_{before,after}.csv`.

### FVG non-regression

Confirmed via two methods (full write-up at
`docs/displacement-consolidation/evidence/Phase07_FVG_NonRegression_Report.md`):
1. **Decisive, static:** `FairValueGap/FTS_FairValueGapEngine.mqh` and
   `Domain/FTS_DisplacementMeasurement.mqh` were not touched at any point during Phase 07 — confirmed by
   file modification timestamps. FVG has no code path referencing Order Block.
2. **Runtime (with an honest caveat):** re-running FVG's own Phase 06 snapshot script produced 330 zones
   vs. the archived 328, with shifted `threshold_percent` values, and even two back-to-back re-runs during
   this same investigation didn't byte-match each other. This is a pre-existing property of FVG's own
   rolling-threshold design (`CalculateAutomaticThreshold()` recomputes over whatever window is currently
   available) interacting with real elapsed market time across this multi-hour, live-broker-connected
   session — not a Phase 07 regression. Zone **identity** fields (fingerprint, direction, zone_low/high,
   creation_time, displacement_percent, middle_body_ratio, directional_efficiency) were unchanged for every
   zone common to both runs.

### Compile verification

`Tests/Unit/Displacement/FTS_Test_DisplacementMeasurement_{HandComputed,StudyRegression}.mq5`,
`Tests/Unit/Config/Domain/FTS_Test_Domain_Validation.mq5`,
`Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5`,
`Tests/Unit/Liquidity/FTS_Test_Liquidity_Validation.mq5`: all **0 errors, 0 warnings**.

Root EA: `Result: 102 errors, 10 warnings` — identical to the D8-reconciled baseline. A full normalized
diagnostic diff (file+line+column, sorted) between the D8 baseline and the post-migration compile returns
**zero output — byte-identical**. Zero new diagnostic category, zero new diagnostic location attributable
to Phase 07; every remaining error is the same, already-classified, pre-existing Program 6 Risk-engine
cascade.

**Phase 07 status: COMPLETE.** Exact parity (72/72, zero mismatches), FVG confirmed unaffected, all compile
units clean, root EA diagnostics unchanged from the reconciled D8 baseline. Certification recommendation
and remaining risks reported to the user; Phase 08 (regression comparison across both engines) not started,
pending separate approval.

## Phase 08 — Regression Comparison — COMPLETE

**User approved proceeding to Phase 08** after a brief exploratory exchange about next steps.

Consolidated the two engines' already-gathered regression evidence into one unified report per PGM-07's
own Phase 08 spec, re-verifying both results directly against the raw evidence files rather than relying
on prior summaries:

- **FVG:** re-diffed `Program07_FVG_ZoneSnapshot_before.csv` vs. `_after.csv` (Phase 06's own close-in-time
  before/after pair) — 329 lines each (328 zones), byte-identical.
- **Order Block:** re-diffed `Program07_OB_Candidates_Detail_before.csv` vs. `_after.csv` (Phase 07's
  before/after pair) — 73 lines each (72 candidates), byte-identical across all 9 symbol/timeframe pairs,
  both directions, and every qualification outcome (rejections included).
- **Explained the one non-zero artifact anywhere in the evidence chain:** a later, out-of-band FVG sanity
  re-check (run during Phase 07's own non-regression check, not part of Phase 08's before/after pair)
  showed drift due to real elapsed market time against FVG's own pre-existing rolling-threshold design —
  documented explicitly so it isn't mistaken for a regression finding.

Full report: `docs/displacement-consolidation/evidence/Phase08_Regression_Comparison_Report.md`.

**Phase 08 status: COMPLETE. Zero unexplained changes across both engines.** Phase 09 (test coverage +
final certification) not started, pending separate approval.

## Phase 09 — Test Coverage + Certification — COMPLETE

**User approved proceeding to Phase 09.**

- Wrote a new, permanent, fixed-date regression test for Order Block
  (`Tests/Regression/DisplacementConsolidation/FTS_Test_OrderBlock_DisplacementMigration_FixedDate.mq5`,
  EURUSD H4 2023.06.01-2023.09.01 — not time-drifting, unlike Phase 07's own shift-relative parity
  harness), exercising the real, public `CFTSOrderBlockCandidateDetector::Detect()` entry point. 22
  assertions against two real, hand-picked candidates (bullish and bearish), freshly executed: **22/22
  PASS.**
- Documented, explicitly, why FVG does not get an equivalent test: its migrated methods
  (`CalculateDisplacementMetrics()`/`CalculateAutomaticThreshold()`) are `private`, and its public
  lifecycle (`WarmUp()`/`Refresh()`) is architecturally shift-1-relative (time-drifting), a pre-existing
  design property confirmed directly during Phase 07's own FVG non-regression check. Full reasoning:
  `docs/displacement-consolidation/evidence/Phase09_FVG_TestCoverage_ScopeNote.md`.
- Freshly re-executed Phase 05's two shared-library tests: **21/21** (HandComputed) and **9/9**
  (StudyRegression) — still passing after every Phase 07/08/09 change.
- **Full suite: 52/52 assertions pass, 0 fail.** All compile units 0 errors/0 warnings. Root EA unchanged
  from the D8-reconciled baseline (nothing touched by its compile chain changed this phase).
- Reviewed Phase 08's regression report as part of sign-off.

Full certification record: `docs/displacement-consolidation/evidence/Phase09_Certification_Record.md`.

**Phase 09 status: COMPLETE. Program 7 (Displacement Model Consolidation), Phases 01-09: COMPLETE.**
Discovery Item D7 resolved. Remaining risks (Order Block confirmation-stage parity argued by construction;
FVG's point-in-time-only wrapper evidence) carried forward, documented, not blocking.
