# Program 25 — End-to-End Strategy Validation & Production Certification

**Status: IN PROGRESS — Phase 01 COMPLETE (2026-08-03/04); Phases 02-08 NOT_STARTED.** See
`docs/end-to-end-validation/progress.md` for the full Phase 01 record.

## Purpose

The terminal certification program. Produces no new production trading logic — only empirical evidence
(Strategy Tester results, robustness data, regression baselines, forward-test logs) required before any
profitability or production-readiness claim is valid, per the project's own "Performance truth"
authority rule.

## Architectural owner

Cross-program — no single file. Consumes every other program's certified output.

## Responsibilities

- Strategy Tester qualification (broker-model behavior, reproducible runs).
- Backtesting across multiple symbols, timeframes, and years.
- Walk-forward and Monte Carlo robustness testing (trade-order reshuffling, spread variation, slippage
  variation, parameter sensitivity).
- Regression suite execution (preventing reintroduction of any defect fixed by Programs 1-24).
- Forward/demo testing on live or simulated market data.
- Final production-readiness sign-off against the project's own documented Production Readiness
  Definition (software, trading correctness, capital safety, broker execution, recovery, performance,
  validation, operations).

## Out-of-scope responsibilities

- Any code change — this program is validation-only. If validation reveals a defect, the fix belongs to
  whichever program owns that file, not this one.

## Dependencies

Every other program (1 through 24), which by transitive closure includes **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2** (Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which Amendment 2 clarifies as sufficient for downstream programs to
begin — this program itself was already UNBLOCKED to begin on that basis, per every other program's
Dependencies section), explicitly restated here since this program's own final certification still
requires every one of Programs 1-24, including Program 2, to reach RUNTIME_CERTIFIED (not merely
COMPILE_CERTIFIED or PROVISIONALLY_COMPLETE), and none of those can reach final sign-off without
Program 2 doing so first.

## Consumers

None (terminal program — its output is the production go/no-go decision itself).

## Upstream producers

All 24 other programs.

## Expected production files

None — this program must not modify production code. Any defect found here is a signal to reopen the
owning program, not to patch code directly under this program's authority.

## Expected test files

`Tests/StrategyTester/`, `Tests/Regression/FullSuite/`, `Tests/Robustness/WalkForward/`,
`Tests/Robustness/MonteCarlo/`, `Tests/Robustness/ParameterSensitivity/`, `Tests/Forward/`.

## Expected certification outcome

A documented, evidence-backed production-readiness decision. Not "the code compiles" — net profit,
profit factor, expected payoff, maximum/relative drawdown, recovery factor, average/median R, win rate,
trade frequency, exposure, and year-by-year/long-vs-short/commission-and-spread-sensitivity results, all
actually measured, none asserted.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Strategy Tester qualification | Confirm the EA runs correctly under the Strategy Tester's broker model with reproducible results | Programs 1-24, all certified | Qualification report | Programs 1-24 | Two identical Strategy Tester runs produce identical results | Reproducible run logs | **COMPLETE (2026-08-03/04)** — 2-day window (shorter than originally staged 90-day window, by explicit user decision); all trading-relevant outputs (ticks, bars, balance, OnTester score) bit-identical across 2 runs; 2 non-trading internal diagnostic counters drifted slightly (see docs/end-to-end-validation/progress.md). Discovery Item D9 (Visualization permanent-latch/log-storm) found and fixed en route. |
| 02 | Multi-symbol/multi-year backtesting | Measure performance across multiple symbols and multiple years | Phase 01 | Backtest report per symbol/year | Phase 01 | Reports generated for every configured symbol across at least 3 years of history | Backtest reports with all documented metrics | NOT_STARTED |
| 03 | Regression suite execution | Run the full regression suite accumulated across Programs 1-24 | Phase 02 | Pass/fail regression report | Programs 1-24's test suites | 100% of accumulated regression tests pass | Recorded pass/fail output | NOT_STARTED |
| 04 | Walk-forward testing | Test parameter stability across sequential out-of-sample windows | Phase 03 | Walk-forward report | Phase 03 | Stable parameter regions identified; no narrow-optimum-only parameters accepted | Walk-forward report | NOT_STARTED |
| 05 | Monte Carlo robustness testing | Test trade-order reshuffling, spread variation, and slippage variation | Phase 04 | Monte Carlo report | Phase 04 | Results remain within the project's own defined robustness thresholds (thresholds to be set as part of this phase, not assumed) | Monte Carlo report | NOT_STARTED |
| 06 | Parameter sensitivity testing | Confirm no critical parameter is a narrow, unstable optimum | Phase 05 | Sensitivity report | Phase 05 | Sensitivity analysis shows stable regions for every critical parameter | Sensitivity report | NOT_STARTED |
| 07 | Forward/demo testing | Validate behavior on live or simulated forward market data | Phase 06 | Forward-test log | Phase 06 | A defined minimum forward-test period completes with no unexplained deviation from backtest expectations | Forward-test log | NOT_STARTED |
| 08 | Production readiness sign-off | Compile all evidence against the project's own Production Readiness Definition and issue a documented go/no-go decision | Phases 01-07 | Production readiness decision document | Phases 01-07 | Every readiness domain (software, trading correctness, capital safety, broker execution, recovery, performance, validation, operations) has supporting evidence, not assertion | Signed-off readiness document | NOT_STARTED |
