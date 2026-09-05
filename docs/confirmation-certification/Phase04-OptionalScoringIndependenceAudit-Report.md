# Program 11, Phase 04 — Optional-Scoring Independence Audit

**Status: COMPLETE (2026-07-25). No confirmed defect found; no remediation register entry opened.**

## Objective

Per `PGM-11-confirmation.md`: "Verify scoring components never influence gate pass/fail," accepted
against "Scoring code path is provably read-only with respect to gate results," with certification
requirement "Code-path trace + unit test."

## 1. Scope carried forward

Phase 02 found only one roadmap-named "optional scoring" element (displacement, a +0.05 bonus in
`ScoreOrderBlock()`) is actually implemented as such inside Confirmation. Phase 04 reads the
acceptance criterion broadly, as it must: every part of each component's score computation — not just
the one item matching the roadmap's literal "optional scoring" list — must be provably unable to
influence `accepted`/`contradictory`/`hard_veto` (and, after REM-P11-001, the score-independent veto
path those three flags now drive).

## 2. Method

**Code-path trace** (full re-read of all four `Score*()` methods, current post-REM-P11-001 state,
`Confirmation/FTS_ConfirmationEngine.mqh` 10,026–10,680): for each component, classified every field
read from its evidence struct into exactly one of two disjoint categories — *score-only* (feeds
`normalized_score`/`weighted_score` arithmetic) or *gate* (feeds `required`/`available`/`accepted`/
`contradictory`/`hard_veto`) — and confirmed no field appears in both categories, and no gate-category
field's value is ever derived from a score-only field or from `normalized_score`/`weighted_score`
themselves.

| Component | Gate fields | Score-only (bonus) fields |
|---|---|---|
| Structure | `structure_confirmed`, `range_bound`, `hard_veto`, `error_message` | `latest_break_type` (CHOCH/BOS tier), `close_confirmed`, `external_structure`, `penetration_distance`, `trend` (alignment-with-direction bonus) |
| Liquidity | `confirmed`, `contradictory` | `event_type` (GRAB/SWEEP/BREAKOUT tier), `structure_confirmed` (Liquidity's own field, distinct from Structure's), `penetration_distance`, `rejection_event`, `continuation_event` |
| Order Block | `terminal`, `targetable`, `accepted` (evidence's own, gates two early-return checks), `contradictory` | `score` (base), `untouched`, `scope`, `structure_confirmed`, `liquidity_confirmed`, `displacement_confirmed`, `mitigation_percent` |
| Timeframe Alignment | `alignment` (enum classification), `contradiction_count` | `alignment_score` |

**Real, direct-execution test** (matching the "engine-isolated fixture" pattern used throughout this
program): built `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5`.
For each of the 4 components: hold that component's gate fields fixed at a PASS state, run
`CFTSConfirmationScoringEngine::Evaluate()` twice — once with every bonus field at its minimum valid
value, once at maximum — and assert `accepted`/`contradictory`/`hard_veto`/`rejected`/
`confirmation_valid` are identical across both runs while `score` differs by a material amount (rules
out the bonus fields being silently unread). A final test (O) is a harness sanity check: with every
bonus field held at maximum, flip only a gate field (Liquidity's `contradictory`) and confirm the
decision *does* change — ruling out a vacuously-passing test (e.g. a silently-failing `Evaluate()`
leaving both runs at identical zero-valued `Reset()` state).

## 3. Test results (real execution via `terminal64.exe`, EURUSD H4)

**42/42 assertions pass**, first run. Archived at
`docs/confirmation-certification/evidence/Phase04_OptionalScoringIndependence_TestRun_Results.csv`.

| # | Component | Result |
|---|---|---|
| K | Structure | `accepted`/`contradictory`/`hard_veto`/`rejected`/`confirmation_valid` identical between minimum-bonus and maximum-bonus runs; score differs (both runs CONFIRMED). |
| L | Liquidity | Same pattern, confirmed identical gate outcome / differing score. |
| M | Order Block | Same pattern, confirmed identical gate outcome / differing score. |
| N | Timeframe Alignment | Same pattern, confirmed identical gate outcome / differing score. |
| O | Harness sanity check | With every bonus field held at maximum, flipping only Liquidity's `contradictory` gate field correctly flips the decision from CONFIRMED to REJECTED — proves K–N are not vacuously passing. |

## 4. Conclusion

**No confirmed defect.** For all four scoring components wired into `CFTSConfirmationScoringEngine`,
the score-computation code path and the gate-decision code path read entirely disjoint sets of evidence
fields — confirmed both by direct code trace and by real, direct execution. Optional/bonus scoring
(displacement confirmation, evidence-quality tiers, alignment strength, etc.) can move a component's
contribution to the aggregate score, but cannot itself cause a component to be `accepted`,
`contradictory`, or `hard_veto`-ed, nor can it override a gate decision already made from the
gate-category fields. This is the correct complement to Phase 03's finding: Phase 03 proved gate
decisions are (now, post REM-P11-001) score-independent in one direction (a failed gate isn't overruled
by a high score); Phase 04 proves the same separation holds in the other direction (a high score can't
be manufactured by inflating bonus fields into an `accepted`/non-`contradictory` state that gate fields
alone don't support).

---

## Artifacts produced

- This report.
- `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5` (new
  permanent test file, 42 assertions).
- `docs/confirmation-certification/evidence/Phase04_OptionalScoringIndependence_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 05 (reason-code completeness audit) requires fresh explicit user approval before starting, per
this engagement's standing methodology.
