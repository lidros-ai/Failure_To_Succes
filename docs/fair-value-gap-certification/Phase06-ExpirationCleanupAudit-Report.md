# Program 8, Phase 06 — Expiration and Cleanup Audit

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Verify aging/expiration/cleanup bounds zone-array growth
correctly," accepted against "Zone array remains bounded across an extended historical replay,"
certification requirement "Performance test with measured bounds."

## 1. Real execution: two bounding mechanisms confirmed

Built `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ExpirationCleanup_Phase06.mq5`. **15/15 assertions
pass, first run**, real `terminal64.exe` execution. Archived at
`docs/fair-value-gap-certification/evidence/Phase06_ExpirationCleanup_TestRun_Results.csv`.

**Part 1 — age-based expiration + terminal-zone pruning (3,000 real H4 bars, `maximum_age_bars=50`,
`preserve_terminal_zones=false`):**
- Final zone count stayed far below the 3,000-bar history length (a loose but meaningful bound,
  confirming cleanup genuinely bounds growth rather than the array happening to be small by chance).
- `Statistics().expirations>0` — age-based expiration genuinely fired (non-vacuous).
- Every zone remaining in the live array is non-terminal — confirming
  `preserve_terminal_zones=false` genuinely prunes terminal zones each cycle, matching Phase 01's
  documented mechanism.
- Every remaining zone's `age_bars` is within `maximum_age_bars` — none should have exceeded the
  threshold without already being expired and removed.

**Part 2 — the hard `FTS_FVG_MAX_ZONES=512` cap (5,000 real H4 bars — the maximum configurable history
— permissive acceptance, `expire_old_zones=false`, `preserve_terminal_zones=true`):**
- `ZoneCount()` never exceeded 512, confirmed directly.
- Cumulative zone creation (`bullish_created+bearish_created`) was non-vacuous and **exceeded 512** in
  this real dataset — meaning the cap was genuinely exercised, not merely untested because the dataset
  happened to produce few candidates.
- With cumulative creation exceeding 512, final `ZoneCount()` was confirmed strictly less than the
  cumulative total — direct proof the eviction mechanism (removing the oldest terminal zone, or index 0
  if none terminal, per Phase 01's own documented `AddZone()` trace) fired for real.

## 2. Conclusion

**No confirmed defect.** Both bounding mechanisms — age-based expiration/pruning and the hard
`FTS_FVG_MAX_ZONES` cap — are confirmed to genuinely bound zone-array growth across an extended real
historical replay, with non-vacuous evidence that each mechanism actually fired rather than merely
being untested.

---

## Artifacts produced

- This report.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ExpirationCleanup_Phase06.mq5` (new permanent test
  file, 15 assertions).
- `docs/fair-value-gap-certification/evidence/Phase06_ExpirationCleanup_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 07 (EventBus semantic-correctness verification).
