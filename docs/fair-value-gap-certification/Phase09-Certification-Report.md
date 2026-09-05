# Program 8, Phase 09 — Certification

**Status: COMPLETE (2026-07-25). Program 8 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED. One confirmed
defect found and resolved same session (REM-P8-001).**

## Objective

Per `PGM-08-fair-value-gap.md`: "Final compile + full test-suite run; sign off this program
complete," accepted against "0 errors, 0 warnings; all tests pass," certification requirement
"MetaEditor CLI compile log + test run output."

## 1. Final compile verification — 11 targets, all clean

| # | Target | Result |
|---|---|---|
| 1 | `FairValueGap/FTS_FairValueGapEngine.mqh` | 0 errors, 0 warnings |
| 2 | `Confirmation/FTS_ConfirmationEngine.mqh` (transitive consumer) | 0 errors, 0 warnings |
| 3 | `Integration/FTS_SystemIntegrationEngine.mqh` (transitive consumer) | 0 errors, 0 warnings |
| 4 | `Visualization/FTS_VisualizationEngine.mqh` (transitive consumer) | 0 errors, 0 warnings |
| 5 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ZoneGeometry_Phase02.mq5` | 0 errors, 0 warnings |
| 6 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_MitigationPercentage_Phase03.mq5` | 0 errors, 0 warnings |
| 7 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_InvalidationPolicy_Phase04.mq5` | 0 errors, 0 warnings |
| 8 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_OverlapPolicy_Phase05.mq5` | 0 errors, 0 warnings |
| 9 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ExpirationCleanup_Phase06.mq5` | 0 errors, 0 warnings |
| 10 | `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_EventBusSemantics_Phase07.mq5` | 0 errors, 0 warnings |
| 11 | `Tests/Scenario/StaleFVG/FTS_Scenario_StaleFVG.mq5` | 0 errors, 0 warnings |

Targets 1-4 confirm the REM-P8-001 fix (Phase 05) compiles clean in isolation and against every real
transitive consumer, with zero regression. Targets 5-11 are Program 8's own complete permanent suite.

## 2. Test execution evidence

Program 8's full 7-file, 149-assertion permanent suite was run fresh and consolidated in Phase 08 (same
certification session, 2026-07-25, no code changes since — the REM-P8-001 fix in Phase 05 predates and
is already reflected in this evidence): **149/149 pass, zero failures, zero drift** from each file's own
individually-verified count. See `docs/fair-value-gap-certification/evidence/
Phase08_ConsolidatedTestSuite_TestRun_Results.csv` and
`docs/fair-value-gap-certification/Phase08-TestCoverage-Report.md` for the full breakdown. That
evidence is adopted directly into this certification record rather than re-executed, since no
production or test code has changed since Phase 08 — only this phase's own compile verification (§1)
was performed fresh.

## 3. Certification record

**Program 8 (Fair Value Gap Certification) is COMPILE_CERTIFIED and RUNTIME_CERTIFIED. All 9 phases
complete. One confirmed defect found and resolved same session.**

Summary of the program's own findings, carried forward from each phase:

- **Full 6,132-line engine read** (Phase 01): 12 structs/classes inventoried exactly matching the
  roadmap's own reference; `BindClosedBarCycle()` confirmed as the fifth "immutable bound request"
  pattern instance in this codebase; transaction/rollback machinery fully documented. Discovery finding
  (not a defect): `FTS_FVG_STATE_INVALIDATED`/`FTS_FVG_STATE_ARCHIVED` are declared but never assigned —
  termination and eventing correctly key off boolean flags instead.
- **Zone creation geometry confirmed correct** for all 3 configured modes (WICK_TO_WICK/BODY_TO_BODY/
  HYBRID) against real historical data, independently hand-verified (Phase 02).
- **Mitigation (fill) percentage calculation confirmed numerically correct** for both fill modes
  (BY_WICK/BY_CLOSE) via bar-by-bar hand replay against real price paths (Phase 03).
- **`invalidate_on_full_fill` confirmed the correct policy**, not merely the only one — it does not
  gate actionability at all (that's unconditional on full fill); its only effect is metadata/event
  population, verified by real execution (Phase 04).
- **REM-P8-001 (RESOLVED same session)**: `AddZone()`'s overlap-policy check incorrectly hard-rejected
  `PARTIAL` overlaps under `REJECT_NESTED` (treating it like `REJECT_ANY`), aborting the entire
  `WarmUp()`/`Refresh()` transaction the moment a real partial overlap occurred — reproduced within
  2,000 real bars. Fixed to mirror `ValidateOverlapPolicy()`'s own rule exactly; all 5 overlap policies
  now confirmed deterministic per their documented behavior (Phase 05).
- **Zone-array growth confirmed genuinely bounded** by both age-based expiration/pruning and the hard
  512-zone cap, with non-vacuous proof both mechanisms actually fire (Phase 06).
- **EventBus wiring confirmed semantically correct**: published event counts exactly match the "final
  replayed bar" rule, with non-vacuous proof that backfill transitions are genuinely suppressed, not
  merely absent (Phase 07).
- **Zero confirmed defects remain.** One defect (REM-P8-001) was found and resolved same session; no
  other remediation register entries were opened for this program.

## 4. Environmental note

Several phases in this certification encountered an unstable `terminal64.exe /config` automated
`StartUp`-script mechanism (unrelated to any code or test defect — a recurring environmental issue
across recent certification work in this engagement). Real execution was completed throughout by
manually attaching scripts inside the already-open terminal, which remains genuine real execution per
this engagement's evidentiary standard.

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated to final certified status.

## Program 8: COMPLETE
