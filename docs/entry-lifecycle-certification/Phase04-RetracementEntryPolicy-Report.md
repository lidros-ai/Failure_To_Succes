# Program 12, Phase 04 — Retracement-Entry Policy Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Verify CHOCH-without-retracement is correctly prevented when
configured," accepted against a passing `Tests/Scenario/SetupExpiringBeforeRetracement` scenario
test. This phase also owned the last unresolved piece of Phase 01/02's central state-model question:
`RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` — the three roadmap-named states with no confirmed
home anywhere audited through Phase 03.

## 1. The mechanism, found by direct read of `SFTSEntryEngineConfig`

Retracement entry is not implemented as a distinct candidate state at all — no
`RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` concept exists anywhere in
`Entry/FTS_EntryEngine.mqh` or `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` (both confirmed
at 100% coverage across Phases 01–03). Instead, it is implemented — more simply, and as the **shipped
production default**, not an opt-in special case — via `SFTSEntryEngineConfig::SetDefaults()`
(lines 844–944):

```
order_style        = FTS_ENTRY_ORDER_STYLE_LIMIT;               // pending, not market
entry_price_method  = FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT;      // the zone level, not current price
stop_loss_method    = FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION; // the same zone's own boundary
```

By default, every Entry Candidate is a **pending limit order sitting at the Order Block's own zone
level**, not an immediate fill at whatever price triggered the Confirmation. "Retracement" is enforced
by ordinary broker pending-order semantics — the order mechanically cannot fill until price actually
returns to its level — rather than by Entry tracking a distinct waiting condition itself. This is a
materially different (and simpler) architecture than the roadmap's phrasing implies, but it achieves
the identical practical outcome: a CHOCH/structural break by itself can never immediately fill a
retracement-configured setup, because the computed entry price is the zone, not the break price.

**The one place this could go wrong is guarded:** `SFTSEntryEngineConfig::Validate()` (lines
1163–1174) rejects the one nonsensical combination — `order_style == MARKET` paired with a
zone-based `entry_price_method` (anything other than `MARKET` or `CONFIRMATION_CLOSE`) — which would
otherwise mean "fill immediately, at a price that isn't where the market currently is," an undefined
semantic. The reverse (pending order style paired with market-style pricing) is legitimate — a
degenerate but coherent "limit order at the current price" — and is correctly left unrestricted.

## 2. Resolving the last open state-model question

`RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` do not map to any Entry-owned concept, confirmed
(not merely still-open) as of this phase. The candidate's own `state` field never distinguishes "order
placed, waiting to fill" from "order filled" — both are represented identically as `ACTIVE`, with the
distinction living entirely in `entry_price.market_entry`/`pending_entry` and, ultimately, in whatever
the real broker does with the pending order once Execution (Program 14, **NOT_STARTED**) exists to
place it. This is architecturally consistent with Phase 02's own finding for
`RISK_PENDING`/`APPROVED`/`EXECUTION_PENDING`/`EXECUTED` — Entry's `ACTIVE` state is coarser than the
roadmap's narrative implies, and the finer-grained distinctions the roadmap names live in *data fields
on the candidate* (`pending_entry`, `order_style`) or in *downstream engines not yet built* (Execution
tracking whether the broker order has actually filled), not in additional states of Entry's own enum.

**Combined with Phase 02's and this phase's findings, the roadmap's full 12-state list is now fully
accounted for:**
- `DETECTED`/`VALIDATED` → Entry's own `CREATED` (transient, immediately resolved within `Build()`).
- `RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` → represented as `ACTIVE` + `pending_entry=true`,
  distinguished only by data fields, not states (this phase).
- `RISK_PENDING`/`APPROVED` → Risk's own separate, already-certified decision lifecycle (Phase 02,
  Program 13).
- `EXECUTION_PENDING`/`EXECUTED` → plausibly Execution's own future lifecycle (Program 14,
  unconfirmed, out of scope until that program exists).
