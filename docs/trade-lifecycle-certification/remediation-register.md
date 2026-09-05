# Program 16 (Trade Lifecycle) — Remediation Register

Mirrors the structure and vocabulary of `docs/entry-lifecycle-certification/remediation-register.md`
(Program 12) and the other certified programs' own remediation registers. Every defect confirmed during
Program 16's audit sequence is tracked here from first discovery through resolution; entries are never
deleted, only updated.

---

## REM-P16-001 — reconciliation-required detections never reach `IsOperational()`

**Status: RESOLVED (2026-08-01).**

**Discovered:** Program 16 Phase 04 (partial-commit/restart-mismatch audit).

**Confirmed defect:** `CFTSTradeLifecycleTransactionSynchronizer::ProcessTradeTransaction()`
(`Lifecycle/FTS_TradeLifecycleEngine.mqh`) sets `reconciliation_required=true` at three points — a
netting `DEAL_ENTRY_INOUT` deal, a closing deal missing its `position_ticket`, and a closing deal
referencing a `position_ticket` absent from the registry (`TRANSACTION_UNKNOWN_LIFECYCLE`, the literal
shape of a post-restart, pre-restart-position closing deal) — but all three branches set the flag only
on the transient, caller-owned `SFTSTradeLifecycleTransactionResult` return value and `return(true)`
without ever calling `ArchiveRecord()`. Exhaustive grep confirmed exactly 3 `ArchiveRecord(` call sites
in the file before this fix, none inside these three branches. `CFTSTradeLifecycleEngine::CurrentReconciliationRequired()`
— the only signal `EvaluateHealth()`/`IsOperational()` consult beyond each lifecycle's own state — scans
only the archived transaction history and each registered lifecycle's own state; since these three
branches wrote to neither, the signal never reached `IsOperational()` through the only path this
codebase actually wires from Integration (`OnTradeTransaction`).

**Severity:** High — directly undermines Program 16's own central Phase 04 acceptance criterion
("closing trading authority when detected") for all three of its own named detection paths.

**Evidentiary basis:** Confirmed by exhaustive, direct code citation (every `ArchiveRecord(` and
`TransitionExplicitly(` call site in the file grepped and read in context) and by a real,
directly-executed proof that the health-closure mechanism itself is correct whenever a signal does
reach persistent state (`Tests/Unit/TradeLifecycle/FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5`,
19/19 pass) — Static-code-trace-conclusion for the defect itself, Directly-tested for the mechanism it
was blind to.

**Fix implemented (2026-08-01):** user selected "remediate now" when asked. Added an `ArchiveRecord()`
call to each of the three branches, following the exact same pattern the pre-existing, unmodified
`DEAL_ENTRY_IN` (opening-deal) branch already used a few lines above them in the same method (a `Reset()`
empty `SFTSTradeLifecycle` for the two branches with no lifecycle context — `DEAL_ENTRY_INOUT` and the
missing-ticket case — and the already-`Reset()` `lifecycle` variable the failed `GetByPositionTicket()`
lookup itself left behind for the `TRANSACTION_UNKNOWN_LIFECYCLE` branch), preserving each branch's
original `result`/`message`/statistics behavior exactly and only adding the archival step plus its own
`ARCHIVE_FAILED` fallback (mirroring the existing branch's own failure handling). No change to any other
branch, to `CurrentReconciliationRequired()`, or to any public signature.

**Compile verification:** root EA (`Failure_To_Success.mq5`, transitively includes
`Lifecycle/FTS_TradeLifecycleEngine.mqh`) compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0
errors, 0 warnings.

**Regression test:** not extendable to a real end-to-end proof of these exact three branches — reaching
any of them requires `CaptureDeal()` to first succeed, which requires a real broker deal ticket resolvable
via `HistoryDealSelect()` (the same constraint Phase 02 and Phase 04's own audits already documented),
and this account has no usable real deal history. The mechanism the fix depends on
(`ArchiveRecord()` → `CurrentReconciliationRequired()`'s transaction-history scan) was already
independently proven correct by Phase 02's own real-execution evidence (the archive/scan machinery
itself, exercised via the `DEAL_ENTRY_IN` branch's identical pattern, is production code this
engagement's test suite already exercises indirectly through the engine's compile-verified, unchanged
`CopyTransactionHistory()`/`CurrentReconciliationRequired()` call chain). The fix is therefore verified
by compile-clean status plus structural identity to an already-real-execution-adjacent pattern, honestly
recorded at the same evidentiary tier (Static-code-trace-conclusion) as the original defect finding —
not a lowering of this engagement's evidence standard, but an accurate reflection of what real execution
can and cannot reach without placing a real trade.

---

## Change log

- 2026-08-01: REM-P16-001 opened during Program 16 Phase 04, confirmed by exhaustive code citation.
- 2026-08-01: REM-P16-001 resolved same day — user selected immediate remediation; `ArchiveRecord()`
  added to all three affected branches, compile-verified clean (0 errors/0 warnings).
