# Program 11, Phase 08 — Test Coverage

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-11-confirmation.md`: "Write the full test suite listed in 'Expected test files'," accepted
against "all listed tests exist and pass." Expected test files:
`Tests/Unit/Confirmation/` (mandatory-gate enforcement, one test per gate) and
`Tests/Scenario/WeakCHOCHWithoutDisplacement/`.

## 1. Inventory of the permanent Confirmation suite built across Phases 03–07

| File | Phase | Scope | Assertions |
|---|---|---|---|
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5` | 03 | `CFTSConfirmationScoringEngine` — Structure/Liquidity/Order Block/Timeframe Alignment veto authority (REM-P11-001 fix verification), context self-consistency, entry-zone direction compatibility | 38 |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5` | 04 | Score-vs-gate separation for all 4 components (bonus fields never affect accepted/contradictory/hard_veto) | 42 |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05.mq5` | 05 | All 14 reachable `ENUM_FTS_CONFIRMATION_REJECTION_REASON` members produce a non-empty message | 50 |
| `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5` | 07 | `FTSConfirmationEvidenceIsStale()` predicate, context/FVG-snapshot `current` flag rejection | 9 |
| `Tests/Scenario/WeakCHOCHWithoutDisplacement/FTS_Scenario_WeakCHOCHWithoutDisplacement.mq5` | 08 | End-to-end narrative: a marginal weak-CHOCH setup lacking Order Block displacement confirmation fails the confirmation threshold by exactly the missing bonus's weighted value; an otherwise-identical setup with displacement confirmed clears it | 13 |
| **Total** | | | **152** |

This satisfies the "Expected test files" list exactly: the full `Tests/Unit/Confirmation/` directory
(4 files, one per Phase 03–07 audit that produced a testable unit) plus
`Tests/Scenario/WeakCHOCHWithoutDisplacement/` (built this phase, since no earlier phase's own scope
called for it — it is a pure test-coverage deliverable, not a defect-audit byproduct).

## 2. Batch compile

All 5 files compiled fresh this phase via the standard `Invoke-FTSCompileTest.ps1` harness:

```
FTS_TEST_RUN_SUMMARY discovered=5 compiled_pass=5 compiled_fail=0
```

0 errors, 0 warnings on every file.

## 3. Consolidated real execution

All 5 files re-run fresh this phase, in sequence, via `terminal64.exe` (EURUSD H4), each appending to
the shared `FTS_TestResults.csv`:

| File | Result |
|---|---|
| `FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03` | PASS — 38/38 |
| `FTS_Test_Confirmation_OptionalScoringIndependence_Phase04` | PASS — 42/42 |
| `FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05` | PASS — 50/50 |
| `FTS_Test_Confirmation_FreshnessMixedCycle_Phase07` | PASS — 9/9 |
| `FTS_Scenario_WeakCHOCHWithoutDisplacement` | PASS — 13/13 |

**Consolidated total: 152/152 real assertions pass, 0 failures** — exactly matching each file's own
individually-verified count from its own phase, confirming no drift or regression across the whole
suite in one fresh run. Archived at
`docs/confirmation-certification/evidence/Phase08_ConsolidatedSuite_TestRun_Results.csv`.

## 4. Coverage scope, honestly recorded

Every permanent test in this suite exercises `CFTSConfirmationScoringEngine` directly (hand-fed,
validator-satisfying evidence fixtures), not the full `CFTSConfirmationEngine` coordinator or a live
4-upstream-engine pipeline. This mirrors the precedent set by every other program in this engagement
that reached an analogous boundary (Program 9: no live 6-engine coordinator wiring; Program 12: no
live Confirmation-feeding-Entry wiring, pending this very program's certification; Program 13: no live
Entry-candidate producer) — building a live multi-engine harness here would mean re-deriving each
upstream engine's own already-certified evidentiary contract from scratch rather than relying on its
own certification, and is not what Phase 03–08's own acceptance criteria asked for (each named a
specific `CFTSConfirmationScoringEngine`-level or struct-level property to prove, not an end-to-end
live-market scenario). The coordinator-level preconditions this suite does NOT exercise directly
(`m_context_bound` requirement, `ValidateDependencies()`, `Evaluate.ContextOwnership`/
`Evaluate.ContextFreshness`) were each confirmed by direct, precise code trace in Phases 01, 02, and 07
instead — simple, unconditional boolean/string-comparison checks with no branching complexity that
would benefit materially from a live-engine test harness.

## 5. Summary

| Item | Status |
|---|---|
| All "Expected test files" exist | Confirmed — 4 files in `Tests/Unit/Confirmation/` + 1 in `Tests/Scenario/WeakCHOCHWithoutDisplacement/` |
| Batch compile | 5/5 clean, 0 errors/0 warnings |
| Consolidated real execution | 152/152 assertions pass, 0 failures |
| Full-engine coordinator scenario | Out of scope for this suite, consistent with every other program's own analogous boundary — coordinator-level preconditions confirmed by code trace instead |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `Tests/Scenario/WeakCHOCHWithoutDisplacement/FTS_Scenario_WeakCHOCHWithoutDisplacement.mq5` (new
  permanent scenario test, 13 assertions).
- `docs/confirmation-certification/evidence/Scenario_WeakCHOCHWithoutDisplacement_TestRun_Results.csv`
  (first individual run) and
  `docs/confirmation-certification/evidence/Phase08_ConsolidatedSuite_TestRun_Results.csv`
  (consolidated re-run).
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 11 Phase 09 (certification) — final compile verification across all relevant targets and a
final certification record.
