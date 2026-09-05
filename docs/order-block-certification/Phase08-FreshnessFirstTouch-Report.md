# Program 9, Phase 08 — Freshness/First-Touch Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies freshness and first-touch tracking, per the authoritative roadmap's Phase 08
objective: "Verify freshness and first-touch tracking correctly gate zone re-use." REM-001 and
REM-002 are carried forward unchanged (§4); neither is addressed or remediated here.

## REM-002 evidence-scoping

This phase's test uses exactly one real candidate (via `Detect()`+`Confirm()`, which passes through
the REM-002-affected `ContainsDuplicateCandidate()`), purely as a starting `ACTIVE` block — the
fixed dataset reliably supplies at least one, so REM-002 does not obstruct this phase's evidence.
The lifecycle scenarios themselves (touch/re-touch/invalidation-preemption) exercise
`CFTSOrderBlockLifecycleEngine::Process()` directly with controlled synthetic bars — a code path
REM-002 does not touch at all (REM-002 is specific to candidate/persistent-block deduplication, not
lifecycle bar-walking). No REM-002-related evidence gap applies to this phase's core findings.

## 1. Freshness/first-touch call graph

```
CFTSOrderBlockLifecycleEngine::Process(blocks[], bars[], ...)              [PUBLIC, line 12247]
  seeds update.updated_block = blocks[block_index]   <- current PERSISTENT state (carries forward
                                                          first_touch_time from prior cycles)
  for each bar, oldest -> newest, since block.activation_time:
    1. Expiry check (age_bars > order_block_expiry_bars)      -- if triggered: emit EXPIRED, break
    2. Invalidation check (BarInvalidatesBlock)                -- if triggered: emit INVALIDATED, break
    3. Touch check (BarTouchesBlock: bar.high>=zone_low && bar.low<=zone_high)
         if !touches: continue (no state change)
         first_touch = (update.updated_block.first_touch_time <= 0)
         if first_touch:
              ApplyTouch() -- sets first_touch_time=bar.open_time (ONCE), touch_count++,
                              untouched=false, builds+appends ONE FTS_ORDER_BLOCK_EVENT_TOUCHED
                              via AppendUniqueEvent()
         else:
              touch_count++ only -- NO event built, NO first_touch_time change
    4. mitigation-percent tracking (penetration depth, partial/full mitigation) -- unconditional,
       independent of the touch gate

AppendUniqueEvent() -> ContainsDuplicateEvent() [secondary, within-batch fingerprint check on
                        order_block_id+event_time+event_type -- a redundant safety net; the PRIMARY
                        correctness mechanism is the first_touch_time<=0 gate itself]
```

**Key structural facts confirmed by direct trace:**
- Exactly ONE gate (`first_touch_time<=0`) controls whether the TOUCHED event is ever built.
- `touch_count` is a separate, cumulative counter incremented on every touching bar — never gated —
  correctly distinguished from the singular first-touch event/timestamp.
- Expiry and Invalidation are checked, in that priority order, BEFORE touch detection, each with its
  own `break` on trigger — so at most one of {expiry, invalidation, touch} can occur per bar, never
  two combined.
- `update.updated_block` is seeded from the caller-supplied `blocks[]` array (the coordinator's
  current persistent state in production), so `first_touch_time` genuinely persists across what
  would be separate `Refresh()` cycles, not just within one `Process()` call.

## 2. Findings

1. **A zone's TOUCHED event is built and emitted exactly once, gated by `first_touch_time<=0`, and
   never re-emitted for subsequent touching bars within the same `Process()` call.** Directly
   tested: 3-bar scenario (no-touch, touch, touch-again) produces exactly 1 `TOUCHED` event,
   `touch_count==2`. **Correct by direct evidence.**
2. **The first-touch gate persists correctly across cycles**, not just within one call: re-running
   `Process()` with the block state carried forward from the first call (already `first_touch_time>0`)
   against the identical bars produces zero additional `TOUCHED` events. **Correct by direct
   evidence.**
3. **`touch_count` and the singular first-touch event/timestamp are correctly distinguished
   concepts** — the former increments on every touching bar, the latter is set at most once.
   **Correct by direct evidence.**
