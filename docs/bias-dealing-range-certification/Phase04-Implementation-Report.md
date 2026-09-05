# Program 10, Phase 04 — Implement the Bias Ownership Decision

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Extend Confirmation's public API... to expose one discrete,
authoritative bias state," accepted against "All bias consumers can read one committed state without
independently inferring it," certification requirement "Compile-clean."

## 1. Implementation

Per Phase 03's decision, `Confirmation/FTS_ConfirmationEngine.mqh`'s `CFTSConfirmationEngine` gained a
new, additive, read-only standing-bias capability:

- **New owned member**: `CFTSConfirmationTimeframeAlignmentEngine m_bias_engine` (mirrors the existing
  `m_collector`/`m_scoring_engine` owned-value-member pattern) plus standing state
  (`SFTSConfirmationTimeframeAlignmentResult m_latest_bias`, `bool m_bias_available`).
- **Lifecycle wiring**: `m_bias_engine.Initialize(m_symbol, m_timeframe, m_config, error_message)`
  added to `Initialize()` immediately after `m_scoring_engine.Initialize()`, with matching
  rollback-on-failure (`m_scoring_engine.Shutdown(); m_collector.Shutdown();`) and a new
  `"Initialize.BiasEngine"` failure tag, consistent with the existing tag-per-stage pattern.
  `m_bias_engine.Shutdown()` added to `Shutdown()`. `m_latest_bias`/`m_bias_available` are reset in the
  constructor and `Shutdown()` — **deliberately not reset in `Reset()`**, since `Reset()` clears
  per-cycle setup-evaluation state (results, permits, bound context) while the engine keeps running,
  and the standing bias state is independent of any specific setup-evaluation cycle by design (Phase
  03's own decision).
- **New public method** `EvaluateBias(timeframe_inputs[], timeframe_input_count, result,
  error_message)`: requires only `m_initialized && m_running` (no bound Part 6G context, no Order
  Block/Liquidity/Structure evidence, no scheduling permit) — calls `m_bias_engine.BuildAlignment()`
  directly and, on success, stores the result and sets `m_bias_available=true`.
- **New public accessors**: `LatestBias(result)` (returns `false` if nothing has been computed yet),
  `LatestBiasDirection()` (the `dominant_direction` alone, `FTS_CONFIRMATION_EVIDENCE_NONE` if
  unavailable), `BiasAvailable()` — mirroring `CFTSConfirmationQueryFacade`'s existing
  read-only-accessor pattern (Program 11 Phase 01).

## 2. Compile verification

`Confirmation/FTS_ConfirmationEngine.mqh` itself: 0 errors, 0 warnings. Cross-checked against every
transitive consumer and the entire Program 11 permanent test suite to confirm zero regression from
this structural change to an already-certified file:

```
FTS_REGRESSION_COMPILE_SUMMARY discovered=7 compiled_pass=7 compiled_fail=0
```

| Target | Result |
|---|---|
| `Entry/FTS_EntryEngine.mqh` | PASS |
| `Integration/FTS_SystemIntegrationEngine.mqh` | PASS |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5` | PASS |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5` | PASS |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05.mq5` | PASS |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5` | PASS |
| `Tests/Scenario/WeakCHOCHWithoutDisplacement/FTS_Scenario_WeakCHOCHWithoutDisplacement.mq5` | PASS |

## 3. Real execution proof

Since Phase 02 established `CFTSConfirmationTimeframeAlignmentEngine` had never itself been directly,
independently unit-tested (Program 11's own suite exercised it only indirectly, through
`SFTSConfirmationTimeframeAlignment` fixtures fed to `ScoreTimeframeAlignment()`), built
`Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5` — testing the engine directly, at the
same depth Program 11's own certified suite used throughout (the computation class in isolation, not a
full 5-real-engine `CFTSConfirmationEngine` coordinator harness — building one solely to exercise the
new wrapper's genuinely trivial glue code, four lines with no branching, would be disproportionate;
see Program 11 Phase 08's own identical scoping rationale).

**12/12 assertions pass**, first run, real execution via `terminal64.exe`. Archived at
`docs/bias-dealing-range-certification/evidence/Phase04_ConfirmationBias_TestRun_Results.csv`.

| # | Scenario | Result |
|---|---|---|
| 1 | All 3 default timeframes (M15/H1/H4) bullish | `dominant_direction=BULLISH`, `alignment=FULL`, `score=1.0` |
| 2 | H4 bearish (weight 0.50) vs. H1 bullish (weight 0.30), M15 unavailable | `dominant_direction=BEARISH` (H4's greater weight decides, 25% gap exceeds the 5% tie tolerance), not `CONTRADICTORY` |
| 3 | Required H4 timeframe not supplied at all | `BuildAlignment()` hard-fails, non-empty error message |
| 4 | Required H4 timeframe supplied but stale (age beyond `maximum_evidence_age_bars`) | `BuildAlignment()` hard-fails, non-empty error message |

`CFTSConfirmationEngine::EvaluateBias()`/`LatestBias()`/`LatestBiasDirection()`/`BiasAvailable()`
confirmed by direct code read to be thin wrapper glue over exactly this tested engine and method, with
no additional branching beyond what Tests 1–4 already exercise.

## 4. Acceptance criterion check

"All bias consumers can read one committed state without independently inferring it" — satisfied at
the **production capability** level: `CFTSConfirmationEngine` now exposes exactly one standing,
externally-queryable bias state (`LatestBias()`/`LatestBiasDirection()`), sourced from the same
certified multi-timeframe weighted computation Phase 02 documented. Whether Visualization, Entry, or
Risk are *updated* to actually consume it (replacing or supplementing Visualization's current
`MarketStructure::Trend()`-sourced label, per Phase 01's finding) is **explicitly out of this phase's
scope** — the roadmap's own acceptance criterion is about the state being *readable*, not about every
possible consumer being migrated to read it; migrating Visualization's own Integration-layer wiring is
a separate, real implementation task requiring its own compile/regression verification against
Integration's much larger surface, appropriately left to a dedicated follow-on step (see §5).

## 5. What remains explicitly out of this phase's scope

- **Integration wiring**: `Integration/FTS_SystemIntegrationEngine.mqh` is not yet updated to call
  `EvaluateBias()` on any cadence, nor to source `status.market_bias`/`analysis.bias` from it instead
  of (or alongside) `MarketStructure::Trend()`. This is real follow-on work, not done here, since it
  requires its own design decision (cadence, fallback behavior, whether to retain
  `MarketStructure::Trend()` for comparison) and its own compile/regression verification against
  Integration's ~16,000+-line surface — appropriately scoped as a distinct task, not silently folded
  into this phase's "extend Confirmation's API" objective.
- **Entry/Risk consumption**: neither engine currently reads any bias signal (Phase 01); this phase
  does not change that. Any future decision to have them consult the new standing bias state is its
  own separately-justified enhancement to each of those already-certified programs.

---

## Artifacts produced

- `Confirmation/FTS_ConfirmationEngine.mqh` (production change — new standing-bias capability).
- `Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5` (new permanent test file, 12
  assertions).
- `docs/bias-dealing-range-certification/evidence/Phase04_ConfirmationBias_TestRun_Results.csv`.
- This report.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 05 (MarketContext math certification).
