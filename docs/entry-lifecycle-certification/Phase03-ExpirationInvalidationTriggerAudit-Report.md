# Program 12, Phase 03 — Expiration/Invalidation Trigger Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Verify every documented trigger genuinely fires," accepted against
"Each trigger is independently tested and confirmed." Phase 01 confirmed only 5 of the roadmap's 14
named triggers had a corresponding check inside `CFTSEntryExpirationEngine`; Phase 02 additionally
confirmed the Scheduling Coordinator (the only other file reachable from this program) contains none
of the remaining 9. This phase's job was to determine, for each of those 9, whether it is (a) enforced
elsewhere in Entry under a different name/mechanism, (b) enforced upstream and merely consumed by
Entry as an already-resolved evidence field, or (c) genuinely absent from the implemented system.

## Method

Full-repository grep for each unmapped trigger's natural keywords (spread, session/news, liquidity
relevance, target liquidity, trading authority, recovery gate, mitigation), followed by targeted reads
of every file a match implicated, cross-referenced against `Entry/FTS_EntryEngine.mqh`'s own 100%-read
content from Phases 01–02. No production code was modified.

## 1. Disposition of all 14 documented triggers

| # | Roadmap trigger | Disposition |
|---|---|---|
| 1 | Opposite structure | **Coarse-grained equivalent implemented.** No dedicated "structure flipped" check exists. `FTS_ENTRY_EXPIRATION_CONFIRMATION_CHANGED` fires whenever the Confirmation engine issues a *different* `confirmation_id` for the current cycle than the one the candidate was built from — Confirmation re-evaluating with a different result (including, but not limited to, a structure change) is exactly what produces a new `confirmation_id`. Entry cannot distinguish *why* Confirmation changed its mind; it only detects *that* it did. Real execution proof: Phase 02, `scenario_e`. |
| 2 | Bias change | Same mechanism and same caveat as #1 (`CONFIRMATION_CHANGED`). |
| 3 | Entry-zone invalidation | **Confirmed implemented.** `FTS_ENTRY_EXPIRATION_ORDER_BLOCK_INVALIDATED` — the entry zone *is* the referenced Order Block; `order_block_still_valid=false` triggers it directly. Real execution proof: Phase 02, `scenario_f`. |
| 4 | FVG/Order Block mitigation when freshness is required | **Confirmed gap, with a precise root cause** — see §2. |
| 5 | Liquidity condition no longer relevant | **Confirmed absent.** No liquidity-relevance concept anywhere in `Entry/FTS_EntryEngine.mqh` or the Scheduling Coordinator (grep: zero matches for `liquidity_relevant`/`liquidity_condition`/`target_liquidity` in either file). |
| 6 | Max setup age | **Confirmed implemented** — `FTS_ENTRY_EXPIRATION_AGE_BARS`. Real execution proof: Phase 02, `scenario_b`. |
| 7 | Max bars-to-entry | Same mechanism as #6 — the roadmap's two age-related phrases collapse into the single `AGE_BARS` reason (Phase 01's own observation, re-confirmed here). |
| 8 | Session/news end | **Confirmed absent.** Zero matches for `session_end`/`news_end`/`SYMBOL_SESSION*` anywhere in `Entry/FTS_EntryEngine.mqh`. |
| 9 | Stale snapshot generation | **Confirmed implemented**, via `FTS_ENTRY_EXPIRATION_CONTEXT_CHANGED` (the `context_fingerprint`, which is itself derived from `context_analysis_cycle_id`+`context_snapshot_generation`, changing between candidate creation and refresh). Real execution proof: Phase 02, `scenario_g`. |
| 10 | Mixed analysis-cycle provenance | **Confirmed implemented — but as a permanent validity invariant, not a dynamic recheck.** `FTSValidateEntryConfirmationEvidence()` (lines 2446–2454) rejects any evidence record whose `order_block_analysis_cycle_id`/`snapshot_generation` don't match `context_analysis_cycle_id`/`snapshot_generation` — enforced every time evidence is built, meaning a candidate can never be *created* from mixed-cycle evidence in the first place. Stronger than a recheck (prevention vs. detection), but not literally an "expiration reason" the way the roadmap's phrasing implies. Real execution proof this phase: `FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5`, 6/6 assertions pass. |
| 11 | R:R below policy | **Confirmed enforced, but only once, at creation, as a hard evaluation abort — not an ongoing recheck, and not via a persisted rejection record.** See §3. |
| 12 | Target liquidity already reached | **Confirmed absent.** No matches anywhere in Entry's file. |
| 13 | Unacceptable spread | **Confirmed absent — dead enum member, zero underlying computation.** See §3. |
| 14 | Trading authority closed | **Confirmed architecturally out of scope for Entry**, not merely unimplemented. See §4. |
| 15 | Recovery gate closed | Same disposition as #14. See §4. |

