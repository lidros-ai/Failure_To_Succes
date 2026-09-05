# Program 18, Phase 04 — Drawdown Veto Audit

**Status: COMPLETE (2026-08-01), CONFIRMED DEFECT FOUND AND RESOLVED. New permanent scenario test,
`Tests/Scenario/PortfolioDrawdownVeto/FTS_Scenario_PortfolioDrawdownVeto_Phase04.mq5` (11 assertions),
proves the in-session drawdown veto fires exactly at the documented 10% threshold (Part A) — but also
proves, by real execution rather than static code-read alone, Phase 01's Discovery Item 3: a
freshly-initialized engine whose first-ever equity reading is already 12% below the true historical peak
computes zero drawdown and does not veto (Part B). 11/11 assertions pass, confirming both the correct
behavior and the reproduced gap exactly as designed. Per the user's own "Remediate now" decision, this
defect was fixed in the same session as **REM-P18-001** — see
`docs/portfolio-certification/remediation-register.md` for the full fix, self-caught regression-test
correction, and verification record.**

## Objective

Per `PGM-18-portfolio.md` Phase 04: verify drawdown-based vetoes trigger at the documented thresholds.
Acceptance criterion: "A constructed drawdown scenario correctly vetoes new exposure." Certification
requirement: "Scenario test passes."

## 1. Part A — in-session drawdown veto behaves exactly as documented

Against the real, unmodified `CFTSPortfolioAccountEngine` and `CFTSPortfolioLimitCoordinator`, kept at the
shipped default `maximum_drawdown_percent=10.0`:
- A peak is established at equity 100,000.
- Equity falling to 91,000 (a 9% drawdown) does **not** breach and does **not** trigger the capital-safety
  veto.
- Equity falling further to 88,000 (a 12% drawdown) **does** breach, with `equity_drawdown_percent`
  confirmed to equal exactly `(100000-88000)/100000*100 = 12.0` and `capital_safety_veto=true`.
- The same 12% scenario run end-to-end through `CFTSPortfolioLimitCoordinator::Evaluate()` produces a
  decision with `capital_safety_veto=true` and `primary_reason` naming the drawdown limit specifically —
  satisfying the roadmap's own "exact reason" requirement for this limit as it does for every other.

This confirms the documented threshold and the documented veto mechanism both work correctly **within a
continuously-running session**.

## 2. Part B — real-execution reproduction of Discovery Item 3 (confirmed defect)

Phase 01's structural read found that `CFTSPortfolioAccountEngine`'s drawdown-equity peak
(`m_peak_balance`/`m_peak_equity`) has no persistence, seed, or restore mechanism anywhere in the class or
in the top-level `CFTSPortfolioEngine` facade — `Initialize()` always resets both to `0.0`, and the first
refresh after initialization sets them to whatever the current reading happens to be, not to any historical
high. A repository-wide grep of `Integration/FTS_SystemIntegrationEngine.mqh`'s own Portfolio wiring
confirms it: Integration calls only `Configure()`, `Initialize()`, `Start()`, `Stop()`, `Shutdown()`,
`RefreshFromBroker()`, `GetSnapshot()`, `CapitalSafetyVeto()`, `IsRunning()`, `IsOperational()`, and
`ReconciliationCount()` on the Portfolio engine — never anything that could inject a persisted historical
peak, and no such capability exists anywhere in the public API for any caller to use.

This phase's own test reproduces the consequence **by real execution**, not by inference: a freshly
constructed, freshly initialized `CFTSPortfolioAccountEngine` (simulating an EA/terminal restart) whose
first-ever observed equity reading is 88,000 — genuinely 12% below what would have been its true historical
peak of 100,000, had the engine been running continuously — computes:
- `PeakEquity() == 88,000` (the first reading it ever saw, not the true historical peak).
- `equity_drawdown_percent == 0.0%` (not 12%).
- `drawdown_limit_breached == false` (the veto does not fire).

**This is a confirmed defect, not merely a theoretical gap.** In the exact scenario where a drawdown
protection is most needed — the platform restarting while the account is already significantly drawn
down (a crash, a forced restart, a broker disconnect requiring re-initialization) — the Portfolio-level
drawdown veto silently loses its protective memory for the remainder of that new session, until equity
happens to set a fresh high of its own and then falls again. This is architecturally the same class of
defect as Program 13's REM-P13-002 (Risk engine's own drawdown-peak defect, which required a
"persistence-wiring resolution" specifically to survive restarts) — occurring here in Portfolio's own,
separate, aggregate-level drawdown veto.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings, first attempt. Staged to
`MQL5/Scripts/Failure_To_Success/`; the user manually attached the compiled script to a chart (the
automated `terminal64.exe /config` launch again failed to trigger). Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **11/11 assertions pass, 0 failures, first run** — both the correct
in-session behavior (Part A) and the reproduced restart-persistence gap (Part B) confirmed exactly as
designed. Evidence archived at
`docs/portfolio-certification/evidence/Phase04_DrawdownVeto_TestRun_Results.csv`.

## 4. Conclusion and next step

No defect in the in-session drawdown-threshold mechanism itself (Part A). One confirmed defect: the
drawdown-equity peak has no cross-restart persistence anywhere in the Portfolio engine or its Integration
wiring (Part B), reproduced by real execution. Per this engagement's established practice for a confirmed
defect discovered mid-audit, a remediation decision is being sought from the user before this phase is
formally closed out and Phase 05 begins.
