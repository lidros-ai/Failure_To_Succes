# REM-001 / REM-002 Remediation Impact Analysis

**Status: ANALYSIS COMPLETE. No remediation performed. No production code modified.**
**Date: 2026-07-24**

## Purpose and scope

`docs/order-block-certification/remediation-register.md` explicitly defers the question of whether
REM-001 and REM-002 should be fixed in one combined patch or as two independent patches, and
requires "a formal remediation impact analysis first, establishing shared ownership, dependency,
regression surface, and rollback safety between the two fixes" before that decision is made. This
document is that analysis. It is analysis-only: it reads and reasons about existing code, it does
not change any production file, and it does not itself constitute or authorize a remediation phase.

## 1. Shared ownership

| Site | Class | File region |
|---|---|---|
| REM-001 site 1: `QueuePendingOrderBlockEvent()` | `CFTSOrderBlockEngine` | line ~16095-16260 |
| REM-001 site 2: `CommitPendingOrderBlockEvents()` Stage 3 | `CFTSOrderBlockEngine` | line ~20321-20530 |
| REM-002 site 1: `ContainsDuplicateCandidate()` | `CFTSOrderBlockCandidateDetector` | line ~6362-6404 |
| REM-002 site 2: `FindPersistentBlockIndex()` | `CFTSOrderBlockEngine` | line ~17097-17132 |

**Finding:** ownership is *partial*, not shared in any way that constrains a joint fix. Three of the
four sites (REM-001's both sites, plus REM-002's `FindPersistentBlockIndex()`) belong to the same
class, `CFTSOrderBlockEngine` — but `CFTSOrderBlockEngine` is a ~7,000-line coordinator with dozens
of largely-independent methods; sharing a class is not the same as sharing state, a call path, or a
data structure. `ContainsDuplicateCandidate()` belongs to an entirely separate class,
`CFTSOrderBlockCandidateDetector`, instantiated and used independently of `CFTSOrderBlockEngine`
(confirmed throughout Phases 02-15's testing pattern, where the detector is exercised standalone
without the coordinator). There is no shared helper function, no shared private field, and no
inheritance relationship between the two classes that either fix would need to touch.

## 2. Dependency (call graph and runtime-trigger overlap)

**Call graph:** neither defect's fix touches, calls, or is called by the other's code.
`QueuePendingOrderBlockEvent()` and `CommitPendingOrderBlockEvents()` (REM-001) operate on
`SFTSOrderBlockEvent`/`SFTSCommittedOrderBlockEvent` records during the lifecycle-event
queue-then-commit pipeline. `ContainsDuplicateCandidate()` (REM-002) operates during candidate
detection, before confirmation even occurs. `FindPersistentBlockIndex()` (REM-002) is called only
from `AssignPersistentBlockIds()`, which assigns stable IDs to freshly-scored candidates before
they enter the lifecycle-processing merge step (`BuildLifecycleInput()`, itself carrying a *third*,
already-noted-but-unregistered instance of the same scope-blind pattern, per Phase 11 §1). None of
REM-001's two sites appear anywhere in this candidate-side call path, and neither of REM-002's two
registered sites appears anywhere in REM-001's queue/commit call path.

**Runtime-trigger overlap, per block, per cycle:** the two defects act at temporally sequential,
mutually exclusive pipeline stages for any single Order Block:

```
Detect() --------------------> Confirm() ------> Activate ------> Lifecycle Process() -----> Queue/Commit events
   ^ REM-002 exposure               |                                                            ^ REM-001 exposure
   (ContainsDuplicateCandidate,        (a block silently lost here to REM-002                    (liquidity-confirmation
    FindPersistentBlockIndex)           never reaches Confirm/Activate/Lifecycle at all)           gate on lifecycle events)
```

A specific block instance that REM-002 silently discards (the "second" of two conflated candidates)
is, by definition, never confirmed, never activated, and never reaches the lifecycle/queue/commit
stage where REM-001 lives — it simply does not exist as a distinct entity past the detection step.
Conversely, a block that reaches the queue/commit stage and triggers REM-001 (accepted on structure
alone, liquidity-unconfirmed) already survived detection as a distinct, non-conflated candidate.
**The two defects cannot both fire on the same block in the same cycle** — their trigger conditions
are mutually exclusive by pipeline position, not merely uncorrelated.

**Finding:** no dependency exists in either direction. Fixing one first, second, or in either order
has no bearing on the other's correctness, and no combined code change is technically required to
make either fix work.

## 3. Regression surface

**REM-001's existing coverage:** `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5`
(26/26 assertions, real execution) — exercises `STRUCTURE_ONLY`/`STRUCTURE_OR_LIQUIDITY`/
`STRUCTURE_AND_LIQUIDITY`/`LIQUIDITY_ONLY` confirmation modes and the queue/commit gate behavior
directly. This file asserts the *current* (defective) behavior as its "proves-the-defect-exists"
framing, per the register's required regression case #5 — it will itself need editing when REM-001
is fixed, to assert the corrected behavior instead.