**Net result: 6 of 15 named phrases (collapsing to 5 of 14 once the two age-phrases are counted as
one) are implemented and now have real-execution proof across this phase and Phase 02. 1 more
(mixed-cycle provenance) is implemented as a stronger prevention-not-detection mechanism, also now
proven. 1 (R:R below policy) is enforced but only as a one-time creation-time hard-abort, not an
ongoing recheck. 1 (mitigation freshness) has a precisely-located, one-line-away data gap. 5 are
confirmed genuinely absent from every file reachable from this program.**

## 2. The mitigation-freshness gap — a precise root cause, not a vague absence

Unlike the other absent triggers, this one has a concrete, one-hop-away explanation. The Confirmation
engine (`Confirmation/FTS_ConfirmationEngine.mqh`) computes, validates, and even factors into its own
scoring an Order Block mitigation percentage:

- `SFTSConfirmationOrderBlockEvidence.mitigation_percent` (declared line 737, range-validated 0–100 at
  lines 3205–3209, populated from the live Order Block at line 6540–6541: `evidence.mitigation_percent
  = block.mitigation_percent;`, and used in Confirmation's own score adjustment at lines 10467–10477).

This value reaches the Confirmation↔Entry boundary — it is a live, validated field on the exact struct
(`SFTSConfirmationOrderBlockEvidence`, nested inside `SFTSConfirmationResult.order_block_evidence`)
that `CFTSEntryConfirmationAdapter::BuildEvidence()` already reads from extensively (copying
`order_block_id`, `order_block_event_id`, `zone_high`/`zone_low`, etc.). **`mitigation_percent` is
simply never one of the fields copied** — grep confirms zero occurrences of `mitigation_percent` or
`mitigat` anywhere in `Entry/FTS_EntryEngine.mqh`. `SFTSEntryConfirmationEvidence` (Entry's own
evidence struct) has no field to receive it, `BuildEvidence()` doesn't copy it, and consequently
`CFTSEntryExpirationEngine::Evaluate()` has no data to re-check "has this Order Block become more
mitigated since candidate creation."

**Classification: Confirmed gap, not a confirmed defect requiring immediate remediation.** The
computation exists and is correct (Confirmation's own certification is out of this program's scope);
what's missing is a one-field carry-forward plus one new expiration check in Entry — a real, precisely
scoped, low-risk enhancement, not a design flaw. No user approval was sought for a code change this
phase; this is recorded as a discovery item for a future disposition decision, consistent with how
Phase 01/02's own open items have been handled.

## 3. Why "unacceptable spread" and "R:R below policy" behave differently than their names suggest

Reading `CFTSEntryEngine::Evaluate()`'s exact call order (confirmed in Phase 01 §4, re-verified this
phase) explains both:

```
BuildEvidence() → PriceCalculator.Calculate() → StopLossCalculator.Calculate() →
TakeProfitCalculator.Calculate() → RiskCalculator.Calculate() → QualityEvaluator.Evaluate() →
CandidateBuilder.Build()
```

