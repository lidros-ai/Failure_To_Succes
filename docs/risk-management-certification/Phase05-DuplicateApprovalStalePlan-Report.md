# Program 13, Phase 05 — Duplicate-Approval / Stale-Plan Audit Report

**Status: COMPLETE (2026-07-24). Certification result: PASSED** — both the duplicate-approval guard
and the stale-plan (expiration) guard behave correctly under every constructed scenario.

## Scope

Per PGM-13's phase table: "Verify the same plan cannot be approved twice and stale plan identities
are rejected." Acceptance criterion: "Re-submission of an already-approved plan is rejected."

Two independent mechanisms were identified and audited:
1. **`CFTSRiskDuplicateApprovalGuard::HasDuplicateApproval()`** — the "same plan cannot be approved
   twice" guard, scanning decision history for an existing *active* approval of the same
   `candidate_id`.
2. **`FTSIsUsableRiskApproval()`** — the "stale plan identities are rejected" guard, used by the
   coordinator's own query accessors (`GetLatestApprovedDecision()`, `CFTSRiskQueryFacade`) to filter
   out expired approvals before they can be treated as currently actionable.

A third mechanism, **`CFTSRiskManagementEngine::ValidateAuthoritativeRiskRequest()`** (the immutable
Entry-to-Risk request's own re-submission/expiry guard), was re-read in full but is a *private*
coordinator method reachable only through the full `Evaluate()` pipeline, which requires a live
`CFTSRuntimeContext` — confirmed infeasible to wire for an isolated unit test, matching the same class
of coordinator-level constraint documented repeatedly throughout Program 9 for OrderBlock's
full-coordinator paths. Its logic is reported as **Correct by Static Trace** (§3).

## 1. Duplicate-approval guard: confirmed correct across 7 scenarios

`CFTSRiskDuplicateApprovalGuard::HasDuplicateApproval()` scans decision history newest-first, matching
on `candidate_id` and requiring `FTSRiskIsActiveApproval()` (valid, approved, not rejected/vetoed/
consumed, `decision==APPROVED`, `state==APPROVED`) before flagging a duplicate. Directly tested:

- An active approval for a candidate ID is correctly flagged as a duplicate, with the correct index.
- A **consumed** approval for the same candidate ID is correctly **not** flagged — the guard's purpose
  is to prevent double-execution of a not-yet-consumed plan, not to forbid ever seeing that candidate
  ID again once it has already been executed.
- Rejected and vetoed decisions for the same candidate ID are correctly not flagged (they were never
  active approvals in the first place).
- A decision for a *different* candidate ID is correctly ignored.
- With a two-entry history (an older rejected decision followed by a newer active approval, both for
  the same candidate ID), the newest-first scan correctly finds and reports the active one at the
  correct index — confirming scan order doesn't let a stale non-matching state at an earlier index
  mask a real duplicate later in the array.
- An invalid candidate ID (0) is rejected by the guard's own input validation with a populated error
  message.

## 2. Stale-plan (expiration) guard: confirmed correct across 5 scenarios

`FTSIsUsableRiskApproval()` requires a valid reference time, a fully `IsApproved()` decision, and
(if `expiration_time > 0`) that the reference time has not yet passed it. Directly tested:

- An approved decision with `expiration_time=0` (never expires) is usable at any reference time.
- An approved decision whose `expiration_time` is in the past is correctly rejected as stale — the
  decision itself remains internally marked `approved`/`IsApproved()==true` (nothing retroactively
  un-approves it), but `FTSIsUsableRiskApproval()` is precisely the layer that catches this and
  refuses to treat it as currently actionable — confirming the "stale plan identities are rejected"
  criterion is met at the correct architectural layer.
- An approved decision with a future `expiration_time` is correctly usable.
- A decision that is not approved (e.g., rejected) is never usable regardless of expiration.
- An invalid reference time (`<= 0`) is defensively rejected.

## 3. Immutable-request re-submission guard: Correct by Static Trace

`ValidateAuthoritativeRiskRequest()` (private, `CFTSRiskManagementEngine`) was re-read in full this
phase. It rejects a request outright if `request.consumed || request.risk_decision_created ||
request.risk_approved || request.risk_vetoed` is already true ("Immutable Risk request already
contains downstream authority") — directly implementing "re-submission of an already-approved plan is
rejected" at the request-binding layer, one level upstream of the decision-history guard audited in
§1. It separately rejects an expired request (`candidate_expiration_time>0 && now>=candidate_expiration_time`)
before any evaluation proceeds — a second, independent stale-plan check at the request layer,
upstream of §2's decision-layer check. Both checks were confirmed present and correctly ordered by
direct code reading; neither was independently executed, since doing so requires the full coordinator
(`CFTSRiskManagementEngine::Configure()`+`Initialize()`+`Start()`), which itself requires a live,
initialized `CFTSRuntimeContext` — the same category of dependency that made full-coordinator testing
infeasible throughout Program 9.

## 4. Test results

**17/17 assertions pass on real execution**, first run, no test-construction issues this phase.
Archived at `docs/risk-management-certification/evidence/Phase05_DuplicateApprovalStalePlan_TestRun_Results.csv`.

## 5. Findings summary

| # | Classification | Finding |
|---|---|---|
| 1 | **Correct by Direct Evidence** | `CFTSRiskDuplicateApprovalGuard` correctly detects an active duplicate approval, correctly excludes consumed/rejected/vetoed decisions and mismatched candidate IDs, and correctly scans multi-entry history newest-first — 10 real assertions. |
| 2 | **Correct by Direct Evidence** | `FTSIsUsableRiskApproval()` correctly distinguishes never-expiring, still-valid, and stale (expired) approvals, and correctly refuses non-approved decisions and invalid reference times — 7 real assertions. |
| 3 | **Correct by Static Trace** | `ValidateAuthoritativeRiskRequest()`'s own re-submission and expiry checks are present, correctly ordered, and precede all evaluation logic — confirmed by direct code reading; not independently executed (requires the full coordinator, confirmed infeasible to wire for an isolated test). |

No confirmed defect from this phase. REM-P13-002 (daily-reset drawdown peak) remains open, carried
forward per the user's explicit direction to defer it to a dedicated semantic-remediation phase.

## 6. What remains untested (honest limitation)

- `ValidateAuthoritativeRiskRequest()` itself (§3) is not independently runtime-verified — the same
  documented, recurring coordinator-dependency limitation as elsewhere in this engagement.
- The interaction between the two layers (request-level re-submission guard in §3 and
  decision-history duplicate guard in §1) — i.e., whether a request that slips past one could still be
  caught by the other in a real end-to-end flow — was not tested end-to-end, for the same reason.

---

## Artifacts produced

- This report.
- `evidence/Phase05_DuplicateApprovalStalePlan_TestRun_Results.csv`.
- `Tests/Unit/Risk/FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05.mq5` (new permanent regression test, 17/17 passing).
- No production code modified this phase.

## Next step

Per the standing methodology, Phase 06 (test coverage) awaits explicit approval before starting.
REM-P13-002 remains open and must be carried forward into every subsequent phase/report until a
dedicated semantic-remediation phase resolves it.
