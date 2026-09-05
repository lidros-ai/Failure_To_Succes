# Program 9, Phase 06 — Internal/Swing Ownership Separation Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; this is the
roadmap's own phase-status vocabulary, matching how Phase 01 was marked COMPLETE despite an
unresolved confirmed defect — "COMPLETE" means the audit work is done, not that certification
passed. See "Status definitions" immediately below for the required distinctions.)
**Certification result: FAILED — REM-002 CONFIRMED.**
**Date: 2026-07-24 (revised 2026-07-24 per user review decision — see §6)**

## Status definitions (per user review decision, 2026-07-24)

This report distinguishes five separate facts that must not be conflated:

1. **Audit completion** — the audit itself (call graph, findings, classification) is complete. TRUE.
2. **Test execution success** — the permanent regression harness ran to completion and every
   assertion in it passed, INCLUDING the assertions that assert the defect's own reproduction
   (`conflation_only_one_candidate_survives`, `conflation_second_event_dropped_as_duplicate`).
   36/36 is a statement about the harness executing correctly and the defect being successfully
   *reproduced* — it is not a statement that the production contract is defect-free. TRUE, but not
   equivalent to certification.
3. **Certification status** — whether the ownership-separation acceptance criterion ("No
   internal-ownership zone is ever misreported as swing-ownership or vice versa" / not conflated)
   is met by the current production code. **FAILED** — REM-002 is a confirmed violation of this
   criterion's spirit (independent tracking), even though no zone's own scope is ever mislabeled.
4. **Production defect confirmation** — REM-002 is CONFIRMED for `ContainsDuplicateCandidate()`
   (direct runtime reproduction). `FindPersistentBlockIndex()` is **statically implicated by the
   same scope-omitting identity design**, but was **not independently exercised at runtime** (it
   requires the full 6-engine coordinator, confirmed infeasible to wire live) — it must remain
   marked **Requires Targeted Validation**, not "confirmed," until directly tested.
5. **Recertification requirement** — Phase 06 cannot be re-certified as passed until REM-002 is
   remediated and this phase's regression scenarios are re-run and shown to produce two
   independently-surviving, correctly-scoped candidates (not one survivor + one silent loss). Until
   that recertification happens, this phase's formal status remains **COMPLETE (audit) /
   certification FAILED** — the "COMPLETE" phase-status token is never, by itself, evidence that
   certification passed.

## Scope note and terminology

PGM-09's roadmap calls this phase "internal and swing" ownership, matching common SMC/ICT
convention where major ("swing") structure and minor ("internal") structure are the two tiers. The
production code's own concept is `ENUM_FTS_ORDER_BLOCK_SCOPE {FTS_ORDER_BLOCK_INTERNAL,
FTS_ORDER_BLOCK_EXTERNAL}` — code's `EXTERNAL` is the roadmap's "swing". This report uses the
code's own names throughout, noting the mapping once here.

## 1. Ownership call graph

```
ResolveScope(structure_break)                                    [PRIVATE, line 4515]
  reads structure_break.broken_swing.classification
    FTS_STRUCTURE_HH, FTS_STRUCTURE_LL, FTS_STRUCTURE_EQUAL_HIGH, FTS_STRUCTURE_EQUAL_LOW
        -> FTS_ORDER_BLOCK_EXTERNAL  ("swing" in roadmap terms)
    everything else (FTS_STRUCTURE_HL, FTS_STRUCTURE_LH, FTS_STRUCTURE_UNKNOWN)
        -> FTS_ORDER_BLOCK_INTERNAL

Called once per break, inside the main detection loop, alongside ResolveDirection()/ResolveClass():
  candidate.scope = ResolveScope(...)                             [assigned once, at candidate build]
  IsScopeEnabled(scope) -- gates on m_config.detect_internal_blocks / detect_external_blocks
                            (both default true) -- reject+continue if disabled

candidate.scope, once assigned, is never reassigned or recomputed anywhere else in the file
(confirmed by exhaustive grep of every `.scope` reference: 11 total, all either the assignment
itself, the IsScopeEnabled() gate, or a statistics-tallying increment).

Tallying (informational only, no behavioral effect):
  CountCandidate()                    [detection result: internal_candidate_count/external_candidate_count]
  CountConfirmedBlock()                [confirmation result: analogous counters]
  CommitBlocks()                       [engine statistics: internal_blocks/external_blocks]
  Query/Diagnostics facades            [read-only pass-through of the same persisted scope field]

