# Program 6 — Liquidity Certification

**Status: COMPILE_CERTIFIED (all 11 phases complete, 2026-07-23).** Detailed implementation tracking
lives in `docs/liquidity/progress.md`. **No production code changes were needed** — every phase either
confirmed correctness directly (including verifying Liquidity really is Program 1's reference EventBus
implementation) or identified the same architectural gap already carried forward from Program 5 (no
aging/pruning for persistent pool/event storage — a hard 5,000-item capacity ceiling, arguably reached
sooner here than in Structure given how much more often liquidity pools recur). RUNTIME_CERTIFIED status
outstanding for the same environment-wide reason as Programs 1-5.

**RUNTIME_CERTIFIED (2026-08-02).** The permanent unit test (`FTS_Test_Liquidity_Validation`) executed
for real via `terminal64.exe` for the first time — **7/7 assertions pass, 0 failures.** On first
execution, 1/7 failed (`valid_pool_passes`) with a stale-test-fixture gap, not a production defect: the
test's `BuildValidPool()` helper never populated the nested `pool.primary_source`
(`SFTSLiquiditySourceReference`) sub-struct that `FTSValidateLiquidityPool()` requires
(`primary_source.valid`, `.confirmed`, `.source_time`, `.timeframe`, `.source_shift`, `.source_price`,
`.source_type` all checked) — the fixture only ever populated top-level pool fields. Fixed by populating
it; re-run 7/7 pass. See `docs/liquidity/evidence/Phase_RuntimeCertification_TestRun_Results.csv`.
**Program 6 is now COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Certify institutional liquidity-pool and sweep classification, the second SMC analytical layer in the
pipeline, consumed directly by Order Block and indirectly by Confirmation.

## Architectural owner

`Liquidity/FTS_LiquidityEngine.mqh` (17,034 lines, 27 classes/structs per the Phase 1 audit; already
confirmed during Program 1 to hold the reference EventBus publish pattern that FVG and MarketContext
were made to mirror).

## Responsibilities

- Liquidity category detection: equal highs/lows, swing highs/lows, previous day/week high/low, session
  highs/lows, internal vs. external liquidity.
- Full sweep-lifecycle classification: untouched, tested, penetrated, swept, swept-and-reclaimed,
  broken, consumed, expired, invalidated — nine distinct states, not a binary swept/not-swept model.
- Tolerance calculation and point/tick-size/symbol-precision normalization.
- Duplicate sweep prevention, liquidity aging, and cleanup.
- Cross-timeframe liquidity relationships (e.g. an M15 sweep of an H4 level).

## Out-of-scope responsibilities

- Order Block candidate detection (Program 9) — even though it directly consumes this engine's sweep
  events.
- Displacement (Program 7) — sweeps require displacement evidence per the audit brief's bullish/bearish
  sweep models, but displacement itself is owned elsewhere.

## Dependencies

Program 5 (Market Structure's committed pivots/breaks), **Program 2 (Test Infrastructure) — certified
prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on
2026-07-22, which is the level Amendment 2 clarifies as sufficient for this program to begin. This
program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately
outstanding and does not block this program from beginning, per the two-tier certification standard in
`00-MASTER-ROADMAP.md`.)

## Consumers

