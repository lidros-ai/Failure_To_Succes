# Program 18 (Portfolio) — Remediation Register

## REM-P18-001 — Drawdown-equity peak has no cross-restart persistence

**Status: RESOLVED (2026-08-01).**

**Discovered:** Phase 01 (structural read, Discovery Item 3), confirmed by real execution in Phase 04.

**Defect:** `CFTSPortfolioAccountEngine`'s drawdown-equity peak (`m_peak_balance`/`m_peak_equity`) had no
persistence, seed, or restore mechanism anywhere in the class, the top-level `CFTSPortfolioEngine` facade,
or `Integration/FTS_SystemIntegrationEngine.mqh`'s own Portfolio wiring. `Initialize()` always reset both
to `0.0`, and the first refresh after initialization set them to whatever the current reading happened to
be — not to any historical high. Phase 04's scenario test reproduced this by real execution: a
freshly-initialized engine (simulating an EA/terminal restart) whose first observed equity reading was
already 12% below the true historical peak computed `equity_drawdown_percent == 0.0%` and
`drawdown_limit_breached == false` — silently losing the drawdown veto's protective memory exactly when it
matters most (a restart mid-drawdown).

**Precedent:** architecturally the same class of defect as Program 13's REM-P13-002 (Risk engine's own
drawdown-peak defect). Consistent with that precedent's own actual scope (confirmed by reading
`Risk/FTS_RiskManagementEngine.mqh` directly): REM-P13-002 fixed a *daily-reset* bug and added a
`SetPeakState()`/`SetAccountPeakState()` override capability so an external caller *could* restore a
persisted peak — it did not itself wire up genuine disk/GlobalVariable persistence end-to-end (Risk's own
Phase03 report confirms `SetPeakState` had zero callers anywhere in the repository at the time). This
remediation mirrors that same, honestly-scoped precedent for Portfolio: add the override capability at
parity with Risk's own, not a broader persistence-wiring claim beyond what either engine currently has.

**User decision:** "Remediate now" (selected via AskUserQuestion during Phase 04).

**Fix implemented** in `Portfolio/FTS_PortfolioEngine.mqh`:
1. `CFTSPortfolioAccountEngine::SetPeakState(peak_balance, peak_equity, error_message)` — a new public
   method mirroring `CFTSRiskAccountStateProvider::SetPeakState()` exactly (requires `m_initialized`;
   rejects non-finite or non-positive values). A new private member `m_peak_restored` is set `true` on a
   successful call.
2. `CFTSPortfolioEngine::SetAccountPeakState(peak_balance, peak_equity, error_message)` — a top-level
   passthrough, mirroring `CFTSRiskManagementEngine::SetAccountPeakState()`.
3. **The critical correctness fix**: `ProcessInput()`'s "first observed reading seeds the peak" branch
   (`if(!m_state_available)`) was changed to `if(!m_state_available && !m_peak_restored)`. Without this
   change, a restored peak would have been silently overwritten by the very next refresh's reading — a
   bug discovered during this remediation's own first regression-test run (see below), not present in the
   originally-confirmed defect.
4. `m_peak_restored` is reset to `false` in the constructor, `Initialize()`, and `Shutdown()`.

**Self-caught regression-test failure during remediation:** the first real-execution run of the new
regression test (`FTS_Test_Portfolio_REM_P18_001_PeakPersistence.mq5`) returned 6 pass / 4 fail — the
restored peak of 100,000 was being reported back as 88,000 (the first post-restoration reading), because
`SetPeakState()` updated the peak fields but not the `!m_state_available` seeding condition that
`ProcessInput()` uses to decide whether to treat the next reading as "the first ever." Root-caused and
fixed by adding the `m_peak_restored` flag (item 3 above); recompiled (0 errors, 0 warnings) and re-run:
10/10 pass.

**Verification:**
- `Portfolio/FTS_PortfolioEngine.mqh` recompiled clean (0 errors, 0 warnings) after each edit.
- Full root EA (`Failure_To_Success.mq5`) recompiled clean (0 errors, 0 warnings) after the complete fix.
- New permanent regression test `Tests/Unit/Portfolio/FTS_Test_Portfolio_REM_P18_001_PeakPersistence.mq5`
  (10 assertions): proves `SetPeakState()` is rejected before `Initialize()` and rejects invalid values;
  proves the exact scenario Phase 04 confirmed as a defect is now fixed — after `SetAccountPeakState()`
  restores a persisted peak of 100,000, the same 88,000 post-restart reading now correctly shows
  `peak_equity=100,000`, `equity_drawdown_percent=12.0%` (not `0.0%`), and both `drawdown_limit_breached`
  and `capital_safety_veto` correctly fire; also proves the un-restored fallback behavior (a genuinely
  fresh account, no persisted history) is unchanged. 10/10 pass on real execution (second attempt, after
  the self-caught fix above). Evidence:
  `docs/portfolio-certification/evidence/REM-P18-001_TestRun_Results.csv`.
- Phase 04's own original scenario test (`FTS_Scenario_PortfolioDrawdownVeto_Phase04.mq5`) was re-run after
  the fix to confirm no regression: 11/11 pass, unchanged — the un-restored fallback path this test
  exercises (no `SetAccountPeakState()` call) behaves identically before and after the fix, as designed.

**Residual scope, honestly stated:** this fix adds the *capability* to restore a peak, at parity with
Risk's own existing capability. It does **not** implement genuine cross-restart disk/GlobalVariable
persistence (reading/writing the peak to a durable store) — that remains unimplemented for both Risk and
Portfolio alike, consistent with Risk's own documented, still-open architectural item. Wiring an actual
persisted-peak read into Program 18/19/20's own startup-reconciliation flow (analogous to how Risk's own
`SetPeakState()` still has zero live callers) is out of this remediation's scope and would be a separate,
future item if and when genuine restart-time reconciliation is built for this engine family.
