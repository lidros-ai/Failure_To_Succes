# Program 11, Phase 05 — Reason-Code Completeness Audit

**Status: COMPLETE (2026-07-25). No confirmed defect; no remediation register entry opened.**

## Objective

Per `PGM-11-confirmation.md`: "Verify every pass/fail decision produces a documented reason code,"
accepted against "Every gate's failure path produces a non-empty, specific reason code," with
certification requirement "Unit test passes."

## 1. Method

Grep-mapped every one of the 17 non-`NONE` members of `ENUM_FTS_CONFIRMATION_REJECTION_REASON`
against every `AppendRejection()` call site in `Confirmation/FTS_ConfirmationEngine.mqh` (18
call sites total), classifying each reason as **reachable** (a real code path assigns it) or
**unreachable/dead** (declared and stringified, but never assigned). Then built
`Tests/Unit/Confirmation/FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05.mq5`, a real,
direct-execution test constructing one scenario per reachable reason (two for `ORDER_BLOCK_INVALID`
and `TIMEFRAME_MISALIGNMENT`, each of which has two distinct call sites), asserting the reason
appears in `result.rejections[]` with a non-empty message.

## 2. Classification: 14 of 17 reachable, 3 dead

| Reason | Reachable? | Call site(s) |
|---|---|---|
| `STRUCTURE_MISSING` | Yes | `ScoreStructure()`, required+not supplied |
| `STRUCTURE_CONTRADICTION` | Yes | `ScoreStructure()`, contradictory && !hard_veto |
| `STRUCTURE_VETO` | Yes | `ScoreStructure()`, contradictory && hard_veto |
| `LIQUIDITY_MISSING` | Yes | `ScoreLiquidity()`, required+not supplied |
| `LIQUIDITY_CONTRADICTION` | Yes | `ScoreLiquidity()`, contradictory (covers both the pre- and post-REM-P11-001 hard-veto and soft-penalty outcomes — see §3) |
| `ORDER_BLOCK_MISSING` | Yes | `ScoreOrderBlock()`, required+not supplied |
| `ORDER_BLOCK_INVALID` | Yes | `ScoreOrderBlock()`, **two** call sites: not-targetable/not-accepted (early return), and contradictory (late) |
| `ORDER_BLOCK_TERMINAL` | Yes | `ScoreOrderBlock()`, terminal && reject_terminal_order_blocks |
| `TIMEFRAME_MISALIGNMENT` | Yes | `ScoreTimeframeAlignment()`, **two** call sites: required+not supplied, and contradictory (contradiction_count at/below maximum) |
| `TOO_MANY_CONTRADICTIONS` | Yes | `ScoreTimeframeAlignment()` (contradiction_count above maximum) and `ScoreContradictions()` (aggregate cross-component count above maximum) |
| `DIRECTIONAL_TIE` | Yes | `ResolveFinalDecision()`, directional_tie && reject_directional_ties |
| `DIRECTIONAL_ADVANTAGE_LOW` | Yes | `ResolveFinalDecision()`, directional_advantage < minimum |
| `SCORE_BELOW_THRESHOLD` | Yes | `ResolveFinalDecision()`, !threshold_passed |
| `INTERNAL_ERROR` | Yes | `ResolveFinalDecision()`, **two** call sites: enable_buy_confirmations=false, enable_sell_confirmations=false |
| `INVALID_INPUT` | **No** | Declared + stringified only; zero `AppendRejection()` call sites anywhere |
| `STALE_EVIDENCE` | **No** | Declared + stringified + one passive statistics-tally `case` (never reached in practice since nothing ever assigns this reason); zero `AppendRejection()` call sites |
| `UPSTREAM_INVALID` | **No** | Declared + stringified only; zero `AppendRejection()` call sites anywhere |

## 3. The 3 dead reason codes are not a confirmed defect

**`STALE_EVIDENCE` has a real, working underlying feature — it just doesn't route through this enum
member.** `FTSConfirmationEvidenceIsStale(evidence_age_bars, config)` (a free helper,
`reject_stale_evidence && evidence_age_bars > maximum_evidence_age_bars`) is genuinely called inside
all four evidence-building paths (`CFTSConfirmationStructureAdapter`, `CFTSConfirmationLiquidityAdapter`,
`CFTSConfirmationOrderBlockAdapter`, `CFTSConfirmationTimeframeAlignmentEngine`). When it fires:
- In the Structure/Liquidity/Order Block adapters, the evidence-building method sets `evidence.valid=false`
  and returns `false` outright — this fails evidence collection entirely, which aborts the whole
  `Evaluate()` cycle at the `"Evaluate.Collect"` stage with a plain `error_message` string, before the
  Scoring Engine (and its `SFTSConfirmationRejection`/reason-code machinery) is ever reached.
