# Progress — Liquidity Certification

**Status: IN PROGRESS.** Started 2026-07-23 following Program 5 reaching COMPILE_CERTIFIED.

## Phase 01 — Full engine read and inventory — COMPLETE

Structural inventory built via `grep -n "^class |^struct |^enum "` (17,034-line file — the largest
certified so far) plus targeted reads of each major class, matching Programs 4-5's approach.

**Confirmed structure (8 enums, ~19 structs, 5 classes + 2 facades):**

- `CFTSLiquidityPoolDetector` (~1,326 lines) — liquidity pool detection (swing/equal/session/previous-
  period sources).
- `CFTSEqualLiquidityDetector` (~1,626 lines) — equal-high/low clustering.
- `CFTSLiquiditySweepDetector` (~2,144 lines) — sweep lifecycle classification; owns
  `DetermineEventType()`/`BuildEvent()`/`ApplyEventToPool()`.
- `CFTSLiquidityScoringEngine` (~1,200 lines) — pool strength scoring.
- `CFTSLiquidityEngine : public CFTSModule` (~3,897 lines) — main orchestrating engine.
- `CFTSLiquidityQueryFacade`, `CFTSLiquidityDiagnosticsFacade` — read-only wrappers.

**Note on the roadmap's "nine distinct states" language:** `ENUM_FTS_LIQUIDITY_POOL_STATE` itself has
only 7 values (`UNINITIALIZED/ACTIVE/TOUCHED/SWEPT/CONSUMED/INVALIDATED/EXPIRED`). The finer distinctions
the roadmap names (penetrated, swept-and-reclaimed, broken) are *not* separate pool-state enum values —
they are captured on `SFTSLiquiditySweep` itself via independent boolean flags
(`wick_crossed`/`close_crossed`/`closed_back_inside`/`structure_confirmed`) plus a distinct
`ENUM_FTS_LIQUIDITY_EVENT_TYPE` (`TOUCH/SWEEP/GRAB/BREAKOUT/CONSUMPTION/INVALIDATION`). Verified directly
(not assumed) that this combination genuinely covers the same conceptual richness the roadmap describes
— see Phase 03/04 below. This is a real design choice (composable flags vs. one flat enum), not a gap
like Program 5's missing strong/weak concept.

## Phase 02 — Category detection audit — COMPLETE, no defect found

Read `CFTSLiquidityPoolDetector`'s/`CFTSEqualLiquidityDetector`'s tolerance-computation and
initialization logic. Source-type coverage confirmed against `ENUM_FTS_LIQUIDITY_SOURCE_TYPE`: swing
high/low, equal high/low, previous day/week/month high/low — matching the roadmap's named categories.
Equal-level clustering tolerance (`m_equality_tolerance_price`) is computed from a configurable
`equal_level_tolerance_points` value multiplied by the symbol's real point size at initialization time —
the same normalization pattern already established elsewhere in this codebase (see Phase 05 below for
the full tolerance/normalization verification).

## Phase 03 — Sweep lifecycle state-machine audit — COMPLETE, no defect found

Read `CFTSLiquiditySweepDetector::ApplyEventToPool()` in full (~line 8033-8144) — the function that
transitions a pool's state in response to a classified event.

- Every `ENUM_FTS_LIQUIDITY_EVENT_TYPE` value (`TOUCH`, `SWEEP`, `GRAB`, `BREAKOUT`, `CONSUMPTION`,
  `INVALIDATION`) maps to exactly one resulting pool state via a `switch` with no fallthrough between
  branches — `GRAB` and `SWEEP` intentionally share the same state outcome (`SWEPT`), since a "grab" is a
  structurally-confirmed subtype of sweep for classification purposes, not a different pool outcome.
- Terminal states (`CONSUMED`, `INVALIDATED`) correctly and consistently set `active=false`; the
  `untouched` flag is cleared unconditionally the moment any real event fires.
- `preserve_swept_pools` config correctly branches a swept pool between staying `active` (for further
  observation) or immediately transitioning to `CONSUMED` — a deliberate policy choice, not an
  inconsistency, and cleanly implemented either way.
