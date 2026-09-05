# Order Block Remediation Register

Tracks confirmed/latent defects discovered during Program 9 certification that are deliberately
**not** fixed during their discovering phase (audit-only scope), carried forward until a phase with
approved implementation scope addresses them. Entries are never removed; status changes are
appended with a date.

---

## REM-001 — Confirmation/queue liquidity-gating inconsistency

**Status: RESOLVED (2026-07-24).** Carried forward, unresolved, from Phase 01 defect-validation
pass (2026-07-23) through Phase 16 certification (2026-07-24); remediated following the completed
REM-001/REM-002 patch-grouping impact analysis, as an independent patch (per that analysis's
recommendation). See `docs/order-block-certification/REM-001-Remediation-Report.md` for the full
fix description and regression evidence. **A third gate site
(`SFTSCommittedOrderBlockEvent::Validate()`) was discovered during remediation, not identified in
this entry's original text below — it required the identical conditional treatment and has been
fixed alongside the two originally-named sites.** REM-002 is explicitly unaffected by this
remediation and remains OPEN (see below); Phase 06's certification result remains FAILED.

**Defect identifier:** REM-001 (originally reported informally during Phase 01; formally validated
in `docs/order-block-certification/Phase01-DefectValidation-Report.md`, classification **Confirmed
Defect**).

**Affected modes:** `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY` and
`FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY` (specifically, the sub-case of the latter where a
candidate is accepted on structure alone because liquidity is unavailable). NOT exposed under
`FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY` or the shipped default
`FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY`.

**Affected methods (both must be fixed together — see "required dual-location fix"):**
- `CFTSOrderBlockEngine::QueuePendingOrderBlockEvent()` — `OrderBlock/FTS_OrderBlockEngine.mqh`
  line 16236-16242 (unconditional `if(!block.liquidity_confirmed) return(false);`).
- `CFTSOrderBlockEngine::CommitPendingOrderBlockEvents()` Stage 3 —
  `OrderBlock/FTS_OrderBlockEngine.mqh` line 20517-20524 (independently re-asserts
  `source_liquidity_event_id != 0 && StringLen(source_liquidity_event_fingerprint) > 0`).

**Current default exposure: NONE.** The shipped default (`STRUCTURE_AND_LIQUIDITY`,
`SetDefaults()`, line 1482-1483) never produces a confirmed block with `liquidity_confirmed==false`
in the first place — proven both by static trace and by real executable reproduction (Phase 01
defect-validation pass, control case: 0 candidates accepted without liquidity under this mode).

**Runtime consequence (if a non-default confirmation mode were ever selected):**
- `Refresh()` fails on the first cycle a structurally-valid, liquidity-unconfirmed candidate is
  confirmed; `RecordFailure()` sets `m_state=FTS_ORDER_BLOCK_ENGINE_FAILED`.
- The block itself is still persisted (`CommitBlocks()` has no liquidity gate), but its
  `CONFIRMED`/`ACTIVATED` lifecycle events are never queued, committed, or published — a genuine
  block/event divergence.
- Because candidate detection re-scans the full configured history window every cycle (not
  incrementally), the same failure is very likely to recur every subsequent cycle for as long as any
  such candidate remains within the detection window — a self-perpetuating cascade, not a one-off.
- The real orchestrator (`Integration/FTS_SystemIntegrationEngine.mqh` line 7351-7363) treats
  `Refresh()` failure as fatal for the whole Order Block portion of that cycle and calls
  `RejectPendingOrderBlockEvents()`.

**Required dual-location fix (not performed):** change both gates from an unconditional
`liquidity_confirmed`/liquidity-provenance requirement to a requirement conditioned on the block's
own confirmed state — a block legitimately accepted on structure alone (per its `confirmation_mode`)
must be queueable/committable with an empty/absent liquidity reference. Fixing only one location
would appear to work today (the second is currently unreached, see Phase 01 report §1 call graph)
but would reintroduce the identical failure the moment the other gate is corrected — **both
locations must change together, in the same patch.**

**Required regression cases (for whichever phase performs the fix):**
1. `STRUCTURE_ONLY`, structure available/liquidity unavailable → block reaches committed,
   published `CONFIRMED`/`ACTIVATED` events with `liquidity_confirmed==false`, and
   `liquidity_reference` empty/absent without validation failure.
2. `STRUCTURE_OR_LIQUIDITY`, same sub-case → identical outcome.
3. `STRUCTURE_AND_LIQUIDITY` (default) and `LIQUIDITY_ONLY` → unchanged behavior (regression
   guard against the fix altering already-correct modes).
4. `CommitPendingOrderBlockEvents()` Stage 3 exercised directly (once a live-coordinator test
   harness exists) with a liquidity-less pending event, to prove the second gate no longer
   independently blocks it.
5. Re-run of `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5`
   updated to assert the new (fixed) queueing behavior, replacing its current
   proves-the-defect-exists framing.

