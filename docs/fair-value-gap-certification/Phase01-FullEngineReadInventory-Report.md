# Program 8, Phase 01 — Full Engine Read and Structural Inventory

**Status: COMPLETE (2026-07-25). No confirmed defect; two discovery findings recorded for
carry-forward into later phases.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Read all 6,166 lines; inventory zone-lifecycle states and
transitions beyond what Program 1 touched," accepted against "Inventory covers all 12 classes/structs
and the transaction/rollback machinery."

## 1. File size and structural count

`FairValueGap/FTS_FairValueGapEngine.mqh` is **6,132 lines** by `wc -l` (one less than the roadmap's
own "6,166" reference — consistent with the same no-trailing-newline `wc -l` discrepancy this
engagement has repeatedly found and not treated as a defect, e.g. Program 11 Phase 01). Read in full,
start to finish, across 4 sequential reads with zero gaps.

**12 top-level structs/classes**, exactly matching the roadmap's own reference figure:

| # | Type | Kind |
|---|---|---|
| 1 | `SFTSFVGInstitutionalAssessment` | struct — per-candidate acceptance-gate audit trail |
| 2 | `SFTSFVGRejectionStatistics` | struct — cumulative rejection counters by category |
| 3 | `SFTSFVGAcceptanceStatistics` | struct — cumulative acceptance distribution |
| 4 | `SFTSFVGIntegrityFinding` | struct — single runtime-integrity audit finding |
| 5 | `SFTSFVGCycleAudit` | struct — immutable per-cycle institutional audit report |
| 6 | `SFTSFairValueGapConfig` | struct — engine configuration |
| 7 | `SFTSFairValueGapSource` | struct — raw 3-candle OHLC source data |
| 8 | `SFTSFairValueGap` | struct — the zone itself |
| 9 | `SFTSFairValueGapEvent` | struct — a single lifecycle event |
| 10 | `SFTSFairValueGapStatistics` | struct — aggregate engine statistics |
| 11 | `SFTSFairValueGapSnapshot` | struct — published snapshot contract |
| 12 | `CFTSFairValueGapEngine` | class — the engine itself |

Also present: 12 enums (`ENUM_FTS_FVG_ENGINE_STATE`, `_DIRECTION`, `_STATE`, `_EVENT_TYPE`,
`_FILL_MODE`, `_GEOMETRY_MODE`, `_OVERLAP_POLICY`, `_OVERLAP_CLASS`, `_QUALITY_CLASS`,
`_REJECTION_CATEGORY`, `_INTEGRITY_DOMAIN`, `_AUDIT_RESULT`) — not counted in the roadmap's "12"
figure, which evidently refers to structs/classes only.

## 2. The fifth confirmed "immutable bound request" pattern instance

`BindClosedBarCycle()` (~5546-5694) is architecturally identical to Confirmation's
`BindCommittedContext()`, MarketContext's `BindCommittedDealingRange()`, and Risk/Entry's own
authoritative-binding methods: first binding is unconditional; an identical rebind is idempotent; a
**partial** field change for the same cycle is forbidden outright; advancing to a genuinely new cycle
requires the previous cycle to have already been committed (`m_last_processed_closed_bar==
m_bound_closed_bar_time`) and every one of `analysis_cycle_id`/`snapshot_generation`/`closed_bar_time`
to advance strictly monotonically. This is the **fifth** confirmed instance of this codebase's
"immutable bound request" pattern (after Risk, Entry, Confirmation, and MarketContext).

## 3. Transaction/rollback machinery

`BeginTransaction()`/`RollbackTransaction()`/`CommitTransaction()`/`AbortTransaction()` (~2007-2394)
follow the same explicit-backup-and-restore pattern as FVG's own Program 1 EventBus wiring already
partially read: zones, events, statistics, snapshot, published snapshot, publication sequence/cycle
bookkeeping, next-ID counters, cycle-audit report, and integrity findings are ALL copied into dedicated
`m_transaction_*_backup` fields at `BeginTransaction()`, and every one is explicitly restored on
`RollbackTransaction()` — including audit-ID monotonicity preservation
(`if(m_next_audit_id<m_transaction_next_audit_id_backup) m_next_audit_id=...`) so a rolled-back failed
audit never causes a future audit ID to be reused. Both `WarmUp()` and `Refresh()` wrap their entire
detect→lifecycle→snapshot→audit→publish pipeline inside one transaction, aborting (with full state
restoration) on any single-stage failure.

