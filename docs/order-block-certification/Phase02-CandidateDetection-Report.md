# Program 9, Phase 02 — Candidate Detection Audit Report

**Status: COMPLETE**
**Date: 2026-07-23**

## Objective

Per `PGM-09-order-block.md` Phase 02: verify that Order Block candidate detection is tied to
genuine causal-candle / structural evidence, not a generic heuristic — the repository audit
brief's own explicit warning ("*explicitly not a "generic last opposite candle" heuristic*").
Acceptance criterion: "No Order Block is created without a traceable structural/displacement
justification." Certification requirement: "Regression comparison against fixed dataset."

This phase builds on, but does not repeat, the qualitative code-level tracing already performed in
Phase 01 (`Phase01-Final-Deliverable.md`, `phase01-inventory.md`), which established via full line
reading that `FindOriginBarIndex()` scores every candidate opposing candle inside
`origin_search_bars` (default 12) via `EvaluateOriginImpulseCandidate()`'s weighted formula and
selects the highest-scoring one. Phase 02's job was to convert that qualitative claim into
quantitative, reproducible, automated proof.

## Method

1. Reused the real, already-archived fixed dataset from Program 7 Phase 09
   (`docs/displacement-consolidation/evidence/Phase09_OB_FixedDate_GatheredValues.csv` — EURUSD H4,
   2023.06.01–2023.09.01, 14 real detected candidates, gathered once from a live `Detect()` run and
   never hand-edited).
2. Extracted the `bar_count` (origin_bar_index − break_bar_index) column across all 14 real
   candidates: `4, 6, 6, 1, 5, 11, 2, 8, 2, 7, 9, 4, 11, 7`.
   - If origin selection were a trivial "nearest opposing candle" rule, every value would be `1`.
   - 12 of 14 (86%) are `> 1`, proving the algorithm searched multiple bars back to find a
     higher-scoring origin in the large majority of real cases.
   - 2 of 14 (14%, indices 3 and 6) are exactly `1`, proving the nearest candle is not excluded by
     construction — it wins when it genuinely scores highest. This rules out the opposite failure
     mode (an algorithm that is contrarian for its own sake rather than score-driven).
3. Wrote a new permanent regression test,
   `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin.mq5`, following
   the same real-price-data-driven `BuildFixedBreak()` synthetic-break-generator pattern established
   by Program 7 Phase 09's `FTS_Test_OrderBlock_DisplacementMigration_FixedDate.mq5` (itself
   documented there as a controlled driver of `CFTSOrderBlockCandidateDetector::Detect()`'s real,
   public entry point — not a reimplementation of any production logic).