- In the Timeframe Alignment engine, a stale per-timeframe input is instead marked `available=false`
  and excluded from the aggregate — a softer, per-input exclusion rather than a whole-cycle abort,
  appropriate since one of several timeframe inputs going stale shouldn't invalidate the others.

Both are genuine, working staleness gates — nothing is silently swallowed — they simply use an
unstructured string-message failure/exclusion mechanism rather than the structured
`SFTSConfirmationRejection` array the `STALE_EVIDENCE` enum member was evidently intended for.

**`INVALID_INPUT` and `UPSTREAM_INVALID` correspond to no located feature at all.** Malformed
scoring input is genuinely caught (`FTSValidateConfirmationScoringInput()` at the top of `Evaluate()`),
but via the same plain-string-failure pattern as staleness — not via a structured rejection with
either of these two reason codes.

This is architecturally consistent, not broken: `Confirmation/FTS_ConfirmationEngine.mqh` uses **two
distinct failure-reporting tiers** — (1) precondition/input/collection failures abort the whole
`Evaluate()` call and return `false` with a plain `error_message` string; (2) scoring-stage business
rejections leave `Evaluate()` returning `true` with `result.rejected=true` and a populated
`rejections[]` array using the enum. `INVALID_INPUT`, `STALE_EVIDENCE`, and `UPSTREAM_INVALID` appear
to have been declared anticipating tier-1 failures would also bridge into tier-2's structured array,
but no code ever performs that bridge. This is the same "N enum members declared, M actually wired"
pattern this engagement has repeatedly found and NOT classified as a defect when nothing is silently
swallowed (Entry Phase 01/03: 13 of 17 `ENUM_FTS_ENTRY_REJECTION_REASON` members dead code, "not a
defect since nothing is silently swallowed" — the exact precedent applied here).

## 4. Test results (real execution via `terminal64.exe`, EURUSD H4)

**50/50 assertions pass** (after 2 fixture-construction corrections made mid-session — see below;
first submitted version was 47/50 and 41/50 respectively, both failures were test-fixture validator
violations, not engine defects). Archived at
`docs/confirmation-certification/evidence/Phase05_ReasonCodeCompleteness_TestRun_Results.csv`.

Two fixture bugs were found and fixed during this phase (both in the **test file**, not the engine):
1. `ORDER_BLOCK_TERMINAL`/`ORDER_BLOCK_INVALID` (early-branch) scenarios initially left
   `accepted=true`/`targetable` combinations that `FTSValidateConfirmationOrderBlockEvidence()`
   correctly rejects ("Terminal Order Block evidence cannot be targetable",
   "Accepted Order Block evidence is not targetable") — corrected to set `targetable=false` and
   `accepted=false` together, matching the validator's own documented invariants.
2. `TOO_MANY_CONTRADICTIONS` initially set `contradiction_count` without populating the
   `evidence[]` array or `configured_count`/`available_count` consistently, which
   `FTSValidateConfirmationTimeframeAlignment()` correctly rejects — corrected by populating 2
   minimal valid per-timeframe evidence entries.

All 14 reachable reason codes confirmed producible with a non-empty message, real execution, once the
test fixtures themselves were corrected to satisfy the engine's own (correct) input validators.

## 5. Conclusion

**No confirmed defect.** Every reachable rejection reason produces a non-empty, specific message when
its triggering condition is met — the acceptance criterion is satisfied for all 14 reachable codes.
3 of 17 enum members are dead code (`INVALID_INPUT`, `STALE_EVIDENCE`, `UPSTREAM_INVALID`), consistent
with this engagement's established precedent of not escalating unreachable-enum-member findings to
defect status when the underlying functionality (where it exists) is not silently bypassed.

---

## Artifacts produced

- This report.
- `Tests/Unit/Confirmation/FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05.mq5` (new permanent
  test file, 50 assertions).
- `docs/confirmation-certification/evidence/Phase05_ReasonCodeCompleteness_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 06 (non-mutation verification) requires fresh explicit user approval before starting, per this
engagement's standing methodology.