**Recommended remediation phase:** Phase 03 (Structural Association Audit) was considered and
explicitly excluded per instruction — Phase 03 is audit-only and structurally unrelated to this
defect (which is a confirmation/liquidity concern, not structural association). Recommended home:
a dedicated remediation phase, or Phase 05 (Internal/swing ownership) or later once the phase
roadmap reaches confirmation-adjacent scope — final placement is the user's call at Phase 04
approval time.

**RESOLVED 2026-07-24 — see `docs/order-block-certification/REM-001-Remediation-Report.md`.** The
text above describes the defect as originally confirmed and is retained for historical/audit-trail
completeness; it no longer describes the shipped code's current behavior.

---

---

## REM-002 — Scope-blind candidate/persistent-block deduplication (internal/external conflation)

**Status: RESOLVED (2026-07-24).** Discovered during Phase 06 (Internal/Swing Ownership Separation
Audit), 2026-07-24; remediated following the completed REM-001/REM-002 patch-grouping impact
analysis, as an independent patch. See
`docs/order-block-certification/REM-002-Remediation-Report.md` for the full fix description and
regression evidence, and `docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`
for Phase 06's mandatory recertification (required by this entry's own original text below).
**Two additional sites beyond the two originally named were discovered during remediation**:
`BuildLifecycleInput()`'s inline merge-dedup (previously noted in Phase 11 as an observation, not
formally in this entry's fix scope) and `FTSValidateOrderBlockHistory()` (not previously identified
at all) — both required the identical scope-match fix and have been corrected alongside the two
originally-named sites.

**Defect identifier:** REM-002. Classification is **split by method** (do not conflate):
- `ContainsDuplicateCandidate()`: **Confirmed Defect** — directly reproduced at runtime.
- `FindPersistentBlockIndex()`: **Requires Targeted Validation** — statically implicated by the
  identical scope-omitting dedup-key design, but not independently exercised at runtime (requires
  the full 6-engine coordinator, confirmed infeasible to wire live). Do not report this method as
  "confirmed" until it is directly tested.

**Affected scopes:** any pair of candidates with different `ENUM_FTS_ORDER_BLOCK_SCOPE`
(`FTS_ORDER_BLOCK_INTERNAL` vs `FTS_ORDER_BLOCK_EXTERNAL` — "internal" vs "swing" in the roadmap's
own terminology) that happen to share the same `origin.candle_time` and a `midpoint` within
`price_tolerance` of each other. Not mode-dependent; applies under every confirmation mode and every
scope-enablement configuration (`detect_internal_blocks`/`detect_external_blocks`, both default true).

**Affected methods:**
- `CFTSOrderBlockCandidateDetector::ContainsDuplicateCandidate()` —
  `OrderBlock/FTS_OrderBlockEngine.mqh` line 6362-6404. Dedup key: same
  symbol+timeframe+direction, AND [(same `origin.candle_time` AND same
  `structure_reference.break_time`) OR (same `origin.candle_time` AND `midpoint` within
  `price_tolerance`)]. **`scope` is never compared.**
- `CFTSOrderBlockEngine::FindPersistentBlockIndex()` — `OrderBlock/FTS_OrderBlockEngine.mqh` line
  17097-17132. Identical dedup key shape (symbol+timeframe+direction, then
  same-origin+same-break_time OR same-origin+same `order_block_id`), also never compares `scope`.
  **Requires Targeted Validation, not confirmed** — not independently re-tested (requires the full
  6-engine coordinator, confirmed infeasible to wire live in this project); flagged by static trace
  only, same mechanism as the tested defect, but runtime proof is still outstanding for this
  specific method.

**Current default exposure: REAL.** Unlike REM-001, this is not masked by any shipped default —
both `detect_internal_blocks` and `detect_external_blocks` default `true`, and the dedup key that
causes the conflation is unconditional or scope. Any two structurally distinct breaks (different
`structure_reference.break_time`, different classification and therefore different scope) that
converge on the same origin bar and near-identical zone geometry will silently conflate under
**every** configuration.

**Runtime consequence:** the first-evaluated of the two candidates survives (with its own scope
correctly reported); the second is discarded entirely via `duplicate_rejection_count`, taking its
distinct structural identity, its own `structure_reference.break_time`, and its own scope
classification with it. This is not a case of one zone being mis-labeled as the other scope — it is
the complete, silent loss of one genuinely distinct Order Block whenever it geometrically overlaps
with another of the opposite scope. Internal and external/swing Order Blocks are therefore **not**
always "tracked independently" as the roadmap's acceptance criterion requires, when they coincide
this way.

**Required dual-location fix (not performed):** add `scope` (and likely `block_class`, for the same
reason — see Phase 06 report for the parallel risk noted but not tested there) as an additional
required-match field in both `ContainsDuplicateCandidate()`'s and `FindPersistentBlockIndex()`'s
dedup keys, so that two candidates are only ever treated as duplicates when their scope (and
ideally, full structural identity) actually agrees — not merely their geometry.

