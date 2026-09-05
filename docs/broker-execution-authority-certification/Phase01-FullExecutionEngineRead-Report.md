# Program 14, Phase 01 — Full Execution Engine Read and Structural Inventory

**Status: COMPLETE (2026-07-25). No confirmed defect; four discovery items recorded for
carry-forward into Phase 02/Discovery Item D4 and Phase 03's contract design.**

## Objective

Per `PGM-14-broker-execution-authority.md`: "Read all 14,465 lines; inventory existing
broker-constraint validation," accepted against "Inventory covers every broker-constraint check
already present."

## 1. File size and structural inventory

`Execution/FTS_TradeExecutionEngine.mqh` is **14,465 lines**, read in full across 8 sequential reads
with zero gaps. **19 classes, 17 structs, 10 enums.**

| # | Class | Responsibility |
|---|---|---|
| 1 | `CFTSBrokerExecutionConstraintsProvider` | Captures live broker state (`SymbolInfoDouble/Integer`, `TerminalInfoInteger`, `AccountInfoInteger`) |
| 2 | `CFTSExecutionIntentAdapter` | Builds `SFTSExecutionIntent` from `SFTSEntryCandidate` + `SFTSRiskEngineDecision`; identity + risk-authorization validation |
| 3 | `CFTSExecutionFillResolver` | Resolves FOK/IOC/RETURN fill policy |
| 4 | `CFTSBrokerExecutionValidator` | Validates permissions/submission-type/volume/entry-geometry/protective(SL-TP)-geometry |
| 5 | `CFTSTradeRequestBuilder` | Builds normalized `MqlTradeRequest` |
| 6 | `CFTSExecutionOrderChecker` | Wraps `OrderCheck()` — **first of 2 real broker-call sites** |
| 7 | `CFTSExecutionRetryController` | Retry authorization (transient-failure classification, policy matrix, timeout/attempt-limit bounding) |
| 8 | `CFTSExecutionResultInterpreter` | Interprets final `MqlTradeResult` into `SFTSExecutionResult` |
| 9 | `CFTSTradeExecutor` | Bounded retry loop: refresh constraints → refresh tick → revalidate → resolve fill → rebuild request → `OrderCheck` → `OrderSend` → interpret — **second of 2 real broker-call sites** |
| 10 | `CFTSExecutionDuplicateGuard` | Duplicate-submission prevention |
| 11 | `CFTSExecutionHistory` | Persistent in-memory execution record store (max 2,000) |
| 12 | `CFTSExecutionStatisticsEngine` | Cumulative statistics aggregation |
| 13 | `CFTSTradeExecutionEngine` | Top-level coordinator (`Configure`/`Initialize`/`Start`/`ExecuteAuthorizedIntent`/`Stop`/`Shutdown`) |
| 14 | `CFTSExecutionEventJournal` | Lifecycle event journal (max 4,000) |
| 15 | `CFTSExecutionTransactionSynchronizer` | Processes `OnTradeTransaction`, reconciles by magic number + symbol (max 4,000) |
| 16 | `CFTSExecutionRecoveryScanner` | Restart-recovery scan (`PositionsTotal`/`OrdersTotal` filtered by symbol+magic) |
| 17 | `CFTSTradeExecutionQueryFacade` | Read-only query facade |
| 18 | `CFTSTradeExecutionDiagnosticsFacade` | Full diagnostics snapshot |
| 19 | `CFTSExecutionLifecycleCoordinator` | Part 7 top-level coordinator wrapping 14-16 + facades |

## 2. The two real `OrderCheck()`/`OrderSend()` call sites — confirmed exclusive to this file

Grep-confirmed and read directly:
1. `CFTSExecutionOrderChecker::Check()` (~line 6440): `OrderCheck(request_record.request, broker_check)`.
2. `CFTSTradeExecutor::Execute()` (~line 8484): `OrderSend(request_record.request, broker_result)`,
   inside a bounded `while(true)` retry loop with explicit timeout and attempt-limit exits.

Both are Execution's own legitimate authority — this file is genuinely the intended sole broker-call
surface. Program 14's own Finding 1 concerns `Position/FTS_PositionManagementEngine.mqh`'s independent
calls, not anything found here.

## 3. The sixth confirmed "immutable bound request" pattern instance

`SFTSExecutionAuthorization` (`binding_token`/`ownership_cycle_id`/`approved_plan_id`/
`execution_request_id`/`intent_id`/`candidate_id`/`risk_decision_id`/`binding_time`/
`approved_plan_fingerprint`, `bound`/`consumed`/`rolled_back`/`valid` flags,
`ValidateForIntent()` cross-checking identity and intent executability) is the **sixth** confirmed
instance of this codebase's "immutable bound request" pattern (after Risk, Entry, Confirmation,
MarketContext, and FairValueGap).

