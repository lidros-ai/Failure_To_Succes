# Program 7 — Displacement Model Consolidation

**Status: COMPLETE (2026-07-25) — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** All 9 phases complete (this
header was stale from an earlier mid-program state and is corrected here to match the phase table below
and `00-MASTER-ROADMAP.md`). Original Discovery Item D1 resolved into Discovery Item D7 (Unified
Displacement Measurement Architecture): NOT a "pick one engine's definition" consolidation, but a
measurement/qualification split, per the approved `docs/displacement-consolidation/architecture-design.md`.
Real `terminal64.exe` execution (not merely compiled) of the full permanent suite —
`FTS_Test_DisplacementMeasurement_HandComputed.mq5` (21/21), `FTS_Test_DisplacementMeasurement_
StudyRegression.mq5` (9/9), `FTS_Test_OrderBlock_DisplacementMigration_FixedDate.mq5` (22/22) — passes
**52/52 assertions, 0 failures**. See `docs/displacement-consolidation/evidence/Phase09_Certification_
Record.md` and its backing CSVs. Two documented, non-blocking scope caveats carried forward from Phase 09
(not defects): Order Block's confirmation-stage parity rests on a logical/construction argument rather
than a directly observed full-pipeline run, and FVG's wrapper-integration correctness is point-in-time
evidence rather than a permanently rerunnable test.

## Purpose

Resolve Finding 3 from the Phase 1 repository audit: displacement (candle-body/range impulse
qualification) is currently implemented independently in two engines, which can and will disagree on
whether the same price move qualifies, silently corrupting FVG/Order Block confluence.

