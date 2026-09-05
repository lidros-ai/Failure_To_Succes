# Program 10, Phase 02 — Confirmation Alignment Engine Deep Read

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Fully read `CFTSConfirmationTimeframeAlignmentEngine`'s weighted
scoring and `ResolveAlignmentClass()`," accepted against "Every scoring rule and threshold is
documented."

## 1. Structure

`CFTSConfirmationTimeframeAlignmentEngine` (`Confirmation/FTS_ConfirmationEngine.mqh` 7,979–9,316,
~1,338 lines) is a stateless-beyond-config, per-cycle evaluator — it holds `m_symbol`,
`m_execution_timeframe`, `m_config`, `m_initialized` and nothing else, no live engine pointer. Its
public surface is `Initialize`/`Shutdown`/`BuildAlignment` (2 overloads — one taking `input_count`
explicitly, one inferring it from `ArraySize`).

## 2. Default configuration (exact values, `SFTSConfirmationEngineConfig::SetDefaults()`)

| Timeframe | Weight | Required |
|---|---|---|
| M15 | 0.20 | No |
| H1 | 0.30 | **Yes** |
| H4 | 0.50 | **Yes** |

`FTS_MAX_CONFIRMATION_TIMEFRAMES=8` (array capacity; only 3 slots populated by default).
`neutrality_tolerance=5.0` (percent). `maximum_timeframe_contradictions=1`.
`maximum_evidence_age_bars=20`, `reject_stale_evidence=true` (same shared staleness config as every
other Confirmation adapter, per Program 11 Phase 07).

## 3. Exact pipeline, in call order (`BuildAlignment()`)

**Step 1 — Input validation** (`ValidateInputs`): every supplied input must pass
`FTSValidateConfirmationTimeframeInput()`, match `m_symbol`, use a *configured* timeframe (else hard
error), not be dated after `reference_time`, and not duplicate another input's timeframe (else hard
error, whole build fails — no partial/best-effort mode).

**Step 2 — Per-configured-timeframe evidence build** (`BuildEvidenceRecord()`, once per configured
slot, not per supplied input):
- If no matching, available input exists: record marked `missing`. Direction defaults to `NONE`,
  score `0.0`. If this configured slot is `required` (H1 or H4 by default), this is later fatal to the
  whole build.
- Direction resolution: `FTSConfirmationDirectionFromMarketTrend(trend)` — a pure 4-way map
  (`BULLISH→BULLISH`, `BEARISH→BEARISH`, `RANGE→NEUTRAL`, anything else→`NONE`), **byte-identical in
  structure** to `Integration::MapVisualizationTrend()` (Phase 01) — both engines independently
  implement the same trend-to-direction relabeling.
- `directional_score` (a per-record confidence value, distinct from the timeframe's own configured
  `weight`): `BULLISH`/`BEARISH→1.0`, `NEUTRAL→0.5`, else `0.0`.
- Staleness: age computed via `FTSCalculateConfirmationEvidenceAgeBars()`, checked via the same shared
  `FTSConfirmationEvidenceIsStale()` predicate as every other Confirmation adapter (Program 11 Phase
  07). If stale: the record is marked `available=false` (excluded from the aggregate) — and if that
  stale record was for a *required* timeframe, this is also later fatal to the whole build.

**Step 3 — Missing/stale required check (hard failure, no result produced):** if any required
timeframe (H1, H4 by default) is missing OR stale, `BuildAlignment()` returns `false` outright — this
mirrors the same "hard-fail, not soft-reject" pattern already found for Structure/Liquidity/Order
Block evidence collection in Program 11 Phase 01/07, not the softer per-record exclusion Confirmation's
own `ScoreTimeframeAlignment()` uses when the *whole* alignment result is simply unsupplied.

**Step 4 — Weight accumulation** (`AccumulateWeights`, available records only): each available
record's `weight` (its configured, not directional-score, weight) is added to
`total_available_weight`, and to exactly one of `bullish_weight`/`bearish_weight`/`neutral_weight`
depending on its own direction.

**Step 5 — Dominant direction** (`ResolveDominantDirection`) — **this is the field that already
produces the roadmap's own documented BULLISH/BEARISH/NEUTRAL vocabulary**:
- If `bullish_weight + bearish_weight ≈ 0` (no directional evidence at all): `NEUTRAL` if any
  `neutral_weight>0`, else `NONE`.
