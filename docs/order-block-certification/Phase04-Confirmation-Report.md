# Program 9, Phase 04 — Confirmation System Audit

**Status: COMPLETE (audit-only, per instruction — no production code modified)**
**Date: 2026-07-24**

## Scope note

This phase audits the confirmation system: the state machine, confirmation policies, structure and
liquidity confirmation, timing/sequencing, provenance, duplicate/stale handling, rejection paths,
committed confirmation state, and confirmation events/snapshots. REM-001 (Phase 01's liquidity-
gating defect) is carried forward **unchanged** — Phase 04 found nothing that alters its
classification.

---

## 1. Confirmation state-machine diagram

```
                    CFTSOrderBlockCandidateDetector::Detect()
                                    |
                                    v
                          FTS_ORDER_BLOCK_CANDIDATE  (candidate.state, set at detection time)
                                    |
                                    |  CFTSOrderBlockConfirmationEngine::Confirm()
                                    |    -> BuildDecision() -> decision.accepted?
                                    |
                    +---------------+----------------+
                    | decision.accepted == false      | decision.accepted == true
                    v                                  v
             REJECTED                          ConfirmCandidate() -- single call, two
             (no state stored;                 back-to-back writes, no externally
              result.decisions[] records        observable intermediate state:
              the rejection reason;             confirmed_block.state = FTS_ORDER_BLOCK_CONFIRMED
              candidate is discarded,                          |
              nothing persists)                  BuildConfirmationEvent() (event_type=CONFIRMED,
                                                   previous_state=CANDIDATE, resulting_state=CONFIRMED)
                                                                 |
                                                  confirmed_block.state = FTS_ORDER_BLOCK_ACTIVE
                                                  confirmed_block.active = true
                                                  confirmed_block.untouched = true
                                                                 |
                                                  BuildActivationEvent() (event_type=ACTIVATED,
                                                   previous_state=CONFIRMED, resulting_state=ACTIVE)
                                                                 |
                                                                 v
                                                        FTS_ORDER_BLOCK_ACTIVE
                                                   (both CONFIRMED and ACTIVATED events
                                                    always emitted together, same call)
                                                                 |
                              (coordinator, not this phase's scope --
                               see Phase 01 report for full lifecycle)
                                                                 v
                        PARTIALLY_MITIGATED / FULLY_MITIGATED / INVALIDATED /
                                    ARCHIVED / EXPIRED
```

**Full `ENUM_FTS_ORDER_BLOCK_STATE`** (line 144-155): `UNINITIALIZED, CANDIDATE, CONFIRMED, ACTIVE,
PARTIALLY_MITIGATED, FULLY_MITIGATED, INVALIDATED, ARCHIVED, EXPIRED`.

**Full `ENUM_FTS_ORDER_BLOCK_EVENT_TYPE`** (line 160-172): `NONE, CANDIDATE_CREATED, CONFIRMED,
ACTIVATED, TOUCHED, PARTIAL_MITIGATION, FULL_MITIGATION, INVALIDATED, ARCHIVED, EXPIRED`.

**Confirmed by direct evidence:** `ConfirmCandidate()` (line 9113-9275) performs the CONFIRMED→ACTIVE
transition in one call with no branch that could leave a block observably "CONFIRMED but not yet
ACTIVE" — both `BuildConfirmationEvent()` and `BuildActivationEvent()` are called unconditionally in
sequence, and both succeeding is required for the function to return `true` at all. Directly tested
(`event_parity` scenario): every accepted candidate produces exactly 2 events, one `CONFIRMED`
(previous=CANDIDATE, resulting=CONFIRMED) and one `ACTIVATED` (previous=CONFIRMED, resulting=ACTIVE),
sharing the same `order_block_id`.

## 2. Confirmation policy matrix

| Confirmation mode | Acceptance rule (`EvaluateConfirmationPolicy`) | `liquidity_confirmed` on accepted block | Tested |
|---|---|---|---|
| `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY` | `structure_available` | `false` unless liquidity also happens to be available | **Yes** (`structure_only` scenario) |
| `FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY` | `liquidity_available` | `true` (acceptance itself requires it) | **Yes** (`liquidity_only` scenario) |
| `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY` (shipped default) | `structure_available && liquidity_available` | `true` (acceptance itself requires it) | **Yes** (`success`, `combined`, `rejection`, `stale` scenarios) |
| `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY` | `structure_available \|\| liquidity_available` | `false` when accepted on structure alone | Covered in Phase 01 defect-validation pass (not re-tested here; unchanged) |

