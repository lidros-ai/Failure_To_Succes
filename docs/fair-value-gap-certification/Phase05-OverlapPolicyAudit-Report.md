# Program 8, Phase 05 — Overlap Policy Audit

**Status: COMPLETE (2026-07-25). One confirmed defect found and resolved same session
(REM-P8-001).**

## Objective

Per `PGM-08-fair-value-gap.md`: "Verify `REJECT_ANY`/`REJECT_NESTED`/`KEEP_NEWER`/`KEEP_WIDER` behave
deterministically," accepted against "Each policy setting produces the documented behavior on a
constructed overlap scenario," certification requirement "Unit test passes for each policy value."

## 1. Test design: structural invariants over pair-tracing

Rather than tracing individual candidate/existing-zone pairs bar-by-bar (fragile against real data's
unpredictable exact occurrences), this test verifies the structural invariant each policy is supposed
to guarantee on its own **final zone set**, against identical real historical data (2000 real H4 bars)
across 5 separate `WarmUp()` runs — one per policy value. This holds regardless of which specific real
candidates happened to overlap.

## 2. First run: 9 of 35 assertions failed — three distinct root causes separated

**Two were test-script bugs, not engine defects:**
- My hand-classification epsilon (`point×0.01`) was 10x looser than the engine's own
  `FTS_FVG_EPSILON` (`1e-8`), causing a false-positive `EXACT` classification. Fixed by matching the
  engine's exact epsilon.
- My pairwise overlap scan included **terminal** zones, but the engine's own `ClassifyOverlap()`
  explicitly skips terminal zones (`existing.IsTerminal()` continue) — meaning overlap policy only
  governs currently-**live** zones; a new zone at the same price level as an old, already-filled zone
  is not a "duplicate," it's a legitimately new opportunity. Fixed by restricting the invariant to
  non-terminal zone pairs, matching the engine's own actual guarantee.

**One was a genuine, confirmed defect — REM-P8-001:**
`REJECT_NESTED`'s `WarmUp()` run failed outright (`"FVG warm-up detection failed... Institutional FVG
mutation rejected by overlap policy"`, `zone_count=0`). Full details, root cause, fix, and verification
in `docs/fair-value-gap-certification/remediation-register.md`. In summary: `AddZone()`'s own overlap
check hard-rejected `PARTIAL` overlaps under `REJECT_NESTED`, contradicting `ValidateOverlapPolicy()`'s
own rule (which only rejects `NESTED_INSIDE`/`CONTAINS_EXISTING` under that policy) — and because
`AddZone()` returning `false` is a hard mutation failure, this aborted the entire `WarmUp()`/`Refresh()`
transaction the moment a real `PARTIAL` overlap occurred.

## 3. Real execution, post-fix: all 5 policies confirmed deterministic

**35/35 assertions pass**, real `terminal64.exe` execution against 2000 real H4 bars. Archived at
`docs/fair-value-gap-certification/evidence/Phase05_OverlapPolicy_TestRun_Results.csv`.

| Policy | Confirmed invariant |
|---|---|
| `ALLOW` | Same-direction overlaps genuinely exist in this dataset (non-vacuous baseline); zero `EXACT` duplicates (always rejected regardless of policy). |
| `REJECT_ANY` | Zero same-direction overlaps in the final live-zone set; strictly fewer zones than `ALLOW`; zero `EXACT` duplicates. |
| `REJECT_NESTED` | `WarmUp()` succeeds (post-fix); zero `NESTED_INSIDE`/`CONTAINS_EXISTING`/`EXACT` relationships in the final live-zone set (`PARTIAL` overlaps may still exist — correctly allowed). |
| `KEEP_WIDER` | Zero same-direction overlaps in the final live-zone set; strictly fewer zones than `ALLOW`; zero `EXACT` duplicates. |
| `KEEP_NEWER` | Zero same-direction overlaps in the final live-zone set; strictly fewer zones than `ALLOW`; zero `EXACT` duplicates. |

## 4. Conclusion

**One confirmed defect found (REM-P8-001) and resolved same session.** All 5 documented overlap
policies now confirmed to behave deterministically per their own specification against real historical
data, with the specific `REJECT_NESTED`/`PARTIAL` contradiction that previously crashed the engine now
fixed and verified.

---

## Artifacts produced

- This report.
- `docs/fair-value-gap-certification/remediation-register.md` (REM-P8-001).
- `FairValueGap/FTS_FairValueGapEngine.mqh` (production fix).
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_OverlapPolicy_Phase05.mq5` (new permanent test file,
  35 assertions, asserting the fixed behavior).
- `docs/fair-value-gap-certification/evidence/Phase05_OverlapPolicy_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 06 (expiration and cleanup audit).
