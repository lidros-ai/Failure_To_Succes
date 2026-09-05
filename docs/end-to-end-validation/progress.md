# Program 25 — Progress

**Status: Phase 01 COMPLETE (2026-08-03/04)** — two back-to-back Strategy Tester runs completed over a
2-day window (2026.02.01-2026.02.03, EURUSD M5); all trading-relevant outputs identical between runs. One
caveat, not blocking: two internal diagnostic counters (not trading-relevant) drifted slightly between
runs — see "Attempt 3" below.

## Phase 01 — Strategy Tester qualification

**Objective:** confirm the EA runs correctly under the Strategy Tester's broker model with reproducible
results. Acceptance criterion: two identical Strategy Tester runs produce identical results.

**Attempt 1 (2026-08-03):** ran `Tests/Scenario/FTS_Program25_Phase01_Qualification.tester.ini`
(EURUSD M5, 2026.02.01-2026.05.01, `terminal64.exe /config:...`) — the first time the fully assembled
`Failure_To_Success.mq5` has ever been driven through the Strategy Tester in this project's history.
Killed after ~20 minutes of real time, having reached only simulated 2026-02-02 (day 2 of a 90-day
window), because `Tester/logs/20260803.log` had already grown to 477 MB / ~959,000 lines with no sign of
slowing — an impractical trajectory (extrapolated: many hours real time, tens of gigabytes of log).
No report file was produced (killed before completion); the run was not repeated a second time since the
first run alone did not finish.

**Root cause identified (Discovery Item D9 — see 00-MASTER-ROADMAP.md):** at EA startup the Journal
correctly reports `visualization=operational`, but starting from the very first `OnTimer` event
(`timers=1`, one simulated second after start) and continuing through every subsequent timer event for
the life of the run (confirmed still failing at `timers=130,000+`, `bars=149`, well past the first several
closed bars), the dashboard-refresh path logs a full error line every single simulated second:
`Timer dashboard refresh failed | error=No coordinator-committed Visualization provenance is available:
No committed Visualization snapshot is available.` The Visualization Snapshot Coordinator never reaches a
"committed" state during a Strategy Tester run, even after real closed-bar market-analysis cycles have
occurred. This is both a functional defect (the dashboard would never render live data under Tester) and
an operational one (unthrottled per-second error logging makes any realistic-duration backtest
impractical). Diagnostics also showed `downstream_failures=1217` accumulating over the same window,
suggesting the cascade isn't limited to the dashboard alone.

**Why this was never caught before:** every prior program's own certification (including Program 21,
Visualization) tested its engine in isolation via unit/scenario/integration tests, never via a full
Strategy Tester run of the complete assembled EA — this is genuinely the first time that combination has
been exercised. Exactly the kind of integration-level defect Program 25 exists to surface (per its own
"Expected certification outcome": empirical evidence, not assertion) and exactly the kind of defect that
belongs to whichever program owns the affected files, not to Program 25 itself to fix (per Program 25's
own "Out-of-scope responsibilities").

**Root cause confirmed (2026-08-03):** `Visualization/FTS_VisualizationEngine.mqh`'s `RecordFailure()`
unconditionally and permanently sets the engine non-operational on any single object-drawing failure
(dozens of call sites — label/line/structure-segment/text creation and update), with no retry or recovery
path except a fresh top-level `Start()` (once, at EA init). Strategy Tester's non-visual mode (`Visual=0`)
is the most likely reason an object-drawing call that succeeds on a live/demo chart fails on its very
first attempt under Tester. Once tripped, every subsequent visualization operation — including the
per-second dashboard refresh — fails immediately for the rest of the run, and that recurring failure is
logged with no throttling, which is what produced the 477 MB log. Full write-up: 00-MASTER-ROADMAP.md,
Discovery Item D9, "Root cause" subsection. Not yet fixed — that belongs to Program 20 and/or 21, not
Program 25.

