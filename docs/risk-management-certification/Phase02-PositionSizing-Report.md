# Program 13, Phase 02 — Position-Sizing Audit Report

**Status: COMPLETE (2026-07-24). Certification result: PASSED — no confirmed defect remains open
from this phase.**

## Scope

Per PGM-13's phase table: "Verify sizing calculation against broker tick economics." Acceptance
criterion: "Sizing matches hand-calculated values for at least two symbols with different tick
values," evidenced by a unit test passing on multiple symbols.

This phase covers `CFTSRiskPositionSizer` (`Risk/FTS_RiskManagementEngine.mqh`, class starts at line
4020), fully read during Phase 01: `ValidateCandidate()`, `ResolveOrderType()`, `CalculateRiskPerLot()`,
`CalculateActualRisk()`, and the public `Calculate()` orchestration.

This phase also formally resolves two discovery items carried forward from Phase 01, and records one
new defect discovered and remediated during this phase's own test construction (REM-P13-001, see
`remediation-register.md`).

## 1. REM-P13-001: discovered, remediated, resolved

Building this phase's own hand-verification test required the first-ever compile of
`Risk/FTS_RiskManagementEngine.mqh` alongside `Entry/FTS_EntryEngine.mqh` in this engagement. That
compile failed with 102 errors, root-caused to a genuine `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision`
type collision with `Domain/FTS_Domain.mqh` (transitively pulled in via
`Entry→OrderBlock→Domain/FTS_DisplacementMeasurement`) — the same defect Phase 01 had classified as
"not a live compile conflict," now reclassified as a **confirmed, compile-blocking defect** and, with
explicit user approval, remediated within this same phase. Full detail in
`REM-P13-001-Remediation-Report.md`. This also resolves Discovery Item #4 from the Phase 01
deliverable (the Program-3-surfaced type-shadowing finding) — disposition: **rename the Risk engine's
own local type to disambiguate**, executed and verified.

## 2. Position-sizing call graph (confirmed by direct read, Phase 01 + this phase)

```
CFTSRiskPositionSizer::Calculate(candidate, constraints, budget, position_size, error)
 1. ValidateCandidate()          — FTSValidateEntryCandidate() + symbol match + config-gated checks
 2. FTSValidateRiskBrokerConstraints(constraints) + symbol match
 3. FTSValidateRiskBudget(budget)
 4. stop_distance_price = |entry - stop|;  stop_distance_points = stop_distance_price / constraints.point
 5. Enforce [minimum_stop_distance_points, maximum_stop_distance_points] (config) and
    constraints.stops_level_points (broker)
 6. CalculateRiskPerLot(candidate) -> risk_per_lot = |OrderCalcProfit(order_type, symbol, 1.0, entry, stop)|
 7. requested_volume = (method==FIXED_LOT) ? config.fixed_lot_size : budget.approved_risk_money / risk_per_lot
 8. Clamp to [constraints.volume_min, constraints.volume_max]
    (reject_volume_below_minimum default true -> reject if below min instead of bumping up;
     cap_volume_to_broker_maximum default false -> reject if above max instead of capping down)
 9. normalized_volume = FTSRiskNormalizeVolumeDown(bounded_volume, constraints.volume_step)
    = NormalizeDouble( floor((bounded+eps)/step) * step , digits )
10. Re-validate normalized_volume against [min, max] and step alignment
11. CalculateActualRisk(candidate, normalized_volume) -> actual_risk_money =
    |OrderCalcProfit(order_type, symbol, normalized_volume, entry, stop)|
12. Enforce actual_risk_money <= budget.approved_risk_money + epsilon (both FIXED_LOT and non-FIXED_LOT)
13. Populate position_size, FTSValidateRiskPositionSize()
```

Every monetary figure is obtained via a real broker call (`OrderCalcProfit`), never a hand-rolled
tick-value formula internally — the class delegates the actual currency conversion / contract-size
math to the broker API itself, which is the institutionally correct approach (avoids re-deriving
cross-currency profit conversion, which `SYMBOL_TRADE_TICK_VALUE_PROFIT`/`_LOSS` exist specifically to
handle for non-trivial quote currencies).

## 3. Hand-verification methodology and results

`Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` tests **EURUSD and USDJPY, both BUY and
SELL** (4 scenarios, chosen because their tick economics genuinely differ — USDJPY's JPY quote
currency requires a materially different tick-value conversion than EURUSD's USD quote currency).
Broker constraints are captured live via `CFTSRiskBrokerConstraintsProvider` (never mocked); the
`SFTSEntryCandidate` fixture is plain, self-consistent data with no live Entry/OrderBlock/Confirmation
engine calls, matching this engagement's established "engine-isolated fixture" pattern (the same
approach used for Order Block Phase 02's `CFTSOrderBlockCandidateDetector` testing). Six independent
hand-calculations per scenario:

1. **Direct `OrderCalcProfit` cross-check** (1-lot): confirms `CalculateRiskPerLot()` calls the broker
   API with `volume=1.0` and the correctly resolved order type — exact match required (1e-6 tolerance).
2. **Raw tick-economics formula**: `manual_risk_per_lot = (stop_distance_price / tick_size) *
   tick_value_loss` — the actual "hand-calculated" check the phase's acceptance criterion asks for,
   independent of any code in this engine — compared against the engine's `risk_per_lot` (0.5%
   relative tolerance).
