# Program 12 (Entry Lifecycle) — Remediation Register

Mirrors the structure and vocabulary of `docs/order-block-certification/remediation-register.md`
(Program 9) and `docs/risk-management-certification/remediation-register.md` (Program 13). Every
defect confirmed during Program 12's audit sequence is tracked here from first discovery through
resolution; entries are never deleted, only updated.

---

## REM-P12-001 — `duplicate_lookback_bars`/`expiration_bars` cross-field validation gap

**Status: RESOLVED (2026-07-25).**

**Discovered:** Program 12 Phase 05 (duplicate-entry prevention audit), while performing the full
structural read of `CFTSEntryDuplicateDetector` that Phase 01 deferred.

**Confirmed defect, config-dependent:** `SFTSEntryEngineConfig::Validate()` (Entry/FTS_EntryEngine.mqh
lines 949–1177) independently range-checks `duplicate_lookback_bars >= 1` and `expiration_bars >= 1`,
but never validates the relationship *between* them. `CFTSEntryDuplicateDetector::IsComparable()`
excludes any stored candidate older than `duplicate_lookback_bars` from duplicate comparison,
regardless of whether that candidate is still genuinely `ACTIVE` (i.e., has not yet reached its own,
independently-tracked `expiration_bars` age). The shipped default
(`duplicate_lookback_bars=20`, `expiration_bars=5`) is safe purely because lookback comfortably
exceeds expiration — a candidate can never still be live once it ages out of the lookback window,
because it would already have expired first. Nothing in the code enforces this relationship: a
`Validate()`-accepted reconfiguration with `duplicate_lookback_bars < expiration_bars` (e.g.
lookback=3, expiration=10) creates a window (age > lookback but < expiration) in which a genuinely
still-open setup is invisible to duplicate detection, and an exact duplicate (matching all four of
`IsDuplicate()`'s own criteria, including `confirmation_id`) passes through undetected.

**Severity:** Medium — directly undermines this program's own core acceptance criterion ("a setup
cannot produce more than one entry"), but only under a non-default configuration that nothing
currently ships with, and that a config author would need to specifically choose (shrinking
`duplicate_lookback_bars` well below the default 20, or raising `expiration_bars` well above the
default 5, without adjusting the other).

**Evidentiary basis:** Confirmed by direct, precise code trace (`Validate()`'s full 12-check body
read in full, no cross-field check present) **and** by real, direct execution — Scenario G of
`Tests/Unit/Entry/FTS_Test_Entry_DuplicateDetection_Phase05.mq5` constructs the exact misconfigured
detector and exact still-ACTIVE duplicate the hypothesis predicts, and the duplicate genuinely goes
undetected (`scenario_g_still_active_duplicate_goes_undetected` PASS). This is Correct by Direct
Evidence, not static-trace-only.

**Fix implemented (2026-07-25):** user selected "Fix now" when asked. Added a cross-field check to
`SFTSEntryEngineConfig::Validate()` (Entry/FTS_EntryEngine.mqh, immediately after the existing
`duplicate_lookback_bars >= 1` check):

```
if(duplicate_lookback_bars < expiration_bars)
  {
   error_message = "Duplicate lookback must be at least as long as the expiration window.";
   return(false);
  }
```

Since every component that owns a `SFTSEntryEngineConfig` (including
`CFTSEntryDuplicateDetector::Initialize()` itself) calls `configuration.Validate()` before accepting
it, this single gate closes the defect at its source, everywhere at once — no other call site needed
changing. The boundary case (`duplicate_lookback_bars == expiration_bars`, the tightest legal
configuration) is correctly left accepted (`>=`, not `>`).

**Compile verification:** `Risk/FTS_RiskManagementEngine.mqh`-style full-engine check performed on
`Entry/FTS_EntryEngine.mqh` itself (0 errors/0 warnings) plus all 4 permanent Entry test files
(`FTS_Test_Entry_StateTransitionMatrix_Phase02.mq5`,
`FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5`,
`FTS_Scenario_SetupExpiringBeforeRetracement.mq5`,
`FTS_Test_Entry_DuplicateDetection_Phase05.mq5`), all 0 errors/0 warnings.

**Regression test updated to assert the fixed behavior:** `FTS_Test_Entry_DuplicateDetection_Phase05.mq5`'s
Scenario G was rewritten from "prove the gap exists" to "prove `Validate()` now rejects the
misconfiguration" (and `CFTSEntryDuplicateDetector::Initialize()` inherits the rejection), plus a new
Scenario G2 confirming the `lookback == expiration` boundary is still accepted — **17/17 assertions
pass** (up from 16, the new boundary scenario), first run after the fix
(`docs/entry-lifecycle-certification/evidence/REM-P12-001_Remediation_TestRun_Results.csv`). A
regression spot-check re-run of `FTS_Scenario_SetupExpiringBeforeRetracement.mq5` (exercises
`SFTSEntryEngineConfig::Validate()` via multiple components' default-config `Initialize()` calls)
confirms the fix does not disturb any shipped-default-config path — still 24/24 pass, same evidence
file.

---

## Change log

- 2026-07-25: REM-P12-001 opened during Program 12 Phase 05, confirmed by direct code trace and real
  execution proof in the same session.
- 2026-07-25: REM-P12-001 resolved same day — user selected immediate remediation; cross-field
  `Validate()` check added, verified by updated regression test (17/17 pass) and a regression
  spot-check of the Phase 04 scenario test (24/24 pass, unaffected).
