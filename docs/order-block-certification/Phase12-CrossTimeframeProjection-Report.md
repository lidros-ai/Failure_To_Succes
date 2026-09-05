# Program 9, Phase 12 — Cross-Timeframe Projection Audit

**Status: COMPLETE, confirmed not currently applicable** (audit-only, per instruction — no
production code modified; no unplanned remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase's authoritative roadmap objective is "Verify Order Blocks project correctly across
registered timeframes," dependent on Phase 11 and **Program 4** (the Market Data/Timeframe/Indicator
Synchronization layer, which owns multi-timeframe registration and as-of mapping). Acceptance
criterion: "No contradictory zone state between timeframe contexts for the same underlying level."
Certification requirement: "Integration test passes."

**This audit's finding is that the feature this phase is meant to verify does not exist in the
current implementation.** `CFTSOrderBlockCandidateDetector`, `CFTSOrderBlockConfirmationEngine`,
`CFTSOrderBlockLifecycleEngine`, and the top-level coordinator each operate against exactly **one**
timeframe per instance — there is no code path anywhere that produces, stores, or reconciles an
Order Block's zone representation on more than one timeframe simultaneously. Consequently, this
phase cannot be an audit of "is the projection mechanism correct" (there is nothing to trace), nor
can a meaningful "integration test" be written against a mechanism that has zero lines of
implementation. This is not a defect in the traditional sense — no code exists to be wrong — it is a
**scope/completeness gap** between the roadmap's anticipated feature set and the current engine.

**Direct precedent within this same engagement**: Program 5 (Market Structure)'s own Phase 07,
"Cross-timeframe consistency audit," has the identical dependency shape (Program 4) and reached the
identical conclusion, disposed as `**COMPLETE, confirmed not currently applicable**` — "single scalar
`m_timeframe` field, one Integration-held engine pointer; no multi-timeframe Structure evaluation
exists today" (`docs/institutional-roadmap/programs/PGM-05-market-structure.md`, Phase 07 row). This
phase adopts the identical, already-established disposition pattern for Order Block, for the same
underlying reason.

## 1. Evidence of non-existence

Exhaustive search of `OrderBlock/FTS_OrderBlockEngine.mqh` (23,060 lines) and the rest of the
`Include/Failure_To_Success` tree:

```
grep "Project|CrossTimeframe|MultiTimeframe|registered_timeframe"  OrderBlockEngine.mqh -> 0 matches
  (the only "Project" hit is the unrelated file-header comment "Project: Failure_To_Success")

grep "ProjectZone|ProjectLevel|ProjectOrderBlock|CrossTimeframeProjection|GetRegisteredTimeframes"
  across the entire Include tree -> 0 matches anywhere in production code

Every ENUM_TIMEFRAMES field on every struct in the engine (SFTSOrderBlock.timeframe,
SFTSOrderBlockEvent.timeframe, SFTSCommittedOrderBlockEvent.timeframe, etc.) is a SINGLE SCALAR,
never an array -- an Order Block belongs to exactly one timeframe, with no field capable of
representing its projected state on any other.

m_timeframe_engine usage inside the coordinator (CFTSOrderBlockEngine) is scoped entirely to the
coordinator's own single configured m_timeframe:
  m_timeframe_engine.RefreshTimeframe(m_timeframe, ...)   -- refreshes only the one configured TF
  m_timeframe_engine.CopyBars(m_timeframe, ...)           -- copies bars only for the one configured TF
No call anywhere iterates CFTSTimeframeEngine's registered-timeframe registry (RegisterTimeframe(),
confirmed to exist and to be Program 4's own responsibility) to evaluate or reconcile Order Block
state across more than one timeframe context.

Program 21 (Visualization)'s own roadmap document confirms it is read-only and handles
symbol/TIMEFRAME-CHANGE (a single chart switching which timeframe it displays, with cleanup/redraw
concerns) -- a completely different concept from simultaneous multi-timeframe zone projection, and
Program 21 has not reached its own Phase 04 (the symbol/timeframe-change cleanup phase) yet regardless.
```

