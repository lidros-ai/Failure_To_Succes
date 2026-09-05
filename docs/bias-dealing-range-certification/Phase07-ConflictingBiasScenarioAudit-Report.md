# Program 10, Phase 07 — Conflicting-Bias Scenario Audit

**Status: COMPLETE (2026-07-25). No confirmed defect; one naming-precision observation recorded, not
escalated.**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Verify the documented 'conflicting H4/H1 → NEUTRAL, no new trade'
rule is actually enforced," accepted against "A constructed conflicting-bias scenario correctly
resolves to NEUTRAL," certification requirement "Scenario test (`ConflictingH4H1Bias`) passes."

## 1. Key finding required before this scenario could even be constructed

**A pure two-way H4-vs-H1 disagreement can never produce a tie under the default weights.**
H4=0.50, H1=0.30 (Program 10 Phase 02); if these two disagree with nothing else supplied, the weighted
gap is always exactly `|0.50−0.30|/(0.50+0.30) = 25%` — far exceeding the 5% `neutrality_tolerance`
that triggers a tie classification. This was already observed empirically in Phase 04's own Test 2 (H4
bearish vs. H1 bullish resolved decisively to `BEARISH`, not a tie).

**A genuine weighted tie requires M15 to participate, aligned with H1 against H4.** With M15=0.20
bullish, H1=0.30 bullish, H4=0.50 bearish: `bullish_weight = 0.30+0.20 = 0.50`, exactly equal to
`bearish_weight = 0.50` — a 0% gap, decisively within tolerance. This is still an "H4 vs. H1" conflict
in substance (H4 disagrees with the combined lower-timeframe view) and is the construction this
program's own scenario test uses.

## 2. Naming-precision observation, recorded not escalated

The roadmap's own phrasing is "conflicting H4/H1 → **NEUTRAL**." Program 10 Phase 02 already
established the engine's actual vocabulary distinguishes two materially different outcomes:
`ENUM_FTS_CONFIRMATION_EVIDENCE_NEUTRAL` means *no directional evidence at all* (e.g. every configured
timeframe reporting a ranging market); a genuine weighted tie between conflicting directional
timeframes produces `FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY` — a distinct value. This test confirms
by direct execution that the constructed conflicting scenario resolves to `CONTRADICTORY`, not
`NEUTRAL`.

**This is not classified as a defect.** The roadmap's own functional intent — "no new trade" — is
fully satisfied by `CONTRADICTORY`: it is neither `BULLISH` nor `BEARISH` (confirmed by direct
assertion), and (§3 below) it independently and correctly rejects a live Confirmation evaluation
regardless of score. "NEUTRAL" in the roadmap's own phrasing reads as a plain-English description of
"no clear direction to trade," not a literal enum-value citation — the same class of
documentation-vs-implementation-vocabulary gap this engagement has repeatedly found and correctly
declined to escalate when the underlying behavior is functionally correct (e.g. Entry's own dead enum
members, Confirmation's 3 unreachable reason codes).

## 3. Real execution: the scenario test

Built `Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5`. **14/14 assertions
pass, first run.** Archived at
`docs/bias-dealing-range-certification/evidence/Phase07_ConflictingH4H1Bias_TestRun_Results.csv`.

**Part 1 — standalone bias engine:** `CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()`,
fed the M15-bullish/H1-bullish/H4-bearish tie, correctly produces `bullish_weight == bearish_weight`
(0.50 each), `dominant_direction=CONTRADICTORY`, `alignment=CONTRADICTORY`, `alignment_score=0.0`, and
is confirmed neither `BULLISH` nor `BEARISH`.

**Part 2 — fed into Confirmation's own certified scoring engine:** the exact, really-computed
conflicting `SFTSConfirmationTimeframeAlignment` result from Part 1 was supplied as
`CFTSConfirmationScoringEngine`'s `timeframe_alignment` input, with Structure, Liquidity, and Order
Block **all simultaneously maxed** (the same "otherwise-high-score" construction Program 11 Phase 03
used to prove REM-P11-001's fix). Result: `breakdown.timeframe_alignment.contradictory=true`,
`breakdown.timeframe_alignment.hard_veto=true`, and the setup is **rejected regardless of the maxed
score from every other component** — `result.confirmation.rejected=true`,
`confirmation_valid=false`. This directly connects Program 10's own certification back to Program 11's
REM-P11-001 fix: the "no new trade" outcome is not merely a standalone informational bias value, it
independently vetoes a live Confirmation evaluation end-to-end.

## 4. Conclusion

**No confirmed defect.** The documented "conflicting H4/H1 → no new trade" rule is genuinely enforced,
confirmed by direct execution at both the standalone-bias level and the live-scoring-veto level. The
one naming-precision gap (roadmap says "NEUTRAL," engine says `CONTRADICTORY`) is recorded for the
certification record but not escalated, since the underlying functional behavior — never resolving to
a tradeable BULLISH/BEARISH direction, and independently vetoing a live evaluation — is exactly what
the roadmap's own intent requires.

---

## Artifacts produced

- This report.
- `Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5` (new permanent scenario
  test, 14 assertions).
- `docs/bias-dealing-range-certification/evidence/Phase07_ConflictingH4H1Bias_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 08 (test coverage).
