# Displacement Measurement Framework — Architecture Design

**Status: DESIGN PROPOSED, AWAITING APPROVAL. No production code has been written or modified.** This
document is the complete architectural design requested before any implementation begins (Program 7,
Discovery Item D7). It supersedes Discovery Item D1's original "pick one definition" framing, per the
evidence gathered in `docs/displacement-consolidation/progress.md` and the real, executed comparative
study at `docs/displacement-consolidation/evidence/`.

## 0. The principle this design is built on

**Separate measurement from qualification.** A shared framework computes deterministic numbers. Each
engine decides, on its own terms, which numbers and which thresholds mean "displacement happened here."
The framework never returns a yes/no verdict. This directly answers the repository's actual defect
(duplicated, inconsistent *calculation*) without touching what was never actually broken (each engine's
own, legitimately different, *qualification* logic).

## 1. Responsibilities

**In scope for the framework:**
- Compute single-candle displacement metrics (body, range, body ratio, percent-of-open, directional
  efficiency, ATR ratio if an ATR value is supplied).
- Compute multi-bar leg displacement metrics (excursion distance, point distance, ATR ratio, aggregate
  body/range/body-ratio, tick volume, high/low extremes over the leg).
- Compute Wilder ATR independently from a bar series (no dependency on a live indicator handle's
  freshness/timing — the same determinism concern already documented in Program 4's indicator audit).
- Compute a rolling statistic (e.g., average percent-of-open over a lookback window) as a general,
  reusable primitive — generalizing what FVG's `CalculateAutomaticThreshold()` does today, without
  hard-coding FVG's own threshold semantics into the shared function.

**Explicitly out of scope for the framework:**
- Deciding whether a candle or leg "qualifies" as displacement. No thresholds, no boolean verdicts, no
  config-driven gates live here.
- Any engine-specific concept (FVG's gap geometry, Order Block's origin-search window, zone/order-block
  lifecycle, mitigation, scoring). Those remain entirely inside their owning engines.
- Publishing events, logging, or touching `Core/FTS_EventBus.mqh`/`Core/FTS_Logger.mqh` — this is a pure
  calculation library, not a service with a lifecycle.

## 2. Ownership

| Concern | Owner | File |
|---|---|---|
| Measurement (new) | Domain layer — stateless calculation utility, same architectural category as `FTSClampScore()`/`FTSNormalizePrice()` | `Domain/FTS_DisplacementMeasurement.mqh` (new file) |
| FVG qualification (unchanged) | Program 8 | `FairValueGap/FTS_FairValueGapEngine.mqh` |
| Order Block qualification (unchanged) | Program 9 | `OrderBlock/FTS_OrderBlockEngine.mqh` |
| Direction identity (reused, not duplicated) | Program 3 (already COMPILE_CERTIFIED, not modified) | `Domain/FTS_Domain.mqh`'s existing `ENUM_FTS_DIRECTION` |

**Why a new file, not an extension of `Domain/FTS_Domain.mqh` itself:** keeping Program 3's already-
certified file untouched avoids re-opening a closed certification for an unrelated addition. The new
file lives in the same folder/layer because it is architecturally the same *kind* of thing (stateless,
dependency-free, pure-calculation), not because it is the same *file*.

**Why not Market Structure** (the roadmap's original candidate under D1's old framing): once the design
separates measurement from qualification, there is no displacement *decision* left to host — only
arithmetic. Market Structure is a stateful analytical engine with its own lifecycle, EventBus wiring, and
BOS/CHOCH state machine; adding a dependency-free calculation library to it would make Market Structure a
dependency of FVG/Order Block for pure math they don't otherwise need it for, which is an architecturally
worse coupling than a standalone Domain-layer file with no dependents of its own.

## 3. Public interfaces

```mql5
// Domain/FTS_DisplacementMeasurement.mqh

// ---- Single-candle measurement ----
struct SFTSDisplacementCandleMetrics
  {
   double body;
   double range;
   double body_ratio;              // body/range, clamped [0,1]
   double percent_of_open;         // body/open*100
   double directional_efficiency;  // 1-(opposite-side wick/range), clamped [0,1]
   double atr_ratio;               // body/atr_value; 0 if atr_value<=0
   bool   valid;
   void Reset();
  };

bool FTSMeasureCandleDisplacement(
   const MqlRates &candle,
   const double    atr_value,       // pass 0 if unavailable/not wanted
   SFTSDisplacementCandleMetrics &metrics,
   string &error_message);

// ---- Multi-bar leg measurement ----
struct SFTSDisplacementLegMetrics
  {
   int    bar_count;
   double distance;              // directional excursion from origin's close
   double points;                // distance / point_size
   double atr_ratio;              // distance / atr_value; 0 if atr_value<=0
   double aggregate_body;
   double aggregate_range;
   double aggregate_body_ratio;   // aggregate_body/aggregate_range
   long   aggregate_tick_volume;
   double highest_price;
   double lowest_price;
   bool   valid;
   void Reset();
  };

bool FTSMeasureLegDisplacement(
   const MqlRates          &bars[],       // series-ordered, index 0 = newest
   const int                bar_count,
   const int                origin_index, // older end of the leg
   const int                break_index,  // newer end of the leg
   const ENUM_FTS_DIRECTION direction,    // reuses Domain's canonical direction enum
   const double             point_size,
   const double             atr_value,    // pass 0 if unavailable
   SFTSDisplacementLegMetrics &metrics,
   string &error_message);

// ---- Shared primitives ----
bool FTSComputeWilderAtr(
   const MqlRates &rates[],   // series-ordered, index 0 = newest
   const int       count,
   const int       period,
   double         &atr_out[]);  // same ordering; undefined entries are 0.0

double FTSComputeRollingAveragePercentOfOpen(
   const MqlRates &rates[],
   const int       count,
   const int       start_index,
   const int       lookback_bars);
```

No class, no instance state, no constructor side effects — every function is callable standalone, given
only the data the caller already has. This matches the "framework must not decide whether displacement
exists" requirement structurally: there is no boolean-returning "IsDisplacement()" function anywhere in
this interface, deliberately.

## 4. Produced metrics (complete list)

ATR-relative movement (`atr_ratio`, both structs), point movement (`points`, leg struct; `body`/`range`
in raw price terms convertible to points by any caller), percent movement (`percent_of_open`, candle
struct), body ratio (`body_ratio`/`aggregate_body_ratio`), range ratio (implicit via body_ratio's
denominator; `aggregate_range` exposed directly), volatility normalization (the ATR computation itself,
`FTSComputeWilderAtr`), candle statistics (`SFTSDisplacementCandleMetrics` in full), leg statistics
(`SFTSDisplacementLegMetrics` in full, including `aggregate_tick_volume` — carried over from Order
Block's existing struct even though today's `impulsive` formula doesn't gate on it, since it's a real,
already-computed metric worth keeping available). Directional efficiency (wick-rejection) is included
because FVG already computes and uses it; no metric currently used by either engine is dropped.

## 5. Consumed metrics / inputs

The framework consumes only what a caller must already have to ask any displacement question at all:
raw `MqlRates` bar data (already fetched by whichever engine calls in), the symbol's point size, and
optionally a pre-computed ATR value (or the framework computes its own via `FTSComputeWilderAtr` if the
caller wants that too, decoupled from any live indicator handle). No config struct, no engine state, no
EventBus/logger pointers are required — by design, since a pure calculation library needs none of them.

## 6. Engine interaction model

**FVG (unchanged qualification, re-sourced calculation):**
```
CalculateDisplacementMetrics(middle_bar, ...)          [today: computes inline]
  becomes
CalculateDisplacementMetrics(middle_bar, ...)          [after: calls FTSMeasureCandleDisplacement()
                                                         internally, maps result fields to its own
                                                         existing out-parameters, unchanged signature]
ValidateDisplacementQuality(...)                        [unchanged -- still FVG's own thresholds/gates]
```
FVG's `CalculateAutomaticThreshold()` becomes a thin wrapper calling
`FTSComputeRollingAveragePercentOfOpen()` — same formula, same window, now shared code instead of
FVG-private code.

**Order Block (unchanged qualification, re-sourced calculation):**
```
BuildDisplacement(bars, break_index, origin_index, direction, atr_values, ...)  [today: computes inline]
  becomes
BuildDisplacement(...)                                  [after: calls FTSMeasureLegDisplacement()
                                                         internally, maps result fields onto its own
                                                         SFTSOrderBlockDisplacement struct, unchanged
                                                         signature and unchanged impulsive/atr_confirmed/
                                                         body_confirmed/points_confirmed gate logic]
```

**Future consumers (not part of this program, documented for completeness):** Liquidity's sweep model
already references a "displacement" concept per its own audit brief language (Program 6); Market
Structure's own break/impulse geometry could in principle also consume `FTSMeasureCandleDisplacement()`/
`FTSMeasureLegDisplacement()` for future capability without any change to this framework — the interface
takes only raw bars/point-size/ATR, nothing FVG- or Order-Block-specific.

## 7. Migration sequence

1. **Build the framework** (Program 7 Phase 04). Write `Domain/FTS_DisplacementMeasurement.mqh`. Unit
   test every function against hand-computed values, and — critically — against the real comparative
   study's own dataset: feed the framework the exact same bars from
   `docs/displacement-consolidation/evidence/DisplacementStudy_Detail.csv.gz` and confirm it reproduces
   the study's own numbers (which were themselves independent re-implementations of the *current*
   production formulas). This proves the framework is faithful *before* any engine depends on it.
