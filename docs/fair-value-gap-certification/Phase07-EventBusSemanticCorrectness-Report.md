# Program 8, Phase 07 — EventBus Semantic-Correctness Verification

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Confirm Program 1's event wiring fires at the semantically correct
transition, not just a structurally-reachable one," accepted against "`FVG_COMMITTED`/`FILLED`/
`INVALIDATED` fire on real historical data at the expected bars," certification requirement "Scenario
test with EventBus assertion."

## 1. Architectural fact confirmed: WarmUp() suppresses backfill event flooding by design

`PublishCommittedZoneEvents()` is called exactly once per `WarmUp()`/`Refresh()` cycle, checking every
zone in the collection against **one** specific `closed_bar_time` — the bar just finalized. During
`WarmUp()`'s multi-bar historical replay, this means only zones whose transition happens to land on the
**final** replayed bar are ever published; all earlier historical transitions are correctly suppressed.
This phase verifies that this is the actual, working behavior — not merely a plausible reading of the
code.

## 2. Real execution: wired a genuine EventBus + subscriber to a real engine

Built `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_EventBusSemantics_Phase07.mq5`, mirroring the
established pattern in `Tests/Integration/Program02_FVG_EventBus/FTS_Test_FVG_EventBus_Integration.mq5`
(a real `CFTSEventBus` instance, a stub `CFTSEventSubscriber` recording per-type counts, registered and
subscribed to all 3 event types, wired into a real `CFTSFairValueGapEngine` via `Configure(config,
GetPointer(bus), error)`). **18/18 assertions pass, first run**, real `terminal64.exe` execution
against 3,000 real H4 bars. Archived at
`docs/fair-value-gap-certification/evidence/Phase07_EventBusSemantics_TestRun_Results.csv`.

- **Committed/Filled/Invalidated published counts each exactly matched** the count of real zones whose
  respective timestamp (`creation_time`/`full_fill_time`/`invalidation_time`) equals the final
  replayed bar — the precise semantic rule, confirmed by direct comparison against the subscriber's own
  received-event counters.
- **Non-vacuous suppression proof**: the number of zones created during the entire historical replay
  was strictly greater than the number whose `COMMITTED` event was actually published — confirming
  real historical transitions were genuinely suppressed, not merely absent from a trivial dataset.
- **Dual-firing consistency** (Phase 01's own finding): for every zone that was both fully filled and
  invalidated, `full_fill_time` and `invalidation_time` were confirmed identical — `FVG_FILLED` and
  `FVG_INVALIDATED` genuinely co-fire on the same bar under `invalidate_on_full_fill=true`, exactly as
  documented.

## 3. Conclusion

**No confirmed defect.** Program 1's EventBus wiring is confirmed to fire at the semantically correct
transition — the final replayed bar's own real transitions, neither more (no backfill flood) nor fewer
(nothing on the final bar silently dropped) — with direct, non-vacuous real-execution proof of the
backfill-suppression design intent.

---

## Artifacts produced

- This report.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_EventBusSemantics_Phase07.mq5` (new permanent test
  file, 18 assertions).
- `docs/fair-value-gap-certification/evidence/Phase07_EventBusSemantics_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 08 (test coverage).