## 4. Zone lifecycle: states, transitions, and a discovery finding

`ENUM_FTS_FVG_STATE` declares 7 members: `UNINITIALIZED`, `ACTIVE`, `PARTIALLY_FILLED`, `FILLED`,
`INVALIDATED`, `EXPIRED`, `ARCHIVED`.

Grepping every assignment site of `zone.state=` across the entire file:

```
zone.state=FTS_FVG_STATE_ACTIVE;          (AddZone — creation)
zone.state=FTS_FVG_STATE_EXPIRED;         (UpdateZoneLifecycle — age-out)
zone.state=FTS_FVG_STATE_FILLED;          (UpdateZoneLifecycle — full fill)
zone.state=FTS_FVG_STATE_PARTIALLY_FILLED; (UpdateZoneLifecycle — partial fill)
```

**Discovery finding, recorded for carry-forward into Phase 04 and Phase 07**:
`FTS_FVG_STATE_INVALIDATED` and `FTS_FVG_STATE_ARCHIVED` are declared, referenced in `IsTerminal()`,
`FTSFVGStateToString()`, and the snapshot-agreement counters — but **never assigned to `zone.state`
anywhere in the file.** When a zone is fully filled with `invalidate_on_full_fill=true`,
`UpdateZoneLifecycle()` sets `zone.state=FTS_FVG_STATE_FILLED` and separately sets the **boolean**
`zone.invalidated=true` — the `state` enum itself never transitions to `FTS_FVG_STATE_INVALIDATED`.
Consequently:
- `FTSFVGStateToString()` will report `"FILLED"` for an invalidated-via-full-fill zone, never
  `"INVALIDATED"`.
