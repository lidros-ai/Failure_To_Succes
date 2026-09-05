# Program 9, Phase 11 — Duplicate/Overlap Resolution Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies overlap-resolution determinism, per the authoritative roadmap's Phase 11
objective: "Verify overlapping candidate resolution is deterministic," with acceptance criterion
"Overlap resolution produces the same result on repeated runs of the same historical data" and
certification requirement "Regression comparison." REM-001 and REM-002 are carried forward
unchanged (§4); neither is addressed or remediated here.

**Important framing, established up front and maintained throughout:** this phase asks a
*different question* than Phase 06 did about the same code. Phase 06 asked "is the duplicate-
resolution key scope-aware?" and answered **no** (REM-002, confirmed defect). This phase asks
"given the resolution key exactly as it exists today — scope-blindness and all — does it produce
the *same* result every time it is run against the *same* input?" Determinism of a mechanism is
orthogonal to that mechanism's correctness. A finding of "deterministic" in this report does **not**
certify the mechanism's correctness and does **not** touch REM-002's open status in any way.

## REM-002 evidence-scoping

Two of this phase's three scenarios (B and C) *deliberately* reconstruct the exact scope-blind
conflation first proven in Phase 06, because that conflation is the only reliably-reproducible
"two candidates overlap" situation this program has established against the fixed dataset — it is
the natural vehicle for asking a determinism question about overlap resolution. Scenario A's
full-pipeline run uses `Detect()`+the same REM-002-affected `ContainsDuplicateCandidate()` path
across the whole 14-break sweep; no evidence gap results because the phase's question (determinism)
is being asked about that exact path, not obstructed by it.

## 1. Duplicate/overlap resolution call graph

```
ContainsDuplicateCandidate(candidates[], candidate_count, candidate)   [PRIVATE, line 6362]
  for i = 0 .. candidate_count-1 (already-accepted candidates THIS Detect() call, in append order):
    skip if symbol/timeframe/direction differ
    MATCH RULE 1 (exact duplicate): same origin.candle_time AND same structure_reference.break_time
    MATCH RULE 2 (OVERLAP rule):    same origin.candle_time AND |midpoint_i - midpoint_new| <=
                                     max(tick_size, zone_padding_price)
    -> first match found returns true (candidate rejected); loop is a pure, sequential, index-order
       scan over caller-supplied arrays/parameters only -- no system time, no randomness, no
       static/global mutable state read

Rule 2 is the actual "overlap resolution" mechanism this phase's title refers to: it catches two
candidates that trace to DIFFERENT structural break events (different structure_reference) but
share an origin bar and therefore near-identical zone geometry -- exactly the scenario REM-002
identified as scope-blind. Rule 1 catches literal duplicates (same origin AND same break event).

Within one Detect() call, candidates are appended to `candidates[]` in the order their justifying
break events are processed (linear scan of the caller-supplied breaks[] array, in the order given
-- validated to be strictly ascending by break_time before processing). The FIRST candidate whose
break event is processed to completion is added unconditionally; every SUBSEQUENT candidate is
checked against everything already accepted. Consequently: "which of two colliding candidates
survives" is entirely determined by relative break_time order in the input -- earlier break_time
is processed first, is accepted first, and causes the later one to be rejected as a duplicate.

m_next_candidate_id resets to the same starting value on every fresh Initialize() (lines 6496,
6615, 6644), so surviving candidates' order_block_id values are themselves reproducible across
independently initialized detector instances given identical input sequences.

THIRD CALL SITE DISCOVERED THIS PHASE: BuildLifecycleInput() [coordinator-level, line ~17922]
merges newly-scored candidates with `m_persistent_blocks` using the IDENTICAL 3-field key
(origin.candle_time + structure_reference.break_time + direction), no scope check -- structurally
the same design as ContainsDuplicateCandidate() and FindPersistentBlockIndex(). Part of the full
6-engine coordinator confirmed infeasible to wire live in this environment (same constraint noted
in Phase 06 for FindPersistentBlockIndex()); not independently runtime-tested here.
```

## 2. Findings

1. **Full-pipeline determinism, real dataset**: running the complete candidate-detection pipeline
   (14-break sweep, the same fixed EURUSD H4 dataset used throughout Program 9) three times, with
   fresh detector instances and byte-identical inputs each time, produced identical
   `detected_candidate_count`, `duplicate_rejection_count`, `internal_candidate_count`/
   `external_candidate_count`, and every surviving candidate's `order_block_id`, `direction`,
   `scope`, `origin.candle_time`, `structure_reference.break_time`, `base_reconstructed`,
   `zone_low`, `zone_high`, and `midpoint`, across all three runs. **Correct by direct evidence** —
   this is the phase's named "regression comparison" certification requirement, satisfied directly.
2. **Deliberate-overlap resolution is repeatable**: the Phase-06-style conflation scenario (two
   genuinely different break events, same origin bar, colliding via Rule 2 above) was run three
   times; the SAME candidate (by scope, `order_block_id`, and zone geometry) survived every time —
   never flip-flopping between the two colliding candidates. **Correct by direct evidence.**
3. **The resolution mechanism is "earliest break_time processed first, wins"**: swapping which of
   the two colliding candidates' break events had the earlier `break_time` (while keeping the input
   array itself in the mandatory ascending order) flipped which candidate survived. This is direct,
   positive evidence of *what* the deterministic rule actually is, not merely that a rule exists.
   **Correct by direct evidence.**
4. **The mechanism's determinism follows directly from its implementation being a pure, sequential,
   index-order scan with no external state** (`ContainsDuplicateCandidate()` reads only its
   parameters; `m_next_candidate_id` resets identically on every fresh `Initialize()`). This is
   consistent with, and now empirically confirmed by, findings #1-3. **Correct by direct evidence
   for the two directly-tested sites; correct by static trace for the general principle.**