**How mode affects acceptance (required analysis #2):** exactly as documented in
`ResolveRequirements()`/`EvaluateConfirmationPolicy()` (line 8718-8783) — no divergence between the
two functions was found (`ResolveRequirements()`'s `structure_required`/`liquidity_required` flags
are used only for rejection-reason attribution, not for the accept/reject decision itself, which
`EvaluateConfirmationPolicy()` computes independently). **Correct by static trace and direct
evidence** (all four modes' acceptance behavior matches the matrix above).

## 3. Required analysis — findings summary

1. **Every confirmation mode supported:** 4 (`STRUCTURE_ONLY`, `LIQUIDITY_ONLY`,
   `STRUCTURE_AND_LIQUIDITY`, `STRUCTURE_OR_LIQUIDITY`) — see policy matrix above.
2. **Mode effect on acceptance:** see policy matrix above.
3. **State transitions before/after confirmation:** `CANDIDATE` → (`ConfirmCandidate()`, one call) →
   `CONFIRMED` → `ACTIVE`, with both transition events emitted together — see state-machine diagram.
4. **Ordering guarantees:** within `Confirm()`, candidates are processed in the order supplied by the
   caller (a simple `for` loop, line ~9766); no re-ordering, sorting, or priority logic exists.
   `result.events[]` IS explicitly re-sorted chronologically after the loop
   (`SortEventsChronologically()`, called when `event_count>1`) — so while candidates are confirmed
   in input order, the resulting event list is presented in event-time order, which need not match
   input order if candidates' `candidate_time` values aren't already sorted. **Correct by static
   trace** (not independently re-tested — this phase's tests use single-candidate inputs where
   ordering is moot).
5. **Invariants maintained by the confirmation pipeline:** `FTSValidateOrderBlock()` is invoked on
   every confirmed block before it can be returned as accepted (self-consistency of
   direction/origin/displacement/zone-geometry/structure-reference/liquidity-reference, per Phase
   03's audit of that same validator). **Correct by static trace**, reused from Phase 03.
6. **How committed provenance is preserved:** `structure_reference` is copied unchanged from the
   candidate (never rebuilt during confirmation); `liquidity_reference` is built fresh via
   `BuildLiquidityReference()` only when `decision.liquidity_accepted`, from the matched analytical +
   committed Liquidity event pair. **Correct by static trace** (liquidity_reference construction
   itself was not directly re-tested field-by-field in this phase, since Phase 01's own test already
   established the `liquidity_confirmed` flag behavior this phase reuses).
7. **How rejected candidates are handled:** discarded — `result.decisions[]` retains a full decision
   record (including `rejection_reason`) for every candidate whether accepted or not, but
   `result.confirmed_blocks[]` only ever contains accepted ones; nothing about a rejected candidate
   is persisted anywhere downstream. **Correct by direct evidence** (`rejection` scenario).
8. **Whether duplicate confirmation is possible:** **yes, at the confirmation-engine level in
   isolation** — see findings register #1 below. Direct evidence.
9. **Whether stale confirmations are prevented:** partially — liquidity evidence outside the causal
   window (`origin.candle_time` to `candidate_time`) is correctly excluded from matching
   (`IsLiquidityTimeCompatible()`, directly tested via the `stale` scenario), but there is **no
   candidate-age/staleness check** anywhere in the confirmation pipeline itself — `confirmation_time`
   is always the candidate's own historical `candidate_time`, never compared against a "current" time
   (this mirrors Phase 03's parallel finding at the detection layer). **Correct by direct evidence**
   (liquidity timing) **and correct by static trace** (absence of candidate-age check).
10. **Whether replay and normal execution follow identical confirmation rules:** there is only one
    `Confirm()` implementation (no separate replay path), so this reduces to a determinism question,
    directly tested (`replay` scenario: two independent calls on identical input produce identical
    `state`, `structure_confirmed`, `liquidity_confirmed`, `zone_low/high`, `order_block_id`).
11. **Whether confirmation events and snapshots remain consistent:** `result`'s own aggregate
    counters (`accepted_candidate_count`, `total_event_count`, `structure_confirmed_count`,
    `liquidity_confirmed_count`, `dual_confirmed_count`) were directly verified to match manual
    tallies of the actual `confirmed_blocks[]`/`events[]` array contents (`snapshot_proxy` scenario)
    — internal consistency confirmed by direct evidence. The full coordinator-level
    `SFTSCommittedOrderBlockSnapshot` was not reachable in this phase (see untested assumptions).

## 4. Runtime evidence and permanent regression tests

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_Confirmation_Phase04.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_Confirmation_Phase04.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and its executable copy.
Executed for real in the MT5 terminal against real EURUSD H4 market data (2023.06.01-2023.09.01, no
mocks). Full output archived at
`docs/order-block-certification/evidence/Phase04_Confirmation_TestRun_Results.csv`.

**Result: 43/43 assertions pass, 0 failures, on the first real run.**

| Required scenario | Covered by | Result |
|---|---|---|
| Successful confirmation | `success_*` (5 assertions) | All PASS |
| Rejection | `rejection_*` (4 assertions) | All PASS |
| Structure-only confirmation | `structure_only_*` (3 assertions) | All PASS |
| Liquidity-only confirmation | `liquidity_only_*` (3 assertions) | All PASS |
| Combined confirmation | `combined_*` (4 assertions) | All PASS |
| Stale confirmation (liquidity outside causal window) | `stale_*` (2 assertions) | All PASS |
| Duplicate confirmation attempt | `duplicate_*` (3 assertions) | All PASS |
| Replay determinism | `replay_*` (2 assertions) | All PASS |
| Confirmation event parity | `event_parity_*` (4 assertions) | All PASS |
| Confirmation snapshot parity (proxy) | `snapshot_proxy_*` (7 assertions) | All PASS |

### Directly tested vs. static-trace vs. untested (explicit separation, as required)

**Directly tested (real executable evidence, this phase):**
- Successful confirmation under the shipped default with matching structure+liquidity evidence.
- Rejection under the shipped default with no liquidity evidence, with the correct rejection reason
  attributed.
- Structure-only and liquidity-only single-requirement acceptance.
- Combined confirmation's aggregate counters (structure/liquidity/dual confirmed counts).
- Exclusion of liquidity evidence timestamped outside the required causal window
  (`origin.candle_time` .. `candidate_time`).
- That `Confirm()` performs no duplicate-candidate detection of its own (schema field
  `duplicate_candidate_rejection_count` exists but is never incremented).
- Determinism of `Confirm()` across two independent calls on identical input.
- The CONFIRMED+ACTIVATED event pair and its state-transition chain.
- Internal consistency of the confirmation result's own aggregate counters against its own arrays.

**Static code-trace conclusions (not independently re-verified by runtime evidence in this phase):**
- Candidate processing order within `Confirm()`'s loop, and the separate chronological re-sort of
  the output event list.
- `FTSValidateOrderBlock()`'s self-consistency invariants (reused from Phase 03's own direct trace
  of that function; not re-derived here).
- `BuildLiquidityReference()`'s field-by-field construction (only its resulting `liquidity_confirmed`
  boolean effect was directly tested, not every field of the reference struct it produces).
- `STRUCTURE_OR_LIQUIDITY` mode's behavior in this phase — unchanged from, and already covered by,
  the Phase 01 defect-validation pass; not re-tested here to avoid duplicating that evidence.

**Untested assumptions (explicitly flagged, no evidence either way in this program):**
- Whether the coordinator-level defenses (`FindPersistentBlockIndex()`/`AssignPersistentBlockIds()`,
  the event-fingerprint check inside `QueuePendingOrderBlockEvent()`) actually absorb the
  confirmation-engine-level duplication this phase proves is possible, under real multi-cycle replay
  — inferred from static trace (Phase 01 defect-validation report), not independently re-verified
  here; exercising it directly requires the full 6-engine coordinator, confirmed infeasible to wire
  live (same constraint as Phase 01/02/03).
- Full `SFTSCommittedOrderBlockSnapshot` parity at the coordinator/transaction level — this phase
  verified a narrower claim (the confirmation *result's* own internal consistency), not the full
  commit-transaction snapshot, for the same reachability reason.

## 5. Findings register

| # | Finding | Classification |
|---|---|---|
| 1 | `CFTSOrderBlockConfirmationEngine::Confirm()` performs no duplicate-candidate detection of its own — the schema field `SFTSOrderBlockConfirmationResult.duplicate_candidate_rejection_count` exists (declared, reset, validated, and printed) but no code path in `Confirm()` ever increments it. Calling `Confirm()` twice on an identical candidate produces two independent, identical accepted results. Duplicate-block prevention is entirely delegated to the coordinator (`FindPersistentBlockIndex()`/`AssignPersistentBlockIds()`) and duplicate-event prevention to the fingerprint check inside `QueuePendingOrderBlockEvent()`, neither of which is part of the confirmation engine itself. | **Requires targeted validation** — whether the coordinator-level defenses are sufficient in practice was not verified in this program (the full 6-engine coordinator is not reachable); until that is directly exercised, this is a real gap in the confirmation engine's own defenses, not yet proven harmless or harmful at the system level. |
| 2 | No candidate-age/staleness check exists anywhere in the confirmation pipeline: `confirmation_time` is always the candidate's own historical `candidate_time`, and nothing compares it to a current/"now" time. This mirrors Phase 03's parallel finding at the detection layer. | **Correct by static trace** (absence confirmed by reading every relevant function; not a defect since nothing in the acceptance criteria requires a staleness check — but recorded for completeness per the phase's explicit staleness question). |
| 3 | Liquidity evidence timing is correctly bounded to the causal window between a candidate's origin bar and its own detection time; evidence outside that window is excluded from matching regardless of otherwise-compatible direction/type. | **Correct by direct evidence.** |
| 4 | All four confirmation modes behave exactly as their names imply, with no cross-mode leakage (e.g. `LIQUIDITY_ONLY` never silently accepts on structure alone). | **Correct by direct evidence** (3 of 4 modes) **and correct by static trace** (`STRUCTURE_OR_LIQUIDITY`, reusing Phase 01's evidence). |
| 5 | The CONFIRMED/ACTIVATED transition is atomic from an external-observer's perspective (one call, no partial-state window), and both events always carry matching `order_block_id` and a correct previous/resulting state chain. | **Correct by direct evidence.** |
| 6 | Confirmation result's aggregate counters are internally self-consistent with its own confirmed-block/event arrays. | **Correct by direct evidence** (this is a narrower claim than full snapshot parity — see untested assumptions). |
| 7 | REM-001 (Phase 01 liquidity-gating defect) — unaffected by confirmation-system findings; still open. | **Confirmed defect** (unchanged; see remediation register). |

No new confirmed defects were found in the confirmation system itself. Finding #1 is the most
significant new item from this phase — recorded as "requires targeted validation" rather than
"architecture concern" or "confirmed defect" because this phase could not determine whether the
coordinator's downstream defenses make the confirmation engine's own lack of dedup harmless in
practice, consistent with the more careful classification standard the user set for the equivalent
Phase 03 finding.

## 6. Updated remediation register

`docs/order-block-certification/remediation-register.md` — REM-001 carried forward **unchanged**;
Phase 04 found nothing affecting its classification, exposure, or required fix. No new REM entries
were added: finding #1 above is recorded in this phase's own findings register, not the remediation
register, because it is not (yet) classified as a confirmed or latent defect — it is an open
question about whether downstream layers compensate for it, explicitly marked "requires targeted
validation" rather than something requiring a remediation plan.

## 7. Phase 04 certification recommendation

**Recommend: Phase 04 ACCEPTED as COMPLETE.** No new confirmed defects in the confirmation system.
The confirmation policy matrix, state machine, and event-pair invariant are all confirmed correct by
direct, real, executable evidence on real market data (43/43 assertions, 0 failures). One item
(finding #1) is recorded as requiring targeted validation at the coordinator level in a future phase
with access to the full 6-engine wiring, rather than resolved either way here.

**Certification requirement:** not specified with a distinct "unit test passes" line item for Phase
04 in the roadmap table as of this writing — treated as satisfied by the same standard as Phase 02/03
(permanent regression test added, compiles clean, passes on real market data).

**No production code was modified in this phase.**

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_Confirmation_Phase04.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase04_Confirmation_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 05. Per instruction, stopping here.
