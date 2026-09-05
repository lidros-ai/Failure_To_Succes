# Program 8, Phase 02 — Zone Creation/Geometry Audit

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Verify three-candle imbalance geometry and minimum-size
validation," accepted against "Created zones match manually-verified imbalances on a fixed historical
dataset," certification requirement "Regression comparison."

## 1. No synthetic-bar injection point — real-data hand-verification approach

`CFTSFairValueGapEngine` has no public method to inject synthetic OHLC bars; `WarmUp()`/`Refresh()`
always source history via an internal `CopyRates()` call. Consistent with how Program 9 (Order Block)
handled this same constraint, this test copies the **same real historical bars** the engine itself
reads (same symbol/timeframe, same call signature, same point in time), replicates
`ResolveCandidateGeometry()`'s exact documented formula by hand in the test script, and asserts every
zone the engine actually created against the independently hand-computed expectation for that zone's
own recorded source-candle triplet (`zone.source.older_time`/`middle_time`/`newer_time` — already
tracked provenance fields).

## 2. Real execution: all three geometry modes

Built `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ZoneGeometry_Phase02.mq5`. **31/31 assertions
pass, first run**, real `terminal64.exe` execution against 200 real closed H4 bars of the attached
symbol. Archived at
`docs/fair-value-gap-certification/evidence/Phase02_ZoneGeometry_TestRun_Results.csv`.

For each of the 3 geometry modes (`WICK_TO_WICK`, `BODY_TO_BODY`, `HYBRID`), configured with permissive
thresholds (minimum body ratio/displacement/quality all 0, automatic threshold disabled) so pure
geometry admissibility governs zone creation:

- At least one real zone was created (non-vacuous — the test would fail rather than silently pass on
  zero zones).
- **Every single zone the engine created matched the hand-computed geometry formula exactly** (within
  `0.01 × point` tolerance for floating-point normalization), confirmed against the real historical
  bars located by the zone's own recorded source timestamps.
- Each zone's `gap_points` field matched `(zone_high-zone_low)/point` independently recomputed.
- Each zone's direction was independently cross-checked against `require_directional_close`'s own rule
  (bullish zones' middle candle closed bullish; bearish zones' middle candle closed bearish) — confirmed
  correct for every zone, not merely asserted by the engine's own internal logic.

## 3. Minimum-gap-points threshold, confirmed enforced

A fourth configuration with `minimum_gap_points=1,000,000` (deliberately unreachable) against the same
real historical data produced **zero zones** (`ZoneCount()==0`), with `Statistics().rejections.
gap_size_rejected>0` confirming the rejection path was genuinely exercised, not simply that no
candidates existed. This confirms `ValidateGapSize()`'s minimum-gap gate is real and load-bearing, not
a no-op.

## 4. Conclusion

**No confirmed defect.** Three-candle imbalance geometry is confirmed correct for all 3 configured
modes against real historical price data, independently hand-verified rather than merely asserted
against the engine's own internal computation. Minimum-gap-points validation is confirmed genuinely
enforced.

---

## Artifacts produced

- This report.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ZoneGeometry_Phase02.mq5` (new permanent test file, 31
  assertions).
- `docs/fair-value-gap-certification/evidence/Phase02_ZoneGeometry_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 03 (mitigation percentage audit).