- The snapshot's `invalidated_count` field (populated by counting `zone.state==
  FTS_FVG_STATE_INVALIDATED` in both `RebuildSnapshot()` and
  `ValidateSnapshotCollectionAgreement()`) is **structurally always zero** — a permanently dead
  statistic, since nothing ever produces that state value.
- `IsTerminal()` and the EventBus `FVG_INVALIDATED` publication both key off the **boolean**
  `zone.invalidated` flag (and `zone.invalidation_time`), not the `state` enum — so termination
  detection and event firing are unaffected by this gap; only the state-enum's own descriptive/
  statistical surface is affected.
- `FTS_FVG_STATE_ARCHIVED` has no assignment site at all under any code path — fully dead.

This mirrors the same "roadmap/enum declares more than the code reaches" pattern this engagement has
repeatedly found elsewhere (Program 11's 3 dead rejection reasons, Program 12's dead enum members) and
not classified as a defect where the underlying functional behavior is unaffected. Because Phase 04
("Invalidation policy audit") and Phase 07 ("EventBus semantic-correctness verification") are directly
about this program's invalidation behavior, this finding is carried forward there rather than resolved
now — Phase 01 is inventory-only.

## 5. Invalidation: `invalidate_on_full_fill` is confirmed the only invalidation path

Confirmed by the same grep: `zone.invalidated=true` is set in exactly one place in the entire file —
inside `UpdateZoneLifecycle()`'s full-fill branch, gated by `if(m_config.invalidate_on_full_fill)`.
There is no independent invalidation trigger elsewhere (no structure-break invalidation, no
gap-fill-without-full-fill invalidation, no manual/external invalidation entry point). This confirms
Program 1's own finding precisely. Whether this is the *correct* policy — not just the only one — is
Phase 04's own job, not resolved here.

## 6. Overlap policy, confirmed by direct trace

`ClassifyOverlap()` only compares a candidate against **existing zones of the same direction**
(`existing.direction!=direction) continue;`) — a bullish and bearish FVG can freely overlap in price
without ever being classified or overlap-policy-gated against each other. Classification precedence
(strongest wins): `EXACT` > `CONTAINS_EXISTING`/`NESTED_INSIDE` > `PARTIAL` > `NONE`.

`ValidateOverlapPolicy()` behavior by configured policy:
- **`EXACT` overlap is always rejected outright**, regardless of `overlap_policy` — "Exact duplicate
  FVG geometry is not admissible."
- **`NESTED_INSIDE`** is separately gated by `allow_nested_zones` (config-level, independent of
  `overlap_policy`) before `overlap_policy` is even consulted.
- **`ALLOW`**: accepts any remaining overlap.
- **`REJECT_ANY`**: rejects any non-`NONE` overlap.
- **`REJECT_NESTED`**: rejects `NESTED_INSIDE` or `CONTAINS_EXISTING` only; `PARTIAL` is still allowed.
- **`KEEP_WIDER`**: accepts only if the candidate's width strictly exceeds the specific overlapping
  zone's width; the actual *replacement* (removal of the narrower zone) happens later in `AddZone()`.
- **`KEEP_NEWER`**: accepts unconditionally; `AddZone()` removes the superseded zone via
  `RemoveZoneAtIndex()`.

Config-level self-consistency is enforced at `SFTSFairValueGapConfig::Validate()`:
`overlap_policy==REJECT_NESTED && allow_nested_zones==true` is rejected as an invalid configuration
combination outright — the two settings cannot contradict each other.

## 7. Mitigation (fill) percentage calculation

`UpdateZoneLifecycle()` computes fill purely from the zone's own remaining-width tracking:
`remaining_high`/`remaining_low` are clamped toward the fill price (wick or close, per
`fill_mode`) on each intersecting closed bar; `fill_percent = (initial_width - remaining_width) /
initial_width * 100`, clamped to `[0,100]`. Full fill triggers at `remaining_width<=EPSILON ||
fill_percent>=100-EPSILON`. Phase 03 will hand-verify this against known price paths.

## 8. Expiration and cleanup

Age-based expiration (`age_bars>maximum_age_bars`, default 500) fires only if
`m_config.expire_old_zones` is true. Terminal-zone array retention is governed independently by
`preserve_terminal_zones`: when false, terminal zones (`IsTerminal()==true`) are physically removed
from `m_zones[]` every `WarmUp()`/`Refresh()` cycle (with their lifecycle events explicitly preserved —
`RemoveEventsForZone()` is a documented no-op precisely because "lifecycle events are immutable
historical evidence"). Phase 06 will verify this bounds zone-array growth across an extended replay.

## 9. EventBus wiring, confirmed by direct trace (Program 1's own addition)

`PublishCommittedZoneEvents()` fires exactly 3 external event types, each gated on the transition
having occurred on the specific `closed_bar_time` being finalized:
- `FTS_EVENT_FVG_COMMITTED` when `zone.creation_time==closed_bar_time`.
- `FTS_EVENT_FVG_FILLED` when `zone.fully_filled && zone.full_fill_time==closed_bar_time`.
- `FTS_EVENT_FVG_INVALIDATED` when `zone.invalidated && zone.invalidation_time==closed_bar_time`.

Since `invalidation_time` is only ever set in the same code block as `full_fill_time` (both stamped
with `closed_bar.time` together, when `invalidate_on_full_fill=true`), a zone under the shipped default
configuration **fires both `FVG_FILLED` and `FVG_INVALIDATED` on the same closed bar** — this is
consistent with `invalidate_on_full_fill` being the only invalidation path (§5), not a bug; Phase 07
will confirm this dual-firing is the semantically intended behavior via real historical data.
`FIRST_TOUCH`/`PARTIAL_FILL`/`EXPIRED` are recorded internally (`AddEvent()`, appended to `m_events[]`)
but are **not** published to the EventBus — matching the roadmap's own named event set
(`COMMITTED`/`FILLED`/`INVALIDATED` only), not a gap.

## 10. Conclusion

**No confirmed defect.** Full 6,132-line read complete; all 12 structs/classes inventoried; the
transaction/rollback machinery, the fifth "immutable bound request" pattern instance
(`BindClosedBarCycle`), overlap policy, mitigation calculation, expiration/cleanup, and EventBus wiring
are all documented precisely. Two discovery findings are carried forward, not resolved here: (1) the
dead `FTS_FVG_STATE_INVALIDATED`/`FTS_FVG_STATE_ARCHIVED` state-enum members (functionally inert —
boolean flags are the real authority) — relevant to Phase 04/07; (2) `invalidate_on_full_fill` confirmed
the sole invalidation path — Phase 04's own job to judge correctness, not just singularity.

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` to be updated.

## Next step

Phase 02 (zone creation/geometry audit).
