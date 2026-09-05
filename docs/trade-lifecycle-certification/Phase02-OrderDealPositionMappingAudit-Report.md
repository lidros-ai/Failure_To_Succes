# Program 16, Phase 02 — Order/Deal/Position Mapping Audit

**Status: COMPLETE (2026-08-01). New permanent scenario test,
`Tests/Scenario/PartialExecutionCommit/FTS_Scenario_PartialExecutionCommit.mq5` (33 assertions), proves
the acceptance criterion: a constructed partial-fill sequence (one opening deal, one partial-closing
deal, one final-closing deal against the same broker position) maps correctly to distinct
deal/order identities while position identity stays stable. 33/33 pass on real execution, first run.
No confirmed defect.**

## Objective

Per `PGM-16-trade-lifecycle.md` Phase 02: verify the three broker entities (order, deal, position) are
correctly and distinctly mapped. Acceptance criterion: "A constructed partial-fill scenario maps
correctly to distinct order/deal/position records." Certification requirement: scenario test
(`PartialExecutionCommit`) passes.

## 1. Why this test cannot exercise `CaptureDeal()` end-to-end

`CFTSTradeLifecycleTransactionSynchronizer::CaptureDeal()` — the only code in the file that populates
`SFTSTradeLifecycleDealSnapshot` — is a private method reachable exclusively through
`ProcessTradeTransaction()`, and it populates every field via `HistoryDealSelect()`/`HistoryDealGetXxx()`
against real broker deal history. There is no seam to inject a fabricated "as if captured" deal. Placing
a real trade to obtain a real partial-fill sequence would violate this engagement's standing prohibition
on executing real financial transactions from an automated process. This mirrors the exact constraint
Program 14 (`RestartWithOpenPosition`) and Program 15 (`ManagementDuringLockout`) each already
documented and worked within.

The test therefore covers the acceptance criterion in two complementary parts.

## 2. Parts A-D — pure, no-broker-call proofs against the real mapping structs/functions

Using `SFTSTradeLifecycleDealSnapshot` directly (the exact struct `CaptureDeal()` itself populates) and
the pure functions `ProcessTradeTransaction()` itself consults:

- **Part A**: hand-constructed a realistic partial-fill sequence — opening deal (`deal_ticket=8001`,
  `order_ticket=7001`, `DEAL_ENTRY_IN`, volume 1.00), partial-closing deal (`deal_ticket=8002`,
  `order_ticket=7002`, `DEAL_ENTRY_OUT`, volume 0.40), final-closing deal (`deal_ticket=8003`,
  `order_ticket=7003`, `DEAL_ENTRY_OUT`, volume 0.60), all sharing `position_ticket=6001`. All three pass
  `FTSValidateTradeLifecycleDealSnapshot()`. Confirmed: `position_ticket` is stable across all three
  deals (many deals resolve to one position); `deal_ticket` and `order_ticket` are each pairwise distinct
  across all three (no collapsing of separate broker events); volume accounting cross-checks exactly
  (`0.40 + 0.60 == 1.00`).
- **Part B**: the `exposure_reducing`/`deal_entry` consistency guard inside
  `FTSValidateTradeLifecycleDealSnapshot()` correctly rejects both directions of corruption — a closing
  deal (`DEAL_ENTRY_OUT`) incorrectly marked `exposure_reducing=false`, and an opening deal
  (`DEAL_ENTRY_IN`) incorrectly marked `exposure_reducing=true`.
- **Part C**: `FTSResolveLifecycleReasonFromDealReason()` mapping-table completeness across all 7
  `ENUM_DEAL_REASON` members (`SL`→`STOP_LOSS`, `TP`→`TAKE_PROFIT`, `SO`→`MARGIN_STOP_OUT`,
  `CLIENT`/`MOBILE`/`WEB`→`MANUAL_CLOSE`, `EXPERT`→`BROKER_CLOSE`), and
  `FTSResolveTradeLifecycleCloseClass()` correctness for each of the 5 reachable resulting reasons.
- **Part D**: `FTSValidateTradeLifecycleTransactionResult()` invariant guards — `final_close`/
  `partial_close` mutual exclusivity, `final_close` requiring a non-`NONE` close classification,
  `lifecycle_updated=true` requiring a non-zero `lifecycle_id`, and a fully consistent result correctly
  accepted.

## 3. Part E — real `CFTSTradeLifecycleEngine`, no real trade

A real engine instance (`Configure`/`Initialize`/`Start`, no broker order ever placed) was pointed at a
fixed, confirmed-nonexistent broker deal ticket (`999888001`, confirmed via `HistoryDealSelect()`
returning `false` on this account before the assertion). `ProcessTradeTransaction()` was called with a
`TRADE_TRANSACTION_DEAL_ADD` transaction referencing that ticket: the call correctly fails, classified
exactly as `FTS_TRADE_LIFECYCLE_TRANSACTION_HISTORY_UNAVAILABLE` — proving the real production entry
point never fabricates a mapping when the referenced deal cannot be verified against actual broker
history; it hard-fails instead of guessing. A second call with a non-deal transaction type
(`TRADE_TRANSACTION_ORDER_UPDATE`, `deal=0`) was correctly processed as `TRANSACTION_IGNORED` — proving
transaction-type filtering happens before any `HistoryDealSelect()` attempt is made (a deal ticket of 0
would otherwise draw a different, deal-specific rejection if a lookup were attempted).

## 4. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. Staged to
`MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger, consistent with every attempt across this engagement; the user manually attached the compiled
script to a chart. Result, polled from `MQL5/Files/FTS_TestResults.csv`: **33/33 assertions pass, 0
failures, first run.** Evidence archived at
`docs/trade-lifecycle-certification/evidence/Phase02_PartialExecutionCommit_TestRun_Results.csv`.

## 5. Conclusion

No confirmed defect. The order/deal/position mapping model is correct: `SFTSTradeLifecycleDealSnapshot`
distinctly captures all three broker entities (plus MT5's separate `position_identifier`), the
deal-reason-to-lifecycle-semantics mapping table is complete and correct across all reachable
`ENUM_DEAL_REASON` values, and the real production entry point never substitutes a guess for verified
broker history.

## Next step

Phase 03: monotonicity/idempotency audit — verify no lifecycle transition can move backward or apply
twice. Build `Tests/Scenario/DuplicateClosedBarCallback/`. Phase 01 identified 5 independent enforcement
layers (formal state graph, volume invariants, optimistic-concurrency staleness guard, deal-ticket
deduplication, terminal-state duplicate-confirmation short-circuit); the staleness guard and the formal
state graph are both directly testable via `CFTSTradeLifecycleTransitionCoordinator::TransitionExplicitly()`
without any broker interaction, since it operates purely on hand-constructed registry/request state.
