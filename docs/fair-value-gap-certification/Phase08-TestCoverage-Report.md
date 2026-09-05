# Program 8, Phase 08 — Test Coverage

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Write the full test suite listed in 'Expected test files',"
accepted against "All listed tests exist and pass," certification requirement "Recorded pass/fail
output."

## 1. Scope resolution: `Tests/Scenario/MitigatedOrderBlock/` already exists — as Program 9's own

The roadmap's own "Expected test files" names `Tests/Scenario/MitigatedOrderBlock/` alongside
`Tests/Scenario/StaleFVG/`. `Tests/Scenario/MitigatedOrderBlock/FTS_Scenario_MitigatedOrderBlock.mq5`
already exists — built as **Program 9's own permanent test**, against Order Block's mitigation
lifecycle, not FVG's. FVG/Order Block confluence is explicitly out of Program 8's own scope (Program
11/Confirmation's concern, per this program's "Out-of-scope responsibilities" section). This is a
documented, deliberate scope clarification — the roadmap's naming appears to be a cross-reference
artifact, not an unbuilt gap — and it is not rebuilt here.

`Tests/Scenario/StaleFVG/` was newly built this phase (see §2).

## 2. New scenario: `Tests/Scenario/StaleFVG/FTS_Scenario_StaleFVG.mq5`

Proves FVG's own published-snapshot staleness detection (`ValidateSnapshotCurrency()`, invoked from
`GetSnapshot()`) is a real, working gate: binds cycle 1, `WarmUp()`s, confirms a fresh published
snapshot; rebinds to a genuinely advanced cycle 2 (satisfying `BindClosedBarCycle()`'s own "prior cycle
committed" precondition) **without** an intervening `Refresh()`/`WarmUp()`; confirms `GetSnapshot()`
now correctly **fails** with a non-empty error message — the previously-published snapshot is
recognized as stale relative to the newly-bound authority. **11/11 assertions pass, first run.**

## 3. Full permanent Program 8 test suite

| File | Assertions | Phase built |
|---|---|---|
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ZoneGeometry_Phase02.mq5` | 31 | 02 |
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_MitigationPercentage_Phase03.mq5` | 18 | 03 |
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_InvalidationPolicy_Phase04.mq5` | 21 | 04 |
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_OverlapPolicy_Phase05.mq5` | 35 | 05 |
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ExpirationCleanup_Phase06.mq5` | 15 | 06 |
| `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_EventBusSemantics_Phase07.mq5` | 18 | 07 |
| `Tests/Scenario/StaleFVG/FTS_Scenario_StaleFVG.mq5` | 11 | 08 |
| **Total** | **149** | |

## 4. Batch compile + consolidated real run

All 7 files compiled individually via `Invoke-FTSCompileTest.ps1`: **0 errors, 0 warnings each.**

All 7 files re-run fresh via real `terminal64.exe` execution: **149/149 assertions pass, zero
failures**, exactly matching each file's own individually-verified count from its originating phase —
zero drift. Archived at
`docs/fair-value-gap-certification/evidence/Phase08_ConsolidatedTestSuite_TestRun_Results.csv`.

## 5. Conclusion

**No confirmed defect.** All listed tests (adjusted for the `MitigatedOrderBlock` scope clarification)
exist, compile clean, and pass on a consolidated fresh run — 149/149 assertions, zero failures.

---

## Artifacts produced

- This report.
- `Tests/Scenario/StaleFVG/FTS_Scenario_StaleFVG.mq5` (new permanent scenario test, 11 assertions).
- `docs/fair-value-gap-certification/evidence/Phase08_ConsolidatedTestSuite_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 09 (Certification).
