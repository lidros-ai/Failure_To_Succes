# Program 13, Phase 06 — Test Coverage Report

**Status: COMPLETE (2026-07-24). Certification result: PASSED** — the full permanent Program 13 test
suite compiles clean and passes in a single consolidated real-execution pass.

## Scope

Per PGM-13's phase table: "Write the full test suite listed in 'Expected test files'." PGM-13's own
"Expected test files" section names `Tests/Unit/Risk/` (position sizing, exposure limits,
prohibited-pattern detection). Acceptance criterion: "All listed tests exist and pass," evidenced by
recorded pass/fail output.

## 1. Suite inventory

Four permanent regression test files exist under `Tests/Unit/Risk/`, one built during each of Phases
02-05, together covering every category PGM-13 names plus the closely-related duplicate-approval/
stale-plan guarantees required by Phase 05's own acceptance criterion:

| File | Phase | Covers | Assertions |
|---|---|---|---|
| `FTS_Test_Risk_PositionSizing_Phase02.mq5` | 02 | `CFTSRiskPositionSizer` vs. hand-derived tick economics (EURUSD/USDJPY, both directions) | 56 |
| `FTS_Test_Risk_ExposureLossLimit_Phase03.mq5` | 03 | All 10 exposure/loss-limit/margin vetoes (`CFTSRiskLossLimitValidator`, `CFTSRiskExposureValidator`, `CFTSRiskMarginValidator`) | 31 |
| `FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5` | 04 | Martingale/escalation-after-loss (unconditional) and grid (config-dependent) pattern audits | 23 |
| `FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05.mq5` | 05 | `CFTSRiskDuplicateApprovalGuard` and `FTSIsUsableRiskApproval()` (stale-plan expiration) | 17 |
| **Total** | | | **127** |

A fifth file, `FTS_Diag_MarginCalc.mq5`, is retained as diagnostic evidence (Phase 03's connection-
timing root-cause investigation) — not a regression test, not counted above, matching Order Block's
own precedent of retaining diagnostic scripts (e.g. `FTS_Diag_Collision_Isolation.mq5`) as permanent
evidence without treating them as part of the pass/fail suite.

## 2. Batch compile verification

All 4 permanent test files recompiled individually via the MetaEditor CLI harness immediately before
this phase's consolidated run: **discovered=4 compiled_pass=4 compiled_fail=0**, 0 errors/0 warnings
each.

## 3. Consolidated real execution

All 4 files were run sequentially through fresh `terminal64.exe` launches in a single consolidated
pass (fresh process kill/relaunch between each, matching this engagement's established harness
pattern): **127/127 assertions pass, 0 failures**, exactly matching each file's own
individually-verified count from its own phase — confirming no interaction or ordering effect between
the four test files when run back-to-back. Archived at
`docs/risk-management-certification/evidence/Phase06_ConsolidatedSuite_TestRun_Results.csv`.

## 4. What is honestly absent: no end-to-end scenario test

Unlike Order Block (Program 9), which built a full detect→confirm→activate→touch→mitigate→publish
scenario test in its own Phase 15 because its upstream engines (MarketStructure, Liquidity) were
already certified and available, Program 13 has no certified upstream candidate producer to build an
end-to-end scenario against: Program 12 (Entry) — the only source of a real, live `SFTSEntryCandidate`
and the immutable `SFTSRiskEvaluationRequest` the coordinator's authoritative `Evaluate()` requires —
remains NOT_STARTED. Every test built in Phases 02-05 necessarily used hand-built, self-consistent
fixtures at the individual-validator level (the same "engine-isolated fixture" pattern used since
Order Block Phase 02), not the full `CFTSRiskManagementEngine::Evaluate()` pipeline. This is not a
coverage gap this phase can close — it is a genuine, correctly-identified forward dependency, matching
the same class of limitation the roadmap has already documented at every other coordinator-only
finding across this engagement. `docs/risk-management-certification/Phase05-DuplicateApprovalStalePlan-Report.md`
§3 already documents the specific coordinator method (`ValidateAuthoritativeRiskRequest()`) this
affects most directly.

## 5. Findings summary

| # | Classification | Finding |
|---|---|---|
| 1 | **Correct by Direct Evidence** | All 4 permanent Program 13 test files compile clean and pass together in one consolidated real-execution pass — 127/127 assertions, 0 failures. |
| 2 | **Honest limitation, not a defect** | No end-to-end coordinator-level scenario test exists, because Program 12 (Entry) — the only real source of the immutable request `Evaluate()` requires — does not yet exist. Documented, not fixable within this program's own scope. |

No confirmed defect from this phase. REM-P13-002 (daily-reset drawdown peak) remains open, carried
forward per the user's explicit direction to a dedicated semantic-remediation phase.

---

## Artifacts produced

- This report.
- `evidence/Phase06_ConsolidatedSuite_TestRun_Results.csv`.
- No new test files this phase (Phase 06's job was consolidation and verification of the suite built
  across Phases 02-05, not construction of new tests).
- No production code modified.

## Next step

Per the standing methodology, Phase 07 (certification — final compile + full test-suite run, program
sign-off) awaits explicit approval before starting. REM-P13-002 remains open and must be carried
forward into Phase 07's certification record until a dedicated semantic-remediation phase resolves it.
