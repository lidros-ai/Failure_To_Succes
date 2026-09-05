# REM-P13-002 Remediation Report

**Status: RESOLVED (2026-07-25).**

## Scope

Implements the fix for REM-P13-002 (`maximum_drawdown_percent` only reflected daily, not all-time,
drawdown), per the user's explicit direction to start a dedicated semantic-remediation phase that
first determines the intended drawdown model before designing any code change (see
`docs/risk-management-certification/remediation-register.md` for the full discovery narrative from
Phase 01 and Phase 03).

## 1. Determining the intended semantics

Before touching any code, the question this phase exists to answer was: is `maximum_drawdown_percent`
*meant* to be a daily-reset control (a legitimate, if unusually-named, design some prop-style risk
policies do use), or was the daily reset an unintended bug against an intended all-time-peak control?

Two pieces of evidence inside the codebase itself, beyond the field's own name and its 10.00% default
(large for a single trading day, standard for an all-time account risk budget), settled this:

1. **A separate, correctly-scoped daily control already exists.** `maximum_daily_loss_percent`
   (default 3.00%) is computed from `daily_start_equity`, which *does* correctly reset every trading
   day. If `maximum_drawdown_percent` were also meant to be daily, the engine would carry two
   redundantly-scoped controls measuring nearly the same thing at different thresholds, for no
   apparent reason. Their coexistence only makes sense if they were designed to answer two genuinely
   different questions: "how much did today go against me" (daily loss) and "how far below my best
   ever equity am I right now" (drawdown).
2. **`SetDailyBaselines()` already protects the peak from ever moving backward.** This
   previously-unused persistence-restoration override (audited in Phase 01, confirmed to have zero
   callers) contains: `if(m_peak_balance < daily_start_balance) m_peak_balance = daily_start_balance;`
   — logic that only makes sense if the author intended the peak to be a precious, monotonically
   non-decreasing value that must survive being restored across a session boundary. A design where the
   peak simply resets every day anyway would make this ratchet-protection code pointless dead weight.

**Conclusion: the intended model is an all-time-since-tracking-began peak**, and the day-rollover reset
inside `Capture()` was the actual bug — an inconsistency with the rest of the class's own design, not a
deliberate (if unconventional) daily-drawdown feature.

## 2. The fix

`CFTSRiskAccountStateProvider::ResetTradingDay()` did two unrelated things in one call: reset the daily
baseline (`m_daily_start_balance`/`m_daily_start_equity`/`m_trading_day_start`) **and** reset the peak
(`m_peak_balance`/`m_peak_equity`) to the current account values. Split into two concerns:

- **`ResetDailyBaseline()`** (renamed from `ResetTradingDay()`): touches only
  `m_trading_day_start`/`m_daily_start_balance`/`m_daily_start_equity`. Called from `Capture()`'s
  day-rollover branch, exactly as before — the daily baseline still correctly resets every trading day.
- **Peak bootstrap moved into `Initialize()` directly**: `m_peak_balance`/`m_peak_equity` are now only
  ever set to the current account values at the provider's own first-ever `Initialize()` call (when no
  prior peak history exists to restore) — a one-time bootstrap, not a recurring reset.
- **`Capture()`'s day-rollover branch** now calls only `ResetDailyBaseline()`. The peak is never touched
  there. `UpdatePeaks()` (unchanged, already correct — ratchets both fields upward, never down) continues
  to run on every `Capture()` call regardless of day boundaries, so the peak now genuinely tracks an
  all-time high across as many trading days as the provider instance lives.

Both call sites were updated; no other method needed to change. `SetPeakState()` and
`SetDailyBaselines()` (the existing, still-unused persistence-restoration hooks) are unaffected —
they remain available for a future caller to wire up cross-restart peak durability, which is
explicitly out of this fix's scope (see §5).

## 3. Compile verification

