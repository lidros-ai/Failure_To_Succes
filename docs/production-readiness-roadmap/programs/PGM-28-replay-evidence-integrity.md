# PGM-28 — Closed-Bar Replay & Evidence Integrity

**Status:** NOT_STARTED · **Priority:** P1 · **Findings closed:** F-011…F-016, F-048
**Owner:** MarketStructure / Liquidity / OrderBlock / FairValueGap engines + Integration bind layer
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; replay-uniformity suite green across
all four analysis engines; long-run logs show zero double-applied counters.

## Purpose

Make the closed-bar retry contract (Integration advances its bar cursor only after every
stage succeeds and retries failed bars with a fresh `cycle_id` — the Amendment 41 design)
uniformly safe across all four SMC engines. Today only FVG tolerates legitimate same-bar
newer-cycle retries; Structure/Liquidity/OrderBlock re-run full refresh where monotonic
counters, touch tallies, mitigation ratchets and statistics can double-apply; OB's bind
lacks FVG's partial-overwrite guard; sweep confirmation is proximity-loose; duplicate
tolerances disagree between OB paths.

## Responsibilities

1. Idempotency audit of every counter/ratchet/statistic under same-bar newer-cycle replay.
2. Extend the FVG retry-branch pattern to Structure, Liquidity and OrderBlock binds;
   add the partial-overwrite guard to OB; add closed-bar identity to MS bind.
3. Sorted-output guarantees at copy sources; retire consumer-side defensive sorts to asserts.
4. Proximity-bounded sweep confirmation.
5. Unified duplicate-tolerance helper shared by both OB paths.
6. Pipeline-stage enumeration decision for FVG (in-audit vs documented exception).
7. Aged-candidate expiration end-to-end proof (carries F-048 from Amendment 40).

## Out of scope

Tolerance *values* and ATR conversion (PGM-31); pruning/retention (PGM-27); changing
Integration's advance-after-success design (it is correct; engines must conform).

## Dependencies / consumers

- Depends on: none hard; Phase 05 output informs PGM-31.01. Parallel-safe with 26/27/33.
- Consumers: PGM-27 (stable enumeration order), PGM-25 long-window phases (correctness
  of results under retries), OB provenance consumers (Confirmation/Entry).

## Expected production files

- `MarketStructure/FTS_MarketStructureEngine.mqh` (bind identity; idempotency fixes)
- `Liquidity/FTS_LiquidityEngine.mqh` (bind retry; confirmation bound; idempotency fixes)
- `OrderBlock/FTS_OrderBlockEngine.mqh` (bind guard+retry; ratchet idempotency; tolerance unification)
- `FairValueGap/FTS_FairValueGapEngine.mqh` (reference implementation; stage-enumeration decision only if changed)
- New small shared header (e.g., `Domain/FTS_ZoneGeometryTolerance.mqh`) for unified tolerance
- `Tests/Scenario/<ReplayUniformity>/` new scenario(s)

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 00 | Replay inventory | Static audit table: per engine, every mutation site (counters, ratchets, timestamps, statistics, pending arrays) classified IDEMPOTENT / GUARDED / UNSAFE under (same bar, cycle_id+1) re-invocation | Inventory committed; every UNSAFE site mapped to a phase below |
| 01 | Idempotency fixes | Make each UNSAFE site idempotent: key counters/ratchets by (bar identity, event fingerprint) so replays no-op; statistics deduped by cycle; touch tallies keyed by first-touch bar | Unit tests driving each engine twice for same bar with newer cycle_id → identical state snapshot (fingerprint compare) |
| 02 | Bind uniformity | Port FVG's retry branch + backup/rollback pattern: OB gains partial-overwrite guard + same-bar/newer-cycle acceptance (re-resolving provenance); Liquidity likewise; MS bind extended with `closed_bar_time` parameter (callers updated) while preserving existing call sites via overload during migration | Extended scenario suite: per engine — first bind OK; same-bar newer-cycle retry OK and state visibly updated; equal-cycle different-provenance rejected; older-cycle rejected; partial overwrite rejected |
| 03 | Sort-at-source | `CopySwings`/`CopyBreaks` (and liquidity event copies) guarantee chronological order by contract; consumer defensive insertion sorts become debug asserts; hot-path O(n²) removed | Unit tests for ordering contract incl. mixed-commit sequences; performance micro-compare recorded |
| 04 | Sweep confirmation bound | `FindStructureConfirmation` gains maximum confirmation distance (points or fraction of zone width) and/or max bars after event (config, validated); document semantics change | Unit tests: nearby break confirms; distant unrelated break does not; regression over certified window shows classification deltas enumerated explicitly |
| 05 | Tolerance unification | Single shared helper for zone-geometry equality tolerance (inputs: tick size, padding, optional ATR factor placeholder for PGM-31); used by candidate dedup AND merge dedup; document chosen semantics | Unit tests proving both paths agree at boundary cases (the F-014 divergence class); VIS-UP-001 regression test still passes |
| 06 | FVG stage-enumeration decision | Decide: add FVG as explicit pipeline stage value (audit-trail membership) or permanently document the between-stages exception in the pipeline audit contract | Decision recorded with rationale; if added, stage-receipt suite updated green |
| 07 | Aged-candidate proof (F-048) | Scenario: artificially age a standing candidate (config-shortened expiration/OB invalidation) through live ticks → expiry fires → cancellation invoked (with PGM-26.06 retry semantics when landed) | Scenario assertions: internal state transitions AND broker order gone; register F-048 closed |
| 08 | Certification | Consolidated replay-uniformity suite + all four engine certification suites re-run; long-run spot check for zero double-applied counters | All green; findings F-011…F-016 CLOSED |

## Risks / notes

- Classification deltas from Phase 04 are behavior changes by design — enumerate them
  explicitly against the certified M5/M15 baselines; anything unexpected blocks sign-off.
- MS bind signature change touches Integration callers — keep an overload so commit
  granularity stays reviewable.