## 2. Findings

1. **No cross-timeframe projection mechanism exists anywhere in the Order Block engine or the
   broader codebase.** Every engine class (`CFTSOrderBlockCandidateDetector`,
   `CFTSOrderBlockConfirmationEngine`, `CFTSOrderBlockLifecycleEngine`, and the coordinator) is
   architected around exactly one timeframe per instance. **Feature Not Implemented** (a distinct
   classification from this program's usual vocabulary, used here — as Program 5's Phase 07 also
   required — because none of Correct-by-Evidence/Static-Trace/Requires-Targeted-Validation/
   Architecture-Concern/Confirmed-Defect accurately describes "the audited capability has zero
   lines of implementation").
2. **The phase's acceptance criterion is vacuously satisfied, not violated**: "no contradictory
   zone state between timeframe contexts for the same underlying level" cannot be false when zero
   timeframe contexts for the same level are ever produced. This is the same reasoning Program 5's
   Phase 07 applied to its own, structurally identical situation.
3. **No integration test was written**, and none would be meaningful: fabricating a test harness
   around a mechanism that does not exist would either (a) test something else entirely and
   mislabel it as this phase's subject, or (b) assert on the absence of code, which is what this
   report's grep evidence already does directly and honestly. Program 5's Phase 07 made the same
   choice for the same reason.
4. This finding does not affect REM-001, REM-002, or any other open item — it is orthogonal to all
   of them.

No new confirmed defects. No production code was modified — implementing cross-timeframe
projection would itself be a substantial, unplanned feature addition, explicitly out of scope for
an audit-only phase per standing instruction.

## 3. Runtime evidence

None produced. No test file was created for this phase, consistent with finding #3 and with
Program 5's Phase 07 precedent. The evidence for this phase's conclusion is the exhaustive static
search recorded in §1, which is fully reproducible by re-running the same greps against the current
source tree.

### Directly tested vs. static-trace vs. untested

**Directly tested:** N/A — there is no runtime mechanism to exercise.

**Static code-trace conclusions:** the complete absence of any cross-timeframe projection code path,
established by exhaustive search of every `ENUM_TIMEFRAMES`-typed field and every
`m_timeframe_engine` call site in the engine, plus a targeted search of the entire
`Include/Failure_To_Success` tree for projection-related identifiers.

**Untested assumptions:** none applicable to this phase's actual (negative) finding.

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001**, **REM-002**, Phase 05's coverage gap, Phase 09's WICK/CLOSE `mitigation_mode` gap,
  Phase 10's coordinator-level `consumed`/EventBus gap, and Phase 11's `BuildLifecycleInput()` gap —
  all carried forward unchanged. This phase's finding is unrelated to all of them.
- **New this phase:** cross-timeframe projection is unimplemented. This is **not** added to
  `docs/order-block-certification/remediation-register.md`, since that register tracks confirmed
  *defects* in existing code, not absent features — recording it there would misrepresent a scope
  gap as a code-correctness problem. It is recorded here, in this report, and in the roadmap status
  line, exactly as Program 5's Phase 07 recorded its own identical finding without a remediation-
  register entry.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase.

## 5. Phase 12 certification recommendation

**Recommend: Phase 12 ACCEPTED as COMPLETE, confirmed not currently applicable.** No new confirmed
defects. The phase's acceptance criterion is vacuously satisfied because the feature it guards does
not exist; no integration test was fabricated against a nonexistent mechanism. This disposition
directly follows the established precedent set by Program 5's Phase 07, the only other phase in
this entire roadmap to face the identical situation (a "cross-timeframe" phase gated on Program 4's
registration infrastructure, where the consuming engine turned out to operate on a single timeframe
only).

**No production code was modified in this phase. No unplanned remediation phase was inserted** —
implementing cross-timeframe projection is a feature addition, not a defect fix, and is explicitly
out of scope for an audit-only phase absent separate instruction.

---

## Artifacts produced

- This report.

## Next step

Awaiting approval to begin Phase 13 (EventBus semantic-correctness verification). Per instruction,
stopping here.