| Target | Result |
|---|---|
| `Risk/FTS_RiskManagementEngine.mqh` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_REM_P13_002_DrawdownPeak.mq5` (new) | PASS — 0 errors, 0 warnings |

None of the 4 pre-existing permanent tests exercise `CFTSRiskAccountStateProvider` directly (they all
hand-build `SFTSRiskAccountState` fixtures, per the established engine-isolated-fixture pattern), so
this fix carried no interaction risk with them — confirmed by their unchanged 0-error compiles.

## 4. Regression test: genuinely forcing the day-rollover code path

Unlike Phase 03's original defect confirmation (evidenced by direct code trace only, since forcing a
real day-rollover live requires manipulating the system clock — infeasible in one script execution),
this remediation's own test achieves **real, live proof** without needing to fake the clock, by using
the class's own existing public override methods to force the exact internal state the rollover check
inspects:

1. `Initialize()` → bootstrap peak = current live equity/balance.
2. `SetPeakState(2x current equity, 2x current balance)` → simulate "a real historical high, double
   today's equity."
3. `SetDailyBaselines(<a manufactured day-start two days ago>, current equity, current balance)` →
   directly sets `m_trading_day_start` to a past day, without touching peak (any raise-only ratchet
   inside `SetDailyBaselines()` itself doesn't fire here, since the injected peak is already higher).
4. `Capture()` → **this now genuinely detects `current_day_start != m_trading_day_start` and executes
   the real rollover branch** — the exact code path the original defect and this fix both live in.
5. Assert the injected 2x peak **survived** that exact `Capture()` call, and that `drawdown_percent` is
   correctly computed against it (~50%), not against a freshly-reset peak (which would read ~0%).

**Result: 16/16 assertions pass**, including the core proof (`scenario_b_peak_equity_survives_day_rollover`,
`scenario_b_peak_balance_survives_day_rollover`, `scenario_b_drawdown_percent_reflects_surviving_peak`,
`scenario_b_drawdown_is_meaningfully_nonzero`) plus a same-day bootstrap sanity check (Scenario A) and
a regression guard confirming `SetDailyBaselines()`'s own pre-existing peak-ratchet behavior is
unaffected (Scenario C). Archived at
`docs/risk-management-certification/evidence/REM-P13-002_Remediation_TestRun_Results.csv`.

Two harness issues were found and fixed while building this test (both mine, neither a production
defect): the same startup-script/server-connection race documented since Phase 03 (this time affecting
plain `AccountInfoDouble()` reads, not just `OrderCalcMargin()`/`OrderCalcProfit()` — fixed with the
same bounded `TERMINAL_CONNECTED` wait); and an initial assertion that compared two independently-fetched
`TimeCurrent()` "now" values, which is fragile around a real midnight boundary crossing mid-test (this
session's wall-clock did cross from 2026-07-24 into 2026-07-25 during test execution) — fixed by
comparing against the already-known manufactured past-day value instead of a second fresh "now" read.

**Full suite re-run** (all 4 pre-existing tests + this new one, consolidated): **143/143 assertions
pass, 0 failures** (`docs/risk-management-certification/evidence/REM-P13-002_FullSuite_PostFix_TestRun_Results.csv`).

## 5. What this remediation does NOT do

- Does not implement cross-restart persistence. Discovery Item #2 (nothing currently calls
  `SetDailyBaselines()`/`SetPeakState()` automatically from `Initialize()`) remains true after this
  fix — an engine restart still bootstraps the peak to the current account value, same as before. This
  fix only guarantees the peak survives *within a running session*, across as many trading-day
  rollovers as occur while the engine stays up. Wiring real cross-restart durability (e.g., via a
  `GlobalVariable` or file-based store, and a caller that invokes `SetPeakState()` on startup) is a
  separate, larger architectural feature, not requested as part of this remediation's scope.
- Does not rename any public field (`peak_balance`/`peak_equity`, `maximum_drawdown_percent`) — the
  names already correctly describe an all-time peak; only the implementation needed to match them.
- Does not modify `maximum_daily_loss_percent`/`daily_loss_percent` or any other loss-limit control —
  confirmed, both by design and by this remediation's own regression coverage, to be unaffected.

---

## Artifacts produced

- This report.
- `docs/risk-management-certification/remediation-register.md` (REM-P13-002 marked RESOLVED).
- `docs/risk-management-certification/evidence/REM-P13-002_Remediation_TestRun_Results.csv`.
- `docs/risk-management-certification/evidence/REM-P13-002_FullSuite_PostFix_TestRun_Results.csv`.
- `Tests/Unit/Risk/FTS_Test_Risk_REM_P13_002_DrawdownPeak.mq5` (new permanent regression test, 16/16 passing).
- Modified: `Risk/FTS_RiskManagementEngine.mqh` (`CFTSRiskAccountStateProvider`: renamed
  `ResetTradingDay()` → `ResetDailyBaseline()`, scoped to daily fields only; moved peak bootstrap into
  `Initialize()`; removed peak reset from `Capture()`'s day-rollover branch).

## Next step

REM-P13-002 is resolved. No open confirmed defect remains anywhere in Program 13's remediation
register. Program 13's certification status is updated accordingly in
`docs/institutional-roadmap/programs/PGM-13-risk-management.md` and
`docs/institutional-roadmap/00-MASTER-ROADMAP.md`.