**The current, sole public entry point is `ExecuteAuthorizedIntent(SFTSExecutionIntent&,
SFTSExecutionAuthorization&, SFTSExecutionRecord&, string&)`.** `ExecuteCandidate()` — the older
direct-Candidate/RiskDecision route — is explicitly **retired**: it always returns `false` with a
message redirecting callers to `ExecuteAuthorizedIntent()`. This confirms Execution itself already
migrated away from a legacy mutable-input route to an authorization-bound contract in prior work; the
new contract Phase 03 designs for Position must follow this same established shape.

## 4. Broker-constraint validation completeness — the program's own named checklist

| Named responsibility | Where implemented |
|---|---|
| Symbol permissions | `ValidatePermissions()`: `terminal_connected`, `terminal_trade_allowed`, `account_trade_allowed`, `expert_trade_allowed`, `trade_mode` (DISABLED/CLOSEONLY/SHORTONLY/LONGONLY) |
| Market state | Same (`trade_mode` checks) |
| Spread | **Not found** — see Discovery Item below |
| Slippage | `maximum_deviation_points` config → `request.deviation` |
| Stop/freeze level | `stops_level_points` enforced in `ValidateEntryGeometry()`/`ValidateProtectiveGeometry()`; `freeze_level_points` **captured but never validated** — see Discovery Item below |
| Volume/price normalization | `ValidateVolume()` + `FTSExecutionNormalizeVolumeDown`/`FTSExecutionNormalizePrice`, `FTSExecutionIsVolumeAligned`/`FTSExecutionIsPriceAligned` |
| Fill policy | `CFTSExecutionFillResolver` (FOK→IOC→RETURN preference under AUTO; explicit override otherwise) |
| Retry policy | `CFTSExecutionRetryController` (NONE/BUSY/CONNECTION/REQUOTE/TRANSIENT categories, transient-reason classification, timeout/attempt-limit bounding) |
| Duplicate-request prevention | `CFTSExecutionDuplicateGuard` — rejects if `risk_decision_id` already in history, or if `candidate_id` already produced a successful execution |
| Magic number/comment ownership | `config.magic_number`; `FTSExecutionBuildComment()` embeds `candidate_id`+`risk_decision_id` (truncated to 31 chars); `CFTSExecutionTransactionSynchronizer` matches incoming `OnTradeTransaction` by magic number |
| Transaction-result reconciliation | `CFTSExecutionTransactionSynchronizer` (per-transaction reconciliation) + `CFTSExecutionRecoveryScanner` (restart-time `PositionsTotal`/`OrdersTotal` scan filtered by symbol+magic) |

## 5. Discovery items recorded for carry-forward

1. **`freeze_level_points` is captured in `SFTSBrokerExecutionConstraints` but never validated
   against anywhere** in `ValidateEntryGeometry()`/`ValidateProtectiveGeometry()` (only
   `stops_level_points` is checked). Freeze level governs whether an *existing* order/position can be
   modified within N points of current price — directly relevant to Phase 03's contract design for
   Position's break-even/trailing/partial-close/TP-ladder actions, all of which are order/position
   *modifications*. Not classified as a defect for Execution's own current scope (which only opens new
   positions), but must be addressed when the new modification contract is designed.
2. **No explicit spread-limit validation found** anywhere in the file. May be an intentional
   scope choice or a genuine gap; flagged for Phase 03 to decide whether the new contract needs one.
3. **This file's current pipeline has no position/order *modification* capability at all** — no
   `OrderModify`-equivalent, no partial-close, no trailing-stop, no TP-ladder support anywhere in
   14,465 lines. This directly confirms Program 14's own premise: Position's four target action types
   currently have no home in Execution's existing API. Phase 03 must design this from scratch, not
   adapt an existing partial mechanism.
4. **Part 7's reconciliation/recovery infrastructure (`CFTSExecutionLifecycleCoordinator` +
   `CFTSExecutionTransactionSynchronizer` + `CFTSExecutionRecoveryScanner`) already exists** for
   Entry-originated executions, keyed purely by symbol + magic number (not by execution *type*).
   Directly relevant to Phase 06 ("duplicate-submission verification... restart-mid-action scenario")
   — Position's migration should reuse this same infrastructure rather than building a parallel one,
   since it is already generic across any broker transaction matching this engine's magic number.

## 6. Conclusion

**No confirmed defect.** Full 14,465-line read complete; all 19 classes and 17 structs inventoried;
every named broker-constraint responsibility traced to its exact implementation, with one real gap
(`freeze_level_points`) and one possible gap (spread) identified for Phase 03's design to address. The
two legitimate `OrderCheck()`/`OrderSend()` call sites are confirmed exclusive to this file, and the
existing `SFTSExecutionAuthorization` "immutable bound request" pattern is the shape Phase 03's new
Position contract must follow.

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-14-broker-execution-authority.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` to be updated.

## Next step

Phase 02 (full Position deep audit — Discovery Item D4): read all 23,601 lines of
`Position/FTS_PositionManagementEngine.mqh` and produce a complete risk inventory of every
broker-authority, ownership, lifecycle, and execution-boundary concern.