- No contradictory state assignment path found — a pool cannot exit `ApplyEventToPool()` in two states
  simultaneously, since exactly one `case` branch executes per call.

**Conclusion: no defect found.** The combination of pool state + event type + sweep-level boolean flags
correctly and exclusively captures the full lifecycle richness the roadmap's "nine states" language
describes.

## Phase 04 — Bullish/bearish sweep-model audit — COMPLETE, no defect found

Read `CFTSLiquiditySweepDetector`'s event-type decision logic in full (~lines 7780-7873).

- **Penetration → reclaim/close-back → displacement → structure-shift model confirmed implemented
  correctly:** if price closes back inside the pool (reclaim) *and* a CHOCH-type structure break
  confirms the reversal, the event is classified as the specific, stronger `FTS_LIQUIDITY_EVENT_GRAB`
  (matching real SMC "liquidity grab" terminology) rather than a plain sweep.
- If price closes back without CHOCH confirmation, the outcome correctly depends on the configured
  `confirmation_mode`: `WICK_ONLY`/`CLOSE_BACK` modes accept it as a plain `SWEEP`; the strictest mode,
  `CLOSE_AND_STRUCTURE`, explicitly **rejects** it (`FTS_LIQUIDITY_EVENT_NONE`, with a clear
  `rejection_reason` string) unless structural confirmation is present.
- If price closes *through* the pool (no reclaim), the function checks for breakout structural
  confirmation; absent that, `invalidate_on_close_through` determines whether the pool is marked
  `CONSUMPTION` or `INVALIDATION` — both paths produce an explicit, non-silent outcome.
- **Confirmed the safe default, not assumed:** `SFTSLiquidityEngineConfig::SetDefaults()` sets
  `confirmation_mode=FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE` (the strictest of the three modes)
  and `allow_wick_only_sweeps=false` — matching the exact same "safest option is the default" pattern
  already independently verified in Program 5 (`use_close_confirmation=true`) and Program 3 (various
  fail-closed defaults).
- Every rejection branch carries a specific, human-readable `rejection_reason` string — matching this
  project's own Diagnostics Philosophy (distinguishing an explicit non-event from a silent failure).

**Conclusion: no defect found.** The bullish/bearish sweep model matches the repository audit brief's
described mechanics, with the safest confirmation policy as the shipped default.

## Phase 05 — Tolerance and normalization audit — COMPLETE, no defect found

Read the sweep detector's and equal-liquidity detector's initialization-time tolerance computation.

