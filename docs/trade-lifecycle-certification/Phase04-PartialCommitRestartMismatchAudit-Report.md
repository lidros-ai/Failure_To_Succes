# Program 16, Phase 04 — Partial-Commit/Restart-Mismatch Audit

**Status: COMPLETE (2026-08-01). REM-P16-001 RESOLVED same session. The engine-wide
health/authority-closure mechanism itself is proven correct by real execution: a lifecycle registered
into `FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED` immediately and correctly closes
`CFTSTradeLifecycleEngine::IsOperational()`. Exhaustive code citation initially confirmed that the three
paths inside `ProcessTradeTransaction()` explicitly documented as this engine's own partial-commit/
restart-mismatch detectors never persisted their `reconciliation_required` signal anywhere the
health-closure mechanism could see it; user selected immediate remediation, and all three branches now
archive a transaction record via `ArchiveRecord()`, closing the gap. Root EA compiles 0 errors/0
warnings post-fix. No confirmed defect remains open in Program 16's scope.**

## Objective

Per `PGM-16-trade-lifecycle.md` Phase 04: verify detection correctly sets reconciliation-required and
closes trading authority when triggered. Acceptance criterion: "A constructed partial-commit scenario is
correctly flagged."

## 1. Part A/B/C — real execution proof: the closure mechanism itself is correct

New permanent unit test,
`Tests/Unit/TradeLifecycle/FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5` (19
assertions), drives a real `CFTSTradeLifecycleEngine` through its own public API
(`Initialize`/`Start`/`RegisterManagedPosition`/`IsOperational`/`GetHealth`/`GetLifecycle`) — no broker
interaction, since `RegisterManagedPosition()` takes a hand-constructed `SFTSManagedPosition` directly:

- A normal, healthy position registers cleanly (lifecycle born `OPEN`); the engine is confirmed fully
  operational (`IsOperational()=true`, no reconciliation warning, no capital-safety warning).
- A second managed position is registered carrying `reconciliation_required=true` and
  `state=FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED` — the exact shape Position's own startup
  recovery scan produces for a state-uncertain restart/partial-commit case, per Program 14/15's
  established `SFTSManagedPosition` contract. `FTSResolveTradeLifecycleState()` checks this condition
  **first**, before any other state resolution, so the resulting lifecycle is born directly into
  `FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED`.
- As a direct, immediate consequence of that one registration call, `engine.IsOperational()` flips to
  `false`; `GetHealth()` reports `health=FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED`,
  `reconciliation_required=true`, `capital_safety_warning=true`, `operational=false`.
- The first, healthy lifecycle remains individually `OPEN` and independently queryable — the closure is
  a correct engine-wide authority gate, not a corruption of unrelated records.

19/19 assertions pass on real execution, first run. **This proves `CurrentReconciliationRequired()` →
`EvaluateHealth()` → `IsOperational()` is itself correct and immediate** whenever a reconciliation signal
actually reaches persistent state.

## 2. CONFIRMED DEFECT (REM-P16-001): the three detection branches never reach that state

Phase 01 documented three points inside `CFTSTradeLifecycleTransactionSynchronizer::ProcessTradeTransaction()`
where `reconciliation_required` is set — the program's own named partial-commit/restart-mismatch
detectors:

| Line | Branch | What it does |
|---|---|---|
| ~9935-9958 | `DEAL_ENTRY_INOUT` (netting close-and-reverse) | Sets `synchronization_result.reconciliation_required=true`, increments statistics, returns `true` |
| ~9982-10004 | Closing deal missing `position_ticket` | Same |
| ~10012-10043 | `TRANSACTION_UNKNOWN_LIFECYCLE` (closing deal references a position ticket absent from the registry — the literal shape of "terminal restarted with an empty in-memory registry, then a closing deal for a pre-restart position arrives") | Same |

**Exhaustive grep of every `ArchiveRecord(` call site in the file returns exactly three: line 9902
(opening-deal path), line 10122 (partial-close path), line 10484 (final-close-applied path). None of the
three reconciliation branches above call `ArchiveRecord()`.** They set a flag only on the transient,
caller-owned `SFTSTradeLifecycleTransactionResult` return value and then `return(true)` — no
`SFTSTradeLifecycleTransactionRecord` is ever appended to `m_history`, and (for `UNKNOWN_LIFECYCLE`
specifically) no `SFTSTradeLifecycle` record exists to touch in the first place.

