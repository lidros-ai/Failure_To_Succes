# Program 11, Phase 07 — Freshness/Mixed-Cycle Audit

**Status: COMPLETE (2026-07-25). No confirmed defect; no remediation register entry opened.**

## Objective

Per `PGM-11-confirmation.md`: "Verify Confirmation rejects stale or mixed-analysis-cycle snapshots,"
accepted against "A constructed stale-snapshot scenario is correctly rejected," certification
requirement "Scenario test passes."

## 1. Two distinct freshness models, confirmed by code trace

Confirmation implements **two deliberately different freshness disciplines**, not one:

**Event-based evidence (Structure, Liquidity, Order Block, Timeframe Alignment)** is
**age-bounded, not cycle-locked**. Each represents "the latest qualifying event of this type" —
not every analysis cycle produces a new structural break, liquidity sweep, or order block, so
requiring these four to share one exact `analysis_cycle_id` with each other would be incorrect (most
cycles would then have nothing to score). Instead, every one of the four evidence-building adapters
(`CFTSConfirmationStructureAdapter`, `CFTSConfirmationLiquidityAdapter`,
`CFTSConfirmationOrderBlockAdapter`, `CFTSConfirmationTimeframeAlignmentEngine`) calls the shared
free predicate `FTSConfirmationEvidenceIsStale(evidence_age_bars, config)`
(`reject_stale_evidence && evidence_age_bars > maximum_evidence_age_bars`, default
`maximum_evidence_age_bars=20`) and aborts (Structure/Liquidity/Order Block: whole-evidence build
fails) or excludes (Timeframe Alignment: that one timeframe marked unavailable) when it fires.
Confirmed by grep: the Collector's own `analysis_cycle_id`/`snapshot_generation` field reads
(13,054–13,055, 13,245–13,246) are used only inside a diagnostic log message, never a cross-component
cycle-equality check — the four components are never required to share one cycle ID with each other,
consistent with the age-bounded design.

**The Part 6G committed context is cycle-locked, not merely age-bounded.**
`SFTSConfirmationContextEvidence` carries its own `analysis_cycle_id`/`snapshot_generation`/
`context_fingerprint`, and — established in Phase 01/02 — every evaluation cycle (both the simple
`Evaluate()` and the permit-based `EvaluateScheduled()`) requires a freshly-bound context via
`BindCommittedContext()`, checked at three layers: `context_supplied` must be true, then
`context_evidence.Validate()` must pass (requiring `committed`/`current`/`valid` all true), then the
coordinator's own post-scoring `Evaluate.ContextOwnership` (fingerprint match) and
`Evaluate.ContextFreshness` (`closed_bar_time` vs. the evaluation's own reference time) checks. This is
the "immutable bound request" pattern already found twice elsewhere in this codebase (Risk, Entry) —
Confirmation is the third confirmed instance.

## 2. Test results (real execution via `terminal64.exe`, EURUSD H4)

**9/9 assertions pass**, first run. Archived at
`docs/confirmation-certification/evidence/Phase07_FreshnessMixedCycle_TestRun_Results.csv`.

Built `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5`:

| # | Scenario | Result |
|---|---|---|
| P | `FTSConfirmationEvidenceIsStale()` — evidence age at or below the maximum | Correctly not stale (2 sub-cases: at exactly the maximum, one below) |
| Q | `FTSConfirmationEvidenceIsStale()` — evidence age above the maximum | Correctly stale |
| R | `FTSConfirmationEvidenceIsStale()` — `reject_stale_evidence=false` | Never flags stale regardless of age (config-gated, same opt-out pattern as every veto-authority toggle in this engine) |
| S | `SFTSConfirmationContextEvidence::Validate()` — `current=false` | Correctly rejected with a non-empty message |
| T | Same fixture, `current=true` (control) | Correctly accepted — proves S's rejection is genuinely caused by the `current` flag |
| U | `SFTSConfirmationContextEvidence::Validate()` — `fvg_snapshot_current=false` | Correctly rejected with a non-empty message (the FVG-snapshot-level freshness flag, distinct from the context-level `current` flag) |

## 3. Discovery item — not classified as a defect

**Order Block evidence's own `analysis_cycle_id`/`snapshot_generation` is never cross-checked against
the bound Part 6G context's.** A repository-wide grep for any comparison between the two found none in
either the Scoring Engine or the simple `Evaluate()` pipeline (the only matches are inside the
permit-based pipeline's own audit-trail struct, `SFTSConfirmationScheduledEvaluationAudit`, which
merely records the fingerprint, and inside the Scheduling Coordinator class in a separate file,
`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`, already read in Phase 01/02, whose own permit
issuance requires all of `order_block_fingerprint`/`context_fingerprint`/`fvg_snapshot_fingerprint` be
non-empty but does not itself assert they share one cycle ID).

This is not classified as a defect for the same reason §1 gives for the deliberate age-bounded design:
Order Block evidence follows the identical age-bounded (not cycle-locked) pattern as Structure and
Liquidity evidence, by the same architectural logic — a targetable Order Block from several bars ago is
legitimate and expected to still be scored, not required to have been created in the exact same cycle
as the current Part 6G snapshot. This mirrors the precedent already set by Program 12's own analogous
finding (Entry Phase 06: "the FVG-context mixed-cycle validator asymmetry... real at the validator
level, but unreachable via the one real production caller... recorded as an architecture concern, not
remediated") — recorded here for visibility, not escalated, since it is consistent with a deliberate
design choice rather than an oversight.

## 4. Conclusion

**No confirmed defect.** Confirmation correctly rejects stale event-based evidence via a real,
config-gated, per-adapter staleness predicate (proven both by code trace across all four adapters and
by direct execution of the predicate itself), and correctly rejects a non-current Part 6G context or
FVG snapshot via `SFTSConfirmationContextEvidence::Validate()` (proven by direct execution). The two
freshness models are deliberately different in scope (age-bounded events vs. cycle-locked context),
consistent with the underlying data each represents, not an inconsistency.

---

## Artifacts produced

- This report.
- `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5` (new permanent test
  file, 9 assertions).
- `docs/confirmation-certification/evidence/Phase07_FreshnessMixedCycle_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 08 (test coverage) — batch-compile and consolidated real execution of the full permanent
Confirmation test suite built across Phases 03, 04, 05, and 07.
