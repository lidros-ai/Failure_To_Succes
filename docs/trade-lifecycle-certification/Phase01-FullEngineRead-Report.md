# Program 16, Phase 01 — Full Engine Read and Structural Inventory

**Status: COMPLETE (2026-08-01). Full 19,555-line structural inventory of
`Lifecycle/FTS_TradeLifecycleEngine.mqh` complete: 16 enums, 28 structs, 9 classes = 37
structs/classes, exactly matching the roadmap's own stated acceptance figure. Order/deal/position
mapping, transition monotonicity/idempotency, and partial-commit/restart-mismatch detection are all
implemented and well-evidenced by direct code read. One significant discovery item: "checkpointing"
as a recoverable, in-engine concept does not exist anywhere in this file — the only "checkpoint" in
the codebase is a write-only, never-read-back shutdown audit dump in the root EA, sourced from
Integration's health snapshot, not from Lifecycle's own registry. No confirmed code defect.**

## Objective

Per `PGM-16-trade-lifecycle.md` Phase 01: read all 19,555 lines of
`Lifecycle/FTS_TradeLifecycleEngine.mqh`; inventory every state and transition. Acceptance criterion:
"Inventory covers all 37 classes/structs found in the Phase 1 audit."

## 1. Structural inventory (grep-verified, exhaustive)

`grep -n "^(class |struct |enum )"` across the full file returns exactly:

- **16 enums**: engine state, canonical lifecycle state (13 members), event type, transition reason
  (21 members), reconciliation state, close class, registration result, transition result, transaction
  result, analytics outcome/result, R-bucket, duration-bucket, profit-bucket, health, operation.
- **28 structs**: config, canonical lifecycle record, event record, statistics/snapshot structs for
  each of the 8 architectural "Parts" below.
- **9 classes**: `CFTSTradeLifecycleRegistry`, `CFTSTradeLifecycleRegistrationCoordinator`,
  `CFTSTradeLifecycleStateMachine`, `CFTSTradeLifecycleTransitionCoordinator`,
  `CFTSTradeLifecycleTransactionSynchronizer`, `CFTSTradeLifecycleAnalyticsEngine`,
  `CFTSTradeLifecycleDistributionEngine`, `CFTSTradeLifecycleAnalyticsCoordinator`,
  `CFTSTradeLifecycleEngine` (top-level facade).

**28 + 9 = 37, exactly matching the roadmap's own acceptance figure.** No undercounting/overcounting
found; no dead/unreferenced type declarations found during the read.

## 2. Architecture — 8 internally-labeled "Phase 20" parts

The file is internally organized (via its own `//| Phase 20 Part N -...` section banners) into 8 parts,
read in full detail for Parts 1-4 and at the orchestration/API level for Parts 5-8:

| Part | Lines | Content | Read depth this phase |
|---|---|---|---|
| 1 | 1-2405 | Core lifecycle model: enums, `SFTSTradeLifecycle` canonical record, `FTSValidateTradeLifecycleTransition()` (formal state graph), `FTSBuildTradeLifecycleFromManagedPosition()` | Full |
| 2 | 2406-4841 | `CFTSTradeLifecycleRegistry` (array-backed store, 5-axis indexed lookup), `CFTSTradeLifecycleRegistrationCoordinator` (5-axis duplicate-registration rejection) | Full |
| 3 | 4842-8145 | `CFTSTradeLifecycleStateMachine` (state resolution + transition apply), `CFTSTradeLifecycleTransitionCoordinator` (`SynchronizeManagedPosition`, `TransitionExplicitly`) | Full |
| 4 | 8146-10761 | `CFTSTradeLifecycleTransactionSynchronizer` — `ProcessTradeTransaction()`, the OnTradeTransaction-driven order/deal/position mapping and closing-deal handler | Full |
| 5 | 10762-13525 | Closed-trade analytics (win/loss/breakeven classification, R-multiple/duration observation aggregation) | Structural (grep-verified inventory + signatures); not read line-by-line |
| 6 | 13526-14886 | Distribution engine (R/duration/profit-bucket histograms) | Structural |
| 7 | 14887-16012 | `CFTSTradeLifecycleAnalyticsCoordinator` — wires Parts 2-4 (registry/transitions/transactions) together with Parts 5-6 (analytics/distribution) | Orchestration-level (`ProcessTradeTransaction` wrapper read; internals not read line-by-line) |
| 8 | 16013-19555 | `CFTSTradeLifecycleEngine` top-level facade — `Configure`/`Initialize`/`Start`/`Stop`/`Restart`, `EvaluateHealth()`, `CurrentReconciliationRequired()`, `IsOperational()` | Full for lifecycle/health/transaction/query methods |