Consequently, `CFTSTradeLifecycleEngine::CurrentReconciliationRequired()` — which is the **only** signal
`EvaluateHealth()`/`IsOperational()` consult beyond each lifecycle's own state — scans exactly two data
sources: `CopyTransactionHistory()` (the archive Part A above proved works, but which these three
branches never write to) and each registered lifecycle's own `reconciliation_required`/
`reconciliation_state` fields (which `UNKNOWN_LIFECYCLE` by definition has no lifecycle to set, and
neither of the other two branches touches). Grep further confirms `TransitionExplicitly()` — the only
method capable of moving a lifecycle's own canonical `state` to `FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED`
— is called exactly once in the entire file (line 10373), and only for the `CLOSED` destination state in
the final-close-applied path; it is never invoked with `RECONCILIATION_REQUIRED` as a destination from
anywhere. `SynchronizeManagedPosition()` — the coordinator method that *would* correctly resolve a
`RECONCILIATION_REQUIRED` state per Part A's own passing proof — is confirmed via repository-wide grep
to have **zero callers anywhere in production code** (only its own definition site and this program's
own Phase 03 test reference it); it is not reachable from `Integration/FTS_SystemIntegrationEngine.mqh`
at all.

**Net effect**: through `ProcessTradeTransaction()` — the only entry point this codebase actually wires
from `OnTradeTransaction` — a genuine partial-commit or restart-mismatch event is detected (the
statistics counters `m_statistics.reconciliation_requests` do increment), but the detection never
becomes visible to `IsOperational()`. Trading authority does **not** close for exactly the three
scenarios this phase's own acceptance criterion names.

## 3. Why this could not be proven end-to-end by real execution

Reaching any of the three branches requires `CaptureDeal()` to first succeed, which requires a real
broker deal ticket resolvable via `HistoryDealSelect()` — the same constraint Phase 02 already
documented (`CaptureDeal()` is private, reachable only through `ProcessTradeTransaction()`, and populates
every field from real broker history with no injection seam). This account has no usable real deal
history (confirmed via the same `HistoryDealSelect()`-returns-false fixture pattern used in Phase 02),
and this engagement never fabricates or places a real trade to force a code path. The defect is
therefore reported as a **CONFIRMED, code-cited finding** (exhaustive grep + direct read of every
relevant branch and every `ArchiveRecord`/`TransitionExplicitly` call site in the file — not a static
inference from incomplete evidence) rather than a real-execution reproduction, consistent with this
engagement's evidence-separation standard.

## 4. Remediation — REM-P16-001 RESOLVED

**Severity**: High. Directly undermined this program's own central Phase 04 acceptance criterion
("closing trading authority when detected") for all three of its own named detection paths.
**Fix**: user selected immediate remediation. All three branches (`DEAL_ENTRY_INOUT`, missing
`position_ticket`, `TRANSACTION_UNKNOWN_LIFECYCLE`) now call `ArchiveRecord()` before returning,
following the exact same pattern the pre-existing, unmodified `DEAL_ENTRY_IN` (opening-deal) branch
already used a few lines above them in the same method — a `Reset()` empty `SFTSTradeLifecycle` for the
two branches with no lifecycle context, and the already-`Reset()` `lifecycle` variable the failed
`GetByPositionTicket()` lookup itself left behind for the `UNKNOWN_LIFECYCLE` branch. Each branch's
original `result`/`message`/statistics behavior is unchanged; only the archival step (plus its own
`ARCHIVE_FAILED` fallback, mirroring the existing branch) was added.
**Compile verification**: root EA (`Failure_To_Success.mq5`) compiled via
`Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings.
**Regression test**: not extendable to a real end-to-end proof of these exact three branches, since
reaching any of them requires a real broker deal in history (the same constraint documented in Section 3
above); the fix is verified by compile-clean status plus structural identity to the `DEAL_ENTRY_IN`
branch's own archival pattern, honestly recorded at the same evidentiary tier (static code-trace) as the
original defect finding. Full detail in `docs/trade-lifecycle-certification/remediation-register.md`.

## Next step

Phase 05: checkpointing audit. No confirmed defect remains open in Program 16's scope after REM-P16-001's
resolution.
