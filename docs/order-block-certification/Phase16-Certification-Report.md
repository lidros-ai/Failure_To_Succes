# Program 9, Phase 16 — Certification

**Phase status: COMPLETE.**
**Date: 2026-07-24**

## Scope note

This phase fulfills the authoritative roadmap's Phase 16 objective: "Final compile + full
test-suite run; sign off this program complete," with acceptance criterion "0 errors, 0 warnings;
all tests pass" and certification requirement "MetaEditor CLI compile log + test run output."

**This report follows the same discipline the user established explicitly at Phase 06 and has
applied consistently since: a phase's own status (audit/verification work done) is a separate fact
from the program's overall certification verdict.** Phase 16's own verification work — compile and
full test-suite execution — is complete and passed in full. That is not the same statement as "the
Order Block engine is certified defect-free." Two confirmed, unresolved items from earlier phases
(REM-001 and REM-002) remain open, and REM-002 is itself an explicit, standing certification
blocker for Phase 06. This report states both facts precisely and does not collapse them into one.

## 1. Harness incident during this phase (transparency note)

While building this phase's consolidated test-suite run, the automation script used to sequence all
14 permanent test launches had two successive bugs, both entirely in the *harness*, never in
production code or in any permanent test's own logic:

1. An unquoted-heredoc shell-expansion defect left the target script name un-substituted in the
   generated `.ini` file (`Script=Failure_To_Success$script` instead of the actual script name).
   This caused an initial fully-automated 14-file run to time out on every single file with **no
   test executed at all** — recorded here as a harness/tooling failure with **no test verdict**,
   not as evidence of anything about Order Block. Fixed by generating the `.ini` via `printf`
   instead of a heredoc, and verified correct by direct inspection (`cat` plus a hex dump of the
   `Script=` line) before any test was re-attempted.
