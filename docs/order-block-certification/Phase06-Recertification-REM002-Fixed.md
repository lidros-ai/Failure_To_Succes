# Program 9, Phase 06 — Mandatory Recertification (REM-002 Fixed)

**Certification result: PASSED (2026-07-24).**

## Why this document exists

Phase 06's original report (`docs/order-block-certification/Phase06-OwnershipSeparation-Report.md`,
revised 2026-07-24 per user review decision) recorded the phase's own audit/test-execution status as
**COMPLETE**, but its **certification result as FAILED**, because the phase's acceptance criterion
— "No internal-ownership zone is ever misreported as swing-ownership or vice versa" — was directly
disproven: `ContainsDuplicateCandidate()` was shown to silently conflate two genuinely distinct,
differently-scoped candidates into one. That report explicitly stated: **"Mandatory recertification
of this phase is required once REM-002 is remediated."** This document is that mandatory
recertification, performed immediately following REM-002's resolution (see
`docs/order-block-certification/REM-002-Remediation-Report.md`).

## Re-evaluation of Phase 06's acceptance criterion

**Criterion:** "No internal-ownership zone is ever misreported as swing-ownership or vice versa."

**Original finding (still true, unchanged):** the classification-to-scope mapping itself
(`ResolveScope()`) was always correct — confirmed by direct evidence across all 6 non-UNKNOWN
`ENUM_FTS_STRUCTURE_CLASSIFICATION` values plus `UNKNOWN`. No zone was ever *mislabeled* into the
wrong scope. The defect was never mislabeling; it was silent *loss*: a correctly-labeled zone of one
scope could vanish because a differently-scoped candidate sharing its origin bar was evaluated first.

**Re-tested with the fix in place:**
- The exact original conflation construction (`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`,
  Scenario 9) — two breaks, same origin bar, differing classification (HH/EXTERNAL vs. LH/INTERNAL)
  — now produces **both** candidates, each retaining its own correct scope and its own distinct
  `structure_reference.break_time`. Neither is lost. Neither is mislabeled. Directly re-verified on
  real execution: `rem002_fix_both_candidates_survive`, `rem002_fix_zero_duplicate_rejections`,
  `rem002_fix_one_external_one_internal_survivor`, `rem002_fix_survivors_reference_distinct_breaks`
  — all PASS.
- The fourth site discovered during remediation, `FTSValidateOrderBlockHistory()`, was directly
  tested (Scenario 10, new): a persistent-history array containing two differently-scoped blocks
  sharing an origin bar now validates successfully (`rem002_fix_history_with_differing_scope_is_valid`),
  while a genuine same-scope duplicate is still correctly rejected
  (`rem002_regression_guard_history_with_same_scope_duplicate_still_invalid`) — proving the fix
  extends consistently to this additional, previously-undiscovered enforcement point.
- The legitimate same-scope duplicate-collapse behavior is unaffected: Phase 11's Scenario B2
  (`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5`) confirms a
  true duplicate (same scope, same origin, near-identical geometry) still collapses to exactly one
  survivor, deterministically, across 3 repeated runs.

**Conclusion:** the acceptance criterion is now met. Internal and external/swing Order Blocks are
tracked independently, and neither scope's zones are lost to the other's presence, in every
configuration this program has been able to construct and test.

## Evidence summary

| Test file | Result |
|---|---|
| `FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5` (updated) | 43/43 assertions pass |
| `FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5` (updated) | 35/35 assertions pass |

Both archived at `docs/order-block-certification/evidence/REM002_Remediation_Phase06_TestRun_Results.csv`
and `docs/order-block-certification/evidence/REM002_Remediation_Phase11_TestRun_Results.csv`.

Full 14-file permanent test suite recompiled clean against the fixed engine
(`discovered=14 compiled_pass=14 compiled_fail=0`).

## What remains outside this recertification's scope

- `FindPersistentBlockIndex()` and `BuildLifecycleInput()`'s own fixed behavior at runtime, and
  `FTSValidateOrderBlockHistory()`'s role within the full commit pipeline, are confirmed correct by
  direct code reading (all now carry the identical scope-match condition as the directly-tested
  sites) but not independently re-exercised through the full 6-engine coordinator, which remains
  confirmed infeasible to wire live throughout this program. This is the same class of limitation
  documented at every other coordinator-only finding in Program 9.
- REM-001's own resolution and Phase 01's status are unaffected by this document; REM-001 was
  remediated separately (`docs/order-block-certification/REM-001-Remediation-Report.md`) and did not
  require a formal recertification step (Phase 01 was never given a certification-failed verdict the
  way Phase 06 was — see Phase 01's own report for its original disposition).

## Recertification verdict

**Phase 06 (Internal/Swing Ownership Separation Audit): CERTIFICATION PASSED.** The phase's audit
status remains COMPLETE (unchanged); its certification result is revised from FAILED to **PASSED**,
effective 2026-07-24, following REM-002's remediation and the direct re-testing documented above.

---

## Artifacts produced

- This recertification document.

## Next step

With REM-001 resolved, REM-002 resolved, and Phase 06 recertified as PASSED, no confirmed defect
from the remediation register remains open. Program 9's overall certification status is updated
accordingly in `docs/institutional-roadmap/programs/PGM-09-order-block.md` and
`docs/institutional-roadmap/00-MASTER-ROADMAP.md`.
