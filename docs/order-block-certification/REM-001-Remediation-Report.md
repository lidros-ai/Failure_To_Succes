# REM-001 Remediation Report

**Status: RESOLVED (2026-07-24).**

## Scope

Implements the fix for REM-001 (confirmation/queue liquidity-gating inconsistency), per the
remediation register and the completed patch-grouping impact analysis
(`docs/order-block-certification/REM-001-REM-002-Remediation-Impact-Analysis.md`), which
recommended remediating REM-001 and REM-002 as independent patches. This report covers REM-001
only. **REM-002 is untouched, remains OPEN, and Phase 06's certification remains FAILED pending its
own separate remediation.**

## 1. A third gate site, discovered during remediation

The remediation register named two locations requiring a coordinated fix:
`QueuePendingOrderBlockEvent()` and `CommitPendingOrderBlockEvents()` Stage 3. While implementing
the fix, direct code reading revealed a **third** site the register had not identified:
`SFTSCommittedOrderBlockEvent::Validate()` (the struct's own method, `OrderBlock/FTS_OrderBlockEngine.mqh`)
independently re-asserts `source_liquidity_event_id != 0` and a non-empty
`source_liquidity_event_fingerprint` whenever `commit_state` is `COMMITTED` or `PUBLISHED` —
unconditionally, with no awareness of `confirmation_mode`. `CommitPendingOrderBlockEvents()` calls
`committed.Validate()` immediately after upgrading `commit_state` to `COMMITTED` (and again after
upgrading to `PUBLISHED`, and once more in the committed-event accessor used to copy out committed
events). **Fixing only the two originally-named sites would have appeared correct in isolation but
would have been silently re-blocked by this third gate the moment a fixed event actually reached
commit time** — exactly the kind of gap real end-to-end testing is meant to catch. All three sites
are fixed together in this remediation.

## 2. The fix

**New field**, `SFTSCommittedOrderBlockEvent.liquidity_confirmed` (bool, defaults `false` via
`Reset()`): captures the originating block's own `liquidity_confirmed` state once, at queue time,
so every downstream gate (commit-stage, publish-stage, and the struct's own `Validate()`) can
consult it directly instead of needing `confirmation_mode` context of their own.

**Site 1 — `QueuePendingOrderBlockEvent()`:** the previously-unconditional liquidity-provenance
validation block (five checks: `liquidity_confirmed`, `HasCompleteProvenance()`,
`FTSValidateOrderBlockLiquidityReference()`, timeframe match, event-time ordering) is now wrapped in
`if(!liquidity_legitimately_absent)`, where:
```
liquidity_legitimately_absent =
   !block.liquidity_confirmed &&
   (m_config.confirmation_mode == FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY ||
    m_config.confirmation_mode == FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY);
```
Every other combination (liquidity confirmed at all; or not confirmed under any other mode) is
validated exactly as before — this is a strict narrowing of the original unconditional rejection,
not a relaxation of any other case. `pending.liquidity_confirmed = block.liquidity_confirmed;` is
set when building the pending record.

**Site 2 — `CommitPendingOrderBlockEvents()` Stage 3:** the explicit inline gate now reads
`if(committed.liquidity_confirmed && (committed.source_liquidity_event_id == 0 || ...))` — only
enforcing provenance when the event's own captured flag says it should have it.

**Site 3 — `SFTSCommittedOrderBlockEvent::Validate()`:** the internal committed/published gate now
reads `if(liquidity_confirmed && (commit_state==COMMITTED || commit_state==PUBLISHED))` before
requiring `source_liquidity_event_id`/`source_liquidity_event_fingerprint`.

All three changes are minimal, single-condition additions to existing `if` statements — no
control-flow restructuring beyond adding the necessary wrapping/conditions, no changes to any other
method, and no change to the struct's other fields or any other struct.

## 3. Compile verification

- The modified engine, included via `FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5`:
  **0 errors, 0 warnings.**
- All 14 permanent Order Block test files (13 Unit + 1 Scenario), recompiled against the modified
  engine: **discovered=14 compiled_pass=14 compiled_fail=0** — the fix does not break compilation
  anywhere else in the program's test suite.

## 4. Regression test update and real execution

`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5` —
previously framed to prove the defect existed — is updated per the remediation register's required
regression case #5 to assert the corrected behavior.

**Testing constraint (unchanged from the original defect-validation file):**
`QueuePendingOrderBlockEvent()` and `CommitPendingOrderBlockEvents()` remain private members of
`CFTSOrderBlockEngine`, reachable only through the full 6-engine coordinator's `Refresh()` —
confirmed infeasible to wire live throughout this program. Their fixed logic is verified by direct
code inspection (quoted in §2), the same methodology the original defect-validation file used for
the same constraint. **However, `SFTSCommittedOrderBlockEvent::Validate()` — site 3, discovered
during this remediation — is a public struct method**, fully constructible and callable directly
from a test script. It carries the identical liquidity-gating logic as the two private sites, so
directly testing it is the closest available executable proof that the fix's logic actually works,
in both directions.

**New assertions, all directly executed:**
1. `rem001_fix_structure_only_committed_event_without_liquidity_is_valid` — a `COMMITTED` event with
   `liquidity_confirmed=false` and no Liquidity provenance now **passes** `Validate()` (previously
   would not have).
2. `rem001_regression_guard_liquidity_confirmed_true_without_provenance_still_fails` — a `COMMITTED`
   event claiming `liquidity_confirmed=true` but missing provenance still correctly **fails**
   (proves the fix did not weaken the default/`LIQUIDITY_ONLY` case).
3. `rem001_unaffected_case_liquidity_confirmed_true_with_provenance_still_passes` — a `COMMITTED`
   event with `liquidity_confirmed=true` and complete provenance still correctly **passes**
   (unaffected-case regression guard).
4. `rem001_pending_state_without_liquidity_still_passes` — a `PENDING`-state event with
   `liquidity_confirmed=false` and no provenance passes regardless (unchanged pre-existing
   behavior for not-yet-committed events).

The pre-existing confirmation-side scenarios (`structure_only`, `structure_or_liquidity`,
`structure_and_liquidity_control` — proving the real, market-data-backed precondition that
STRUCTURE_ONLY/STRUCTURE_OR_LIQUIDITY genuinely produce `liquidity_confirmed==false` confirmed
blocks) are retained unchanged, since that evidence remains valid and relevant.

**Final result: 30/30 assertions pass, 0 failures, on the first real execution after the fix** (no
further fixes needed). Full output archived at
`docs/order-block-certification/evidence/REM001_Remediation_TestRun_Results.csv`.

## 5. What remains untested (honest limitation, unchanged in kind from Phase 01)

The full coordinator pipeline (`Refresh()` → `QueuePendingOrderBlockEvent()` →
`CommitPendingOrderBlockEvents()`, end-to-end, with a real `STRUCTURE_ONLY`/
`STRUCTURE_OR_LIQUIDITY`-confirmed block genuinely reaching commit) was not directly exercised — this
requires the full 6-engine coordinator, confirmed infeasible to wire live throughout this entire
program (Phases 01-16 all document and work within this same constraint). The evidence in §4
directly proves the fix's logic at the one publicly-reachable gate and confirms by direct code
reading that the two private gates apply the identical condition. This is the same class of
limitation, handled the same way, as every other coordinator-only finding in this program (Phase 06's
`FindPersistentBlockIndex()`, Phase 10's `consumed` flag, Phase 11's `BuildLifecycleInput()`, Phase
13's staging pipeline).

## 6. Remediation register update

`docs/order-block-certification/remediation-register.md`: REM-001 marked **RESOLVED (2026-07-24)**.
REM-002 is explicitly unaffected and remains OPEN — confirmed by the impact analysis (§2 of that
document) to have no dependency on REM-001, so this remediation does not change REM-002's status,
Phase 06's certification result (still FAILED), or Program 9's overall BLOCKED certification status
(which remains blocked on REM-002 alone now).

## 7. What this remediation does NOT do

- Does not touch REM-002 or any of its affected code (`ContainsDuplicateCandidate()`,
  `FindPersistentBlockIndex()`).
- Does not recertify Phase 06 (that recertification is gated on REM-002, not REM-001).
- Does not change Program 9's overall certification status from BLOCKED — one of its two blockers
  is now resolved, but REM-002 alone is sufficient to keep it BLOCKED.
- Does not modify any file outside `OrderBlock/FTS_OrderBlockEngine.mqh` and the one regression test
  file.

---

## Artifacts produced

- This report.
- Modified: `OrderBlock/FTS_OrderBlockEngine.mqh` (three sites: `SFTSCommittedOrderBlockEvent`
  struct + `Validate()`, `QueuePendingOrderBlockEvent()`, `CommitPendingOrderBlockEvents()` Stage 3).
- Modified: `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5`.
- `docs/order-block-certification/evidence/REM001_Remediation_TestRun_Results.csv`.

## Next step

REM-001 is resolved. REM-002 remains open and Phase 06 remains uncertified. Further remediation
(REM-002) is separate work requiring its own explicit approval, per every standing instruction in
this engagement.
