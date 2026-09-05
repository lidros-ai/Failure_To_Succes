# Program 12, Phase 07 — Test Coverage

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Write the full test suite listed in 'Expected test files'," accepted
against "all listed tests exist and pass." Expected test files:
`Tests/Unit/Entry/` (state-transition matrix, one test per documented trigger) and
`Tests/Scenario/SetupExpiringBeforeRetracement/`.

## 1. Inventory of the permanent Entry suite built across Phases 02–06

| File | Phase | Scope | Assertions |
|---|---|---|---|
| `Tests/Unit/Entry/FTS_Test_Entry_StateTransitionMatrix_Phase02.mq5` | 02 | `CFTSEntryCandidateBuilder::RefreshExpiration()` — ACTIVE→EXPIRED across all 5 real triggers, idempotency, the REJECTED-overwrite discovery item, dead-state regression guard | 33 |
| `Tests/Unit/Entry/FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5` | 03 | `FTSValidateEntryConfirmationEvidence()` — Order-Block-vs-context mixed-analysis-cycle provenance guard | 6 |
| `Tests/Scenario/SetupExpiringBeforeRetracement/FTS_Scenario_SetupExpiringBeforeRetracement.mq5` | 04 | End-to-end retracement-entry narrative: real `CFTSEntryPriceCalculator`/`CFTSEntryStopLossCalculator`/`CFTSEntryCandidateBuilder`, shipped-default pending-order retracement pricing, expiry-before-fill, misconfiguration guard | 24 |
| `Tests/Unit/Entry/FTS_Test_Entry_DuplicateDetection_Phase05.mq5` | 05 | `CFTSEntryDuplicateDetector` — all 4 match criteria, direction scoping, lookback boundary, REM-P12-001 fix verification | 17 |
| `Tests/Unit/Entry/FTS_Test_Entry_FreshnessMixedCycle_Phase06.mq5` | 06 | `FTSValidateEntryConfirmationEvidence()` — 13 freshness/directional-consistency checks, FVG-context asymmetry discovery | 16 |
| **Total** | | | **96** |

This satisfies the "Expected test files" list exactly: the full `Tests/Unit/Entry/` directory (4
files) plus `Tests/Scenario/SetupExpiringBeforeRetracement/` (1 file). No additional test files are
named in PGM-12's own roadmap entry.

## 2. Batch compile

All 5 files compiled fresh this phase via the standard `Invoke-FTSCompileTest.ps1` harness:

```
FTS_TEST_RUN_SUMMARY discovered=5 compiled_pass=5 compiled_fail=0
```

0 errors, 0 warnings on every file, including the two files touched by REM-P12-001's remediation
(`Entry/FTS_EntryEngine.mqh` itself and `FTS_Test_Entry_DuplicateDetection_Phase05.mq5`).

## 3. Consolidated real execution

All 5 files re-run fresh this phase, in sequence, via `terminal64.exe` (EURUSD H4), each appending to
the shared `FTS_TestResults.csv`:

| File | Result |
|---|---|
| `FTS_Test_Entry_StateTransitionMatrix_Phase02` | PASS — 33/33 |
| `FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03` | PASS — 6/6 |
| `FTS_Scenario_SetupExpiringBeforeRetracement` | PASS — 24/24 |
| `FTS_Test_Entry_DuplicateDetection_Phase05` | PASS — 17/17 |
| `FTS_Test_Entry_FreshnessMixedCycle_Phase06` | PASS — 16/16 |

**Consolidated total: 96/96 real assertions pass, 0 failures** — exactly matching each file's own
individually-verified count from its own phase, confirming no drift or regression across the whole
suite in one fresh run. Archived at
`docs/entry-lifecycle-certification/evidence/Phase07_ConsolidatedSuite_TestRun_Results.csv`.

## 4. Coverage gap, honestly recorded

No end-to-end, fully-live-wired coordinator scenario exists (i.e., a real `CFTSConfirmationEngine`
feeding a real `CFTSEntryEngine::Evaluate()` end to end). This mirrors Program 13 Phase 06's own
identical, honestly-recorded gap for the same underlying reason: `CFTSEntryEngine::Evaluate()`
requires a fully-valid `SFTSConfirmationResult` (7 nested Confirmation-engine evidence sub-structs),
and Program 11 (Confirmation) has not yet been certified — building that fixture here would mean
re-deriving Confirmation's own evidentiary contract from scratch rather than relying on its own
certification. `Tests/Scenario/SetupExpiringBeforeRetracement.mq5` is the closest approximation
available within this program's own scope: it composes real Entry-side classes
(`CFTSEntryPriceCalculator`/`CFTSEntryStopLossCalculator`/`CFTSEntryCandidateBuilder`) into a full
narrative, stopping at the Confirmation boundary rather than faking it. This is not a coverage gap
this phase could close — it is a genuine, correctly-scoped forward dependency, consistent with how
Program 9 (no live 6-engine coordinator wiring) and Program 13 (no live Entry-candidate producer) each
recorded their own analogous boundaries.

## 5. Summary

| Item | Status |
|---|---|
| All "Expected test files" exist | Confirmed — 4 files in `Tests/Unit/Entry/` + 1 in `Tests/Scenario/SetupExpiringBeforeRetracement/` |
| Batch compile | 5/5 clean, 0 errors/0 warnings |
| Consolidated real execution | 96/96 assertions pass, 0 failures |
| End-to-end coordinator scenario | Infeasible pending Program 11 certification — honestly documented, not a gap this phase could close |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `docs/entry-lifecycle-certification/evidence/Phase07_ConsolidatedSuite_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 12 Phase 08 (certification) is next per the roadmap's own phase table — final compile
verification across all relevant targets and a final certification record. Per this engagement's
standing methodology, Phase 08 requires fresh explicit user approval before starting.