2. After that fix, three further live smoke-test attempts still failed to produce a result —
   traced to a *second*, independent harness bug: `terminal64.exe`'s `/datapath:` and `/config:`
   arguments require backslash-style Windows paths; the fix for bug #1 had incidentally switched
   these to forward-slash paths (which work for MetaEditor64.exe's `/compile:`/`/log:` arguments but
   not for terminal64.exe's startup arguments), causing the terminal to start, authorize, and
   sync with the broker but never load the chart or execute the startup script. Confirmed by
   directly comparing against every prior *successful* launch in this engagement, all of which used
   backslash paths. Fixed by reverting `terminal64.exe`'s own arguments to backslash paths while
   keeping the `.ini`-content fix from #1.

Neither bug touched any `.mqh`/`.mq5` production or test file. Both are recorded here in the
interest of the same transparency this engagement has applied to every other finding.

## 2. Smoke test (post-fix verification)

Per instruction, one permanent test was run live before attempting the full suite, to confirm the
fix actually works rather than assuming it:

**`FTS_Test_OrderBlock_StructuralAssociation_Phase03.mq5` — 58/58 assertions pass, 0 failures**, on
the first successful run after both harness fixes. Archived at
`docs/order-block-certification/evidence/Phase16_SmokeTest_StructuralAssociation_Results.csv`.

## 3. Final compile verification

**Standalone engine + test suite (the basis of this program's own COMPILE_CERTIFIED status
throughout every phase):** all 14 permanent Order Block test files (13 `Tests/Unit/OrderBlock/` +
1 `Tests/Scenario/MitigatedOrderBlock/`), each of which `#include`s `OrderBlock/FTS_OrderBlockEngine.mqh`
directly, were confirmed compile-clean in Phase 15's full-suite recompile
(`discovered=14 compiled_pass=14 compiled_fail=0`, 0 errors/0 warnings on every file) and remain
so — no production file has been touched since. **0 errors, 0 warnings: met.**

**Full-EA cross-check (secondary, informational):** compiling the repository's root EA
(`Experts/Failure_To_Success/Failure_To_Success.mq5`) as a whole surfaces 102 errors — but every one
is inside `Risk/FTS_RiskManagementEngine.mqh`, which belongs to **Program 13 (Risk Management)**, a
program whose own roadmap entry (`docs/institutional-roadmap/programs/PGM-13-risk-management.md`)
is explicitly `NOT_STARTED`. This is pre-existing, unrelated, out-of-scope work-in-progress noise in
a different, not-yet-begun program — not a Program 9 defect, and not something introduced by any
Order Block work. It does not affect Order Block's own COMPILE_CERTIFIED status, which has
consistently been evaluated against the standalone engine, matching this program's methodology in
every prior phase.

## 4. Full test-suite run (consolidated, real execution)

All 14 permanent Order Block test files were run sequentially, for real, through fresh
`terminal64.exe` launches, after the harness fix and the passing smoke test:

| # | File | Assertions | Result |
|---|---|---|---|
| 1 | `FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin.mq5` | 12 | PASS |
| 2 | `FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5` | 26 | PASS |
| 3 | `FTS_Test_OrderBlock_Confirmation_Phase04.mq5` | 43 | PASS |
| 4 | `FTS_Test_OrderBlock_DisplacementAssociation_Phase05.mq5` | 22 | PASS |
| 5 | `FTS_Test_OrderBlock_StructuralAssociation_Phase03.mq5` | 58 | PASS |
| 6 | `FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5` | 36 | PASS |
| 7 | `FTS_Test_OrderBlock_PriceBoundary_Phase07.mq5` | 18 | PASS |
| 8 | `FTS_Test_OrderBlock_FreshnessFirstTouch_Phase08.mq5` | 24 | PASS |
| 9 | `FTS_Test_OrderBlock_MitigationLifecycle_Phase09.mq5` | 26 | PASS |
| 10 | `FTS_Test_OrderBlock_InvalidationExpirationConsumption_Phase10.mq5` | 68 | PASS |
| 11 | `FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5` | 26 | PASS |
| 12 | `FTS_Test_OrderBlock_EventBusSemantics_Phase13.mq5` | 115 | PASS |
| 13 | `FTS_Test_OrderBlock_PerformanceBoundedScan_Phase14.mq5` | 29 | PASS |
| 14 | `FTS_Scenario_MitigatedOrderBlock.mq5` | 33 | PASS |

**TOTAL: 536/536 assertions pass, 0 failures, across all 14 files, in one consolidated run.**

Full consolidated output archived at
`docs/order-block-certification/evidence/Phase16_FullSuite_TestRun_Results.csv`.

**Secondary corroboration:** each of these 14 results independently matches the pass count
originally recorded when that file was first written and executed during its own phase (Phases
01/03-11/13-15) — the individually-archived per-phase CSVs already cited in each phase's own report
remain valid, consistent, corroborating evidence, not superseded by this consolidated run.

**Acceptance criterion ("0 errors, 0 warnings; all tests pass") — met**, on the basis of §3 and §4.

## 5. Certification verdict — read this section precisely

**Program 9's COMPILE_CERTIFIED status is confirmed**, per the two-tier certification standard
defined in `00-MASTER-ROADMAP.md`: the standalone engine compiles with 0 errors/0 warnings, and its
full permanent test suite (14 files, 536 assertions) passes on real execution.

**Program 9 is NOT being signed off as unconditionally defect-free or fully certified.** Two items
remain open in `docs/order-block-certification/remediation-register.md`, carried through every
intervening phase without change, and neither is resolved by this phase or any phase in this
program's audit sequence (by design — audit phases do not fix defects):

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — status: **OPEN, confirmed
  defect, not resolved.** No default-configuration exposure, but a real defect under
  `STRUCTURE_ONLY`/`STRUCTURE_OR_LIQUIDITY` confirmation modes.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — status: **OPEN — CONFIRMED,
  REPRODUCIBLE, CERTIFICATION BLOCKER, not resolved.** Real, unmasked exposure under every
  configuration. This item is the explicit reason Phase 06's own certification result is **FAILED**
  even though Phase 06's phase status is COMPLETE — and **that FAILED certification result for
  Phase 06 remains FAILED as of this report.** Phase 16 does not and cannot retroactively certify
  Phase 06, because REM-002 has not been remediated.

**Therefore, following the exact precedent this engagement established at Phase 06 review — phase
completion is not certification — the correct, precise statement of Program 9's overall status at
the close of Phase 16 is:**

> **All 16 phases are COMPLETE (audit/verification work finished, matching each phase's own
> acceptance criteria). Program 9 is COMPILE_CERTIFIED. Program 9's overall certification is
> BLOCKED, pending remediation of REM-001 and REM-002 and, specifically, MANDATORY RECERTIFICATION
> of Phase 06 once REM-002 is fixed.** RUNTIME_CERTIFIED status (the second, higher tier in
> `00-MASTER-ROADMAP.md`'s own vocabulary) cannot be claimed while a confirmed certification blocker
> remains open.

This is not a downgrade introduced by this report — it is the same status the program has carried
since 2026-07-24 (Phase 06's revision), consistently restated in every intervening phase's roadmap
update. Phase 16 confirms the *audit and test-execution* work for all 16 phases is genuinely,
verifiably complete; it does not, and per this engagement's own established discipline must not,
convert that into a claim that REM-001 and REM-002 no longer exist.

## 6. What would be required to lift the block (not performed here — remediation is out of scope
   for this audit-only program)

Per the remediation register: a dedicated remediation phase (or phases) implementing the
already-specified dual-location fixes for REM-001 and REM-002, a formal impact analysis on whether
the two fixes should be grouped into one patch (explicitly not yet decided), the regression cases
already enumerated in the register for each defect, and — specifically for REM-002 — mandatory
recertification of Phase 06 once fixed. None of this work is performed in Phase 16; it remains
correctly out of scope for an audit-only certification program, per every standing instruction given
throughout this engagement.

## 7. Carried-forward status of all other findings (unchanged by this phase)

Every "Requires Targeted Validation" and "Architecture Concern" item recorded across Phases 03-15
(the Phase 05 displacement-rejection call-site gap, Phase 09's WICK/CLOSE `mitigation_mode` gap,
Phase 10's coordinator `consumed`/EventBus-staging gap and its archival-asymmetry Architecture
Concern, Phase 11's `BuildLifecycleInput()` gap, Phase 13's `CANDIDATE_CREATED`/`CONFIRMED`/
`ACTIVATED` mapping gap, and Phase 14's persistent-block-pruning and non-incremental-break-recopy
Architecture Concerns) remains exactly as recorded in its originating phase's report. This phase
introduces no changes to any of them.

## 8. Phase 16 recommendation

**Recommend: Phase 16 ACCEPTED as COMPLETE.** Final compile verified 0 errors/0 warnings (standalone
engine + full test suite); the complete permanent test suite (14 files, 536 assertions) passes on
real execution, consolidated in one run, with existing per-phase evidence preserved as corroboration.

**Recommend: Program 9 is COMPILE_CERTIFIED.** **Recommend: Program 9's overall/RUNTIME_CERTIFIED
status remains BLOCKED**, pending REM-001 and REM-002 remediation and Phase 06's mandatory
recertification, exactly as this engagement has stated at every phase since Phase 06.

**No production code was modified in this phase or in this program's audit sequence at any point.**
No unplanned remediation phase was inserted.

---

## Artifacts produced

- This report.
- `docs/order-block-certification/evidence/Phase16_SmokeTest_StructuralAssociation_Results.csv`.
- `docs/order-block-certification/evidence/Phase16_FullSuite_TestRun_Results.csv`.

## Next step

Program 9's 16-phase audit sequence is now complete. Per every standing instruction in this
engagement, no remediation work and no other program begins without separate, explicit approval.
Stopping here.
