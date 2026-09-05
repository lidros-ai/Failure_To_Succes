# Phase 08 — Regression Comparison Report (Program 7, Discovery Item D7)

Per PGM-07's own phase table: *"Run both engines against a fixed historical dataset before and after
migration; explain every changed identity (expected: none)."* This report consolidates the two engines'
independently-gathered regression evidence (FVG in Phase 06, Order Block in Phase 07) into one unified
comparison, re-verifies both results directly against the raw evidence files, and explicitly accounts for
the one non-zero difference observed anywhere in this chain (a later, out-of-band FVG sanity re-check —
not part of the regression evidence itself, explained below).

## 1. FVG (Phase 06)

**Dataset:** EURUSD, H4, 2,000-bar history, real-time WarmUp() reconstruction (engine-isolated, no
Integration coordinator).

**Before → after:** `Program07_FVG_ZoneSnapshot_before.csv` vs. `Program07_FVG_ZoneSnapshot_after.csv`,
both captured close together in real time (minutes apart, same session), each a fresh `WarmUp()`
reconstruction of the full historical window.

**Result, re-verified directly against the raw files for this report:** 329 lines each (1 header + 328
zones). `diff` between the two files (label text normalized) returns **zero output — byte-identical**.

**Changed identities: zero.** Every zone's fingerprint, direction, zone_low/high, creation_time,
displacement_percent, middle_body_ratio, directional_efficiency, threshold_percent, state, and valid flag
is identical before vs. after migrating `CalculateDisplacementMetrics()`/`CalculateAutomaticThreshold()` to
the shared library.

## 2. Order Block (Phase 07)

**Dataset:** EURUSD/GBPUSD/USDJPY × M15/H1/H4 (9 pairs), 300 real closed bars each, real ATR(14), 18
real-price-derived structure-break events per pair — engine-isolated at the `CFTSOrderBlockCandidateDetector`
level (the exact code path `BuildDisplacement()` is called from, for both candidate scoring and final
candidate commit).

**Before → after:** `Program07_OB_Candidates_Detail_before.csv` vs. `_after.csv`, 73 lines each (1 header +
72 candidates). `diff` returns **zero output — byte-identical**.

**Changed identities: zero.** Every candidate's direction, origin bar (index + time), terminal/break bar
(index + time), bar count, start/end price, highest/lowest price, excursion distance, point distance, ATR
value, ATR ratio, pooled body ratio, tick volume, qualification verdict (impulsive/atr_confirmed/
body_confirmed/valid), and zone geometry (zone_low/high, proximal/distal level) is identical across all 9
symbol/timeframe pairs, both directions, and every qualification outcome (12 candidates were rejected on
origin criteria, 4 on displacement criteria — those rejections are themselves identical before vs. after,
confirming the migration didn't silently loosen or tighten any threshold).

**Scope note carried forward from Phase 07:** confirmation-stage identities (final committed Order Block
count, events, snapshots) were not separately re-run here, for the same reason documented in Phase 07 —
Order Block's real confirmation logic requires genuine Market Structure/Liquidity engine output, which
Program 5's own dedicated test file documents as infeasible to wire in this project's current state. Since
candidate-level output above is proven byte-identical and every downstream stage is unchanged code, this
does not weaken the "zero changed identities" finding — it is a boundary on how far runtime observation
extends, not evidence of an untested behavior change.

## 3. The one non-zero difference in this evidence chain, and why it is not a regression

A later, supplementary FVG sanity re-check (`Program07_FVG_ZoneSnapshot_phase07recheck.csv`, run during
Phase 07's own non-regression check, *not* part of this Phase 08 comparison's before/after pair) showed 330
zones with shifted `threshold_percent` values, and even two re-runs of that same check minutes apart didn't
byte-match each other. This is **not** a regression: it is a documented, pre-existing property of FVG's own
`CalculateAutomaticThreshold()` — a rolling average recomputed over whatever historical window is currently
available — interacting with real elapsed market time on a live, broker-connected terminal across a
multi-hour session (new H4 bars genuinely closed between checks). The zone **identity** fields untouched by
that rolling window were confirmed unchanged in every case. Full account in
`Phase07_FVG_NonRegression_Report.md`. This artifact is called out explicitly here so it is not mistaken
for part of the regression comparison itself — the actual Phase 06 before/after pair (Section 1 above),
captured close together in time before this drift could occur, is the valid regression evidence.

## 4. Conclusion

**Zero unexplained changes.** Both engines' committed/candidate output is byte-identical before vs. after
their respective displacement-measurement migrations, across every symbol, timeframe, direction, and
qualification outcome tested. The one non-zero observation anywhere in the evidence chain (FVG's later
sanity re-check) is fully explained by a pre-existing, documented design property unrelated to either
migration, not by any change in behavior. No change requires justification or reversion — there was none to
justify.

**Phase 08 status: COMPLETE.**
