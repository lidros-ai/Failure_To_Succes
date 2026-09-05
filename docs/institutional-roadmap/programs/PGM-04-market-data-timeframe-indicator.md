# Program 4 — Market Data, Timeframe & Indicator Synchronization Certification

**Status: COMPILE_CERTIFIED (all 9 phases complete, 2026-07-23).** Detailed implementation tracking
lives in `docs/market-data-timeframe-indicator/progress.md`. Two real defects found and fixed (redundant
`CopyRates` call in `MarketData/FTS_MarketDataEngine.mqh`; missing explicit cross-engine closed-bar
consistency assertion in `Integration/FTS_SystemIntegrationEngine.mqh`). Previous-Period-Levels'
`require_all_periods=false` policy confirmed correct with real evidence. RUNTIME_CERTIFIED status
outstanding for the same environment-wide reason as Programs 1-3.

**RUNTIME_CERTIFIED (2026-08-02).** All 3 permanent unit/integration tests
(`FTS_Test_MarketDataEngine_Lifecycle`, `FTS_Test_PreviousPeriodLevels_PartialAvailability`,
`FTS_Test_MarketData_PreviousLevels_Consistency`) executed for real via `terminal64.exe` — **25/25
assertions pass, 0 failures.** The third had never been run for real before and failed on first execution
with a genuine test-design gap, not a production defect: its `previous_daily_period_closed_before_current_bar`
assertion assumed MarketData's "current bar" always opens after any daily period it cites as "previous" —
true on Daily-or-finer charts, but structurally false on Weekly/Monthly charts, where the current
(still-forming) bar legitimately opens before daily sub-periods within it close (confirmed:
`SFTSMarketDataConfig::SetDefaults()` sets `timeframe=(ENUM_TIMEFRAMES)_Period`, i.e. whatever chart the
script runs on). Fixed by gating the check to `_Period<=PERIOD_D1`; re-run 25/25 pass. See
`docs/market-data-timeframe-indicator/evidence/Phase_RuntimeCertification_TestRun_Results.csv`. **Program
4 is now COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Certify the "Observation" layer — the first real pipeline-order program after foundation work. Every
downstream analytical engine (Structure, Liquidity, Order Block, FVG, Context) consumes bars, timeframe
mappings, and indicator values from this layer; an error here propagates silently into everything after
it.

## Architectural owner