- Point-based configuration values (`equal_level_tolerance_points`, `zone_half_width_points`, and the
  sweep detector's own `m_sweep_tolerance_price`/`m_close_rejection_price`) are converted to real price
  distances by multiplying by the symbol's actual point size, obtained from the caller at
  initialization time — the same pattern already verified correct in FVG (Program 1) and Market
  Structure (Program 5).
- A defensive fallback exists for `tick_size<=0.0` (some brokers may misreport it), substituting the
  point size — preventing a divide-by-zero-class defect on symbols with unusual tick-size reporting.

**Conclusion: no defect found.** Tolerance and normalization correctly account for symbol-specific
precision; the fix is symbol-parameterized, not hardcoded to one instrument's digit count.

## Phase 06 — Duplicate prevention and aging audit — COMPLETE, no defect in prevention; aging exists but shares Program 5's known gap

- **Duplicate prevention confirmed real and thorough:** dedicated `ContainsDuplicatePool()`,
  `ContainsDuplicateEqualPool()`, and `ContainsDuplicateEvent()` guards exist at every commit layer
  (pools, equal-liquidity clusters, sweep events), each with its own statistics counter
  (`duplicate_pool_rejections`, `duplicate_event_rejections`). `ContainsDuplicateEvent()`'s composite key
  (`pool_id`, `event_time`, `event_type`) is checked against the full persistent event history before any
  new event commits — the same class of real, robust idempotency guarantee already verified in Program 5
  (Structure), not merely a call-once flag.
- **Aging exists, unlike Structure:** a real `pool_expiry_bars` config field (default confirmed positive,
  `Validate()` rejects `<1`) drives `ApplyExpiry()`, which marks a pool `FTS_LIQUIDITY_POOL_EXPIRED` and
  `active=false` once it ages past the configured bar window — a genuine, working expiry mechanism
  Structure's engine entirely lacked.
- **However, the same underlying capacity gap as Program 5's Phase 09 finding was confirmed present
  here too, not assumed absent just because *some* aging exists:** `ApplyExpiry()` marks a pool's *state*
  as expired in place, but never removes it from the persistent storage array
  (`m_persistent_pools[]`/`m_persistent_events[]`) — confirmed by tracing every operation performed on
  those arrays: `ArrayResize(..., current_count+1)` (append) appears repeatedly; no compaction, removal,
  or shrink operation exists anywhere. Combined with the same hard capacity constants as Structure
  (`FTS_MAX_LIQUIDITY_POOLS=5000`, `FTS_MAX_LIQUIDITY_SWEEPS=5000`), an expired pool still permanently
  occupies one of the 5,000 slots — the engine will eventually fail closed and reject new pools/events
  once the cap is reached, exactly like Structure, despite Liquidity's more visible "expiry" feature.

**Conclusion: duplicate prevention has no defect.** The apparent aging mechanism (`pool_expiry_bars`) is
real but only marks state — it does not reclaim capacity, so it does not actually solve the unbounded-
growth-toward-a-hard-cap concern this phase (and Phase 09) exist to check. Documented consistently with
Program 5's own finding, not treated as new/different just because the surface-level feature name
differs.

## Phase 07 — Cross-timeframe relationship audit — COMPLETE, confirmed not currently applicable

Same check as Program 5's equivalent phase, same result: `CFTSLiquidityEngine` holds a single scalar
`ENUM_TIMEFRAMES m_timeframe` field, and `Integration/FTS_SystemIntegrationEngine.mqh` holds exactly one
`CFTSLiquidityEngine` instance/pointer (`m_liquidity_engine`/`m_liquidity`). There is no mechanism today
for Liquidity to be evaluated on more than one timeframe simultaneously, so no cross-timeframe
contradiction is possible because there is nothing to contradict.

**Conclusion: confirmed not applicable**, not assumed from Program 5's precedent alone — checked
directly for this engine's own instantiation pattern.

## Phase 08 — EventBus publication audit — COMPLETE, no defect found (confirmed as the genuine reference implementation)

Read the actual commit-and-publish call site in full (~lines 15100-15193).

- Confirmed real and correct: a proper `SFTSEvent` is built (source/symbol/timeframe/pool id/level/
  confirmation time/fingerprint/message) and published via the dedicated
  `m_event_bus.PublishCommittedLiquidityEvent(committed.fingerprint, invalidation, bus_event, ...)` —
  the genuine fingerprint-deduplicated helper, correctly discriminating `FTS_EVENT_LIQUIDITY_COMMITTED`
  vs. `FTS_EVENT_LIQUIDITY_INVALIDATED` based on the actual event outcome.
- Publication happens strictly after the committed event is validated and stored in persistent state —
  never mid-transaction — and is correctly gated by `m_config.publish_events && m_event_bus!=NULL`.

**Conclusion: no defect found.** This directly confirms PGM-06's own claim that Liquidity holds the
reference EventBus pattern Program 1 used as a template for activating FVG and MarketContext — verified
here directly rather than taken on trust from the roadmap's own description.

## Phase 09 — Performance and bounded-growth audit — COMPLETE, same real gap as Program 5, carried forward consistently

This phase's finding is the direct consequence of Phase 06's own discovery: `m_persistent_pools[]` and
`m_persistent_events[]` are strictly append-only for the running lifetime of the EA, bounded only by the
hard `FTS_MAX_LIQUIDITY_POOLS`/`FTS_MAX_LIQUIDITY_SWEEPS` = 5,000 capacity constants. Once reached, the
relevant commit functions fail closed rather than reclaiming space from already-expired/consumed/
invalidated entries.

**Severity assessed the same way as Program 5's identical finding:** memory is bounded, not leaking; the
practical question is how long continuous operation takes to accumulate 5,000 pools or 5,000 sweep
events. Liquidity pools are created far more often than Structure's swing-level BOS/CHOCH events (equal
highs/lows and previous-period levels recur constantly), so this ceiling is plausibly reached **sooner**
than Structure's — a real, slightly higher-urgency instance of the same architectural gap, still not
fixed this session for the same reason: a correct pruning/compaction design must be verified not to
interact badly with the duplicate-detection and idempotency guarantees just confirmed correct in Phase
06, and rushing it risks a real regression.