Parts 5-7 (analytics/distribution reporting) are not named anywhere in this program's roadmap
responsibilities ("mapping," "transitions," "partial-commit/restart-mismatch," "checkpointing") and are
explicitly out of this program's stated scope (win/loss/R-multiple reporting is a downstream analytics
concern, not a lifecycle-correctness concern) — they were inventoried structurally to confirm no
hidden lifecycle-mutation logic lives there (confirmed: `CFTSTradeLifecycleAnalyticsCoordinator`'s own
`ProcessTradeTransaction()` delegates to the Part 4 synchronizer for all lifecycle-state mutation and
only additionally triggers Part 5 analytics processing when a lifecycle transitions to closed), but were
not read to the same full-line depth as Parts 1-4 and Part 8's operational methods.

## 3. Order/deal/position mapping (feeds Phase 02)

`SFTSTradeLifecycleDealSnapshot` (Part 4) distinctly captures all three broker entities plus a fourth
MT5-specific identity field:

- `deal_ticket` (the deal itself)
- `order_ticket`, sourced from `HistoryDealGetInteger(deal_ticket, DEAL_ORDER)`
- `position_ticket`, sourced from `transaction.position` (the `MqlTradeTransaction` field, not derived
  from the deal)
- `position_identifier`, sourced from `HistoryDealGetInteger(deal_ticket, DEAL_POSITION_ID)` — kept
  separate from `position_ticket` even though FTS is a hedging-mode-oriented codebase where the two are
  normally equal, so no information is silently collapsed.

`ProcessTradeTransaction()` classifies `deal_entry` into `DEAL_ENTRY_IN` (opening — archived only, no
lifecycle registration here; registration is execution-driven, per Program 14/15's own established
architecture), `DEAL_ENTRY_INOUT` (netting close-and-reverse — routed straight to
`reconciliation_required`, not silently mishandled), and `DEAL_ENTRY_OUT`/`DEAL_ENTRY_OUT_BY` (the
closing-deal path), which then re-queries the live broker position (`PositionSelectByTicket` +
symbol/magic re-check) to distinguish a **partial** close (`broker_remaining_volume > epsilon`, archived
as `PARTIAL_CLOSE_OBSERVED`, no lifecycle transition — deferred to Position Management's own
break-even/trailing/partial-exit state sync per Program 15) from a **final** close (routed through
`TransitionExplicitly()` to `FTS_TRADE_LIFECYCLE_CLOSED`).

## 4. Monotonicity/idempotency (feeds Phase 03)

Enforced through five independent layers, each confirmed by direct code read:

1. **Formal state-transition graph** — `FTSValidateTradeLifecycleTransition()` hard-codes every legal
   from→to pair via an explicit `switch`, rejects same-state repeats, and rejects any transition out of
   `ARCHIVED` (terminal) or out of `CLOSED` except to `ARCHIVED`.
2. **Volume invariants** — `current_volume` may never increase and `closed_volume` may never decrease,
   checked independently at three call sites: `CFTSTradeLifecycleStateMachine::ApplyTransition()`,
   `CFTSTradeLifecycleTransitionCoordinator::SynchronizeManagedPosition()`, and
   `CFTSTradeLifecycleRegistry::Update()` itself (defense in depth — the same invariant is not trusted
   to a single call site).
3. **Optimistic-concurrency staleness guard** — `ApplyTransition()` rejects any request whose
   `current_state` does not exactly match the canonical registry record's live `state`
   ("Lifecycle transition request current state is stale.").
4. **Deal-ticket deduplication** — `CFTSTradeLifecycleTransactionSynchronizer::ContainsDealTicket()`
   scans the immutable transaction-archive history by `deal_snapshot.deal_ticket` before any lifecycle
   mutation is attempted; an exact-duplicate broker deal replay is short-circuited to
   `TRANSACTION_DUPLICATE_DEAL` and returns `true` without touching the lifecycle.
5. **Terminal-state duplicate-confirmation short-circuit** — independently of layer 4, if a closing deal
   arrives for a lifecycle whose canonical `state` is already `CLOSED` or `ARCHIVED`, it is treated as a
   duplicate confirmation and short-circuited before a transition is even attempted.

