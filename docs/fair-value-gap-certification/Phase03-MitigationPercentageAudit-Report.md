# Program 8, Phase 03 — Mitigation Percentage Audit

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Verify partial/full fill percentage calculation is numerically
correct," accepted against "Fill percentages match hand-calculated values for known price paths,"
certification requirement "Unit test passes."

## 1. Real-data hand-replay approach

Same constraint as Phase 02: `UpdateZoneLifecycle()` is private and only ever invoked internally
against real `CopyRates()` history. This test hand-replays the exact documented fill formula
(`remaining_high`/`remaining_low` clamped toward the wick-or-close fill price on each intersecting
closed bar; `fill_percent = filled_width/initial_width*100`; full fill at
`remaining_width<=EPSILON || fill_percent>=100-EPSILON`) bar-by-bar in chronological order, from each
real zone's own `creation_time` through the engine's own `LastProcessedClosedBar()`, using the same real
historical bars the engine read. The hand-replayed final `fill_percent`/`fully_filled` state is then
compared against the engine's own real zone.

## 2. Real execution: both fill modes

Built `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_MitigationPercentage_Phase03.mq5`. **18/18
assertions pass, first run**, real `terminal64.exe` execution against 300 real closed H4 bars.
Archived at `docs/fair-value-gap-certification/evidence/Phase03_MitigationPercentage_TestRun_Results.csv`.

For both `FTS_FVG_FILL_BY_WICK` and `FTS_FVG_FILL_BY_CLOSE`:
- At least one real zone was created (non-vacuous).
- **Every real zone's final `fill_percent` and `fully_filled` state matched the independent hand
  replay exactly** (within 0.01 tolerance).
- At least one zone reached a non-zero fill state (partial or full) in the replayed history —
  confirming the test dataset genuinely exercised the mitigation-calculation code path, not just the
  zero-fill default.

`expire_old_zones` and `preserve_terminal_zones` were deliberately configured to isolate mitigation
behavior from expiration/cleanup (Phase 06's own scope), so a filled zone's final state stays queryable
and comparable without being aged out or removed from the array mid-test.

## 3. Conclusion

**No confirmed defect.** Partial and full fill-percentage calculation is confirmed numerically correct
against real historical price paths, independently hand-verified rather than merely asserted against
the engine's own internal computation, for both configured fill modes.

---

## Artifacts produced

- This report.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_MitigationPercentage_Phase03.mq5` (new permanent test
  file, 18 assertions).
- `docs/fair-value-gap-certification/evidence/Phase03_MitigationPercentage_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 04 (invalidation policy audit).