Cross-check invariant (validator-enforced): detected_candidate_count ==
  internal_candidate_count + external_candidate_count (and the analogous check for confirmed
  blocks) -- confirmed present and enforced in FTSValidateOrderBlockCandidateDetectionResult-style
  validators.

No dedicated query-facade method filters by scope (no "GetInternalBlocks()"/"GetExternalBlocks()"
API) -- confirmed by grep; the only two ways scope is ever observed are the per-block field itself
and the aggregate counters above.
```

## 2. Findings

1. **Classification-to-scope mapping is correct and total** for all 6 `ENUM_FTS_STRUCTURE_CLASSIFICATION`
   values plus `UNKNOWN` — directly tested, all 7 produce the expected scope. **Correct by direct
   evidence.**
2. **Scope has no behavioral effect anywhere except statistics tallying and the
   `detect_internal_blocks`/`detect_external_blocks` enablement gate** — confirmed by exhaustive
   trace of every `.scope` reference in the file. **Correct by static trace.**
3. **Aggregate counters correctly sum and correctly attribute** internal vs. external candidates on
   a real mixed-scope dataset (one external, one internal, both surviving as distinct candidates).
   **Correct by direct evidence.**
4. **CONFIRMED DEFECT (REM-002): the duplicate/persistent-block dedup key is scope-blind, for
   `ContainsDuplicateCandidate()` — directly reproduced at runtime.**
   `ContainsDuplicateCandidate()` (candidate-detection stage) keys its duplicate-collapse decision on
   symbol+timeframe+direction plus either (same origin+same break_time) or (same
   origin+midpoint-within-tolerance) — **never on `scope`**. Directly demonstrated: two genuinely
   distinct structural breaks (different classification — one `FTS_STRUCTURE_HH` producing
   `EXTERNAL` scope, one `FTS_STRUCTURE_LH` producing `INTERNAL` scope — and different
   `structure_reference.break_time`, one second apart) anchored to the identical break bar (via
   matching `break_bar_shift`, guaranteeing identical origin-bar selection and therefore identical
   zone geometry) produce only **one** surviving candidate; the second is silently discarded via
   `duplicate_rejection_count`, taking its distinct scope and break identity with it. The surviving
   candidate's own scope is still individually correct — the defect is that the *other*,
   differently-scoped event is annihilated rather than independently tracked.
   `FindPersistentBlockIndex()` (coordinator persistence stage) has the **identical dedup-key shape**
   by static reading (symbol+timeframe+direction, then same-origin+same-break_time OR
   same-origin+same `order_block_id`, never `scope`) and is therefore **statically implicated** in
   the same defect class — but it was **not independently exercised at runtime** in this phase (it
   requires the full 6-engine coordinator, confirmed infeasible to wire live). Per explicit review
   direction, `FindPersistentBlockIndex()` must be recorded as **Requires Targeted Validation**, not
   "confirmed," until it is directly tested. **Confirmed Defect (for `ContainsDuplicateCandidate()`
   specifically) / Requires Targeted Validation (for `FindPersistentBlockIndex()`)** — registered as
   REM-002 in the remediation register with this exact distinction preserved, not fixed in this
   audit-only phase.
5. REM-001 (Phase 01 liquidity-gating defect) — unaffected by ownership-separation findings; still
   open, carried forward unchanged.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal against real EURUSD H4 market data (2023.06.01-2023.09.01, no mocks).
Full output archived at
`docs/order-block-certification/evidence/Phase06_OwnershipSeparation_TestRun_Results.csv`.

**Final result: 36/36 assertions pass, 0 failures** (after several iterations correcting test
construction — see below; the conflation finding itself, once the harness was correctly built,
reproduced on the very first attempt at that specific scenario).

| Scenario | Result |
|---|---|
| HH -> EXTERNAL | PASS |
| LL -> EXTERNAL | PASS |
| EQUAL_HIGH -> EXTERNAL | PASS |
| EQUAL_LOW -> EXTERNAL | PASS |
| HL -> INTERNAL | PASS |
| LH -> INTERNAL | PASS |
| UNKNOWN -> INTERNAL | PASS |
| Mixed internal+external dataset: counters sum and attribute correctly | PASS |
| **Scope-blind conflation: only one of two distinct-scope candidates survives** | PASS (confirms the defect) |
| **Scope-blind conflation: the second is dropped via `duplicate_rejection_count`** | PASS (confirms the defect) |

### Directly tested vs. static-trace vs. untested

**Directly tested:** the full classification→scope mapping (7 cases); statistics tallying on mixed
real data; the scope-blind conflation defect in `ContainsDuplicateCandidate()` itself, precisely and
reproducibly (this is test-execution success AND production-defect confirmation for this one
function — see status definitions above).

**Static code-trace conclusions (NOT runtime-confirmed):** scope's behavioral inertness everywhere
except tallying/gating; `FindPersistentBlockIndex()`'s identical dedup-key shape. This last item is
explicitly **Requires Targeted Validation**, not confirmed — the static resemblance to
`ContainsDuplicateCandidate()` is strong evidence of the same class of defect, but is not itself
runtime proof for that specific function.

**Untested assumptions:** whether this conflation occurs often enough in real, unconstructed market
data to matter in practice (this file proves the code's reaction to an engineered coincidence, not
its real-world frequency); `FindPersistentBlockIndex()`'s own behavior under this exact scenario,
which requires the full 6-engine coordinator, confirmed infeasible to wire live (same constraint as
every prior phase).

## 4. Updated remediation register

`docs/order-block-certification/remediation-register.md` updated with a new entry, **REM-002**
(scope-blind candidate/persistent-block deduplication), containing all required fields (affected
scopes/methods, current exposure — real, not masked by any default — runtime consequence, required
dual-location fix, required regression cases, recommended remediation phase). REM-001 carried
forward unchanged.

## 5. Phase 06 certification recommendation

**Formal status: COMPLETE (audit). Certification result: FAILED — REM-002 CONFIRMED.**

The audit itself is complete and thorough: classification-to-scope mapping and statistics tallying
are both confirmed correct by direct evidence. The permanent regression harness executed
successfully end-to-end, 36/36 assertions passing — including the assertions specifically designed
to reproduce REM-002, which they did.

**This does not constitute certification.** The phase's acceptance criterion ("No internal-ownership
zone is ever misreported as swing-ownership or vice versa," i.e. internal and external/swing zones
must be tracked independently and never conflated) is **not met** by the current production code:
REM-002 is a confirmed, reachable, configuration-independent violation for
`ContainsDuplicateCandidate()`. Unlike Phase 01's REM-001 (masked by the shipped default), **REM-002
has real, unmasked exposure under every configuration** — it does not depend on a non-default
confirmation mode being selected, only on two structurally distinct, differently-scoped candidates
happening to share an origin bar and near-identical zone geometry, which is a plausible real-market
occurrence, not solely a contrived test scenario.

**No production code was modified in this phase**, per explicit audit-only instruction. No
unplanned remediation phase is inserted at this point, per explicit review direction. Patch grouping
for REM-001/REM-002 is deliberately NOT decided here — see remediation register for the deferred
impact-analysis requirement.

**Mandatory post-remediation recertification:** once REM-002 (and, if independently confirmed at
that time, the `FindPersistentBlockIndex()` counterpart) is fixed, Phase 06 must be formally
re-run and re-certified — this includes re-executing
`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`'s conflation scenario
and confirming it now produces TWO independently-surviving, correctly-scoped candidates, not the
current one-survivor-plus-one-silent-loss outcome. Until that recertification occurs, this phase's
certification result remains FAILED regardless of any other phase's progress.

## 6. Revision note (2026-07-24)

This report was revised after initial publication per explicit user review decision: the original
version stated "Recommend: Phase 06 ACCEPTED as COMPLETE" — that language incorrectly conflated
successful test execution (36/36 passing, including successful reproduction of REM-002) with
production certification. The corrected, authoritative record is: **phase status COMPLETE
(audit-only, matching the roadmap's own existing status vocabulary); certification result FAILED;
REM-002 CONFIRMED** (for `ContainsDuplicateCandidate()`) — see §"Status definitions" above.
`FindPersistentBlockIndex()`'s classification was also corrected from language implying it was
covered by the same "confirmed" finding to the precise **Requires Targeted Validation** status,
since it was never independently exercised at runtime.

---

## Artifacts produced

- This report.
- Updated `docs/order-block-certification/remediation-register.md` (new REM-002 entry).
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase06_OwnershipSeparation_TestRun_Results.csv`.

## Next step

Per explicit user direction (2026-07-24): proceed to Phase 07 (Price boundary/refinement audit)
without inserting an unplanned remediation phase. REM-001 (confirmed, unresolved) and REM-002
(confirmed certification blocker for `ContainsDuplicateCandidate()`; requires targeted validation
for `FindPersistentBlockIndex()`) are both carried forward unchanged into Phase 07 and beyond, per
the remediation register.