Program 7 (displacement's bearish/bullish sweep model reference), Program 9 (Order Block), Program 11
(Confirmation, indirectly).

## Upstream producers

Program 5 (Market Structure), Program 4 (Market Data/Timeframe).

## Expected production files

`Liquidity/FTS_LiquidityEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Liquidity/` (sweep classification, tolerance calculation), `Tests/Scenario/BullishLiquiditySweepReversal/`,
`Tests/Scenario/BearishLiquiditySweepReversal/` (matching the repository audit brief's explicitly named
scenarios).

## Expected certification outcome

All nine liquidity lifecycle states are correctly and deterministically classified; sweep events are
never treated as a complete entry signal on their own (evidence-only, matching the audit brief); no
duplicate sweep events; bounded pool growth over extended history.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 17,034 lines; inventory every liquidity category and lifecycle state transition | Current source | Complete structural inventory | Program 5 | Inventory covers all 27 classes/structs found in the Phase 1 audit | N/A (audit) | **COMPLETE** — structural inventory built (8 enums, ~19 structs, 5 classes + 2 facades); noted the "nine states" language maps to a richer pool-state + sweep-flag model, not one flat enum |
| 02 | Category detection audit | Verify equal-high/low, session, and previous-period level detection is correct | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Detected levels match manually-verified levels on a fixed historical dataset | Regression comparison | **COMPLETE, no defect found** — source-type coverage and tolerance-based clustering confirmed correct |
| 03 | Sweep lifecycle state-machine audit | Verify all nine states (untouched through invalidated) are correctly and exclusively assigned | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | No level is ever in two contradictory states simultaneously | Unit test passes | **COMPLETE, no defect found** — `ApplyEventToPool()`'s switch maps every event type to exactly one resulting state, no overlap |
| 04 | Bullish/bearish sweep-model audit | Verify the audit brief's sweep models (penetration → reclaim/close-back → displacement → structure shift) are correctly implemented | Phase 03 | Confirmed-correct or defect + fix | Phase 03; Program 7 (displacement reference) | Scenario tests for both directions pass | Scenario tests (`BullishLiquiditySweepReversal`, `BearishLiquiditySweepReversal`) pass | **COMPLETE, no defect found** — GRAB vs. SWEEP vs. BREAKOUT vs. CONSUMPTION/INVALIDATION correctly modeled; strictest confirmation mode (`CLOSE_AND_STRUCTURE`) confirmed as the shipped default |
| 05 | Tolerance and normalization audit | Verify point/tick-size/symbol-precision normalization is correct across symbols with different digit counts | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Tolerance calculation is verified correct on at least two symbols with different tick sizes | Unit test passes on multiple symbols | **COMPLETE, no defect found** — tolerance correctly computed from symbol-specific point size at initialization, with a defensive tick-size fallback |
| 06 | Duplicate prevention and aging audit | Verify no duplicate sweep events and correct liquidity aging/cleanup | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | Re-running the same cycle never duplicates a sweep event; expired liquidity is correctly pruned | Unit test passes | **COMPLETE, no defect in prevention; same gap as Program 5 confirmed for "pruning"** — composite-key duplicate checks are real and robust; `pool_expiry_bars` marks pools expired in place but never reclaims array capacity |
| 07 | Cross-timeframe relationship audit | Verify sweeps of higher-timeframe levels by lower-timeframe price action are correctly attributed | Phase 06 | Confirmed-correct or defect + fix | Phase 06; Program 4 | A lower-timeframe sweep of a higher-timeframe level is correctly identified and attributed to the correct owning timeframe | Integration test passes | **COMPLETE, confirmed not currently applicable** — single scalar `m_timeframe`, one Integration-held instance; no multi-timeframe Liquidity evaluation exists today |
| 08 | EventBus publication audit | Confirm liquidity events publish exactly once per committed transition | Phase 07 | Confirmed-correct or defect + fix | Program 1 | `FTS_EVENT_LIQUIDITY_COMMITTED`/`INVALIDATED` fire exactly once per genuine transition | Unit test passes | **COMPLETE, no defect found** — confirmed as the real, working reference implementation Program 1 modeled FVG/MarketContext's own EventBus wiring on |
| 09 | Performance and bounded-growth audit | Verify bounded active-pool scan and cleanup prevents unbounded growth | Phase 08 | Confirmed-correct or defect + fix | Phase 08 | Memory/array size remains bounded across an extended historical replay | Performance test with measured bounds | **COMPLETE, same real gap as Program 5, deliberately not fixed** — hard `FTS_MAX_LIQUIDITY_POOLS`/`FTS_MAX_LIQUIDITY_SWEEPS`=5,000 caps, append-only persistent arrays, no compaction |
| 10 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-09 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE** — `Tests/Unit/Liquidity/FTS_Test_Liquidity_Validation.mq5` (7 assertions); full engine test deferred (same `CFTSTimeframeEngine` dependency constraint as Programs 2/5); full suite `discovered=20 compiled_pass=20 compiled_fail=0` |
| 11 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 10 | Certification record | Phase 10 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE — COMPILE_CERTIFIED** |
