# REM-002 Remediation Report

**Status: RESOLVED (2026-07-24).**

## Scope

Implements the fix for REM-002 (scope-blind candidate/persistent-block deduplication), per the
remediation register and the completed patch-grouping impact analysis
(`docs/order-block-certification/REM-001-REM-002-Remediation-Impact-Analysis.md`), which
recommended remediating REM-001 and REM-002 as independent patches. REM-001 was already resolved
separately (`docs/order-block-certification/REM-001-Remediation-Report.md`) and is unaffected by
this remediation.

## 1. Two additional sites, discovered during remediation

The remediation register named two locations: `ContainsDuplicateCandidate()` (confirmed defect) and
`FindPersistentBlockIndex()` (statically implicated, requires targeted validation). Applying the
same rigor that uncovered REM-001's undocumented third site, direct code reading during this
remediation revealed **two more** sites sharing the identical scope-blind dedup-key design:

1. **`BuildLifecycleInput()`'s inline merge-dedup** (`OrderBlock/FTS_OrderBlockEngine.mqh`) — merges
   newly-scored candidates with `m_persistent_blocks` using the same
   symbol+timeframe+direction+origin+break_time key, no scope check. This site was already *noted*
   during Phase 11 (recorded as a static-trace observation, deliberately not added to the
   remediation register's formal fix scope pending this remediation). Left unfixed, it would have
   silently re-conflated two differently-scoped candidates at the lifecycle-merge step, even after
   the two originally-named sites were corrected.
2. **`FTSValidateOrderBlockHistory()`** (`OrderBlock/FTS_OrderBlockEngine.mqh`) — a public,
   free-function validator of the entire persistent-block array, checking for "duplicate structural
   origin" using the same key, no scope check. **Not previously identified anywhere in this
   program.** Left unfixed, this validator would have actively *rejected* the exact state the rest of
   the REM-002 fix is designed to permit (two differently-scoped blocks legitimately coexisting in
   persistent history), treating the fix's own correct outcome as a consistency error.

All four sites are fixed together in this remediation. An exhaustive grep for every
`origin.candle_time ==` and `structure_reference.break_time ==` occurrence in the engine confirmed
these four are the complete set — no fifth site exists.

## 2. The fix

At all four sites, `scope` is added as an additional required-match field, alongside the existing
symbol+timeframe+direction (and, where present, origin+break_time or origin+midpoint-tolerance)
comparison:

- **`ContainsDuplicateCandidate()`** (`CFTSOrderBlockCandidateDetector`): `if(candidates[i].scope !=
  candidate.scope) continue;` added before both existing match rules (exact-duplicate and
  overlap/midpoint-tolerance), so a scope mismatch skips both.
- **`FindPersistentBlockIndex()`** (`CFTSOrderBlockEngine`): `if(m_persistent_blocks[i].scope !=
  candidate.scope) continue;` added before both existing match rules (origin+break_time, and
  order_block_id equality). Harmless for the ID-equality path: a genuinely re-matched persistent
  block's own scope cannot legitimately differ from itself, so this filter never excludes a true ID
  match — only false geometry matches across differently-scoped entities.
- **`BuildLifecycleInput()`** inline merge-dedup (`CFTSOrderBlockEngine`): `scope` added as a fourth
  required-match condition alongside origin/break_time/direction in the existing `if` statement.
- **`FTSValidateOrderBlockHistory()`** (free function): `scope` added as a required-match condition
  in the "duplicate structural origin" check, alongside symbol/timeframe/direction/origin/break_time.

All four changes are minimal, single-condition additions — no control-flow restructuring, no changes
to any other method or struct.

## 3. Compile verification

All 14 permanent Order Block test files (13 Unit + 1 Scenario), recompiled against the modified
engine: **discovered=14 compiled_pass=14 compiled_fail=0**, 0 errors/0 warnings on every file.

## 4. Regression test updates and real execution

Per the remediation register's required regression cases, two existing test files were updated and
one new direct test was added for the fourth (previously undiscovered) site:

**`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`** — Scenario 9 (the
original conflation proof) updated to assert both candidates now survive, each with its own correct,
distinct scope and structural-break identity (register regression case #1). New Scenario 10 added:
a direct, executable test of `FTSValidateOrderBlockHistory()` (the fourth site) — a
differently-scoped pair now validates successfully; a genuine same-scope duplicate still correctly
fails (regression guard). **Result: 43/43 assertions pass** (one test-construction fix needed: the
initial fixed break offset for Scenario 10 didn't yield a real candidate at that index — data
dependence already established elsewhere in this program — fixed with the same probe-loop pattern
used by the file's own pre-existing "mixed_internal_found" scenario).

**`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5`** —
substantially restructured:
- **Scenario B** (was: "deliberate-overlap resolution repeatability" of the *defective* mechanism)
  now verifies the *fix's* determinism: the differently-scoped pair produces both candidates, every
  run (3x), byte-identical results across runs, zero duplicate rejections.
- **Scenario B2** (new): register regression case #2 — a genuine same-scope duplicate still
  legitimately collapses to exactly one survivor, deterministically, across 3 runs.
- **Scenario C** (was: "order-dependence," proving which single survivor wins) is retargeted: since
  the differently-scoped pair no longer collapses at all post-fix, "which one wins" no longer
  applies to it. Scenario C now verifies **order-independence of the fix** — swapping which of the
  two differently-scoped breaks has the earlier timestamp, both still survive regardless (a
  regression guard proving the scope-match fix is not itself accidentally order-sensitive).

**Result: 35/35 assertions pass**, both files passing on the first real execution after each fix
was applied (Phase 06's needed one harness fix as noted above; Phase 11's compiled and passed
immediately).

Combined: **78/78 new and updated regression assertions pass on real execution.** Full outputs
archived at `docs/order-block-certification/evidence/REM002_Remediation_Phase06_TestRun_Results.csv`
and `docs/order-block-certification/evidence/REM002_Remediation_Phase11_TestRun_Results.csv`.

## 5. What remains untested (honest limitation)

`FindPersistentBlockIndex()` and `BuildLifecycleInput()` remain private members of the full
`CFTSOrderBlockEngine` coordinator, reachable only through `Refresh()` — confirmed infeasible to
wire live throughout this program. Their fixed logic is verified by direct code reading (§2), the
same methodology used throughout this program for this exact constraint. `ContainsDuplicateCandidate()`
and `FTSValidateOrderBlockHistory()`, both directly and publicly testable, were exercised for real
in §4.

## 6. Phase 06 mandatory recertification

Per the remediation register's own explicit requirement ("Mandatory recertification of this phase is
required once REM-002 is remediated"), Phase 06 has been recertified — see
`docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`. **Certification result:
PASSED** (revised from FAILED).

## 7. What this remediation does NOT do

- Does not touch REM-001 or any of its affected code (already independently resolved).
- Does not modify any file outside `OrderBlock/FTS_OrderBlockEngine.mqh` and the two regression test
  files named in §4.
- Does not claim `FindPersistentBlockIndex()`/`BuildLifecycleInput()` are directly runtime-verified
  — that remains a static-trace conclusion, honestly labeled as such.

---

## Artifacts produced

- This report.
- Modified: `OrderBlock/FTS_OrderBlockEngine.mqh` (four sites: `ContainsDuplicateCandidate()`,
  `FindPersistentBlockIndex()`, `BuildLifecycleInput()`, `FTSValidateOrderBlockHistory()`).
- Modified: `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_OwnershipSeparation_Phase06.mq5`.
- Modified: `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11.mq5`.
- `docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`.
- `docs/order-block-certification/evidence/REM002_Remediation_Phase06_TestRun_Results.csv`.
- `docs/order-block-certification/evidence/REM002_Remediation_Phase11_TestRun_Results.csv`.

## Next step

REM-001 and REM-002 are both resolved. Phase 06 is recertified as PASSED. No open confirmed defect
remains in the remediation register. Program 9's overall certification status is updated in the
roadmap documents accordingly.
