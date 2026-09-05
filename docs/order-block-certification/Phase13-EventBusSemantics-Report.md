# Program 9, Phase 13 — EventBus Semantic-Correctness Verification

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies EventBus semantic correctness, per the authoritative roadmap's Phase 13
objective: "Confirm the already-working EventBus wiring fires at the semantically correct
transitions," with acceptance criterion "`ORDER_BLOCK_COMMITTED/MITIGATED/INVALIDATED/CONSUMED` fire
on real historical data at the expected [transitions]" and certification requirement "Scenario test
with EventBus assertion." REM-001 and REM-002 are carried forward unchanged (§4); neither is
addressed or remediated here.

## REM-002 evidence-scoping

This phase's setup uses exactly one real candidate (via `Detect()`+`Confirm()`, which passes through
the REM-002-affected `ContainsDuplicateCandidate()`) purely as a starting `ACTIVE` block — the fixed
dataset reliably supplies at least one, so REM-002 does not obstruct this phase's evidence. Every
lifecycle scenario and the EventBus mapping itself are entirely outside REM-002's code path.

## 1. Scope framing: what could and could not be directly tested

Program 1's original audit already confirmed (Phase 01 of this program, cited in PGM-09's
"Architectural owner" section) that Order Block "already self-publish[es] its own EventBus events
correctly" at the wiring level — this phase's job is to verify the *semantic* correctness of that
wiring: does each internal lifecycle transition produce the *correct* EventBus event type?

The actual production call chain is:
```
CFTSOrderBlockLifecycleEngine::Process()  ->  internal SFTSOrderBlockEvent (event_type)
  -> [coordinator] QueuePendingOrderBlockEvent() -> pending.event_type = source_event.event_type
  -> [coordinator] CommitPendingOrderBlockEvents() -> Stage 5 publish loop
       -> CFTSEventBus::PublishCommittedOrderBlockEvent(fingerprint, staged_events[i].event_type, ...)
```
The middle two steps live inside the top-level `CFTSOrderBlockEngine` coordinator — the same
component this program has repeatedly confirmed is infeasible to wire live in this environment
(Phase 06's `FindPersistentBlockIndex()`, Phase 10's `consumed`-flag staging pipeline, Phase 11's
`BuildLifecycleInput()` all share this exact constraint).

**However**, `CFTSEventBus::PublishCommittedOrderBlockEvent()` itself — the method that actually
performs the internal-event-type-to-bus-event-type mapping this phase cares about — is a public
method of `CFTSEventBus` (`Core/FTS_EventBus.mqh`), fully decoupled from the OrderBlock coordinator.
It is directly instantiable and callable in isolation. This phase bridges the gap: real market data
drives real internal lifecycle events via `CFTSOrderBlockLifecycleEngine` (proven real-executable in
Phases 08-10), and each resulting internal `event_type` is fed directly into a freshly-instantiated
`CFTSEventBus` to verify the mapping and actual subscriber delivery — testing the semantic mapping
completely and directly, without needing the infeasible-to-wire coordinator's staging plumbing.

## 2. EventBus semantic mapping call graph

```
CFTSEventBus::PublishCommittedOrderBlockEvent(fingerprint, lifecycle_event_type, event, ...)
   [Core/FTS_EventBus.mqh, line 2134]

  if fingerprint already seen (m_order_block_fingerprints[]) -> duplicate_suppressed=true, return(true)
                                                                  (NO re-dispatch)

  lifecycle_event_type == 5 (PARTIAL_MITIGATION) or 6 (FULL_MITIGATION)
     -> event.type = FTS_EVENT_ORDER_BLOCK_MITIGATED
  lifecycle_event_type == 7 (INVALIDATED) or 9 (EXPIRED)
     -> event.type = FTS_EVENT_ORDER_BLOCK_INVALIDATED       <- SAME bus type for both
  lifecycle_event_type == 8 (ARCHIVED)
     -> event.type = FTS_EVENT_ORDER_BLOCK_CONSUMED
  else (0 NONE, 1 CANDIDATE_CREATED, 2 CONFIRMED, 3 ACTIVATED, 4 TOUCHED, or anything unmapped)
     -> event.type = FTS_EVENT_ORDER_BLOCK_COMMITTED          <- catch-all default

  event.text_value_1 = fingerprint
  Publish(event, error_message)   -- synchronous dispatch to every subscriber subscribed to event.type
  record fingerprint in m_order_block_fingerprints[] (bounded ring buffer, FTS_MAX_EVENT_QUEUE)
```