**Required regression cases (for whichever phase performs the fix):**
1. Reproduce this phase's exact conflation scenario (two breaks, same origin bar via identical
   `break_bar_shift`, different classification/scope, distinct `break_time`) and confirm **both**
   candidates now survive as two independent, correctly-scoped Order Blocks.
2. Confirm the *legitimate* duplicate-collapse behavior (identical break re-supplied twice, from
   Phase 03's own test) is unaffected by the fix — same scope, same break, should still collapse to
   one.
3. Exercise `FindPersistentBlockIndex()` directly once a live-coordinator test harness exists, with
   the equivalent cross-cycle scenario.

**Recommended remediation phase:** a dedicated remediation phase. **Patch grouping analysis
COMPLETE (2026-07-24):** see
`docs/order-block-certification/REM-001-REM-002-Remediation-Impact-Analysis.md`. Conclusion: no
call-graph dependency between the two defects, mutually exclusive runtime-trigger conditions per
block per cycle, disjoint regression-test surfaces, and strictly better rollback safety with
independent patches. **Recommendation: remediate REM-001 and REM-002 as two independent patches,
not a combined one.** This analysis resolves the patch-grouping question but does not itself
authorize or begin remediation — implementing either fix remains separate future work requiring its
own explicit approval. Treat REM-001 and REM-002 as independent remediation items with independent
scoping, sequencing, and rollback plans.

**RESOLVED 2026-07-24 — see `docs/order-block-certification/REM-002-Remediation-Report.md` and
`docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`.** The text above describes
the defect as originally confirmed and is retained for historical/audit-trail completeness; it no
longer describes the shipped code's current behavior.

---

## Change log

- 2026-07-23: REM-001 registered (informally) during Phase 01 audit.
- 2026-07-23: REM-001 formally validated as Confirmed Defect (Phase 01 defect-validation pass).
- 2026-07-24: REM-001 carried forward unchanged through Phase 03 (structural association audit) —
  confirmed out of scope for Phase 03, no new information affecting this entry.
- 2026-07-24: REM-001 carried forward unchanged through Phase 04 (Confirmation System Audit) and
  Phase 05 (displacement association audit) — confirmed out of scope for both, no new information.
- 2026-07-24: REM-002 registered during Phase 06 (Internal/Swing Ownership Separation Audit) —
  scope-blind duplicate/persistent-block deduplication, real default-configuration exposure (not
  masked, unlike REM-001). `ContainsDuplicateCandidate()` confirmed by direct runtime reproduction;
  `FindPersistentBlockIndex()` statically implicated only, marked Requires Targeted Validation.
  Phase 06's record formally revised per user review decision to distinguish phase status
  (COMPLETE, audit-only) from certification result (FAILED) from defect confirmation (REM-002
  CONFIRMED for `ContainsDuplicateCandidate()`) — test execution success is not certification.
  Patch grouping with REM-001
  explicitly deferred pending a formal remediation impact analysis — not assumed from code
  proximity.
- 2026-07-24: Remediation impact analysis completed
  (`docs/order-block-certification/REM-001-REM-002-Remediation-Impact-Analysis.md`). Conclusion:
  no dependency between the two defects, disjoint regression surfaces, independent patches
  recommended over a combined one. REM-001 and REM-002 remain OPEN; analysis does not constitute
  or authorize remediation.
- 2026-07-24: REM-001 RESOLVED. Fixed as an independent patch per the impact analysis's
  recommendation (`docs/order-block-certification/REM-001-Remediation-Report.md`). A third gate
  site (`SFTSCommittedOrderBlockEvent::Validate()`) was discovered during remediation and fixed
  alongside the two originally-named sites. 30/30 regression assertions pass on real execution
  (4 new, directly testing the fix; the rest retained from the original defect-validation
  evidence). REM-002 unaffected, remains OPEN; Phase 06 certification remains FAILED; Program 9's
  overall certification remains BLOCKED (on REM-002 alone now).
- 2026-07-24: REM-002 RESOLVED. Fixed as an independent patch per the impact analysis's
  recommendation (`docs/order-block-certification/REM-002-Remediation-Report.md`). Two additional
  sites beyond the two originally named were discovered during remediation
  (`BuildLifecycleInput()`'s inline merge-dedup, previously only an observation from Phase 11; and
  `FTSValidateOrderBlockHistory()`, not previously identified at all) and fixed alongside the two
  originally-named sites. All 14 permanent tests recompile clean; 78 regression assertions pass on
  real execution across the two updated test files (Phase 06's and Phase 11's), including direct
  proof of the publicly-testable fourth site. Phase 06 mandatorily recertified as PASSED
  (`docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`), per this entry's own
  requirement. With both REM-001 and REM-002 now resolved, Program 9's overall certification is no
  longer blocked by any open confirmed defect from this remediation register.
