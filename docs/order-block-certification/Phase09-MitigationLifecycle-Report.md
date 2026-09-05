# Program 9, Phase 09 — Mitigation Lifecycle Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies partial/full mitigation tracking, per the authoritative roadmap's Phase 09
objective: "Verify partial/full mitigation tracking is numerically correct." REM-001 and REM-002
are carried forward unchanged (§4); neither is addressed or remediated here.

## REM-002 evidence-scoping

This phase's test uses exactly one real candidate (via `Detect()`+`Confirm()`, which passes through
the REM-002-affected `ContainsDuplicateCandidate()`), purely as a starting `ACTIVE` block — the
fixed dataset reliably supplies at least one, so REM-002 does not obstruct this phase's evidence.
The mitigation scenarios themselves exercise `CFTSOrderBlockLifecycleEngine::Process()` directly
with controlled synthetic bars whose exact prices are engineered to produce hand-calculable
mitigation percentages — a path REM-002 does not touch at all.

## 1. Mitigation calculation call graph

```
CalculatePenetratedDepth(bar, block)                              [PRIVATE, line 11324]
  mitigation_price = ResolveMitigationPrice(bar, block)   <- WICK/CLOSE/BODY per mitigation_mode
                                                              (shipped default: BODY ->
                                                              bullish: min(open,close),
                                                              bearish: max(open,close))
  bullish: depth = zone_high - mitigation_price
  bearish: depth = mitigation_price - zone_low
  clamped to [0, zone_width]

CalculateMitigationPercent(depth, block)                          [PRIVATE, line 11361]
  percent = 100 * depth / zone_width, clamped [0, 100]

Main per-bar loop (after touch detection, Phase 08's territory):
  if(mitigation_percent <= updated_block.mitigation_percent): continue    <- MONOTONIC NON-DECREASE
                                                                              GUARD: a shallower or
                                                                              equal reading is a
                                                                              complete no-op for the
                                                                              rest of this bar's
                                                                              mitigation processing
  updated_block.penetrated_depth = penetration_depth
  updated_block.mitigation_percent = mitigation_percent               <- always updates once past
                                                                           the guard, regardless of
                                                                           partial/full thresholds
  if(mitigation_percent >= full_mitigation_percent [default 100]):
       ApplyFullMitigation() -> state=FULLY_MITIGATED, terminal=true, FULL_MITIGATION event, break
  else if(mitigation_percent >= partial_mitigation_percent [default 50] && !partial_event_emitted):
       ApplyPartialMitigation() -> state=PARTIALLY_MITIGATED, PARTIAL_MITIGATION event

partial_event_emitted = (updated_block.state==PARTIALLY_MITIGATED) at the START of Process() --
  seeded from the CURRENT persistent state, so once a block has ever entered PARTIALLY_MITIGATED
  (any prior cycle), the PARTIAL_MITIGATION event can never be emitted again for that block, even as
  mitigation_percent keeps climbing further (below the full threshold) -- exactly analogous to
  Phase 08's first-touch, one-time-event pattern, applied here to the "becomes partially mitigated"
  transition instead of the "becomes touched" transition.
```

## 2. Findings

1. **`CalculatePenetratedDepth()`/`CalculateMitigationPercent()`'s linear formula is numerically
   exact.** Four hand-calculated percentages (25%, 60%, 70%, 100%) were engineered into controlled
   bars' BODY edges and reproduced exactly by the production calculation. **Correct by direct
   evidence.**
2. **The monotonic non-decrease guard works as designed**: a bar reaching a shallower penetration
   than already recorded is a complete no-op for mitigation state — directly tested in an isolated
   2-bar scenario (60% then 40%): `mitigation_percent` remained at 60%, never dropping to 40%.
   **Correct by direct evidence.**
3. **The partial-mitigation event follows the same one-time-event design as Phase 08's first-touch**:
   it fires exactly once, on the first bar that crosses the 50% threshold, and is never re-emitted
   even as `mitigation_percent` continues climbing (70%) while still below the full threshold — a
   genuinely new finding for this phase, not previously documented, though structurally identical to
   the first-touch pattern already confirmed in Phase 08. **Correct by direct evidence.**
