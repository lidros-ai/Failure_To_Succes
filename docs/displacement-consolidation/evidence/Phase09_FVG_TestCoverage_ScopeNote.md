# Phase 09 — FVG Test Coverage Scope Note

## Why FVG does not get a permanent, fixed-date wrapper-level regression test (and Order Block does)

Order Block's migrated code is exercised via `CFTSOrderBlockCandidateDetector::Detect()` — a **public**
method — allowing Phase 09 to add a permanent, fixed-date regression test
(`Tests/Regression/DisplacementConsolidation/FTS_Test_OrderBlock_DisplacementMigration_FixedDate.mq5`, 22/22
assertions passing) that calls the real production entry point directly.

FVG's equivalent migrated methods, `CalculateDisplacementMetrics()` and `CalculateAutomaticThreshold()`,
are declared **`private`** inside `CFTSFairValueGapEngine` (confirmed by direct inspection — both fall
between the class's `private:` label at line 1301 and its `public:` label at line 4758). They cannot be
called from an external test script without either:

1. Modifying FVG to expose them — explicitly out of scope for Phase 07/09 (the user's standing instruction
   throughout Program 7 has been "do not modify FVG"), or
2. Exercising them indirectly through the engine's public lifecycle (`Configure()` → `Initialize()` →
   `Start()` → `BindClosedBarCycle()` → `WarmUp()`/`Refresh()` → `GetZone()`), which is exactly what Phase
   06's and Phase 08's snapshot-diff evidence already did.

The public lifecycle path is not a viable basis for a **permanent, fixed-date** test, because `WarmUp()`
and `Refresh()` are architecturally anchored to "shift 1" — the latest *currently* closed bar, relative to
whenever the script actually runs — not an explicit calendar date range. This is a pre-existing property
of FVG's own design, not something introduced by Phase 07, and it was directly observed during Phase 07's
own FVG non-regression check: two re-runs of the identical script, minutes apart, produced different zone
counts and `threshold_percent` values purely because real time (and therefore real new H4 bars) had
elapsed between them. Any test built on this pathway would be reproducible only within a single session,
never across different real-world run times — the opposite of what a permanent regression test requires.

## What already covers FVG, and why it's sufficient

1. **Phase 05's shared-library tests** (`FTS_Test_DisplacementMeasurement_HandComputed.mq5`,
   `FTS_Test_DisplacementMeasurement_StudyRegression.mq5` — 21 + 9 assertions, both fixed-date, both still
   passing) directly test `FTSMeasureCandleDisplacement()` and `FTSComputeRollingAveragePercentOfOpen()` —
   the exact shared-library functions FVG's migrated wrapper methods now delegate to. These are genuinely
   permanent and reproducible, and they are what FVG's private wrapper methods call internally line for
   line (confirmed during the Phase 06 migration itself).
2. **Phase 06's and Phase 08's snapshot-diff evidence** (328/328 zones byte-identical, captured close
   together in real time before/after the migration) is valid, real, point-in-time proof that the wrapper
   integration itself — not just the shared library in isolation — was correct at the moment of migration.
   This is the same category of evidence a runtime-executed integration test would have produced; it is
   simply not re-runnable indefinitely into the future via this pathway, for reasons intrinsic to FVG's own
   design, independent of Phase 07.

## Conclusion

FVG's test coverage is asymmetric with Order Block's for a documented, structural reason (private methods
+ a time-relative public lifecycle), not an oversight. The shared library both engines depend on has full,
permanent, fixed-date coverage. Order Block's wrapper integration additionally has permanent, fixed-date
coverage because its entry point is public. FVG's wrapper integration has real, executed, point-in-time
proof of correctness (Phase 06/08) rather than a permanently-rerunnable test — the most that is achievable
without modifying FVG, which remains out of scope.