4. **Invalidation preempts first-touch recording**: when the very first post-activation bar both
   overlaps the zone and breaches the invalidation level, the loop's `break` after invalidation means
   touch detection is never reached for that bar — `first_touch_time` remains 0 forever for that
   block, and no `TOUCHED` event is ever recorded, only `INVALIDATED`. This is a real, notable
   interaction between two mechanisms (first-touch vs. invalidation), not a defect: an Order Block
   invalidated on its first real price interaction never had a legitimate "test" of the zone in SMC
   terms. **Correct by direct evidence** (directly reproduced and confirmed intentional by the
   priority-ordering trace).
5. `ContainsDuplicateEvent()`'s fingerprint check is a secondary, within-batch safety net; it was
   not the mechanism this phase's scenarios needed to rely on (the `first_touch_time` gate alone
   fully explains the observed behavior), so its own necessity/redundancy was not separately
   stress-tested. **Correct by static trace.**
6. REM-001 and REM-002 — unaffected by freshness/first-touch findings; both carried forward
   unchanged (§4).

No new confirmed defects were found in freshness/first-touch tracking.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_FreshnessFirstTouch_Phase08.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_FreshnessFirstTouch_Phase08.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal (real EURUSD H4 data used only to obtain one real confirmed candidate;
subsequent lifecycle scenarios use controlled synthetic bars for precise touch/invalidation
placement). Full output archived at
`docs/order-block-certification/evidence/Phase08_FreshnessFirstTouch_TestRun_Results.csv`.

**Final result: 24/24 assertions pass, 0 failures** (after two test-construction fixes — bar
`shift` needing to be `>=1`, and bar `shift` needing to increase with age across the 3-bar
scenario — both harness bugs, not production issues).

| Scenario | Result |
|---|---|
| TOUCHED emitted exactly once across 3 bars (no-touch, touch, touch-again) | PASS |
| `touch_count==2`, `first_touch_time` = first touching bar | PASS |
| Cross-cycle persistence: carried-forward block state produces zero additional TOUCHED events | PASS |
| Invalidation on the first bar preempts first-touch: zero TOUCHED events, `first_touch_time` stays 0, INVALIDATED present | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** the first-touch gate itself, its cross-cycle persistence, `touch_count`'s
independent behavior, and the invalidation-preempts-touch interaction.

**Static code-trace conclusions:** the Expiry-before-Invalidation-before-Touch priority ordering and
its `break`-per-bar structure; `ContainsDuplicateEvent()`'s role as a secondary safety net.

**Untested assumptions:** behavior when a block transitions through `PARTIALLY_MITIGATED` before a
later touch in a subsequent cycle (deferred to Phase 09, which covers mitigation lifecycle
specifically); real multi-week price paths with many real touching bars rather than a small
controlled synthetic set.

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — **confirmed, unresolved.**
  Unaffected by freshness/first-touch findings.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — **confirmed certification
  blocker** for `ContainsDuplicateCandidate()` (directly validated by runtime testing, Phase 06);
  `FindPersistentBlockIndex()` remains **implicated by the same identity design but not
  independently exercised** — not re-classified here. This phase's own use of `Detect()`/`Confirm()`
  to obtain a starting block passes through the REM-002-affected path, but only one surviving
  candidate was needed and reliably obtained, so no evidence gap resulted (see §"REM-002
  evidence-scoping" above).
- **Phase 05's second displacement-rejection call-site coverage gap** — **Requires Targeted
  Validation**, carried forward unchanged. Unrelated to freshness/first-touch; not touched by this
  phase.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002.

## 5. Phase 08 certification recommendation

**Recommend: Phase 08 ACCEPTED as COMPLETE.** No new confirmed defects. The acceptance criterion
("A zone's first-touch state is never reported twice for the same touch event") is met by direct
evidence: the `first_touch_time<=0` gate is the single, correctly-persisting source of truth, and
its interaction with Expiry/Invalidation priority ordering was directly confirmed rather than
assumed.

**Certification requirement met:** "Unit test passes" — 24/24 assertions pass on real execution,
permanent test file added.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_FreshnessFirstTouch_Phase08.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase08_FreshnessFirstTouch_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 09 (Mitigation lifecycle audit). Per instruction, stopping here.