4. **Full mitigation (100%, the shipped default threshold) is correctly terminal**: state transitions
   to `FULLY_MITIGATED`, `active` becomes `false`, `fully_mitigated`/`mitigated` both become `true`,
   and the bar-walk loop `break`s (no further bars in the same batch are processed for that block).
   **Correct by direct evidence.**
5. Only the shipped default `mitigation_mode` (`BODY`) was exercised end-to-end; `WICK` and `CLOSE`
   variants' formulas are unambiguous by direct source reading (`ResolveMitigationPrice()`) but were
   not independently verified against a real bar in this phase. **Requires targeted validation** for
   the two non-default `mitigation_mode` variants specifically.
6. REM-001 and REM-002 — unaffected by mitigation-lifecycle findings; both carried forward
   unchanged (§4).

No new confirmed defects were found in mitigation lifecycle tracking.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_MitigationLifecycle_Phase09.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_MitigationLifecycle_Phase09.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal (real EURUSD H4 data used only to obtain one real confirmed candidate;
subsequent mitigation scenarios use controlled synthetic bars for precise percentage placement).
Full output archived at
`docs/order-block-certification/evidence/Phase09_MitigationLifecycle_TestRun_Results.csv`.

**Final result: 26/26 assertions pass, 0 failures, on the first real run.**

| Scenario | Result |
|---|---|
| 5-bar path (25%→60%→40%(decrease)→70%→100%): exactly 1 partial event, fired at 60% | PASS |
| Same path: exactly 1 full event, fired at 100% | PASS |
| Final state FULLY_MITIGATED, `mitigation_percent==100`, `active==false` | PASS |
| Isolated monotonic-guard check (60% then 40%): percent stays at 60%, not reduced | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** the penetration-depth/mitigation-percent formula at 4 exact hand-calculated
values; the monotonic non-decrease guard in isolation; the one-time partial-event pattern (including
continued percentage updates without re-emission); full mitigation's terminal transition.

**Static code-trace conclusions:** `ResolveMitigationPrice()`'s WICK/CLOSE formulas (read directly,
unambiguous); the priority ordering already established in Phase 08 (expiry/invalidation before
mitigation processing) still applies unchanged.

**Untested assumptions:** WICK/CLOSE `mitigation_mode` variants exercised end-to-end on a real bar;
real multi-week price paths with many real mitigating bars rather than a small controlled synthetic
set.

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — **confirmed, unresolved.**
  Unaffected by mitigation-lifecycle findings.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — **confirmed certification
  blocker** for `ContainsDuplicateCandidate()` (directly validated by runtime testing, Phase 06);
  `FindPersistentBlockIndex()` remains **implicated by the same identity design but not
  independently exercised** — not re-classified here. This phase's own use of `Detect()`/`Confirm()`
  to obtain a starting block passes through the REM-002-affected path, but only one surviving
  candidate was needed and reliably obtained, so no evidence gap resulted.
- **Phase 05's second displacement-rejection call-site coverage gap** — **Requires Targeted
  Validation**, carried forward unchanged. Unrelated to mitigation lifecycle; not touched by this
  phase.
- **New this phase:** WICK/CLOSE `mitigation_mode` variants — **Requires Targeted Validation**
  (finding #5 above).

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002.

## 5. Phase 09 certification recommendation

**Recommend: Phase 09 ACCEPTED as COMPLETE.** No new confirmed defects. The acceptance criterion
("Mitigation percentages match hand-calculated values for known price paths") is met by direct
evidence across 4 exact percentage points and the monotonic-guard/one-time-event/terminal-transition
behaviors.

**Certification requirement met:** "Unit test passes" — 26/26 assertions pass on real execution,
permanent test file added.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_MitigationLifecycle_Phase09.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase09_MitigationLifecycle_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 10 (Invalidation/expiration/consumption audit). Per instruction,
stopping here.
