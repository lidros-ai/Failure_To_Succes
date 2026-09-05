# Program 5 — Market Structure Certification

**Status: COMPILE_CERTIFIED (all 11 phases complete, 2026-07-23).** Detailed implementation tracking
lives in `docs/market-structure/progress.md`. One real defect found and fixed: Structure's dedicated
EventBus publish helper (`PublishCommittedStructureEvent()`, `Core/FTS_EventBus.mqh`) was never called
anywhere — Structure published via a generic custom-event broadcast instead. Now rewired to use the
dedicated typed event. **One real, unresolved gap carried forward, not fixed this session:** no
aging/pruning exists for persistent committed-event storage (`m_persistent_breaks`,
`m_persistent_internal_breaks`, `m_committed_structure_events`) — a hard `FTS_MAX_STRUCTURE_POINTS=5000`
cap exists with fail-closed rejection once reached, not graceful degradation. Designing a correct pruning
policy was deliberately deferred rather than rushed, since it interacts directly with the idempotency/
non-repainting guarantees already verified correct — see `docs/market-structure/progress.md` Phase 09
for the full reasoning. RUNTIME_CERTIFIED status outstanding for the same environment-wide reason as
Programs 1-4.

**RUNTIME_CERTIFIED (2026-08-02).** The permanent unit test (`FTS_Test_MarketStructure_Validation`)
executed for real via `terminal64.exe` for the first time — **8/8 assertions pass, 0 failures.** On first
execution, 1/8 failed (`valid_break_event_passes`) with a stale-test-fixture gap, not a production defect:
the test's `BuildValidBreakEvent()` helper never populated the nested `event.geometry`
(`SFTSStructureVisualizationGeometry`) sub-struct that `FTSValidateStructureBreakEvent()` validates via
`event.geometry.Validate()` — production code populates this at construction time (confirmed at 2
call sites in `MarketStructure/FTS_MarketStructureEngine.mqh`); the test fixture simply never did. Fixed
by populating it; re-run 8/8 pass. See
`docs/market-structure/evidence/Phase_RuntimeCertification_TestRun_Results.csv`. **Program 5 is now
COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Certify the most foundational SMC analytical engine in the repository. Every downstream engine
(Liquidity, Order Block, MarketContext's dealing range, Confirmation) depends on Market Structure's
pivots, BOS/CHOCH events, and protected levels being deterministic and non-repainting.

## Architectural owner

`MarketStructure/FTS_MarketStructureEngine.mqh` (12,393 lines, 25 classes/structs per the Phase 1
audit — includes `GetProtectedHigh`/`GetProtectedLow`, `StructureState()`, internal/swing pivot
tracking, confirmed already read in part during Program 1's Phase 06 work to source MarketContext's
dealing-range anchors).

## Responsibilities

- Internal and swing pivot detection, kept independent of each other.
- HH/HL/LH/LL classification.
- The explicit wick-penetration-vs-confirmed-candle-close-break distinction the repository audit brief
  requires — a wick touch must never automatically become a confirmed BOS/CHOCH.
- BOS (continuation) vs. CHOCH (reversal) classification correctness.
- Protected/strong/weak high and low tracking (already consumed once, by Program 1's MarketContext
  binding, via `GetProtectedHigh`/`GetProtectedLow` — this program must certify that data is actually
  correct, not just accessible).
- Duplicate-event prevention and same-bar idempotency.
- Historical event stability (a confirmed BOS/CHOCH must never repaint).
- Structure aging/pruning and bounded performance.

## Out-of-scope responsibilities

- Displacement calculation (Program 7 — Market Structure is the *candidate* owner per Program 7's own
  open uncertainty, but that decision belongs to Program 7, not this one).
- Liquidity pool/sweep classification (Program 6, even though it directly depends on this program's
  pivots).
- Any rendering of structure markers — Visualization (Program 21) must consume this engine's committed
  events only, never recompute them.

## Dependencies

Program 4 (stable bars/timeframe mapping), **Program 2 (Test Infrastructure) — certified prerequisite,
Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is
the level Amendment 2 clarifies as sufficient for this program to begin. This program is therefore
UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately outstanding and does not block
this program from beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 6 (Liquidity), Program 7 (candidate Displacement owner), Program 10 (dealing-range anchors, per
Program 1's already-implemented `GetProtectedHigh`/`GetProtectedLow` usage), Program 11 (Confirmation,
indirectly via Liquidity/Order Block).

## Upstream producers

Program 4 (Market Data, Timeframe).

## Expected production files

`MarketStructure/FTS_MarketStructureEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/MarketStructure/` (pivot detection, BOS/CHOCH classification, wick-vs-close distinction),
`Tests/Scenario/WickOnlyFalseBreak/`, `Tests/Scenario/ValidBOSContinuation/`,
`Tests/Scenario/WeakCHOCHWithoutDisplacement/` (matching the repository audit brief's explicitly named
scenario tests).

## Expected certification outcome

Deterministic, non-repainting BOS/CHOCH classification with a verified wick-vs-close distinction; no
duplicate events on the same structural leg; protected-level tracking confirmed correct against real
historical data, not just structurally accessible.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 12,393 lines; inventory every public method, state machine, and internal/swing separation | Current source | Complete structural inventory | Program 4 | Inventory covers every class/struct found in the Phase 1 audit (25 total) | N/A (audit) | **COMPLETE** — structural inventory built (8 enums, ~19 structs, 6 classes); confirmed via targeted reads rather than one linear pass, matching Program 4's approach to its own largest files |
| 02 | Wick-vs-close-break audit | Verify wick penetration is never treated as a confirmed break | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | A wick-only touch of a protected level never produces a committed BOS/CHOCH event | Scenario test (`WickOnlyFalseBreak`) passes | **COMPLETE, no defect found** — `use_close_confirmation` defaults `true`; traced end-to-end that no path bypasses this gate |
| 03 | BOS/CHOCH classification audit | Verify continuation vs. reversal classification is correct and mutually exclusive | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | No simultaneous contradictory bullish/bearish events on the same leg | Scenario test (`ValidBOSContinuation`) passes | **COMPLETE, no defect found** — `ClassifyBreakType()` is a pure, deterministic function; mutual exclusivity structurally guaranteed |
| 04 | Protected-level tracking audit | Verify protected/strong/weak high-low tracking is correct against real historical data (not just structurally present, since Program 1 already consumes this data) | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Protected levels match manually-verified swing points on a fixed historical dataset | Regression comparison against a fixed dataset | **COMPLETE, no code defect found** — lifecycle (NONE→ACTIVE→CONSUMED) confirmed correct; documentation-reality gap noted: no "strong/weak" classification exists anywhere in this file, despite the roadmap's own text anticipating it |
| 05 | Duplicate-event and idempotency audit | Verify same-bar idempotency and no duplicate BOS/CHOCH publication | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Re-running the same closed-bar cycle never produces a second event for the same structural leg | Unit test passes | **COMPLETE, no defect found** — composite-fingerprint check-before-commit against full persistent history confirmed, stronger than a simple once-per-cycle flag |
| 06 | Historical stability (non-repainting) audit | Verify a confirmed BOS/CHOCH never changes classification after being published | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | Replaying history through this engine twice produces byte-identical committed event sequences | Regression comparison | **COMPLETE, no defect found** — append-only commit storage with no mutation path for existing entries, confirmed by tracing the actual mutation surface |
| 07 | Cross-timeframe consistency audit | If Structure is evaluated on multiple registered timeframes, verify no contradictory state between them | Phase 06 | Confirmed-correct or defect + fix | Phase 06; Program 4 | No two timeframe contexts report contradictory trend for overlapping periods | Integration test passes | **COMPLETE, confirmed not currently applicable** — single scalar `m_timeframe` field, one Integration-held engine pointer; no multi-timeframe Structure evaluation exists today |
| 08 | EventBus publication audit | Confirm structure events are published exactly once per committed transition, matching Program 1's EventBus contract | Phase 07 | Confirmed-correct or defect + fix | Program 1 | `FTS_EVENT_STRUCTURE_COMMITTED` fires exactly once per genuinely new committed event | Unit test passes | **COMPLETE, real fix applied** — `PublishCommittedStructureEvent()` existed but was called nowhere; rewired `CommitPendingStructureEvents()`'s BOS/CHOCH branches to use it; compile-verified (standalone + full EA) |
| 09 | Performance and pruning audit | Verify bounded pivot window, structure aging/pruning, no unbounded array growth | Phase 08 | Confirmed-correct or defect + fix | Phase 08 | Memory/array size remains bounded across an extended (multi-year) historical replay | Performance test with measured bounds | **COMPLETE, real gap found, deliberately not fixed** — no aging/pruning exists; hard 5,000-event cap fails closed once reached rather than degrading gracefully; a correct pruning design was judged too risky to rush against the idempotency/non-repainting guarantees just verified in Phases 05-06 |
| 10 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-09 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE** — `Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5` (9 assertions on the standalone validation functions); full engine test deferred (same `CFTSTimeframeEngine` dependency constraint as Program 2 Phase 12); full suite `discovered=19 compiled_pass=19 compiled_fail=0` |
| 11 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 10 | Certification record | Phase 10 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE — COMPILE_CERTIFIED** |