- Else compute `difference_percent = 100 × |bullish_weight − bearish_weight| / (bullish_weight +
  bearish_weight)`. If `difference_percent ≤ neutrality_tolerance` (default 5.0%) — a genuine
  **near-tie between weighted bullish and bearish timeframes** — the result is `CONTRADICTORY`, a
  distinct outcome from `NEUTRAL` (which means "no directional evidence at all," not "conflicting
  directional evidence").
- Otherwise, whichever side (bullish/bearish) carries more weight wins outright.

**Step 6 — Per-record alignment/contradiction tagging** (`ClassifyEvidenceRecords`): each available
record is compared against the aggregate `dominant_direction`:
- Dominant `BULLISH`/`BEARISH`: a record matching is `aligned`; a record of the *opposite* directional
  value is `contradictory`; a `NEUTRAL`/`NONE` record is neither (silently excluded from both tallies).
- Dominant `NEUTRAL`: a `NEUTRAL` record is `aligned`; anything else (including `BULLISH`/`BEARISH`)
  is `contradictory`.
- Dominant `CONTRADICTORY`: any `BULLISH`/`BEARISH` record is marked `contradictory` — **no record is
  ever marked `aligned` in this branch**, even one matching the numerically-larger side, since the
  aggregate itself has already been classified as a tie.

**Step 7 — Alignment score** (`CalculateAlignmentScore`): `dominant_weight / total_available_weight`
where `dominant_weight` is whichever of `bullish_weight`/`bearish_weight`/`neutral_weight` matches
`dominant_direction`; `0.0` if `total_available_weight≈0` or `dominant_direction` is
`CONTRADICTORY`/`NONE` (a tie or an empty set both score `0.0`, not a partial credit value).

**Step 8 — Alignment class** (`ResolveAlignmentClass`) — **this is a strength/quality classifier, not
a directional one** (its 6 possible values — `UNKNOWN`/`CONTRADICTORY`/`WEAK`/`PARTIAL`/`STRONG`/`FULL`
— carry no bullish/bearish information at all):
- `available_count ≤ 0` → `UNKNOWN`.
- `dominant_direction==CONTRADICTORY` → `CONTRADICTORY` (the weighted near-tie case).
- `reject_excessive_contradictions && contradiction_count > maximum_timeframe_contradictions`
  (default max=1, so **2 or more** contradicting records among the available set) → `CONTRADICTORY`,
  **even if the weighted dominance itself was decisive** — a second, independent path to the same
  classification, count-based rather than weight-based.
- Otherwise, pure score-threshold buckets: `≥0.90→FULL`, `≥0.70→STRONG`, `≥0.50→PARTIAL`, else `WEAK`.

## 4. Key architectural finding for Phase 03

**The engine already computes a discrete BULLISH/BEARISH/NEUTRAL(/CONTRADICTORY/NONE) directional
value internally** — `SFTSConfirmationTimeframeAlignment.dominant_direction` — using genuinely
weighted, multi-timeframe (M15/H1/H4 by default), tie-aware logic that closely matches the roadmap's
own documented intent ("a discrete rule-based H4/H1/M15/M5 hierarchy producing
BULLISH/BEARISH/NEUTRAL"). Combined with Phase 01's finding that this value is never exposed outside
one Confirmation scoring cycle to any external consumer, **the gap Phase 01 identified may be
primarily one of *exposure*, not *computation*** — the underlying multi-timeframe weighting logic the
roadmap wants may already exist and only need a stable, externally-queryable surface, rather than a
net-new computation engine. This is the central question Phase 03 must resolve, informed by both this
finding and Phase 01's consumer trace.

Two secondary observations, carried forward for Phase 03's consideration, not resolved here (Phase 02
is audit-only per its own certification requirement, "N/A"):
- `dominant_direction` and `ResolveAlignmentClass()`'s output are two **separate, independently
  computed** fields serving different purposes (direction vs. strength) — any future bias-exposure
  design should expose both, or make an explicit, justified choice to expose only one.
- The M15/H1/H4 default configuration is a 3-timeframe hierarchy, not the roadmap's own-stated
  "H4/H1/M15/M5" 4-timeframe hierarchy — M5 is not configured by default (though the struct supports
  up to 8 timeframes, so nothing prevents adding it).

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 03 (bias ownership decision — Discovery Item D2).
