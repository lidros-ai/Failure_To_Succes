# Program 13 (Risk Management) — Remediation Register

Mirrors the structure and vocabulary of `docs/order-block-certification/remediation-register.md`
(Program 9's own register). Every defect confirmed during Program 13's audit sequence is tracked
here from first discovery through resolution; entries are never deleted, only updated.

---

## REM-P13-001 — Risk/Domain `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type-shadowing

**Status: RESOLVED (2026-07-24).**

**Discovered:** Program 3, Phase 02 (canonical-type-shadowing audit, 2026-07-22) — originally
recorded as a static, non-compile-blocking observation. Re-surfaced and reclassified in Program 13
Phase 01 (2026-07-24) as an "architecture concern, requires targeted validation" on the basis that
`Risk/FTS_RiskManagementEngine.mqh` has no *direct* `#include` of `Domain/FTS_Domain.mqh`.

**Reclassified to CONFIRMED DEFECT:** Program 13 Phase 02 (2026-07-24), while building the first-ever
executable test against `Risk/FTS_RiskManagementEngine.mqh` (`Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5`).
A real MetaEditor CLI compile of that test — which only needs `#include
<Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>` — failed with **102 errors**. Root cause,
confirmed by direct grep and read: `Risk/FTS_RiskManagementEngine.mqh` transitively includes
`Domain/FTS_Domain.mqh` via `Entry/FTS_EntryEngine.mqh` → `OrderBlock/FTS_OrderBlockEngine.mqh` →
`Domain/FTS_DisplacementMeasurement.mqh` (a dependency `OrderBlock` acquired during Program 7's
displacement migration) — so Domain's canonical `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` get
defined *before* Risk's own file reaches its own definitions of the same two names, producing a hard
"identifier already used" compile error, cascading into ~100 further errors as every subsequent field
access on the Risk engine's richer `SFTSRiskDecision` resolved against Domain's much simpler struct
instead. This exact 102-error signature matches the "unrelated 102-error root-EA cross-check finding"
Program 9 Phase 16 observed and explicitly attributed to Program 13 without root-causing it.

**Severity:** Critical — unconditionally blocks compilation of any file that includes
`Risk/FTS_RiskManagementEngine.mqh` in the codebase's then-current state, including
`Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`, `Execution/FTS_TradeExecutionEngine.mqh`, and
`Integration/FTS_SystemIntegrationEngine.mqh` (this project's closest equivalent to a "root EA"). Not
a new defect introduced by this test — a pre-existing, latent defect dating to Program 7's OrderBlock
migration, simply never previously triggered because no prior test or build had compiled Risk and
Entry/OrderBlock together in one translation unit.

**Fix:** see `REM-P13-001-Remediation-Report.md` for full detail. Summary: renamed the Risk engine's
own local `ENUM_FTS_RISK_DECISION` → `ENUM_FTS_RISK_ENGINE_DECISION` and `SFTSRiskDecision` →
`SFTSRiskEngineDecision` (Domain's canonical versions, and their own existing consumers, were left
untouched) across the four files that reference the Risk engine's own version of this type.

**Regression evidence:** all four touched files recompile individually at 0 errors/0 warnings;
`Integration/FTS_SystemIntegrationEngine.mqh` (the root-EA-equivalent file) recompiles clean;
`Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` — the test that discovered the defect —
compiles clean and passes 56/56 assertions on real execution
(`docs/risk-management-certification/evidence/Phase02_PositionSizing_TestRun_Results.csv`).

**User approval:** explicitly approved for immediate remediation (not deferred) given the
compile-blocking severity, 2026-07-24.

---

## REM-P13-002 — `maximum_drawdown_percent` only measures daily, not all-time, drawdown

**Status: RESOLVED (2026-07-25).**

**Discovered:** Program 13 Phase 01 (2026-07-24), initially recorded as an "architecture concern,
requires targeted validation" — flagged that `CFTSRiskAccountStateProvider::ResetTradingDay()` resets
`m_peak_balance`/`m_peak_equity` to that day's starting values on every trading-day rollover, and asked
whether this was intentional "daily drawdown" semantics or an unintended gap versus the conventional
"all-time peak" meaning of "maximum drawdown."

**Reclassified to CONFIRMED DEFECT:** Program 13 Phase 03 (2026-07-24), via full re-read of
`CFTSRiskAccountStateProvider::Initialize()`/`Capture()`/`ResetTradingDay()`/`UpdatePeaks()`:

- `Initialize()` sets `m_peak_balance`/`m_peak_equity` to whatever the account currently holds at
  startup — no historical peak is loaded or considered.
- Every `Capture()` call checks `current_day_start != m_trading_day_start`; on a trading-day rollover
  it unconditionally calls `ResetTradingDay()`, which resets `m_peak_balance`/`m_peak_equity` to that
  day's opening balance/equity — discarding any peak recorded on a previous day.
- `drawdown_percent = (peak_equity - equity) / peak_equity * 100` is computed against this
  **daily-reset** peak, then compared against `maximum_drawdown_percent` (default 10.00%) by
  `CFTSRiskLossLimitValidator`.

**Practical effect:** a sustained multi-day account decline (e.g., ~1%/day for two weeks, a genuine
~13% cumulative drawdown) never trips `maximum_drawdown_percent`, because each individual day's own
peak-to-trough dip stays under the 10% threshold even though the account's true drawdown from its
real historical peak is far larger. The field's name and default value both imply the conventional
institutional meaning (drawdown from the all-time equity peak), which the implementation does not
provide.

**Severity:** Medium-High — this is a real-money risk control that does not protect against the
scenario its name and documentation imply it protects against (sustained, gradual account decline).
No evidence this is intentional "daily drawdown" design; no config field, comment, or documentation
anywhere in the file distinguishes "daily" from "all-time" drawdown semantics.

**Evidentiary basis:** Confirmed by direct, precise code trace (both `Initialize()` and every
day-rollover path inside `Capture()` unconditionally reset the peak). **Not independently
runtime-reproduced across multiple real trading days** — this would require manipulating either the
system clock or live account equity across a multi-day span, both infeasible within a single script
execution against a live demo account. This limitation is honestly recorded, matching this
engagement's established evidentiary standard for scenarios that are real but infeasible to directly
execute.

**Related:** Discovery Item #2 (whether persisted peak/daily-baseline state is ever restored via
`SetDailyAccountBaselines()`/`SetAccountPeakState()`) is now independently **RESOLVED** — a
repository-wide grep confirms zero callers of either method anywhere in the codebase, meaning this
same peak also resets to the current account value on every engine restart, compounding REM-P13-002's
effect (a restart during a genuine drawdown would also erase it).

**User decision (2026-07-24):** document and carry forward; do not remediate in this session. The fix
shape (e.g., track a true all-time peak in addition to the daily one, or explicitly rename the
config field/rework its semantics to documented "daily drawdown") requires its own dedicated
disposition decision, not a same-turn patch.

**Intended semantics determined (2026-07-25):** all-time-since-tracking-began peak equity/balance,
NOT daily. Two independent pieces of corroborating evidence in the code itself, beyond the field's own
name and default value: (1) a separate, distinctly-scoped `maximum_daily_loss_percent`/
`daily_loss_percent` control already exists — there would be no reason for two redundantly-scoped
controls with different thresholds (3.00% vs 10.00%) if `maximum_drawdown_percent` were also meant to
be daily; (2) `SetDailyBaselines()` (the existing, previously-unused persistence-restoration override)
already contains logic that *ratchets peak upward* if a restored daily baseline exceeds the current
peak (`if(m_peak_balance < daily_start_balance) m_peak_balance = daily_start_balance;`) — this only
makes sense if the author intended peak to be a precious, monotonically non-decreasing, cross-day
value; a design where peak resets daily anyway would make that ratchet-protection logic pointless.

**Fix implemented (2026-07-25):** see `REM-P13-002-Remediation-Report.md` for full detail. Summary:
split `CFTSRiskAccountStateProvider::ResetTradingDay()` into `ResetDailyBaseline()` (touches only
`m_trading_day_start`/`m_daily_start_balance`/`m_daily_start_equity`) and moved the one-time peak
bootstrap into `Initialize()` directly. `Capture()`'s day-rollover branch now calls only
`ResetDailyBaseline()` — `m_peak_balance`/`m_peak_equity` are never reset by a day rollover, only ever
raised by the pre-existing, unchanged `UpdatePeaks()`. Scope: within-session peak tracking is fixed;
cross-restart persistence (Discovery Item #2 — nothing currently calls `SetDailyBaselines()`/
`SetPeakState()` automatically on `Initialize()`) remains a separate, still-open architectural
question, not addressed by this fix (the existing override hooks remain available for a future caller
to wire up if restart-durable peak tracking is required).

**Regression evidence:** engine and all 4 pre-existing permanent test files recompile clean (0
errors/0 warnings) after the fix. A new permanent test,
`Tests/Unit/Risk/FTS_Test_Risk_REM_P13_002_DrawdownPeak.mq5`, directly forces a genuine day-rollover
(via `SetDailyBaselines()` setting `m_trading_day_start` to a manufactured past day, which the next
`Capture()` call detects for real) and proves an artificially-elevated peak (`SetPeakState()`, 2x
current equity) survives that exact `Capture()` call intact, with `drawdown_percent` correctly
computed against the surviving peak (~50%) rather than reading ~0% as it would have before the fix —
**16/16 assertions pass on real execution**
(`docs/risk-management-certification/evidence/REM-P13-002_Remediation_TestRun_Results.csv`). Full
5-file suite (4 pre-existing + this new test) re-run consolidated post-fix: **143/143 assertions pass,
0 failures**
(`docs/risk-management-certification/evidence/REM-P13-002_FullSuite_PostFix_TestRun_Results.csv`).

---

## Change log

- 2026-07-24: REM-P13-001 opened, reclassified from Phase 01's "architecture concern" to confirmed
  defect, remediated, and closed within the same session (Phase 02).
- 2026-07-24: REM-P13-002 opened, reclassified from Phase 01's "architecture concern" to confirmed
  defect (Phase 03); remediation explicitly deferred by user decision. Discovery Item #2 (persistence
  restoration wiring) resolved as a related, compounding finding: zero callers found anywhere.
- 2026-07-25: REM-P13-002 remediated in a dedicated semantic-remediation phase — intended semantics
  (all-time peak) determined from corroborating code evidence, fix implemented, and verified via a new
  permanent test that genuinely forces the day-rollover code path (143/143 total suite assertions pass
  post-fix). No open confirmed defect remains in Program 13's remediation register.