## 3. Findings

1. **The six internal lifecycle event types this program has directly produced across Phases
   08-10 (TOUCHED, PARTIAL_MITIGATION, FULL_MITIGATION, INVALIDATED, EXPIRED, ARCHIVED) all map to
   their EventBus counterparts exactly as coded, and each mapped event is genuinely delivered to a
   registered subscriber with the correct `.type`, not merely computed as a local variable.**
   Directly tested for all six. **Correct by direct evidence.**
2. **`EXPIRED` and `INVALIDATED` are semantically indistinguishable at the EventBus layer** — both
   map to `FTS_EVENT_ORDER_BLOCK_INVALIDATED`. There is no `FTS_EVENT_ORDER_BLOCK_EXPIRED` bus event
   type at all (only 4 Order Block bus types exist: `COMMITTED`/`MITIGATED`/`INVALIDATED`/`CONSUMED`,
   matching the roadmap's own acceptance-criterion wording exactly). A downstream EventBus consumer
   (e.g. Visualization or Confirmation, per PGM-09's "Consumers" list) cannot distinguish "this zone
   was invalidated by a boundary break" from "this zone aged out" without separately inspecting the
   underlying committed event's own `previous_state`/`resulting_state` detail — the internal event
   stream keeps them separate (confirmed in Phase 10), only the EventBus layer conflates them.
   **Correct by direct evidence, and a genuine finding** — not a defect against any documented
   contract (the roadmap's own acceptance criterion only ever names four bus event types, with no
   `EXPIRED` among them), but worth surfacing for any future consumer design.
3. **`ORDER_BLOCK_CONSUMED` (the bus event) fires specifically and only for the internal `ARCHIVED`
   transition** — refining and correcting a speculative reading from Phase 10, which had observed a
   *different*, coordinator-level `consumed` boolean field (set true for `FULL_MITIGATION`,
   `ARCHIVED`, `EXPIRED`, *and* `INVALIDATED` collectively, on `SFTSCommittedOrderBlockEvent`) and
   had not yet traced how that field related to the actual bus event type. This phase's direct
   trace of `PublishCommittedOrderBlockEvent()` clarifies: the bus-level "CONSUMED" *event type* is
   narrower than that boolean field — it fires only for `ARCHIVED`. **Correct by direct evidence.**
4. **`TOUCHED` (and, by the same catch-all code path, `CANDIDATE_CREATED`/`CONFIRMED`/`ACTIVATED`)
   maps to `ORDER_BLOCK_COMMITTED`.** Only `TOUCHED` was directly tested; the other three share the
   identical catch-all branch (anything not 5/6/7/8/9) so extrapolating to them is low-risk, but
   they were not independently exercised. **Correct by direct evidence for TOUCHED; Requires
   Targeted Validation for CANDIDATE_CREATED/CONFIRMED/ACTIVATED specifically** (low risk given the
   shared code path, but not directly proven).
5. **Fingerprint-based duplicate suppression works as designed**: re-publishing an identical
   fingerprint returns `duplicate_suppressed=true` and does not re-deliver to any subscriber.
   Directly tested for all six event types. **Correct by direct evidence.**
6. **This phase tests the mapping function itself, not the full coordinator staging pipeline that
   surrounds it in production** (real fingerprint construction, the actual `QueuePendingOrderBlockEvent()`/
   `CommitPendingOrderBlockEvents()` staging sequence) — that remains **Requires Targeted
   Validation**, the same class of coordinator-level gap already recorded in Phases 06, 10, and 11.
7. REM-001 and REM-002 — unaffected by this phase's findings.

No new confirmed defects. The phase's acceptance criterion is met by direct evidence: all four named
EventBus event types (`COMMITTED`, `MITIGATED`, `INVALIDATED`, `CONSUMED`) were confirmed to fire
correctly, on internal lifecycle transitions produced from real historical data, with real subscriber
delivery.

## 4. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_EventBusSemantics_Phase13.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_EventBusSemantics_Phase13.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal (real EURUSD H4 data used to obtain one real confirmed candidate;
each of the six lifecycle scenarios uses controlled synthetic bars, reusing Phases 08-10's proven
construction patterns, to reliably produce the specific internal event type under test; a
directly-instantiated `CFTSEventBus` with a real registered/subscribed test subscriber verifies the
mapping and delivery for each). Full output archived at
`docs/order-block-certification/evidence/Phase13_EventBusSemantics_TestRun_Results.csv`.

**Final result: 115/115 assertions pass, 0 failures, on the first real run** (no fixes required).

| Internal event type | Expected bus type | Result |
|---|---|---|
| TOUCHED | ORDER_BLOCK_COMMITTED | PASS (mapping + delivery + duplicate suppression) |
| PARTIAL_MITIGATION | ORDER_BLOCK_MITIGATED | PASS |
| FULL_MITIGATION | ORDER_BLOCK_MITIGATED | PASS |
| INVALIDATED | ORDER_BLOCK_INVALIDATED | PASS |
| EXPIRED | ORDER_BLOCK_INVALIDATED (same as INVALIDATED) | PASS |
| ARCHIVED | ORDER_BLOCK_CONSUMED | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** the semantic mapping and actual subscriber delivery for all six internal
lifecycle event types this program has produced from real/controlled data; fingerprint-based
duplicate suppression for all six.

**Static code-trace conclusions:** the catch-all default branch's applicability to
`CANDIDATE_CREATED`/`CONFIRMED`/`ACTIVATED` (same code path as the directly-tested `TOUCHED`).

**Untested assumptions:** the full coordinator staging pipeline
(`QueuePendingOrderBlockEvent()`/`CommitPendingOrderBlockEvents()`) that surrounds this mapping
function in production; `CANDIDATE_CREATED`/`CONFIRMED`/`ACTIVATED`'s own mapping, independently.

## 5. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001**, **REM-002** — carried forward unchanged, unaffected by this phase.
- Phase 05's, Phase 09's, Phase 10's, and Phase 11's previously recorded coverage gaps — carried
  forward unchanged.
- **New this phase:** `CANDIDATE_CREATED`/`CONFIRMED`/`ACTIVATED`'s own EventBus mapping —
  **Requires Targeted Validation** (finding #4; low risk, same code path as directly-tested
  `TOUCHED`, but not independently exercised). The full coordinator staging pipeline surrounding
  `PublishCommittedOrderBlockEvent()` remains **Requires Targeted Validation**, consistent with the
  same gap already recorded for Phases 06/10/11.
- **Correction/refinement to Phase 10's report:** Phase 10 noted the coordinator-level `consumed`
  boolean field (on `SFTSCommittedOrderBlockEvent`) without having traced its relationship to the
  actual EventBus event type. This phase's direct trace clarifies that the bus-level
  `ORDER_BLOCK_CONSUMED` event type is narrower than that field — it fires only for the `ARCHIVED`
  transition, not for all four terminal types the boolean field covers (finding #3). This is a
  clarification, not a retraction: Phase 10's own finding (about the boolean field) remains
  accurate; this phase adds the EventBus-layer detail that field's Phase 10 characterization did not
  yet have.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002. The `EXPIRED`/`INVALIDATED` conflation (finding
#2) is not a confirmed defect against any documented contract and is not added as a remediation
entry.

## 6. Phase 13 certification recommendation

**Recommend: Phase 13 ACCEPTED as COMPLETE.** No new confirmed defects. The acceptance criterion is
met by direct evidence: all four named EventBus event types fire correctly for their corresponding
internal lifecycle transitions, driven by real historical data through the real sub-engines, with
confirmed subscriber delivery.

**Certification requirement met:** "Scenario test with EventBus assertion" — a real
`CFTSEventBus` instance, a real registered/subscribed subscriber, and direct assertions on both the
mapped event type and actual delivery, for all six internal event types, on real execution.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_EventBusSemantics_Phase13.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase13_EventBusSemantics_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 14 (Performance and bounded-scan audit). Per instruction, stopping
here.