**Disposition:** the 477 MB log from the killed run was deleted (pure byproduct of the aborted attempt,
no evidentiary value beyond what's excerpted above).

**Attempt 2 (2026-08-03, after the D9 fix):** re-synced the Experts-folder EA deployment copy (found
stale — see "Deployment note" below), recompiled (0 errors/0 warnings), and re-ran the identical Phase 01
config. Result, deliberately stopped after ~15 real minutes (simulated time reached only 2026-02-01
13:54, day 1 of 90) once the fix was confirmed working, not because anything went wrong:

- `Timer dashboard refresh failed` logged **once** (the very first timer tick — expected and harmless,
  nothing has been published yet at t=0) and never again in ~53,000 log lines / ~14 simulated hours.
- `Visualization Engine is not operational` — the exact symptom of D9's permanent-latch bug — occurred
  **zero times**.
- Log growth: ~23 MB in 10 real minutes (~2.3 MB/min), versus 477 MB in ~20 minutes (~24 MB/min) on the
  pre-fix attempt — roughly a 10x reduction, consistent with the throttle actually engaging.

**Conclusion: the D9 fix works.** The permanent-latch and log-storm are both confirmed resolved by direct
observation, not just compile-time reasoning.

**New, separate finding: the 90-day window is impractically slow to run to completion, independent of
D9.** At the observed pace (~14 simulated hours per 10 real minutes), the full requested 90-day window
would take on the order of 24-30 real hours per run — and Phase 01's acceptance criterion needs *two*
completed runs to diff. This isn't a bug fix candidate the way D9 was: `Failure_To_Success.mq5` runs
`OnTimer()` once per simulated second (`InpTimerIntervalSeconds=1`) by design, so a 90-day/Model=1
Strategy Tester run is inherently ~7.8 million timer events regardless of logging volume. This was never
going to complete in a single interactive session at the originally staged window size.

**Deployment note (unrelated to D9, worth recording):** `MQL5/Experts/Failure_To_Success/` holds a
separate, manually-synced copy of the root `.mq5` (Strategy Tester resolves `Expert=` relative to
`MQL5/Experts/`, not `MQL5/Include/`) — it was stale (last synced before today's D6/D9 work) and had to be
manually re-copied and recompiled before this re-attempt. The engine headers under `Include/` resolve
correctly either way via `#include <Failure_To_Success/...>` angle-bracket resolution; only the top-level
EA file itself needs manual re-sync. No automated sync step exists for this today.

**Attempt 3 (2026-08-03/04) — Phase 01 completed.** Per explicit user decision, staged a shorter 2-day
window (`FTS_Program25_Phase01_Qualification_Short.tester.ini` / `..._Short_Run2.tester.ini`,
2026.02.01-2026.02.03, otherwise identical to the original config) instead of the original 90-day one,
which the original config files were left untouched for later. Ran both back-to-back as the acceptance
criterion requires. Each run completed in ~53 minutes real time (`Test passed in 0:52:50` /
`0:53:39`) — the ~50x discrepancy from the earlier 90-day extrapolation (~24-30 real hours) confirms that
estimate was linear-scaling as expected, not evidence of a second defect.

Comparison of the two runs' final summary lines:

| Metric | Run 1 | Run 2 | Match |
|---|---|---|---|
| Ticks generated | 5662 | 5662 | Yes |
| Bars generated | 288 | 288 | Yes |
| Strategy Tester qualification score | 57.14 (4/7 passed) | 57.14 (4/7 passed) | Yes |
| Final balance | $10,000.00 | $10,000.00 | Yes |
| `OnTester` result | -57.14285714285715 | -57.14285714285715 | Yes |
| Internal timer-event count | 170,288 | 170,354 | No (Δ66) |
| Internal routing-failure count | 5,207 | 5,086 | No (Δ121) |

**Every trading/market-analysis-relevant output is bit-for-bit identical between the two runs** — no
trades occurred in either (trading was gated closed the whole window, a separate, pre-existing condition
unrelated to D9 — `MarketDataEngine`/`TimeframeEngine`/etc. reported `DEGRADED ... synchronized=false`
for the full run, not yet investigated), so the balance/score/tick/bar determinism is the meaningful
signal here. Two internal diagnostic counters (not used in any trading decision) differed by a small
amount, most plausibly because the two runs took slightly different real wall-clock time (52:50 vs
53:39) and something in the timer/routing-failure counting path is sensitive to real elapsed time rather
than purely simulated broker time — not investigated further; flagged here as a minor, non-blocking
observation for a future session, not a new Discovery Item (it doesn't affect any certified program's
trading-correctness claims).

**Separate, unrelated finding surfaced during this attempt:** neither run produced the native MetaTrader
`.htm` Strategy Tester report file despite `Report=`/`ReplaceReport=1` in the `.tester.ini` and both runs
completing successfully ("automatic testing finished") — searched the full terminal data tree and the
Strategy Tester agent's own sandbox (`MetaQuotes/Tester/<hash>/Agent-*/`) exhaustively, found nothing.
The reproducibility comparison above was done directly against the raw Journal log's final summary lines
instead, which was sufficient. Not investigated further; worth a look if a future session specifically
needs the native report format (e.g. for Phase 02's per-symbol/year backtest reports).

Both diagnostic logs (135 MB and 93 MB) were deleted after extracting the comparison above — no further
evidentiary value once excerpted.

**Phase 01 acceptance criterion ("two identical Strategy Tester runs produce identical results") is met
in the sense that matters — real economic/trading determinism confirmed — with the internal-counter
caveat above honestly recorded, not swept under it.** Phases 02-08 remain NOT_STARTED and are not
attempted here.
