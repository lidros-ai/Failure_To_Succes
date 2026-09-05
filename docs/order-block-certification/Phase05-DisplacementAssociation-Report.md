# Program 9, Phase 05 — Displacement Association Audit

**Status: COMPLETE (audit-only, per instruction — no production code modified)**
**Date: 2026-07-24**

## Scope note

This phase verifies Order Block correctly consumes Program 7's consolidated displacement
definition (`Domain/FTS_DisplacementMeasurement.mqh::FTSMeasureLegDisplacement()`), per this
(renumbered) Phase 05's roadmap objective. REM-001 (Phase 01's liquidity-gating defect) is carried
forward **unchanged** — unrelated to displacement.

## 1. Consumption call graph

```
CFTSOrderBlockCandidateDetector::BuildDisplacement(bars, bar_count, break_bar_index,
                                                    origin_bar_index, direction, atr_values,
                                                    atr_count, out displacement, error_message)
                                                    [PRIVATE, line 5388]
  -> adapts SFTSTimeframeBar -> MqlRates for exactly the [break_bar_index..origin_bar_index] window
     (measurement_bars[] left uninitialized outside that window -- safe, since the shared function
      never reads outside it)
  -> maps direction: FTS_ORDER_BLOCK_BULLISH->FTS_DIRECTION_BUY,
                     FTS_ORDER_BLOCK_BEARISH->FTS_DIRECTION_SELL
  -> sources atr_value = atr_values[break_bar_index]  (Order Block's own authority, per Program 7's
     architecture design -- ATR sourcing/indexing is explicitly NOT part of the shared contract)
  -> FTSMeasureLegDisplacement(measurement_bars, bar_count, origin_bar_index, break_bar_index,
                                measurement_direction, m_point_size, atr_value,
                                out leg_metrics, measurement_error)
                                [Domain/FTS_DisplacementMeasurement.mqh, PUBLIC, line 143]
       -- the ONLY place raw measurement (highest/lowest price, aggregate body/range, distance,
          points, atr_ratio, aggregate_body_ratio, bar_count) is computed; Order Block never
          recomputes any of these itself
  -> applies Order Block's OWN qualification thresholds to leg_metrics' outputs:
       points_confirmed = displacement_points >= minimum_displacement_points
       atr_confirmed    = (atr_count>0 && atr_value>0) ? atr_ratio>=minimum_displacement_atr_ratio : false
       body_confirmed   = aggregate_body_ratio >= minimum_displacement_body_ratio
       impulsive        = points_confirmed
                           && (!require_atr_confirmation || atr_confirmed)
                           && (!require_body_confirmation || body_confirmed)
  -> three explicit hard-fail gates (in order): require_displacement&&!points_confirmed,
     require_atr_confirmation&&(atr_count<=0 || !atr_confirmed),
     require_body_confirmation&&!body_confirmed -- any one rejects the WHOLE candidate
     (BuildDisplacement() returns false), not just marks impulsive=false
  -> FTSValidateOrderBlockDisplacement(displacement) -- final structural self-consistency check

Called from TWO sites per real candidate, in this order:
  1. EvaluateOriginImpulseCandidate() [PRIVATE, line 4678] -- called once per candidate origin bar
     inside FindOriginBarIndex()'s search loop. Calls BuildDisplacement() at line 4790-4796; if it
     fails, this origin candidate is rejected INSIDE the search (rejection_reason=displacement_error,
     continue to next candidate bar). If EVERY origin candidate in the search window fails this way,
     FindOriginBarIndex() returns -1 for the whole break.
  2. BuildCandidate() [PRIVATE, line 6014] -- called again, once, on the ALREADY-SELECTED winning
     origin_bar_index, after FindOriginBarIndex() has returned a non-negative index. Since that
     origin bar already passed the identical BuildDisplacement() call inside
     EvaluateOriginImpulseCandidate() to be selected at all, THIS second call is, in practice,
     never the one that rejects a real candidate -- it is a redundant, always-passing safety net.
```

## 2. Findings

1. **The shared measurement call is parameter-correct and index-aligned.** `FTSMeasureLegDisplacement()`'s
   signature (`bars[], bar_count, origin_index, break_index, direction, point_size, atr_value,
   metrics, error_message`) is called with exactly matching arguments and correct index roles; the
   partially-filled `measurement_bars[]` array is safe because the shared function's own internal
   loop only ever touches `[break_index..origin_index]`. **Correct by static trace.**
2. **Direction mapping is total and correct** for the only two directions `BuildCandidate()` ever
   supplies (`BULLISH`→`BUY`, `BEARISH`→`SELL`); `FTS_DIRECTION_NONE` is rejected by the shared
   function but never actually reached, since upstream already guarantees a resolved direction.
   **Correct by static trace.**
3. **All 14 real candidates on the fixed EURUSD H4 dataset reproduce Program 7's archived reference
   values exactly** (`displacement_points`, `atr_ratio`, `aggregate_body_ratio`, within floating-point
   tolerance) — extending Program 7 Phase 09's own 2-candidate spot-check to full 14-candidate
   coverage, independently, from Program 9's own certification perspective. **Correct by direct
   evidence.**
