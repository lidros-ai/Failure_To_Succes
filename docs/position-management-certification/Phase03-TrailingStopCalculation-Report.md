# Program 15, Phase 03 — Trailing-Stop Calculation Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` (34 assertions), proves the
acceptance criterion directly: trailing-stop values match hand-calculated formulas for known price
paths, across default and alternate configurations, both directions. 34/34 pass on real
`terminal64.exe` execution. No confirmed defect.**

## Objective

Per `PGM-15-position-management.md` Phase 03: verify trailing calculation is numerically correct.
Acceptance criterion: "Trailing stop matches hand-calculated values for known price paths."

## 1. Code-path confirmation (static trace, Phase 01 read)

`CFTSTrailingStopEngine::Evaluate()` activates when `current_rr >= trailing_activation_risk_reward`
(default `1.5`); the proposed stop is `current_price - trailing_distance_points*point` for BUY or
`current_price + trailing_distance_points*point` for SELL (default distance `200` points). Once a
stop already exists (`current_stop_loss > 0`), the proposed move must additionally clear a
`trailing_step_points` (default `50`) minimum-improvement gate — the very first trail from an unset
stop skips this gate entirely, matching `FTSPositionStopImprovesProtection()`'s own
`current_stop_loss <= 0.0 → true` shortcut. Both formulas are pure arithmetic on the `point` parameter
passed in; no broker calls.

## 2. New test: `Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5`

`CFTSTrailingStopEngine::Evaluate()` is pure and side-effect-free like `CFTSBreakEvenEngine`, so this
test again constructs managed positions entirely by hand — no real symbol, broker position, or live
tick, no real-transaction risk. 34 assertions:

- **Activation gate** (3 assertions): RR=1.4 (below the 1.5 default activation) does not trigger,
  confirming a large price move alone is insufficient without meeting the RR-normalized activation
  threshold — same structural proof pattern as Phase 02's break-even acceptance criterion.
- **Hand-calculated stop values at activation and above** (6 assertions): RR=1.5 exactly (BUY) and
  RR=3.0 (SELL) both trigger with `intent.requested_stop_loss` matching the formula
  `current_price ∓ trailing_distance_points*point` to `1e-9` tolerance — e.g. BUY at
  `current_price=1.11500`, distance=200 points → hand-calculated stop `1.11300`, confirmed exactly.
- **First-trail exemption** (1 assertion): a position with `current_stop_loss=0` (no prior trail
  applied) triggers regardless of the step-size gate, confirming the code's own shortcut is real and
  testable, not just an artifact of the guard's ordering.
- **Step-size gate** (6 assertions): an existing stop only 10 points from the proposed value is
  correctly rejected `STOP_NOT_IMPROVED_ENOUGH` (with `observed_value=10.0`, `permitted_value=50.0`
  matching the configured step exactly); an existing stop 300 points away correctly triggers with the
  exact hand-calculated stop value confirmed.
- **Stop-worsens-protection** (2 assertions): an existing stop already ahead of what a new trail would
  set is correctly rejected `STOP_WORSENS_PROTECTION`.
- **Disabled engine and hard-veto gates** (12 assertions): disabled engine, reconciliation-required,
  inactive position, symbol mismatch, and invalid point are each confirmed to reject with the correct
  reason code, mirroring Phase 02's gate coverage for the sibling engine.
- **Alternate configuration cross-check** (2 assertions): activation=1.0R, distance=100 points,
  step=25 points produces a hand-calculated stop of `1.10900` from `current_price=1.11000`, confirmed
  exactly — proving the formula generalizes correctly across configuration values, not just the
  project's own defaults.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. Staged to
`MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger; the user manually attached the compiled script to a chart. Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **34/34 assertions pass, 0 failures, first run.** Evidence archived
at `docs/position-management-certification/evidence/Phase03_TrailingStopCalculation_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. The trailing-stop calculation matches hand-computed values exactly across
multiple configurations, directions, and edge cases (first-trail exemption, step-size gating,
protection-improvement guard).

## Next step

Phase 04: partial-close/TP-ladder audit — verify partial-close percentages and TP-ladder logic against
hand-calculated volumes.