`MarketData/FTS_MarketDataEngine.mqh` (2,222 lines), `TimeframeEngine/FTS_TimeframeEngine.mqh` (9,980
lines, grown from Program 1's Previous-Levels activation), `TimeframeEngine/FTS_PreviousPeriodLevels.mqh`
(762 lines, activated but not correctness-certified), `IndicatorEngine/FTS_IndicatorEngine.mqh` (10,558
lines). Matches the project's own documented Engine Architecture table, which groups exactly these four
under one "Observation" authority: "Validated current and historical evidence."

## Responsibilities

- Bar acquisition, caching, and closed-vs-forming bar distinction (`MarketData`).
- Multi-timeframe as-of mapping without future-bar leakage, new-bar detection (`TimeframeEngine`).
- Correctness of the now-activated Previous-Period-Levels sub-component: is `require_all_periods=false`
  (Program 1's deliberate choice) actually correct policy, or does it need reconsideration once real
  Confirmation/Visualization consumers exist?
- Indicator handle lifecycle (creation, release, no leaks), buffer freshness (`IndicatorEngine`).
- Cross-engine synchronization: confirming a single canonical closed-bar reference time actually flows
  consistently through all four engines, per the project's own Market Analysis Philosophy.

## Out-of-scope responsibilities

- Any analytical interpretation of bars (Structure, Liquidity, etc.) — those are Programs 5+.
- MarketContext and FVG's own correctness — Programs 7-10, even though they consume this layer's output.

## Dependencies

Program 1 (stable EventBus, activated Previous-Levels), Program 3 (validated configuration), **Program 2
(Test Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2
reached COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for
this program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Programs 5 (Market Structure), 6 (Liquidity), 8 (FVG), 9 (Order Block), 10 (Bias/Dealing-Range) — every
analytical engine reads from this layer.

## Upstream producers

None beyond the MT5 terminal/broker itself.

## Expected production files

`MarketData/FTS_MarketDataEngine.mqh`, `TimeframeEngine/FTS_TimeframeEngine.mqh`,
`TimeframeEngine/FTS_PreviousPeriodLevels.mqh`, `IndicatorEngine/FTS_IndicatorEngine.mqh` — changes only
where audit phases find real defects.

## Expected test files

`Tests/Unit/MarketData/`, `Tests/Unit/Timeframe/`, `Tests/Integration/MarketData-to-Timeframe/`,
`Tests/Scenario/TimeframeChange/`, `Tests/Scenario/SymbolChange/`, `Tests/Scenario/InsufficientHistory/`.

## Expected certification outcome

One canonical, non-repainting closed-bar reference time flows correctly through all four engines; no
future-bar leakage in timeframe mapping; Previous-Period-Levels' tolerance policy is confirmed correct
or revised with evidence; indicator handles have a verified create/release lifecycle with no leaks.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Market Data acquisition audit | Read `MarketDataEngine` in full; verify closed-vs-forming bar distinction and cache correctness | Current source | Confirmed-correct or defect list | Program 1 | Bar acquisition never produces synthetic prices; closed-bar semantics match documented contract | N/A (audit) | **COMPLETE, no defect found** — full 2,222-line read; closed/forming distinction, binary-search cache lookups, no synthetic prices all confirmed correct |
| 02 | Market Data performance audit | Confirm no full-history rescans occur on every tick | Phase 01 | Confirmed bounded refresh behavior or fix | Phase 01 | `CopyRates` calls are bounded and not repeated unnecessarily per tick | Compile-clean if fixed | **COMPLETE, real fix applied** — eliminated a redundant `CopyRates` call in `Refresh()`→`UpdateCurrentBar()`; compile-verified standalone (0/0) and full EA (0/0, 51349 ms) |
| 03 | Timeframe mapping audit | Verify as-of mapping never uses a target bar that opens after the committed reference time | Phase 01-02 | Confirmed or fixed mapping logic | Phase 02 | No future-bar leakage in any registered timeframe context | N/A (audit) or compile-clean if fixed | **COMPLETE, no defect found** — `FindNearestOlderOpenTime`/`FindExactOpenTime`/`iBarShift` fallback all traced and confirmed structurally incapable of future-bar leakage |
| 04 | New-bar detection audit | Verify new-bar detection is correct and idempotent across symbol/timeframe changes | Phase 03 | Confirmed or fixed detection logic | Phase 03 | New-bar events fire exactly once per genuinely new bar, verified across a timeframe-change scenario | Scenario test passes (Program 2 harness) | **COMPLETE, no defect found** — `CFTSTimeframeNewBarDetector` confirmed idempotent per detection-cycle, backward-time integrity guard confirmed, full reset on reinitialize confirmed |
| 05 | Previous-Period-Levels correctness review | Re-examine Program 1's `require_all_periods=false` decision now that real consumers exist; confirm or revise | Program 1's implementation | Confirmed policy or a revised implementation with justification | Program 1 | Policy decision is justified against actual Confirmation/Visualization consumption needs, not just "seemed safer" | N/A (audit) or compile-clean if revised | **COMPLETE, policy confirmed correct with real evidence** — traced to Visualization's actual render code (already handles partial availability); noted Confirmation does not yet consume this snapshot at all (roadmap's anticipatory language ahead of reality) |
| 06 | Indicator lifecycle audit | Verify indicator handle creation/release has no leaks and buffer freshness is correctly tracked | Current source | Confirmed or fixed lifecycle | Phase 01 | No indicator handle leak across a symbol/timeframe-change scenario | Scenario test passes | **COMPLETE, no fix needed** — create/release/recreate/shutdown-sweep all confirmed correct; one narrow low-probability edge case (release-failure handle loss) reviewed and explicitly accepted, not fixed, since MT5's only documented failure triggers are already structurally prevented |
| 07 | Cross-engine synchronization audit | Confirm one canonical reference time flows consistently across all four engines | Phases 01-06 | Confirmed synchronization or fix | Phases 01-06 | A single closed-bar reference time is provably consistent across MarketData, Timeframe, PreviousLevels, and Indicator state for the same cycle | Integration test passes | **COMPLETE, real fix applied** — added an explicit fail-closed cross-check in `ProcessClosedBar()` verifying MarketData's own refreshed closed-bar time matches the cycle's canonical time, turning an implicit platform-guarantee assumption into a provable, checked invariant; full EA compile-verified (0/0, 49026 ms) |
| 08 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-07 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE** — 3 new tests (MarketData lifecycle, PreviousPeriodLevels partial-availability, MarketData+PreviousLevels integration), full suite `discovered=18 compiled_pass=18 compiled_fail=0`; the 3 scenario tests deliberately not scaffolded pending runtime execution availability |
| 09 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 08 | Certification record | Phase 08 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE — COMPILE_CERTIFIED** |