4. **`displacement.impulsive` is always true for every candidate that survives to be appended** —
   confirmed again in this phase (all 14), consistent with Phase 02's identical finding. This is
   architecturally guaranteed: the boolean formula for `impulsive` and the three hard-fail gates are
   built from the same underlying conditions, so a candidate can never be appended with
   `impulsive==false`, nor rejected while `impulsive==true`. **Correct by static trace and direct
   evidence.**
5. **`BuildDisplacement()`'s own hard-fail gates are called twice per real candidate, and the second
   call (inside `BuildCandidate()`) is, in practice, never the one that rejects a real candidate** —
   the first call (inside `EvaluateOriginImpulseCandidate()`, part of origin-search) already applies
   the identical gates to every candidate origin bar before one is ever selected, so by the time
   `BuildCandidate()` re-runs `BuildDisplacement()` on the winning bar, it necessarily already passed.
   Directly confirmed by testing: two scenarios engineered to fail displacement's own thresholds
   (missing required ATR input; an unreasonably high minimum-points threshold) both produced zero
   candidates, with the rejection counted entirely under `rejected_origin_count`, not
   `rejected_displacement_count` — meaning the *second* call's own dedicated rejection-reason
   attribution path was not exercised by either test. This mirrors the same recurring pattern found
   in Phase 03 (defensive/duplicate checks that are correct but practically unreachable via the
   normal pipeline). **Requires targeted validation** — not classified as an architecture concern or
   defect, since a genuine "second call fires and `BuildCandidate()` itself rejects" path was not
   ruled out for every possible configuration; it is possible under some
   `EvaluateBaseReconstructionCandidate()` branch (Phase 05 focused on
   `EvaluateOriginImpulseCandidate()`'s call site, which is a directly evidenced coverage gap
   worth closing in a later, more targeted pass rather than a proven-impossible path here).
6. **`require_atr_confirmation` and `minimum_displacement_points` genuinely control acceptance, and
   relaxing `require_atr_confirmation` genuinely restores candidate production from the same no-ATR
   input** — directly tested (scenarios 2-4).
7. REM-001 (Phase 01 liquidity-gating defect) — unaffected by displacement findings; still open.

No new confirmed defects were found. Finding #5 is the most notable new item — a coverage gap in
this phase's own testing (which call site actually fires the rejection) rather than a defect in the
production code itself.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DisplacementAssociation_Phase05.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DisplacementAssociation_Phase05.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal against real EURUSD H4 market data (2023.06.01-2023.09.01, no mocks).
Full output archived at
`docs/order-block-certification/evidence/Phase05_DisplacementAssociation_TestRun_Results.csv`.

**Final result: 22/22 assertions pass, 0 failures** (after one iteration correcting a test
assumption about which rejection counter fires — see finding #5 above; the underlying behavior
being tested, zero candidates produced, was correct on the first run).

| Scenario | Result |
|---|---|
| All 14 real candidates match Program 7's archived reference values exactly (points, ATR ratio, body ratio) | PASS |
| All 14 candidates have `displacement.impulsive==true` | PASS |
| `require_atr_confirmation=true` (default) + no ATR input supplied → zero candidates, all rejected via origin-search | PASS |
| `require_atr_confirmation=false` + no ATR input → candidates ARE produced | PASS |
| Artificially high `minimum_displacement_points` → zero candidates, all rejected via origin-search | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** full 14-candidate exact-value parity against Program 7's archive; universal
`impulsive==true`; the ATR-required hard-fail gate and its relaxation; the points-threshold
hard-fail gate.

**Static code-trace conclusions:** parameter/index correctness of the shared-function call;
direction-mapping totality; the two-call-sites structure and the second call's practical
unreachability (§2 finding #5's mechanism, though not every configuration was tested).

**Untested assumptions:** `FTSMeasureCandleDisplacement()` (FVG's sibling function) was not
exercised, out of scope; the shared library's own internal correctness is Program 7's certified
responsibility, not re-derived here; whether `EvaluateBaseReconstructionCandidate()` (the other
half of origin evaluation, for multi-bar bases) has its own independent displacement-rejection path
that behaves differently was not directly tested in this phase.

## 4. Updated remediation register

REM-001 carried forward **unchanged**. No new remediation entries — finding #5 is recorded as
"requires targeted validation" in this phase's own findings register, not a remediation item (it
identifies a coverage gap in testing, not a confirmed or latent production defect).

## 5. Phase 05 certification recommendation

**Recommend: Phase 05 ACCEPTED as COMPLETE.** No new confirmed defects. Order Block's displacement
consumption matches Program 7's authoritative definition exactly, confirmed by direct evidence
across all 14 real candidates in the fixed dataset (not just Program 7's own 2-candidate spot
check), and the qualification-threshold gating behaves correctly and predictably.

**Certification requirement met:** "Unit test passes" — 22/22 assertions pass on real market data,
permanent test file added.

**No production code was modified in this phase.**

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DisplacementAssociation_Phase05.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase05_DisplacementAssociation_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 06 (Internal/swing ownership separation audit). Per instruction,
stopping here.