2. **Migrate FVG** (Phase 05). Change `CalculateDisplacementMetrics()`'s internals only. Regression-test:
   run FVG against a fixed historical dataset before and after, assert identical committed-zone output
   (same count, same fingerprints, same geometry) — zero behavior change expected.
3. **Migrate Order Block** (Phase 06). Same pattern, same identical-output regression requirement.
4. **Regression comparison** (Phase 07). Full before/after diff across both engines on the fixed
   historical window; every changed zone identity (there should be none) must be explained or the
   migration is reverted and re-examined.

## 8. Backward compatibility strategy

- **Public signatures unchanged.** No caller of `CalculateDisplacementMetrics()`, `ValidateDisplacementQuality()`,
  `BuildDisplacement()`, or `FTSValidateOrderBlockDisplacement()` needs to change, since none of these
  function signatures change — only their internal implementation.
- **No config field changes.** `SFTSFairValueGapConfig` and the Order Block equivalent config struct are
  untouched; all existing thresholds keep their existing names, defaults, and meaning.
- **No EA input changes**, no `Failure_To_Success.mq5` changes, no Integration changes — this migration
  is entirely internal to two engine files plus one new dependency-free file.
- **Rollback, if ever needed:** revert `CalculateDisplacementMetrics()`/`BuildDisplacement()` to their
  pre-migration inline computation (preserved in version control); the new framework file can be deleted
  independently since nothing outside these two call sites would yet depend on it.

## 9. What this design deliberately does NOT do

- It does not make FVG and Order Block agree more often. The 19.34% disagreement rate is expected to
  persist after migration, because each engine's *qualification* thresholds are unchanged by design. This
  is correct: the study's own instruction was not to chase signal-count convergence.
- It does not resolve whether FVG's or Order Block's *qualification* policy is "better" — that question
  doesn't need answering under this design, since neither engine is being forced onto the other's policy.
- It does not yet wire Liquidity, Market Structure, or Confirmation onto the framework. That is future,
  optional work for whichever program later wants it, explicitly out of Program 7's own scope.

## 10. Approval gate

Per explicit instruction, **no production engine file is modified until this design is approved.**
Phase 04 (building the framework itself) is the first phase that would touch any file, and even that is
new-file-only (no existing production file changes) — Phases 05-06 are the first phases touching
`FairValueGap/FTS_FairValueGapEngine.mqh` and `OrderBlock/FTS_OrderBlockEngine.mqh`. All of Phase 04
onward await approval of this document and Discovery Item D7's entry in `00-MASTER-ROADMAP.md`.