**REM-002's existing coverage:** `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`
(36/36) and `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5`
(26/26) — both exercise `ContainsDuplicateCandidate()`'s scope-blind conflation directly and will
need their own "proves-the-defect-exists" assertions (e.g. `conflation_only_one_candidate_survives`,
`scenario_b_run1_collapses_to_one`) updated once scope is added to the dedup key and both
candidates are expected to survive instead.

**Overlap between the two test sets:** both use the same real, fixed EURUSD H4 dataset and the same
`Detect()`/`Confirm()` setup helpers (`BuildFixedBreak()`/`BuildControlledBreak()` variants,
consistent across every phase in this program), but assert on **entirely disjoint fields and
behaviors** — REM-001's test asserts on `liquidity_confirmed`, queue/commit success, and
`RecordFailure()`/engine-state outcomes; REM-002's tests assert on `detected_candidate_count`,
`duplicate_rejection_count`, and `scope`. No single assertion in either file's current form would
need to change because of the *other* file's fix. Fixing REM-001 requires editing exactly one test
file; fixing REM-002 requires editing exactly two (both already-identified, both already
scope-focused, neither touching liquidity fields).

**Finding:** regression surfaces are disjoint. A combined patch would touch three test files across
two unrelated concerns in one review unit; two independent patches would touch one and two test
files respectively, in two independently reviewable units. No test currently exercises both defects'
behavior simultaneously, so there is no "shared regression case" that would be more efficiently
covered by a combined patch.

## 4. Rollback safety

Each fix, as already specified in the remediation register, is a narrow, localized, single-condition
change:
- **REM-001:** both gates change from an unconditional `liquidity_confirmed`/provenance requirement
  to one conditioned on the engine's own `m_config.confirmation_mode` (directly accessible in both
  `QueuePendingOrderBlockEvent()` and `CommitPendingOrderBlockEvents()`, both `CFTSOrderBlockEngine`
  methods with direct `m_config` access — no new per-block field or cross-class plumbing is needed).
- **REM-002:** both dedup keys gain one additional required-match term, `scope`, alongside their
  existing symbol/timeframe/direction/origin/break_time/midpoint terms.

Neither change touches a shared file region, a shared function signature, or a shared data
structure the other depends on. **If either fix needed to be reverted independently — e.g., a
production incident traced to one but not the other — a single-patch revert of just that change
would leave the other fix, and all of its own dedicated regression coverage, completely
unaffected.** A combined patch would not offer this property as cleanly: reverting "the REM-001 part"
of a joint commit without also reverting "the REM-002 part" is exactly the kind of partial-revert
risk code review and change-management practice generally prefers to avoid.

**Finding:** independent patches have strictly better rollback safety than a combined patch, with no
offsetting technical benefit identified in §1-§3 to justify accepting that additional risk.

## 5. Conclusion and recommendation

On all four dimensions the register required this analysis to establish:

| Dimension | Finding |
|---|---|
| Shared ownership | Partial (3/4 sites share a class), but no shared state/call path — does not compel joint handling |
| Dependency | None — no call-graph link either direction; trigger conditions are mutually exclusive per block, per cycle |
| Regression surface | Disjoint — zero overlapping assertions; three test files touched in total either way, just distributed differently |
| Rollback safety | Independent patches strictly safer — a combined patch has no offsetting benefit found |

**Recommendation: REM-001 and REM-002 should be remediated as two independent patches, in two
independent (not necessarily sequential, but separately scoped) remediation efforts, each with its
own review, compile verification, and regression run — not grouped into a single combined patch.**
This recommendation rests on the absence of any technical dependency or shared regression surface
between them (§2-§3) and the strictly better rollback posture two independent patches provide (§4).
Code-region proximity within `CFTSOrderBlockEngine` (§1) is the only factor that could superficially
suggest grouping, and this analysis finds it does not, on its own, outweigh the independence findings.

This conclusion satisfies the remediation register's own gating condition. It does **not** authorize
or begin remediation itself — implementing either fix remains separate future work requiring its own
explicit approval, per every standing instruction in this engagement.

## 6. What remains unchanged by this analysis

- REM-001 and REM-002 both remain **OPEN, unresolved**, exactly as recorded in the remediation
  register.
- Phase 06's certification result remains **FAILED**, and Phase 06 still requires mandatory
  recertification once REM-002 is actually fixed (not merely analyzed).
- Program 9's overall certification status remains **BLOCKED**, as stated in the Phase 16
  certification report.
- No test file was modified. No production file was modified.

---

## Artifacts produced

- This analysis.

## Next step

This analysis resolves the one open question the remediation register flagged as blocking any
remediation decision (patch grouping). Actual remediation — implementing either fix — is separate
work requiring its own explicit approval and is not begun here.
