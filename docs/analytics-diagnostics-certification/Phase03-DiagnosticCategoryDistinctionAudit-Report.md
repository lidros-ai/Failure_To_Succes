# Program 22, Phase 03 — Diagnostic-Category Distinction Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. One design nuance recorded (Section 3).**

## Objective

Per `PGM-22-analytics-diagnostics.md` Phase 03: verify the five categories the project's Diagnostics
Philosophy requires — expected no-op, pending synchronization, degraded optional capability, safety
veto, actual failure — are distinguishable in output. Acceptance criterion: each category produces a
distinctly identifiable diagnostic record. Certification requirement: unit test passes.

Builds on Phase 01's structural finding that `CFTSAnalyticsSampleCollector::GetHealthState()` computes
these states cleanly, and on Phase 02's evidence that the registry layer's own reason-code vocabulary is
now complete.

## 1. Mechanism confirmed by full read

The five categories are not five parallel branches of one function; they are distributed, real,
structurally distinct signals produced by `CFTSAnalyticsOperationalCalculator::Calculate()`/
`CalculateCustom()` — the top-level operational classification any real caller consumes:

| Category | Mechanism | Trigger |
|---|---|---|
| Expected no-op | `result.result == FTS_ANALYTICS_RESULT_EMPTY_DATASET` | Zero samples in every enabled category |
| Pending synchronization | `result.result == FTS_ANALYTICS_RESULT_PARTIAL_DATA` | Data present in some but not all enabled categories |
| Safety veto | `result.result == FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING`, `result.capital_safety_veto_observed == true` | A Risk sample with `risk_veto_active=true`, or a Recovery sample with `capital_safety_veto=true`, within the window |
| Degraded optional / reconciliation-pending | Same result code, `result.reconciliation_observed == true` | A Recovery sample with `reconciliation_required=true` |
| Actual failure | Hard `return(false)` + populated `error_message` | `!m_initialized` (calculator) or `!collector.IsInitialized()` — a structurally different return path, never reachable from the four states above (all of which return `true`) |

## 2. Real-execution proof

New permanent test: `Tests/Unit/Analytics/FTS_Test_Analytics_DiagnosticCategoryDistinction_Phase03.mq5`.
Pure/computational — builds `CFTSAnalyticsSampleCollector` + `CFTSAnalyticsOperationalCalculator`
directly and feeds hand-built sample structs through the public API only; zero broker calls, zero trades.

Five scenarios, one per category:

- **Scenario A** — initialized collector, zero samples anywhere → `Calculate()` returns `true`,
  `result.result == EMPTY_DATASET`, `empty_dataset==true`, `partial_data==false`.
- **Scenario B** — one Execution sample added, Risk/Recovery left empty (all three enabled) →
  `result.result == PARTIAL_DATA`, `partial_data==true`.
- **Scenario C** — full data in all three categories, one Risk sample with `risk_veto_active=true` →
  `result.result == COMPLETED_WITH_WARNING`, `capital_safety_veto_observed==true`,
  `reconciliation_observed==false` (proving these two warning sub-causes are tracked independently).
- **Scenario D** — full data, one Recovery sample with `reconciliation_required=true` (and, per Section
  3, necessarily `capital_safety_veto=true`) → `result.result == COMPLETED_WITH_WARNING`,
  `reconciliation_observed==true`, `capital_safety_veto_observed==true`.
- **Scenario E** — `Calculate()` called against an uninitialized collector → returns `false`,
  `error_message` populated — the structurally distinct hard-failure path.

**Result: 33/33 assertions pass on real execution**
(`docs/analytics-diagnostics-certification/evidence/Phase03_DiagnosticCategoryDistinction_TestRun_Results.csv`).
No confirmed defect.

## 3. Design nuance recorded (not a defect)

While constructing Scenario D, `FTSValidateAnalyticsRecoverySample()` was found to reject any sample with
`reconciliation_required=true` unless `capital_safety_veto` is **also** `true`:

```
if(sample.reconciliation_required && !sample.capital_safety_veto)
   → "Analytics Recovery reconciliation lacks capital-safety veto."
```

This means, for Recovery data specifically, "needs reconciliation" and "capital safety is at risk" are
not independent categories — reconciliation is a validator-enforced strict refinement within the
safety-veto family, not a sixth separate bucket. Confirmed by real execution: Scenario D's sample
necessarily produces both `reconciliation_observed==true` and `capital_safety_veto_observed==true`
together, never one without the other. This is deliberate, sound domain design (a system state serious
enough to need broker-state reconciliation is, by definition, also serious enough to warrant a capital
safety veto) and does not weaken the "five distinct categories" acceptance criterion — the finer-grained
`reconciliation_observed` field still lets a caller distinguish "reconciliation-specific" warnings from
plain Risk-sample vetoes (Scenario C has `reconciliation_observed==false`; Scenario D has it `true`),
which is exactly the distinctness the certification requirement asks for.

## Next step

Phase 04: trade-reconstruction audit — verify a trade's full history (detected → validated →
rejected/approved → executed → closed/recovered) can be reconstructed from diagnostics alone, using a
scenario test.