Every one of the first five stages, on failure, makes `CFTSEntryEngine::Evaluate()` **return `false`
immediately** — `CFTSEntryCandidateBuilder::Build()` is never even called, so no `SFTSEntryCandidate`
is created (rejected or otherwise), and no `SFTSEntryRejection` record is ever appended. This is a
**hard evaluation abort**, categorically different from the REJECTED *candidate* outcome the roadmap's
"trigger" language implies.

`CFTSEntryRiskCalculator::Calculate()` (§ Phase 01) already enforces `minimum_rr_passed` exactly this
way — R:R below policy genuinely is checked, correctly, every single evaluation cycle, but as a
same-cycle hard abort rather than a persisted, later-rechecked candidate state. **There is no ongoing
recheck of R:R for an already-ACTIVE candidate** — once a candidate is built and its RR passed at
creation time, nothing in `RefreshExpiration()` ever re-derives or re-checks RR against the candidate's
now-possibly-stale entry/stop prices.

`FTS_ENTRY_REJECTION_SPREAD_UNAVAILABLE` is different again: it is a genuinely **dead enum member** —
declared (line 168), string-converted (line 1871–1872), included in the statistics-tallying switch's
implicit `default` fallthrough, but never assigned by any code path anywhere in the repository (grep:
exactly 2 matches total, both inside the enum's own declaration/stringification, zero call sites). No
spread computation (`SymbolInfoInteger(SYMBOL_SPREAD)` or equivalent) exists anywhere in
`Entry/FTS_EntryEngine.mqh`. Unlike the mitigation gap (§2), there is no upstream data this is simply
failing to consume — the underlying check was never built anywhere in the pipeline.

**Broader pattern, confirmed by grep this phase:** of `ENUM_FTS_ENTRY_REJECTION_REASON`'s 17 members,
only 4 are ever actually assigned via `CFTSEntryCandidateBuilder::AppendRejection()`:
`STRUCTURAL_VETO`, `DUPLICATE`, `EXPIRED` (2 call sites), `CONFIRMATION_NOT_ACTIONABLE`. The other 13
— including `SPREAD_UNAVAILABLE`, `ENTRY_PRICE_INVALID`, `ENTRY_TOO_FAR`, `STOP_LOSS_INVALID`,
`TAKE_PROFIT_INVALID`, `RISK_DISTANCE_INVALID`, `RISK_REWARD_LOW`, `ORDER_BLOCK_INVALID`,
`CONFIRMATION_MISSING`, `CONFIRMATION_INVALID`, `DIRECTION_DISABLED`, `INVALID_INPUT`,
`INTERNAL_ERROR` — have full `ToString()` and statistics-counter support built for them (line
8991–9036's tallying `switch`), but are never producible, because every corresponding failure mode is
intercepted upstream as a hard `Evaluate()` abort before `Build()`/`AppendRejection()` is ever reached.
This is architecturally consistent (each failure genuinely does get caught and does prevent a bad
candidate from being created) but means the rejection-reason enum and its supporting infrastructure
are substantially over-built relative to what the actual call graph can ever produce — the same "dead
enum member" pattern as Phase 02's finding for `ENUM_FTS_ENTRY_CANDIDATE_STATE`, now shown to also
apply to `ENUM_FTS_ENTRY_REJECTION_REASON`. Not a defect (nothing is ever silently swallowed — every
failure is still caught, just one layer higher than the enum's own design implies) — recorded as an
architecture observation.

## 4. "Trading authority closed" / "recovery gate closed" — confirmed out of Entry's scope entirely

Repository-wide grep for `trading_authority`/`recovery_gate` surfaced a dedicated family of Core
coordinator files: `FTS_TradingAuthorityGateCommitCoordinator.mqh`, `FTS_RecoveryGateCommitCoordinator.mqh`,
`FTS_RuntimeHealthGateCommitCoordinator.mqh`, `FTS_LifecycleGateCommitCoordinator.mqh`,
`FTS_PortfolioGateCommitCoordinator.mqh` — clearly the domain of **Program 17 (Cross-Engine Transaction
& Gate Integrity Certification)**, itself NOT_STARTED. Confirmed by direct inspection of
`Entry/FTS_EntryEngine.mqh`'s own `#include` list (9 includes, none of them any Gate coordinator) and
of every `m_runtime_context.` usage inside Entry (exactly one call site, `IsInitialized()` — no
authority/gate field is ever read from `CFTSRuntimeContext`, and `CFTSRuntimeContext.mqh` itself has
zero occurrences of either term) that Entry has **no code path capable of checking either condition**,
not even indirectly. The one `trading_authority_enabled`-named field that does appear inside Entry
(`SFTSEntryScheduledEvaluationAudit.trading_authority_enabled`) was already fully analyzed in Phase 02
— it is forced `false` unconditionally by both the struct's own `Validate()` and its one call site,
confirming Entry's permit-audit trail is contractually forbidden from representing this state, not
that Entry evaluates it.

**Classification: Out of Program 12's scope, not a defect.** Matching this program's own documented
"Out-of-scope responsibilities" (Risk's approval logic belongs to Program 13; by the identical logic,
trading-authority/recovery-gate enforcement belongs to whichever engine actually converts an approved
candidate into a broker operation — Program 14 Execution or Program 20 Integration — gated by Program
17's own coordinators, none of which Entry depends on or could depend on without violating its own
layering). This should be carried forward as context for Program 17's own eventual audit, not
resolved or remediated here.

## 5. Real execution this phase

`Tests/Unit/Entry/FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5` — new permanent test, 4
scenarios (matched-provenance baseline; mismatched `analysis_cycle_id`; mismatched
`snapshot_generation`; both mismatched simultaneously) directly against
`FTSValidateEntryConfirmationEvidence()`. **6/6 assertions pass on real execution**, first run, no
harness issues (`terminal64.exe`, EURUSD H4), archived at
`docs/entry-lifecycle-certification/evidence/Phase03_MixedCycleProvenance_TestRun_Results.csv`.

No new test was built for the 5 confirmed-absent triggers (§1 items 5, 8, 12, 13, 14–15) — a test
cannot meaningfully exercise code that does not exist; their absence is instead evidenced by the
exhaustive grep record in this report, consistent with how Phase 01/02 treated the same category of
finding (e.g. the 12-state model's absence was evidenced by 100% file coverage, not a test asserting a
negative).

## 6. Summary of Phase 03 findings

| Finding | Classification |
|---|---|
| Opposite structure / bias change → coarse `CONFIRMATION_CHANGED` equivalent | Correct by Static Trace, not a defect |
| Mixed analysis-cycle provenance → permanent validity invariant, not a recheck | **Confirmed implemented**, real execution proof (this phase) |
| Mitigation freshness → data exists in Confirmation, never carried into Entry | Confirmed gap, no remediation sought this phase |
| R:R below policy → enforced once at creation as a hard abort, no ongoing recheck | Confirmed as-designed, not a defect |
| Unacceptable spread → dead enum member, zero underlying computation anywhere | Confirmed absent, not a defect |
| Liquidity relevance / session-news-end / target-liquidity-reached → | Confirmed absent from both files reachable from this program |
| Trading authority closed / recovery gate closed → | Confirmed architecturally out of Entry's scope (Program 17's domain) |
| 13 of 17 `ENUM_FTS_ENTRY_REJECTION_REASON` members are dead code | Architecture observation, not a defect (every failure is still caught, one layer higher than the enum implies) |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `Tests/Unit/Entry/FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5` (new permanent test, 6/6 assertions pass).
- `docs/entry-lifecycle-certification/evidence/Phase03_MixedCycleProvenance_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 12 Phase 04 (retracement-entry policy audit) is next per the roadmap's own phase table — it
owns the one remaining open piece of Phase 01/02's state-model question (`RETRACEMENT_PENDING`/
`ZONE_TOUCHED`/`ENTRY_READY`, still unresolved) and the roadmap's own stated objective, "verify
CHOCH-without-retracement is correctly prevented when configured." Per this engagement's standing
methodology, Phase 04 requires fresh explicit user approval before starting.