3. **Requested volume**: `budget.approved_risk_money / risk_per_lot`, arithmetic reimplemented
   independently in the test.
4. **Broker min/max clamp**: reimplemented independently in the test, compared against
   `position_size.calculated_volume`.
5. **Floor-to-step normalization**: `floor((bounded+epsilon)/step)*step`, reimplemented independently,
   compared against `position_size.normalized_volume`; also asserted within broker bounds.
6. **Actual monetary risk**: direct `OrderCalcProfit` call at the normalized volume (exact match), plus
   a linear-extrapolation cross-check (`normalized_volume * risk_per_lot`, 1% tolerance) to confirm the
   relationship between per-lot risk and actual risk stays linear for a vanilla FX instrument, and that
   the result never exceeds the approved budget.

**Result: 56/56 assertions pass on real execution** (EURUSD BUY/SELL, USDJPY BUY/SELL — 14
assertions each). Archived at
`docs/risk-management-certification/evidence/Phase02_PositionSizing_TestRun_Results.csv`.

## 4. Discovery Item #6 resolved: `cap_volume_to_broker_maximum` default is intentional

Phase 01 flagged that this flag defaults `false` — unlike almost every sibling `enforce_*`/`require_*`/
`reject_*` boolean, which defaults `true` — as worth confirming was not an accidental mismatch. Direct
re-reading of `Calculate()`'s bounding logic (§2, step 8) shows the design is in fact fully consistent
once both boundary directions are considered together:

- **Below minimum**: `reject_volume_below_minimum` defaults `true` — a calculated volume below the
  broker's minimum is *rejected*, not silently bumped up to the minimum (which would mean risking more
  than the budget calculated).
- **Above maximum**: `cap_volume_to_broker_maximum` defaults `false` — a calculated volume above the
  broker's maximum is, by the same logic, *rejected*, not silently capped down to the maximum (which
  would mean risking less than — and differently from — what the budget calculated, potentially
  masking a misconfigured `risk_per_trade_percent` relative to account size).

Both defaults independently implement the same underlying philosophy: **prefer a loud rejection over
a silent change to the calculated risk profile**, in either direction. This matches the conservative,
hard-veto-first posture documented throughout this engine (margin, drawdown, and daily-loss checks are
all hard vetoes by default). **Disposition: confirmed correct, no defect, no configuration change
recommended.**

## 5. Findings summary

| # | Classification | Finding |
|---|---|---|
| 1 | **Confirmed defect, RESOLVED this phase** | REM-P13-001 — Risk/Domain type-shadowing was a real, compile-blocking collision, not merely conceptual. Fixed by renaming the Risk engine's own local type. |
| 2 | **Correct by Direct Evidence** | `CFTSRiskPositionSizer`'s sizing math (risk-per-lot, requested/bounded/normalized volume, actual monetary risk) matches independently hand-derived tick-economics values for both EURUSD and USDJPY, both directions — 56/56 real assertions. |
| 3 | **Correct by Static Trace, closed** | `cap_volume_to_broker_maximum` defaulting `false` is intentional and consistent with the sibling `reject_volume_below_minimum=true` default — both implement "reject rather than silently resize" for broker-bound violations. |

No open confirmed defect remains from Phase 02.

## 6. What remains untested (honest limitation)

- Only EURUSD and USDJPY were exercised (both required, meeting the ">= 2 symbols with different tick
  values" criterion exactly). A metals/indices symbol was not tested this phase; if Program 13's
  eventual scope includes non-FX instruments, a targeted follow-up would be warranted, but is not
  required by this phase's own acceptance criterion.
- The linear-extrapolation cross-check (§3 item 6) is a sanity check, not a proof that
  `CalculateActualRisk()`'s and `CalculateRiskPerLot()`'s two separate `OrderCalcProfit` calls are
  mathematically guaranteed identical in ratio for every possible symbol/volume combination — it was
  directly verified true for the four tested scenarios only.
- `CFTSRiskBudgetCalculator` (the budget's own upstream source) is Phase 03's scope, not this phase's;
  this phase supplied a hand-built budget fixture directly to isolate the Position Sizer.

---

## Artifacts produced

- This report.
- `REM-P13-001-Remediation-Report.md`, `remediation-register.md` (Program 13's own).
- `evidence/REM-P13-001_CompileEvidence_BeforeAfter.md`, `evidence/Phase02_PositionSizing_TestRun_Results.csv`.
- `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` (new permanent regression test, 56/56 passing).
- Modified (remediation only, not behavioral): `Risk/FTS_RiskManagementEngine.mqh`,
  `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`, `Execution/FTS_TradeExecutionEngine.mqh`,
  `Integration/FTS_SystemIntegrationEngine.mqh`.

## Next step

Per the standing methodology, Phase 03 (Exposure/loss-limit audit) — which must also resolve Phase
01's Discovery Items #1 (daily-reset drawdown peak) and #2 (unconfirmed persistence-restoration
wiring) — awaits explicit approval before starting.
