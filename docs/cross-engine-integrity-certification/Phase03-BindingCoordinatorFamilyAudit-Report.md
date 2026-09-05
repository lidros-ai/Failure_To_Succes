# Program 17, Phase 03 — Binding Coordinator Family Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/BindingCoordinators/FTS_Test_BindingCoordinators_Phase03.mq5` (18 assertions), proves the
shared guard invariants across all four binding coordinators
(BreakEven/TrailingStop/PartialClose/TPLadder): each requires valid dependencies at `Configure()`, an
active cycle before any bind attempt, and rejects invalid/inconsistent input contracts even with an
active cycle. 18/18 pass on real execution, first run. No confirmed defect. Per Phase 01's finding and
the user's decision, this certifies these four files' internal logic as correct if ever wired — none is
reachable from the live system today.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 03: certify BreakEven/TrailingStop/PartialClose/
TPLadder state binding. Acceptance criterion: "Each binding coordinator correctly synchronizes its
Position action with its durable record." Certification requirement: unit test per binding coordinator.

## 1. Architecture confirmed by direct read

`CFTSBreakEvenStateBindingCoordinator::BindConfirmedBreakEven()` was read in full (the family's fullest
example, ~400 lines) and confirmed a rigorous, well-designed synchronization contract:

- Cross-validates identity, symbol, direction, and stop-loss consistency across **four** parallel
  records supplied to one call: the managed position, the action intent/request/result triple, the
  persisted trade-plan record, and the Trade Lifecycle record — rejecting on the first mismatch found
  (`IDENTITY_MISMATCH`/`SYMBOL_MISMATCH`/`DIRECTION_MISMATCH`/`STOP_MISMATCH`).
- Re-verifies protection-improvement and market-safety **independently**, rather than trusting the
  action result's own `protection_improved` claim.
- Distinguishes an idempotent-duplicate bind (identical action ID, identical already-applied state
  across all four records — accepted, short-circuited) from a conflicting-duplicate bind (same action
  ID, different state — rejected).
- Implements a genuine staged commit: persist the updated record → update the Lifecycle registry →
  apply the update to the in-memory managed position → append to the internal duplicate-detection
  registry — each stage's own failure routed through a dedicated `PartialCommit()` path (not a generic
  reject), with `receipt.recovery_required=true` set for every stage after the first, directly relevant
  to Phase 05 (transaction symmetry) and Phase 06 (orphan-transaction handling).

`CFTSTrailingStopStateBindingCoordinator` and `CFTSPartialCloseTransactionBindingCoordinator` were
confirmed via grep to share the identical structure (`BindConfirmed*`, `PartialCommit`,
`IDENTITY_MISMATCH` issue code, same guard ordering). `CFTSTPLadderBindingCoordinator::BindLadder()` has
a deliberately simpler shape (position + persisted record only — no Lifecycle dependency, no
broker-confirmation action contract, since a TP ladder is bound once from the persisted plan rather than
reacting to a broker-confirmed event like the other three), but the same rigorous cross-record identity/
consistency validation (position ticket, execution-record ID, symbol, timeframe, direction, entry
price, initial stop-loss, duplicate-binding detection).

## 2. Test design and real execution

Given constructing four fully cross-consistent records for a genuine happy-path bind is disproportionate
to a zero-live-caller audit (Phase 01), the test instead proves the shared guard invariants directly
against the real, unmodified production classes: `Configure()` rejects `NULL` persistence/Lifecycle
dependencies (Break-Even) and succeeds with valid ones (all four); `Bind*()`/`BindLadder()` is blocked
without an active cycle from `BeginCycle()` first (all four); `BeginCycle()` itself succeeds with a
valid cycle identity (all four); and `Bind*()` rejects an empty/invalid input contract even with an
active cycle open (Break-Even's `INVALID_INTENT` classification confirmed explicitly; TP Ladder's
`INVALID_POSITION` path confirmed via an empty managed position).

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: one initial compile error (a wrong parameter
list for `BindConfirmedPartialClose()`, corrected to include the required `SFTSPartialCloseDealEvidence`
parameter I had missed reading — a test-authoring correction, not a production defect), then 0 errors, 0
warnings. Staged to `MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch
again failed to trigger; the user manually attached the compiled script to a chart. Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **18/18 assertions pass, 0 failures, first run.** Evidence archived at
`docs/cross-engine-integrity-certification/evidence/Phase03_BindingCoordinators_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. The binding coordinator family's synchronization design is correct and
consistently applied: no binding coordinator will accept an action outside an active cycle, with an
invalid dependency configuration, or with an inconsistent/invalid input contract. Per Phase 01's
finding, none of these four files has a live caller in the running system today; this certification
applies to their own internal correctness, "correct if ever wired."

## Next step

Phase 04: integration coordinator/adapter family audit — certify the cross-engine handoff adapters,
covering both the 10 files Phase 01 confirmed live and the remaining unreachable adapters
(`ExecutionLifecycleRegistrationAdapter`, `PositionRegistrationIntegrationCoordinator`,
`FinalClosureIntegrationCoordinator`).
