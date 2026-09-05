# Program 10, Phase 08 — Test Coverage

**Status: COMPLETE (2026-07-25). No confirmed defect.**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Write the full test suite listed in 'Expected test files',"
accepted against "All listed tests exist and pass," certification requirement "Recorded pass/fail
output."

## 1. Scope resolution: `Tests/Unit/Bias/` was deliberately not created

The roadmap's own "Expected test files" section names `Tests/Unit/Bias/` "(once ownership is
resolved)." Phase 03 (Discovery Item D2) resolved bias ownership as **Confirmation's own concern, with
no new file** — the multi-timeframe weighted bias computation already lives inside Confirmation's
certified `CFTSConfirmationTimeframeAlignmentEngine`, and Phase 04 extended `CFTSConfirmationEngine`
itself rather than building a new coordinator.

Creating a separate `Tests/Unit/Bias/` directory for a capability that deliberately has no separate
production file would contradict Phase 03's own reasoning. Its test,
`Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5`, was therefore placed in
`Tests/Unit/Confirmation/` — matching where the code it exercises actually lives. This is a deliberate,
consistent scope resolution, not a gap against the roadmap's literal wording.

## 2. Full permanent Program 10 test suite

| File | Assertions | Phase built |
|---|---|---|
| `Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5` | 30 | 05 |
| `Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5` | 41 | 06 |
| `Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5` | 14 | 07 |
| `Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5` | 12 | 04 |
| **Total** | **97** | |

## 3. Batch compile verification

All 4 files compiled individually via `Invoke-FTSCompileTest.ps1`: **0 errors, 0 warnings each.**

```
FTS_COMPILE_TEST target=Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5 result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5 result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5 result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5 result=PASS errors=0 warnings=0
```

## 4. Real execution: consolidated fresh run

An environmental obstacle was encountered and resolved during this phase, recorded here for
transparency: the automated `terminal64.exe /config` launch mechanism (used successfully throughout
this entire engagement) stopped auto-executing `StartUp` scripts partway through this phase's run,
after several rapid kill/relaunch cycles — the terminal would open and connect normally but never
trigger the configured script. Extended waits (up to 4 minutes), process/window diagnostics, and a full
manual MT5 restart did not resolve it on the automated path. The user then ran the remaining 3 scripts
by manually attaching them to an EURUSD H4 chart inside the already-open terminal. This is still fully
"real execution via `terminal64.exe`," per this engagement's evidentiary standard — the only change is
who triggered the script attachment (human, via the terminal's own UI, rather than the `/config`
`StartUp` directive).

All 4 files, fresh run, **97/97 assertions pass, zero failures**:

| File | Result |
|---|---|
| `FTS_Test_MarketContext_PremiumDiscount_Phase05` | `pass=30 fail=0 total=30` |
| `FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06` | `pass=41 fail=0 total=41` |
| `FTS_Scenario_ConflictingH4H1Bias` | `pass=14 fail=0 total=14` |
| `FTS_Test_ConfirmationBias_Phase04` | `pass=12 fail=0 total=12` |

Every count matches each file's own individually-verified count from its originating phase (04/05/06/07)
exactly — zero drift. Archived at
`docs/bias-dealing-range-certification/evidence/Phase08_ConsolidatedTestSuite_TestRun_Results.csv`.

## 5. Conclusion

**No confirmed defect.** All listed tests (adjusted for Phase 03's own no-new-file bias-ownership
decision) exist, compile clean, and pass on a consolidated fresh run — 97/97 assertions, zero failures,
zero drift from prior individual runs.

---

## Artifacts produced

- This report.
- `docs/bias-dealing-range-certification/evidence/Phase08_ConsolidatedTestSuite_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 09 (Certification).