- `EXPIRED`/`INVALIDATED`/`REJECTED` → Entry's own terminal states, directly implemented and proven
  (`EXPIRED`, `REJECTED`) — no state literally named `INVALIDATED` exists, but `ORDER_BLOCK_INVALIDATED`
  is one of the five real `EXPIRED` reasons (Phase 02), which is the closest implemented equivalent.

**Classification: RESOLVED — the roadmap's 12-state model is a cross-program, cross-abstraction-level
conceptual narrative (some names map to Entry's own coarse states, some to data fields on those
states, some to other programs' own separate lifecycles, one to a not-yet-built program), not a
literal single enum anywhere in the codebase. Not a confirmed defect at any point in this
investigation.**

## 3. Real execution: `Tests/Scenario/SetupExpiringBeforeRetracement/FTS_Scenario_SetupExpiringBeforeRetracement.mq5`

New permanent scenario test composing real `CFTSEntryPriceCalculator`, `CFTSEntryStopLossCalculator`,
and `CFTSEntryCandidateBuilder` (not hand-faked results) into the narrative the roadmap's own expected
test name describes:

1. Confirms the shipped defaults are genuinely `LIMIT`/`ORDER_BLOCK_MIDPOINT`/`ORDER_BLOCK_INVALIDATION`.
2. Real `CFTSEntryPriceCalculator.Calculate()`, given a market price well outside a hand-built Order
   Block zone: the computed entry price is the **zone midpoint**, not market price, and is correctly
   flagged `pending_entry=true`/`market_entry=false`.
3. Real `CFTSEntryStopLossCalculator.Calculate()`: the stop is anchored at the same zone's own
   invalidation boundary, `structurally_anchored=true`.
4. A full `SFTSEntryCandidate` assembled around those two real results (take-profit/risk/quality
   fields hand-built, since that math is not specific to the retracement question and is already
   proven correct elsewhere per Phase 01), with a manufactured aged `creation_time` simulating "price
   never came back."
5. Real `CFTSEntryCandidateBuilder::RefreshExpiration()` — the same class/method/`AGE_BARS` mechanism
   proven in Phase 02, composed here rather than re-derived — confirms the still-pending, never-filled
   setup correctly expires (`EXPIRED`/`AGE_BARS`) rather than lingering forever or silently becoming a
   market fill (`pending_entry` remains `true` even after expiration).
6. The `MARKET` + zone-price misconfiguration guard genuinely rejects that combination.
7. Regression guard: `MARKET` + `MARKET`-style pricing (a legitimate, non-retracement configuration)
   remains accepted — confirming the guard is precisely scoped, not overly broad.

**Result: 24/24 assertions pass on real execution**, first run, no harness issues (`terminal64.exe`,
EURUSD H4), archived at
`docs/entry-lifecycle-certification/evidence/Phase04_SetupExpiringBeforeRetracement_TestRun_Results.csv`.

## 4. Summary of Phase 04 findings

| Finding | Classification |
|---|---|
| Retracement entry mechanism identified: shipped-default `LIMIT`+`ORDER_BLOCK_MIDPOINT`+`ORDER_BLOCK_INVALIDATION`, enforced via broker pending-order semantics, not a candidate state | **Confirmed implemented**, real execution proof this phase |
| `RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` — last open piece of the state-model question | **Resolved** — represented via data fields on `ACTIVE`, not distinct states; not a defect |
| `MARKET`+zone-price misconfiguration guard | Confirmed correct, real execution proof |
| Full roadmap 12-state list | **Fully accounted for** across Phases 02 and 04 — cross-program/cross-abstraction narrative, not a single-file enum |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `Tests/Scenario/SetupExpiringBeforeRetracement/FTS_Scenario_SetupExpiringBeforeRetracement.mq5` (new permanent scenario test, 24/24 assertions pass).
- `docs/entry-lifecycle-certification/evidence/Phase04_SetupExpiringBeforeRetracement_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 12 Phase 05 (duplicate-entry prevention audit) is next per the roadmap's own phase table — it
owns the full audit of `CFTSEntryDuplicateDetector`, located but not read in structural depth in
Phase 01. Per this engagement's standing methodology, Phase 05 requires fresh explicit user approval
before starting.