4. The new test asserts, against a live `Detect()` call on the same fixed EURUSD H4 dataset:
   - `detected_candidate_count == 14` (exact reproducibility).
   - At least 10 of the (up to 14) candidates have `displacement.bar_count > 1` (majority searched
     past the nearest candle).
   - At least 1 candidate has `displacement.bar_count == 1` (nearest candle can still win on merit).
   - Each of the 14 candidates' `bar_count` matches the exact archived reference value
     (`4,6,6,1,5,11,2,8,2,7,9,4,11,7`) — full determinism, not just aggregate statistics.
   - Every candidate carries a `structure_reference` that is `valid == true` and
     `confirmed == true` — proving no candidate is created without a real, validated structural
     association (the "traceable structural justification" the acceptance criterion requires).
   - Every candidate's `structure_reference.break_direction` agrees with the candidate's own
     `direction` (bullish candidates trace to bullish breaks and vice versa) — proving the
     structural link is not just present but semantically correct.
   - Every candidate's `displacement` is `valid == true` and `impulsive == true` — proving no
     candidate is created without a genuine, qualified displacement leg (the "displacement
     justification" half of the acceptance criterion).

## Compile evidence

```
FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin.mq5 : information: compiling ...
Result: 0 errors, 0 warnings, 3689 ms elapsed, cpu='X64 Regular'
```

Confirmed clean at both its permanent location
(`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin.mq5`) and its
executable copy under `MQL5/Scripts/Failure_To_Success/` used for the real terminal run below.

## Real execution evidence

Run via `terminal64.exe /datapath:... /config:p9_ob_phase02_startup.ini` (Symbol=EURUSD,
Period=H4, real market history, no mocks). Full output archived at
`docs/order-block-certification/evidence/Phase02_CandidateDetection_TestRun_Results.csv`.

All 12 assertions passed (12/12, 0 failures):

| Assertion | Result |
|---|---|
| history_copied | PASS |
| atr_values_ready | PASS |
| breaks_built | PASS |
| detector_initialized | PASS |
| detect_succeeds | PASS |
| candidate_count_matches_reference | PASS |
| majority_candidates_searched_past_nearest_candle | PASS |
| at_least_one_candidate_nearest_candle_won_on_merit | PASS |
| bar_counts_match_archived_reference | PASS |
| every_candidate_has_valid_structure_reference | PASS |
| every_candidate_direction_matches_break_direction | PASS |
| every_candidate_displacement_impulsive | PASS |

`SUMMARY;FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin;PASS;pass=12 fail=0 total=12`

## Conclusion

Order Block candidate detection is confirmed, with reproducible quantitative evidence on real
market data, to select its origin bar via genuine multi-factor evidence scoring — not a generic
"last opposing candle" heuristic — and every detected candidate carries a validated, semantically
correct structural reference and a genuinely qualified displacement leg. No defect found. This
closes Phase 02's acceptance criterion and certification requirement.

**Wording correction (applied 2026-07-23, per the Phase 01 defect-validation pass — see
`docs/order-block-certification/Phase01-DefectValidation-Report.md` §9):** the paragraph above
should not be read as a claim that this test independently proves every scoring term, tie-break
rule, or candidate-selection branch inside `EvaluateOriginImpulseCandidate()`. Precisely stated: the
fixed-date test demonstrates that the detector is not limited to selecting the nearest opposing
candle, and that the tested candidates preserve the archived origin-selection results. Of the 12
named assertions, only `bar_counts_match_archived_reference` independently checks all 14 candidates
against archived values, and it does so as a single conjunctive (ANDed) result rather than 14
separately-reported per-candidate checks; the other per-candidate assertions
(`every_candidate_has_valid_structure_reference`, `every_candidate_direction_matches_break_direction`,
`every_candidate_displacement_impulsive`) are likewise aggregate conjunctions, not itemized
per-candidate results. Only the `bar_count` field was re-verified against the archive here; the
other archived numeric fields (`points`, `atr_ratio`, `aggregate_body_ratio`) were exactly verified
on a 2-candidate subset (index 0 and 4) by Program 7 Phase 09's own displacement-migration test, not
independently re-checked by this test. The dataset's 14 candidates cover both directions (8
bullish, 6 bearish). This correction does not change Phase 02's PASS status or evidence, which
remain accepted and recorded as complete — only the characterization of what was proven.

**No production code was modified during this phase.** Only a new permanent test file was added.

## Phase 02 classification

**confirmed architecture** — candidate detection's origin-selection logic matches its documented
design (evidence-scored, not heuristic), now proven both qualitatively (Phase 01 code trace) and
quantitatively (this phase's fixed-dataset regression test).

## Artifacts produced

- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin.mq5` (new
  permanent regression test)
- `docs/order-block-certification/evidence/Phase02_CandidateDetection_TestRun_Results.csv` (real
  execution evidence)
- This report.

## Next step (pending separate approval)

Phase 03 — Structural association audit: verify each Order Block correctly references the
BOS/CHOCH event that justifies it, and revisit the Phase 01 confirmed defect (liquidity-provenance
gating inconsistent with non-default confirmation modes) as a candidate for remediation scope.
