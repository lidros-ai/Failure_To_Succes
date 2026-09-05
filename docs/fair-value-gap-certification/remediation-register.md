# Program 8 (Fair Value Gap) — Remediation Register

## REM-P8-001 — RESOLVED (2026-07-25)

**Found:** Phase 05 (Overlap Policy Audit).

**Defect:** `AddZone()`'s own overlap-policy check treated `FTS_FVG_OVERLAP_REJECT_NESTED` identically
to `FTS_FVG_OVERLAP_REJECT_ANY` — hard-rejecting *any* non-`NONE` overlap class, including `PARTIAL`.
This directly contradicted `ValidateOverlapPolicy()`'s own, more nuanced `REJECT_NESTED` rule (only
`NESTED_INSIDE`/`CONTAINS_EXISTING` should be rejected; `PARTIAL` should pass through), which had
already **accepted** the candidate (`assessment.accepted=true`) moments earlier in
`EvaluateInstitutionalAcceptance()`.

Because `AddZone()` returning `false` is treated as a hard mutation failure (propagating through
`DetectAtShift()` to `AbortTransaction()`), not a soft candidate rejection, this **aborted the entire
`WarmUp()`/`Refresh()` transaction** the instant a genuine `PARTIAL` overlap occurred under
`REJECT_NESTED` policy. Reproduced directly: real execution against 2000 real H4 bars hit this within
the dataset, with `WarmUp()` failing outright (`zone_count=0` after rollback).

**Severity:** High. `REJECT_NESTED` is one of only 5 documented `ENUM_FTS_FVG_OVERLAP_POLICY` values,
and `PARTIAL` overlaps are an ordinary, common real-market occurrence (confirmed reachable within a
small real dataset, not a contrived edge case). In a live system, `Refresh()` would fail every cycle a
partial overlap remained in the detection window under this policy.

**Fix:** Split `AddZone()`'s overlap-policy branch to mirror `ValidateOverlapPolicy()` exactly:
`REJECT_ANY` still rejects any overlap; `REJECT_NESTED` now only rejects `NESTED_INSIDE`/
`CONTAINS_EXISTING`, letting `PARTIAL` through to be added (matching the acceptance already granted
upstream). `KEEP_WIDER`/`KEEP_NEWER` branches unchanged (they were already correct and structurally
separate).

**Verification:**
- Compile-clean: engine itself, plus all 3 real transitive consumers (`Confirmation/
  FTS_ConfirmationEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`,
  `Visualization/FTS_VisualizationEngine.mqh`) — 0 errors/0 warnings each.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_OverlapPolicy_Phase05.mq5` updated to assert the fixed
  behavior, rerun for real: **35/35 assertions pass** (up from 26/35 pre-fix, with the specific
  `reject_nested_warmup_succeeds` assertion — previously failing with the exact abort error — now
  passing).

**Status: RESOLVED.** No open confirmed defect remains in Program 8 as of this remediation.