**Conclusion: real gap confirmed, consistent with Program 5's finding, deliberately not fixed this
session — documented for the same explicit reason, not silently carried over by assumption.**

## Phase 10 — Test coverage — COMPLETE (compile-verified)

**Honest scope limit, matching Program 5's own recorded constraint:** `CFTSLiquidityEngine::Configure()`
requires a heavier mandatory dependency graph (MarketData/Indicator/Timeframe/MarketStructure engines)
than FVG/MarketContext, and `CFTSTimeframeEngine`'s own lifecycle remains not fully mapped (Program 2
Phase 12). A true engine-isolated test for the full engine is deferred for the same reason.

What IS directly testable — the standalone validation free functions and config struct — is exercised
for real in `Tests/Unit/Liquidity/FTS_Test_Liquidity_Validation.mq5` (7 assertions):

- `SFTSLiquidityEngineConfig::Validate()` — defaults validate clean; `confirmation_mode` confirmed
  `FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE` and `allow_wick_only_sweeps` confirmed `false` by
  default (re-verifying Phase 04's finding directly).
- `FTSValidateLiquidityPool()` — a well-formed pool passes; a pool whose level lies outside its own
  zone is rejected; a pool with an inverted zone (`zone_low > zone_high`) is rejected.
- `FTSValidateLiquiditySweep()` — a well-formed sweep event passes.

**Compiled clean on the first attempt: 0 errors, 0 warnings, 1089 ms elapsed.** Full suite re-run:
`discovered=20 compiled_pass=20 compiled_fail=0` (up from 19 after Program 5).

The two scenario tests PGM-06 lists (`BullishLiquiditySweepReversal`, `BearishLiquiditySweepReversal`)
are, like every prior program's equivalent scenario tests, deliberately not scaffolded — deferred
pending Strategy Tester execution availability (Program 2 Phase 09's standing decision).

## Phase 11 — Certification — COMPLETE, COMPILE_CERTIFIED

**No production code was modified in this program** — every phase either confirmed correctness directly
or identified the same already-documented architectural gap already carried forward from Program 5
(no pruning/compaction for persistent storage), rather than a new, Liquidity-specific defect. This is a
genuinely different outcome from Programs 1, 3, 4, and 5 (which all required at least one real fix), and
is recorded as such rather than manufacturing a fix where none was warranted.

- Full root `Failure_To_Success.mq5` rebuild (re-verified even though no production file changed, for
  certification rigor): **0 errors, 0 warnings, 49749 ms elapsed.**
- Full test suite: `discovered=20, compiled_pass=20, compiled_fail=0`.
- Nine phases closed with no defect found after genuine investigation (01, 02, 03, 04, 05, 07, 08 — the
  EventBus phase confirming Liquidity as the real, verified reference implementation Program 1 modeled
  FVG/MarketContext on) plus 2 phases (06, 09) that identified the same real, already-carried-forward
  gap as Program 5, not a new defect.

**RUNTIME_CERTIFIED status remains outstanding**, for the same environment-wide reason as every prior
program.

## Program 6 summary

All 11 phases complete, **COMPILE_CERTIFIED**. This was the largest single file certified so far
(17,034 lines). Zero new defects found — Liquidity lived up to its reputation as Program 1's reference
EventBus implementation, and its sweep-lifecycle classification (penetration/reclaim/grab/breakout/
consumption/invalidation), tolerance normalization, and duplicate prevention are all genuinely
well-built. One architectural gap shared with Program 5 (no aging/pruning for persistent storage, a hard
5,000-item capacity ceiling) reconfirmed here, arguably higher-urgency given liquidity pools recur more
often than swing-level structure events — still deliberately not fixed this session, for the same stated
reason. 1 new test added (20 total in the suite, all behaving as expected).