**Revised 2026-07-23 (Discovery Item D7, superseding D1's original framing):** a real, executed
comparative study (see `docs/displacement-consolidation/evidence/`) proved the two implementations are
not miscalibrated versions of one shared idea — they measure genuinely different things (single-candle,
price-relative vs. multi-bar-leg, volatility-relative). The resolution is therefore **not** "pick one
engine's qualification logic and migrate the other onto it," but a measurement/qualification split: a
new shared, dependency-free measurement library: each engine keeps its own, legitimately different,
qualification logic unchanged.

## Architectural owner

**Measurement:** a new file, `Domain/FTS_DisplacementMeasurement.mqh` (Domain layer — stateless
calculation utility, not a new engine, not an extension of Market Structure). See
`docs/displacement-consolidation/architecture-design.md` for the full justification (Market Structure was
the original D1 candidate; once qualification stays split, there is no decision left for it to host —
only arithmetic, which belongs in the Domain layer alongside `FTSClampScore()`/`FTSNormalizePrice()`).
**Qualification:** unchanged — FVG (Program 8) and Order Block (Program 9) each keep sole authority over
their own thresholds and gate logic.

## Responsibilities

- Read and precisely compare `FairValueGap/FTS_FairValueGapEngine.mqh`'s `CalculateDisplacementMetrics()`/
  `ValidateDisplacementQuality()` against `OrderBlock/FTS_OrderBlockEngine.mqh`'s
  `FTSValidateOrderBlockDisplacement()`/`BuildDisplacement()`. **(Complete — Phase 01.)**
- Quantify the actual disagreement on real historical data before choosing a resolution path.
  **(Complete — Phase 02/03, see the comparative study.)**
- Design and build a shared, dependency-free displacement *measurement* library (ATR-relative, points,
  percent-of-price, body/range ratios, candle and leg statistics) that computes numbers only.
- Migrate FVG's and Order Block's internal calculation to source these numbers from the shared library,
  with **zero change** to either engine's own qualification thresholds, gate combinations, or resulting
  trading semantics.

## Out-of-scope responsibilities

- FVG's or Order Block's other lifecycle logic (creation, mitigation, invalidation) — Programs 8 and 9.
- FVG's or Order Block's own qualification thresholds/policy — those remain each engine's own authority,
  explicitly not merged or forced to converge by this program.
- Liquidity's sweep-model displacement reference (Program 6) — consumes this program's output once
  committed, does not duplicate its logic. Liquidity, Market Structure, and Confirmation may optionally
  become future consumers of the shared measurement library, but wiring them in is not this program's
  job.

## Dependencies

Program 5 (Market Structure — no longer the candidate owner under the revised architecture, but its own
committed pivots/breaks remain a logical neighbor), Program 6 (Liquidity — for downstream sweep-model
consistency), **Program 2 (Test Infrastructure) — certified prerequisite, Amendment 1; gate satisfied,
Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2
clarifies as sufficient for this program to begin. This program is therefore UNBLOCKED. (Program 2's
own RUNTIME_CERTIFIED status remains separately outstanding and does not block this program from
beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 8 (Fair Value Gap), Program 9 (Order Block) — both cannot be honestly certified until this
program lands, since both currently disagree with each other by construction (though after this program,
they will still legitimately disagree on *qualification* — only the *measurement* duplication is
resolved). Any future program wiring Liquidity/Market Structure/Confirmation onto the shared library.

## Upstream producers

None required by the shared measurement library itself (it operates on raw bars/point-size/ATR supplied
by its caller). Market Structure (Program 5) is not an upstream producer under the revised architecture.

## Expected production files

`Domain/FTS_DisplacementMeasurement.mqh` (new — the shared measurement library),
`FairValueGap/FTS_FairValueGapEngine.mqh`, `OrderBlock/FTS_OrderBlockEngine.mqh` (both: internal
calculation re-sourced from the shared library; public signatures and qualification logic unchanged).

## Expected test files

`Tests/Unit/Displacement/` (the shared measurement library against known values, including regression
against the comparative study's own real dataset), `Tests/Regression/DisplacementConsolidation/`
(before/after FVG and Order Block zone-identity diff on a fixed historical dataset — expected to show
**no** changes, since qualification logic is untouched).

## Expected certification outcome

No duplicated displacement *measurement* formula remains in the repository — both engines source their
raw numbers from one shared library. FVG's and Order Block's *qualification* verdicts are provably
**unchanged** from their pre-migration behavior (this is the acceptance bar, not convergence between the
two engines' verdicts, which is explicitly not a goal of this program).

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Read both existing implementations in full | Precisely document what each engine's displacement logic actually checks | Current source (both engines) | Side-by-side comparison document | None | Comparison covers every condition in both implementations | N/A (audit) | **COMPLETE** — see `docs/displacement-consolidation/progress.md` |
| 02 | Identify concrete divergence cases | Construct specific candle sequences where the two definitions would disagree | Phase 01 | A documented list of divergent test cases | Phase 01 | At least one real divergence case is confirmed (or the two are proven equivalent, which is itself a valid finding) | N/A (audit) | **COMPLETE** — real, constructible divergence confirmed (ATR-relative vs. percent-of-price normalization) |
| 03 | Bounded comparative study | Quantify real disagreement between both models on real historical data before choosing a resolution | Phase 02 | Reproducible dataset, exact formulas, disagreement matrix, statistical results | Phase 02 | Study executed for real (not simulated), covering the dimensions the user specified | Real, retained evidence (dataset + report) | **COMPLETE** — 97,644 bars, 9 symbol/timeframe pairs, 19.34% disagreement rate; see `docs/displacement-consolidation/evidence/` |
| 04 | Design the Displacement Measurement Framework | Produce the complete architecture (responsibilities, ownership, interfaces, metrics, migration plan) before writing any production code | Phase 03; Discovery Item D7 | Architecture design document | Phase 03 | Design separates measurement from qualification; reuses `ENUM_FTS_DIRECTION` rather than duplicating a type; approved by the user before implementation | Design document reviewed | **COMPLETE, AWAITING APPROVAL** — see `docs/displacement-consolidation/architecture-design.md`. No code written. |
| 05 | Build the shared measurement library | Implement `Domain/FTS_DisplacementMeasurement.mqh` per the approved design | Phase 04 approval | New file, unit-tested against known values and the comparative study's own dataset | Phase 04 approval | Library reproduces the comparative study's real numbers exactly; compiles clean | Compile-clean; unit tests pass | **COMPLETE — RUNTIME-VERIFIED, not just compiled.** 21/21 hand-computed assertions pass; 9/9 study-regression assertions pass, reproducing the real study's exact recorded values. See `docs/displacement-consolidation/progress.md` |
| 06 | Migrate FVG's internal calculation | Re-source `CalculateDisplacementMetrics()`'s internals from the shared library; qualification logic and public signature unchanged | Phase 05 | Updated `FairValueGap/FTS_FairValueGapEngine.mqh` | Phase 05 | FVG's committed-zone output is regression-identical before/after | Compile-clean; regression test passes | **COMPLETE — 0 errors/0 warnings; real before/after `WarmUp()` snapshot on EURUSD H4, 2000 bars: 328/328 zones, byte-identical CSV, MD5 match. See `docs/displacement-consolidation/progress.md` Phase 06.** |
| 07 | Migrate Order Block's internal calculation | Re-source `BuildDisplacement()`'s internals from the shared library; qualification logic and public signature unchanged | Phase 05 | Updated `OrderBlock/FTS_OrderBlockEngine.mqh` | Phase 05 | Order Block's committed-block output is regression-identical before/after | Compile-clean; regression test passes | **COMPLETE.** D8 resolved and reconciled; migration reapplied against the current authoritative file. Candidate-level parity harness (72 candidates, 9 symbol/timeframe pairs): **72/72 exact match, zero mismatches** (byte-identical detail CSV). FVG confirmed unaffected (static file-diff proof + documented runtime caveat). All compile units 0/0; root EA diagnostics byte-identical to the reconciled D8 baseline. Full evidence in `docs/displacement-consolidation/evidence/`. Scope note: confirmation-stage parity (final committed count/events/snapshots) argued by construction, not separately runtime-tested — see `Phase07_OB_Parity_Report.md`. |
| 08 | Regression comparison | Run both engines against a fixed historical dataset before and after migration; explain every changed identity (expected: none) | Phases 06-07 | Regression diff report | Phases 06-07 | Zero unexplained changes; any change is investigated and either justified or reverted | Documented regression report | **COMPLETE.** FVG: 328/328 zones byte-identical. Order Block: 72/72 candidates byte-identical across 9 symbol/timeframe pairs. Zero unexplained changes; the one non-zero artifact found anywhere (a later FVG sanity re-check drifting with real elapsed market time) is explained as a pre-existing design property, not a regression. Full report: `docs/displacement-consolidation/evidence/Phase08_Regression_Comparison_Report.md` |
| 09 | Test coverage + Certification | Write the full test suite; final compile + full test-suite run; sign off | Program 2's harness; Phases 01-08 | Passing test suite; certification record | Phase 08 | 0 errors, 0 warnings; all tests pass; regression report reviewed | MetaEditor CLI compile log + test run output + regression report | **COMPLETE.** New permanent, fixed-date Order Block regression test written (22/22 assertions). Full suite freshly executed: 52/52 assertions pass (21 HandComputed + 9 StudyRegression + 22 new Order Block test). All compile units 0/0; root EA unchanged from D8 baseline. FVG's asymmetric coverage documented as a structural limitation, not an oversight. Full record: `docs/displacement-consolidation/evidence/Phase09_Certification_Record.md` |

**Original Discovery Item D1 (Amendment 1) is superseded by Discovery Item D7 (Amendment 4)** — see
`00-MASTER-ROADMAP.md`, "Formally Tracked Discovery Items." D1's entry is preserved for historical record
(it correctly identified the ownership question), but D7 is now the operative, actionable item: the
resolution is a measurement/qualification architectural split, not a single "pick one owner" decision.
D7 blocks this program's own Phases 05-09 until the architecture (Phase 04's design document) is
approved, and transitively blocks Programs 8, 9, and everything downstream of them on the critical path
(11 onward) until resolved — the same blocking scope D1 already established, carried forward.
