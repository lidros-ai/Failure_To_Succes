# PGM-31 — Detection Robustness & Timeframe Generalization

**Status:** NOT_STARTED · **Priority:** P1 · **Findings closed:** F-016b, F-017, F-019, F-020, F-037 (+ F-038 with PGM-32)
**Owner:** Liquidity / OrderBlock / FairValueGap / MarketContext / TimeframeEngine
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; multi-symbol/multi-timeframe smoke
matrix documented; M5 regression deltas enumerated and accepted; live-path latency budget met.

## Purpose

Finish the timeframe-generalization arc that Amendment 35 started. The strategy's primary
timeframe is M15 (top-down from H4/H1) but detection tolerances, warm-up mechanics, period-
close math, and one displacement gate remain M5-tuned or calendar-naive. This program
converts the remaining class-P points-based parameters to volatility-relative measures,
removes tick-path blocking sleeps, guards the refresh-policy regression path, aligns FVG's
displacement rigor with OB's, and fixes two MarketContext semantic inconsistencies.

## Responsibilities

1. ATR-relative conversion of remaining points-based tolerances (stop-loss buffer,
   OB zone padding/invalidation buffer, liquidity equal/sweep/close-reject tolerances).
2. Config-validation guard against refresh-policy regression (with PGM-32.06).
3. Warm-up de-blocking (no Sleep in the tick path).
4. Calendar-aware period close times (shared helper).
5. FVG displacement ATR-gating alignment.
6. MarketContext reference-price source + invalidated-path validation.

## Out of scope

Changing what is detected on the certified M5 baseline beyond enumerated tolerance deltas;
entry-distance calibration values (operator input, monitored in PGM-25 Phase 02);
store retention (PGM-27); replay semantics (PGM-28).

## Dependencies / consumers

- Depends on: PGM-28.05 (unified tolerance helper lands first so conversions have one home).
- Consumers: multi-symbol ambitions of PGM-25 Phases 03–04; live robustness.
- Parallel-safe with 29/33; sequence after 28 for the tolerance helper.

## Expected production files

- `Liquidity/FTS_LiquidityEngine.mqh`, `OrderBlock/FTS_OrderBlockEngine.mqh` (tolerance conversions)
- `FairValueGap/FTS_FairValueGapEngine.mqh` (ATR gating)
- `TimeframeEngine/FTS_TimeframeEngine.mqh` + `FTS_PreviousPeriodLevels.mqh` (close times; warm-up)
- `MarketContext/FTS_MarketContextEngine.mqh` (semantics)
- `Entry/FTS_EntryEngine.mqh` (`stop_loss_buffer_points` conversion)
- `Config/FTS_Configuration.mqh` (new fields/validation)

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 00 | Baseline capture | Before any change: certified-window detection snapshots per engine (zone/pool/break sets) on M5 AND M15 for EURUSD + one extra symbol | Snapshots archived under `detection-robustness/evidence/baseline/` |
| 01 | Class-P ATR conversions | Convert each remaining points parameter to `k × ATR(period, runtime TF)` with fixed-points fallback (pattern proven by Amendment 35); calibrate k from empirical distributions like A35 did (D-* diagnostic, added→run→reverted) | Per-parameter: calibration table + M5 delta list vs baseline snapshots (expected: near-zero on M5, improved M15/multi-TF stability); operator accepts deltas |
| 02 | Refresh-policy guard | Validation rejects ON_DEMAND/MANUAL for TimeframeEngine when alignment consumers are registered (or renames policy constants to make the safe choice explicit); warning-level alternative only if a legitimate use exists (none known) | Config-validation unit tests; flipping the knob now fails fast with the historical-bug explanation |
| 03 | Warm-up de-blocking | Replace synchronous Sleep retry loops (Timeframe synchronizer; Indicator readiness if retained after PGM-30.04) with bounded non-blocking state machine across timer/cycle callbacks; worst-case first-cycle behavior documented (fail-closed until synced) | Latency micro-benchmark: zero blocking calls on tick path (grep + timing evidence); degraded-feed scenario converges without >50ms tick stalls |
| 04 | Calendar-aware close times | Shared helper for period close (session/day boundary aware for D1/W1; monthly anchor already correct); migrate consumers; audit every `close_time` consumer for behavior change (currently cosmetic-only) | Helper unit tests incl. weekend/rollover cases; consumer audit note |
| 05 | FVG displacement ATR alignment | Feed real Wilder ATR (Domain lib) into FVG candle metrics; decide threshold semantics (match OB ratio≥1.0 or separate calibrated value); document quality-class impact | Before/after quality-class distribution study; regression vs baseline snapshots with deltas enumerated |
| 06 | MarketContext semantics | Reference price becomes explicit config (`closed_bar_close` default vs `live_bid`), removing the mislabeled repaint-ish inconsistency; invalidated-range refresh path validates snapshot like the normal path | Unit tests both modes; snapshot-validate test for invalidated path |
| 07 | Multi-TF/symbol smoke matrix | EURUSD/GBPUSD/USDJPY/XAUUSD × M5/M15/H1 short windows: pipeline commits, no crashes, sane detection counts, entry/risk chain reachable | Matrix results table committed; anomalies filed as findings |
| 08 | Certification | Consolidated suites re-run; register update | All green; findings F-016b/F-017/F-019/F-020/F-037 CLOSED |

## Risks / notes

- Tolerance conversions inherently shift detection (A35 precedent): the guarantee is a
  documented regression check, not byte-identical behavior. Keep deltas small and explained.
- Warm-up de-blocking changes first-minutes behavior on cold attach (fail-closed no-trade
  until synced) — safer, but must appear in the runbook (PGM-33.07).