5. **A third scope-blind dedup call site was discovered while tracing this phase's scope**:
   `BuildLifecycleInput()`, a coordinator-level method distinct from both `ContainsDuplicateCandidate()`
   (Phase 06/11, directly tested) and `FindPersistentBlockIndex()` (Phase 06, statically implicated).
   It uses the identical 3-field key design and is, by the same static reasoning as the other two
   sites, almost certainly deterministic in the same way — but this was **not independently
   runtime-tested**, since it is part of the full 6-engine coordinator this program has repeatedly
   confirmed infeasible to wire live. **Requires Targeted Validation** for `BuildLifecycleInput()`
   specifically (both its determinism and, separately, whether it shares REM-002's scope-blindness).
6. REM-001 and REM-002 — unaffected by this phase's determinism findings; REM-002 remains an open,
   unresolved, confirmed certification blocker regardless of the mechanism being deterministic
   (§4). Determinism is not correctness.

No new confirmed defects were found. The phase's acceptance criterion ("Overlap resolution produces
the same result on repeated runs of the same historical data") is met by direct evidence, both for
the general pipeline and for the specific overlap-collision scenario REM-002 already identified as
incorrect-but-now-also-shown-to-be-repeatable.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal against real EURUSD H4 market data throughout (no synthetic bars in
this phase — every scenario is a `Detect()` regression comparison over real price history with
controlled/constructed structural break events, matching Phase 06's established construction
pattern). Full output archived at
`docs/order-block-certification/evidence/Phase11_DuplicateOverlapResolution_TestRun_Results.csv`.

**Final result: 26/26 assertions pass, 0 failures** (after one test-construction fix: the initial
Scenario C swapped the input array's element order directly, which put an earlier-break_time event
second in the array — violating the mandatory ascending-break_time ordering `Detect()` enforces,
the same class of harness bug encountered repeatedly in earlier phases. Fixed by instead swapping
*which* break event carried the earlier timestamp while keeping the array itself correctly ordered
ascending — a harness bug, not a production issue).

| Scenario | Result |
|---|---|
| A: full 14-break real-dataset pipeline, 3 fresh runs, full field-by-field diff | PASS (identical across all 3) |
| B: deliberate-overlap collision, 3 fresh runs — same survivor every time | PASS |
| C: reversing which colliding break has the earlier timestamp flips the survivor | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** full-pipeline determinism across 3 runs on real data; deliberate-overlap
collision resolution repeatability across 3 runs; the "earlier break_time wins" mechanism via a
controlled order-reversal.

**Static code-trace conclusions:** the general principle that a pure, sequential, state-free scan
is deterministic by construction; the third call site's (`BuildLifecycleInput()`) structural
similarity to the two directly-tested sites.

**Untested assumptions:** `BuildLifecycleInput()`'s own determinism and scope-awareness (finding
#5); naturally-occurring (not engineered) overlapping candidates in real, unconstrained multi-year
price history, as opposed to this file's deliberately constructed collision.

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — **confirmed, unresolved.**
  Unaffected by this phase's findings.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — **confirmed certification
  blocker** for `ContainsDuplicateCandidate()` (directly validated by runtime testing, Phase 06; its
  *determinism*, a separate property, independently confirmed this phase); `FindPersistentBlockIndex()`
  remains **implicated by the same identity design but not independently exercised** — not
  re-classified here. This phase's evidence does not change REM-002's status in any way: a
  deterministic mechanism can still be, and here is, an incorrect one.
- **Phase 05's second displacement-rejection call-site coverage gap** — **Requires Targeted
  Validation**, carried forward unchanged.
- **Phase 09's WICK/CLOSE `mitigation_mode` coverage gap** — **Requires Targeted Validation**,
  carried forward unchanged.
- **Phase 10's coordinator-level `consumed`/EventBus-publication coverage gap** — **Requires
  Targeted Validation**, carried forward unchanged.
- **New this phase:** `BuildLifecycleInput()` — **Requires Targeted Validation** for both its
  determinism and its scope-awareness (finding #5). This is a newly identified *third* call site
  sharing REM-002's exact dedup-key design; it is recorded here as an evidentiary observation
  expanding the known footprint of that design pattern, not as a new remediation-register entry —
  the root cause (scope-blind key shape) is the same one REM-002 already tracks, and per standing
  instruction, patch grouping and scope expansion are not to be assumed without a dedicated impact
  analysis.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002. The REM-002 entry's existing text already
describes the dedup-key design generally (symbol+timeframe+direction, then same-origin+same-break
OR same-origin+midpoint-tolerance) rather than enumerating call sites exhaustively, so this third
site is additional evidence of the same already-registered pattern, not an omission requiring a
register edit.

## 5. Phase 11 certification recommendation

**Recommend: Phase 11 ACCEPTED as COMPLETE.** No new confirmed defects. The acceptance criterion
("Overlap resolution produces the same result on repeated runs of the same historical data") is met
by direct evidence: three repeated runs of both the full real-dataset pipeline and a deliberately
constructed overlap collision produced identical results every time, and the underlying mechanism
("earliest break_time processed first, wins") was directly demonstrated via a controlled order
reversal.

**Certification requirement met:** "Regression comparison" — three-way identical-result comparison
performed and archived, on real execution.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5` (new permanent
  test).
- `docs/order-block-certification/evidence/Phase11_DuplicateOverlapResolution_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 12 (Cross-timeframe projection audit). Per instruction, stopping
here.
