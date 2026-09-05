# Program 17, Phase 08 — Cross-File Idempotency Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/ClosedBarCoordinator/FTS_Test_ClosedBarCoordinator_Phase08.mq5` (24 assertions), proves a
direct regression comparison — internal counters captured before and after replaying an already-completed
closed-bar cycle are identical except for the duplicate-suppression counter itself. 24/24 pass on real
execution, first run. Combined with Phases 02/03/06's already-gathered real-execution duplicate-handling
evidence (cited, not re-derived), no confirmed defect across the cluster.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 08: verify re-running the same closed-bar/
transaction cycle never double-applies across this whole cluster. Acceptance criterion: "Repeated cycle
execution produces identical state." Certification requirement: "Regression comparison."

## 1. Methodology

The roadmap's own Phase 08 objective names its scenario verbatim: "closed-bar/transaction cycle never
double-applies." Rather than re-deriving evidence Phases 02, 03, and 06 already gathered by real execution
against files with cross-referenced trade-plan struct families (gate-commit coordinators, binding
coordinators, the orphan-transaction coordinator), this phase builds one new, direct regression-comparison
test against `CFTSClosedBarCoordinator` (`Core/FTS_ClosedBarCoordinator.mqh`) — the one file in this
26-file cluster whose entire purpose is exactly this acceptance criterion's literal subject matter, and
whose API (`Observe`/`BeginAttempt`/`CommitSuccess`/`CommitFailure`) is self-contained (a bar timestamp and
a handful of counters — no cross-referenced trade-plan/execution-intent struct family), making a precise,
counter-based "before vs after redundant re-run" comparison practical to build and verify by real
execution rather than by code-read alone.

## 2. Test design

The proof pattern: snapshot the coordinator's own internal counters (`committed_bars`,
`duplicates_suppressed`, `retries_started`) immediately after a bar's cycle completes, then re-run the
*same* closed-bar observation a second time and prove three things together: (a) the replay is classified
as a duplicate (`ALREADY_COMMITTED`/`ALREADY_PENDING`), never silently re-accepted as a fresh cycle; (b)
`duplicates_suppressed` increases by exactly one; and (c) `committed_bars` — the one counter that would
reveal an actual double-application — is byte-for-byte unchanged from the pre-replay baseline. Four parts,
against the real, unmodified production class:

- **Part A** — a duplicate observation of a still-*pending* bar (the callback fires twice for the same bar
  close before processing completes) is classified `ALREADY_PENDING`, increments `duplicates_suppressed`,
  and does not disturb which bar is pending.
- **Part B** — the bar is processed and committed once (`BeginAttempt()` → `CommitSuccess()`); the
  post-commit snapshot is captured as the regression baseline (`committed_bars=1`).
- **Part C, the regression comparison itself** — the identical, already-committed bar is observed a
  second time. It is classified `ALREADY_COMMITTED`, `duplicates_suppressed` increases to 2, no new
  pending cycle is created, and — the core assertion — `committed_bars` after the replay is asserted equal
  to the pre-replay baseline via a direct `AreEqualInt` comparison of the two snapshots' own counters.
- **Part D** — the multi-attempt equivalent of the same guarantee: a second bar fails its first processing
  attempt (`CommitFailure()`), is confirmed to leave `committed_bars` unchanged and the bar still pending
  for retry, then succeeds on its retry attempt — and the final count is confirmed to be exactly 2 (one
  commit per bar, not one commit per *attempt*), with `retries_started` counted exactly once.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings, first attempt — no
corrections needed. Staged to `MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config`
launch again failed to trigger; the user manually attached the compiled script to a chart. Result, polled
from `MQL5/Files/FTS_TestResults.csv`: **24/24 assertions pass, 0 failures, first run.** Evidence archived
at `docs/cross-engine-integrity-certification/evidence/Phase08_ClosedBarCoordinator_TestRun_Results.csv`.

## 4. Evidence already gathered elsewhere in this cluster (cited, not re-derived)

- **Phase 02** (21 real assertions): every gate-commit coordinator's `Reject()` correctly closes the gate
  for a duplicate-of-good-state commit rather than silently no-op'ing or double-committing
  (`portfolio_gate_closes_on_any_rejection_including_duplicate`).
- **Phase 03** (18 real assertions) plus direct read: the shared dedup registry across all four binding
  coordinators is append-only, and `BreakEvenStateBindingCoordinator::BindConfirmedBreakEven()` was
  confirmed by direct read to distinguish an idempotent duplicate (same evidence replayed) from a
  conflicting duplicate (different evidence for an already-bound state), handling each correctly rather
  than blindly re-applying either.
- **Phase 06** (41 real assertions): `CFTSOrphanTransactionHandlingCoordinator::HandleUnexpectedTransaction()`
  fingerprints each transaction and suppresses an exact duplicate report without creating a second
  incident (`duplicate_accepted`/`duplicate_does_not_create_new_incident`/
  `incident_count_still_one_after_duplicate`).
- **Phase 07**: the confirmed-live durable partial-commit recovery store is immutable-by-construction
  (fresh record ID per save, append-only completion archive), which is itself a form of idempotency
  guarantee — a completed record can never be rediscovered and reprocessed a second time since `Discover()`
  filters out anything already `completed` and `Remove()` deletes the working file on completion.

## 5. Conclusion

No confirmed defect. Combined with this phase's own new 24-assertion regression-comparison test and the
duplicate/idempotency evidence already gathered in Phases 02, 03, 06, and 07, every mechanism in this
26-file cluster that could re-observe or re-process an already-completed unit of work (a closed bar, a
gate commit, a bound Position action, an orphan transaction, or a partial-commit recovery record) is
confirmed to detect the replay and suppress it without double-applying its effect.

## Next step

Phase 09: test coverage — consolidate and batch-verify the full permanent Program 17 test suite built
across Phases 02, 03, 04, 06, and 08 against the "Expected test files" list in the program roadmap.