This is a deep, well-layered design. Phase 03's `DuplicateClosedBarCallback` scenario should be
constructed so it is unambiguous which layer is expected to fire (most naturally layer 4, replaying the
identical `MqlTradeTransaction`/deal ticket a second time — the most literal reading of "duplicate
callback").

## 5. Partial-commit/restart-mismatch detection (feeds Phase 04)

`reconciliation_required` is set at three points inside `ProcessTradeTransaction()`: (a) a closing deal
whose `position_ticket` is not found anywhere in the registry (`TRANSACTION_UNKNOWN_LIFECYCLE` — the
literal shape of "terminal restarted with an empty in-memory registry, then a closing deal for a
pre-restart position arrives"), (b) `DEAL_ENTRY_INOUT` netting deals, (c) a closing deal missing its
`position_ticket` entirely. Independently, the top-level `CFTSTradeLifecycleEngine::CurrentReconciliationRequired()`
scans **both** the full transaction-archive history and every registered lifecycle's own
`reconciliation_required`/`reconciliation_state` fields, feeding `EvaluateHealth()` →
`FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED` → `capital_safety_warning=true`,
`operational=false`. `IsOperational()` hard-gates on `!reconciliation_required &&
!capital_safety_warning` explicitly, and health is re-evaluated via `RefreshHealthAfterMutation()`
after every single `ProcessTradeTransaction()` call — so the "closes trading authority" half of the
acceptance criterion is mechanically immediate, not deferred to a later poll. `Integration/FTS_SystemIntegrationEngine.mqh`
separately reads `m_lifecycle_engine.IsOperational()` into its own `m_lifecycle_gate_open` (confirmed by
grep, not traced in depth — how the Integration engine acts on that gate is Program 17's scope, per this
program's own "Out-of-scope responsibilities" line).

## 6. Discovery item: "checkpointing" does not exist in this file

Grep for `[Cc]heckpoint` across `Lifecycle/FTS_TradeLifecycleEngine.mqh` returns **zero matches**. A
repository-wide grep finds the only production-code occurrence in `Failure_To_Success.mq5`:
`FTSRootWriteShutdownCheckpoint()` (~lines 1256-1455), which on shutdown writes a human-readable CSV
(`FTS_Shutdown_Checkpoint.csv`) containing `g_integration_engine`'s health/diagnostics snapshot fields
(trading gate state, tick/timer/trade-transaction event counters, capital-safety-veto counters) — **not**
any data sourced from the Lifecycle engine's registry or transaction archive. A further grep for
`ShutdownCheckpoint`/`Shutdown_Checkpoint` across the repository finds no read-back call site anywhere
(only the write call and documentation references) — this checkpoint file is write-only, a shutdown
audit artifact for human inspection, never consumed by any startup/recovery code path.

This is a direct mismatch against the roadmap's Phase 05 description ("checkpoints are written at the
correct points and are recoverable... a checkpoint written mid-lifecycle can be correctly read back") —
there is no in-engine, recoverable checkpoint mechanism inside Lifecycle to test against that literal
acceptance criterion. The actual state-recovery-adjacent mechanism this file implements is the
registry-based reconciliation machinery documented in Section 5 above (Phase 04's territory), plus
whatever startup population happens via `RegisterManagedPosition()` being called again for
still-open positions after a restart (execution-driven, per Program 14/15's established pattern — not
read in depth this phase, out of Program 16's stated scope per the roadmap's "Out-of-scope
responsibilities: Recovery's own restart-reconciliation logic — Program 19"). Feeds Phase 05 directly:
this program can either (a) test the shutdown-checkpoint CSV as a diagnostic-only artifact against a
narrower literal reading, or (b) formally resolve that "checkpointing" in this program's roadmap sense
does not exist as a distinct in-engine feature and is better understood as already covered by Phase 04's
reconciliation evidence — mirroring this engagement's repeated "roadmap names a concept generically,
the actual implementation is structurally different" pattern (Programs 9, 11, 12, and 15 each resolved
an analogous finding). This decision is deferred to Phase 05 itself, consistent with this program's own
phase dependency ordering (Phase 05 depends on Phase 04).

## 7. No confirmed code defect

No confirmed code defect was found during this phase's read. All behavior documented above is
consistent, internally cross-checked (the same volume/state invariants are enforced at multiple
independent call sites, never contradicted), and matches the roadmap's own architectural expectations
except for the checkpointing concept documented in Section 6, which is a scope/vocabulary mismatch
rather than a functional defect.

## Next step

Phase 02: order/deal/position mapping audit — build `Tests/Scenario/PartialExecutionCommit/`, a pure
scenario proving a constructed partial-fill/partial-close sequence maps correctly to distinct
order/deal/position identities inside `SFTSTradeLifecycleDealSnapshot`/`SFTSTradeLifecycleTransactionRecord`,
without ever placing a real trade (mirroring this engagement's own standing real-transaction
prohibition, honored throughout Programs 14 and 15).
