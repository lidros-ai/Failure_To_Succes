# Program 15, Phase 01 — Full Remaining-Logic Read and Structural Inventory

**Status: COMPLETE (2026-08-01). Full 19,051-line genuine read of
`Position/FTS_PositionManagementEngine.mqh` complete (post-Program-14 migration size; the file was
23,601 lines before Program 14 removed its direct broker-call pipeline). 18 classes, 22 structs,
15 enums inventoried. No confirmed defect. Two discovery items recorded for Phase 02 and Phase 05.**

## Objective

Read the entire remaining-logic file in full — the decision logic Program 14 explicitly left
untouched (break-even, trailing, partial-close/TP-ladder, transaction synchronization,
reconciliation, and the top-level facade) — and produce a complete structural inventory, per
`PGM-15-position-management.md` Phase 01's own acceptance criterion: "Inventory covers every
decision path."

## 1. File-size note

The file is now 19,051 lines, not the 23,601 lines recorded when Program 15 was originally scoped.
The 4,684-line difference is exactly Program 14 Phase 05's deletion of Position's former direct
`OrderCheck()`/`OrderSend()` broker-execution pipeline (Parts 5-6) and its replacement with the
`SelectPendingAction()`/`CommitActionOutcome()` split. This is expected and consistent with Program
14's own certification record — confirmed directly via `grep -c 'OrderCheck(\|OrderSend('` returning
`0` for this file.

## 2. Structural inventory

**15 enums**: `ENUM_FTS_POSITION_ENGINE_STATE`, `ENUM_FTS_MANAGED_POSITION_STATE`,
`ENUM_FTS_POSITION_DIRECTION`, `ENUM_FTS_POSITION_ACTION_TYPE`, `ENUM_FTS_POSITION_ACTION_STATE`,
`ENUM_FTS_POSITION_REJECTION_REASON` (41 members), `ENUM_FTS_BREAK_EVEN_STATE`,
`ENUM_FTS_TRAILING_STATE`, `ENUM_FTS_PARTIAL_EXIT_STATE`, `ENUM_FTS_POSITION_RECOVERY_STATE`,
`ENUM_FTS_POSITION_EVENT_TYPE`, `ENUM_FTS_POSITION_CLOSE_REASON`, `ENUM_FTS_POSITION_RETRY_POLICY`,
`ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE`, `ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE`.

**22 structs**: `SFTSPositionPartialExitConfig`, `SFTSPositionManagementConfig`,
`SFTSPositionPartialExitRuntime`, `SFTSManagedPosition`, `SFTSPositionActionIntent`,
`SFTSPositionActionRejection`, `SFTSPositionActionRequest`, `SFTSPositionActionResult`,
`SFTSPositionActionRecord`, `SFTSPositionStatistics`, `SFTSPositionManagementSnapshot`,
`SFTSBrokerPositionSnapshot`, `SFTSPositionTransactionEvent`, `SFTSPositionTransactionStatistics`,
`SFTSPositionIdentifierMapRecord`, `SFTSPositionReconciliationItem`,
`SFTSPositionReconciliationReport`, `SFTSPositionReconciliationStatistics`,
`SFTSPositionRejectionStatistics`, `SFTSPositionLatencyStatistics`,
`SFTSPositionActionHistorySnapshot`, `SFTSPositionManagementCycleResult`.

**18 classes** (in file order): `CFTSBrokerPositionSnapshotProvider`,
`CFTSPositionRegistrationAdapter`, `CFTSManagedPositionRegistry`, `CFTSPositionBrokerSynchronizer`,
`CFTSPositionRegistryCoordinator`, `CFTSPositionStateMachine`, `CFTSBreakEvenEngine`,
`CFTSTrailingStopEngine`, `CFTSPartialExitEngine`, `CFTSPositionRuleEvaluationCoordinator`,
`CFTSPositionTradeTransactionSynchronizer`, `CFTSPositionIdentifierMap`,
`CFTSPositionReconciliationEngine`, `CFTSPositionActionRecordBuilder`, `CFTSPositionActionHistory`,
`CFTSPositionStatisticsAggregator`, `CFTSPositionActionArchiveCoordinator`,
`CFTSPositionManagementEngine` (top-level facade).

## 3. Decision-logic engines — what each one actually checks

- **`CFTSBreakEvenEngine::Evaluate()`**: the entire trigger condition is a single scalar comparison —
  `current_rr >= break_even_trigger_risk_reward` (config default `1.0`) — computed via
  `FTSPositionCurrentRiskReward()` (favorable price movement from entry, divided by the immutable
  initial risk distance). On trigger, the proposed stop is `initial_entry_price ± break_even_offset_points*point`
  (a fixed configured point offset, not a spread/commission-derived buffer). Guarded by
  `FTSPositionStopImprovesProtection()` (monotonic improvement only) and a not-already-applied check.
  **No other condition is checked** — no TP1-achieved flag, no structure-break confirmation, no
  spread/commission-derived buffer distinct from the static offset. See Section 5, Discovery Item 1.
- **`CFTSTrailingStopEngine::Evaluate()`**: activates at `current_rr >= trailing_activation_risk_reward`
  (default `1.5`); proposed stop is `current_price ∓ trailing_distance_points*point`; only moves if the
  improvement is `>= trailing_step_points` (default `50`) via `FTSPositionStopImprovementPoints()`;
  same monotonic-improvement guard as break-even.
- **`CFTSPartialExitEngine::Evaluate()`**: enforces **strict sequential ordering** across up to
  `FTS_MAX_POSITION_PARTIAL_EXITS` (3) configured levels — `ResolveEligibleIndex()` explicitly refuses
  to skip an earlier unmet enabled level (inline comment: "Sequential execution: do not skip an
  earlier enabled level"). Close volume = `initial_volume * close_percent / 100`, normalized down to
  the broker's volume step; if the remaining volume after close would fall below the broker minimum,
  the engine forces a full close on the final enabled level (if `allow_full_close`) rather than leaving
  an unbrokerable remainder.
- **`CFTSPositionRuleEvaluationCoordinator`**: thin pass-through wrapper exposing
  `EvaluateBreakEven()`/`EvaluateTrailing()`/`EvaluatePartialExit()`/`RefreshState()` over the three
  engines above plus `CFTSPositionStateMachine`. All three `Evaluate()` calls are pure/side-effect-free
  — no broker calls anywhere in this class family, consistent with Program 14's Phase 01 finding that
  Position's decision logic "contains zero broker-call content."

## 4. Selection precedence and the Program 14 select/commit split

`CFTSPositionManagementEngine::SelectPendingAction()` evaluates in a fixed, explicitly commented
order: **Precedence 1 — partial exit** (configured exposure reduction) → **Precedence 2 — break-even**
→ **Precedence 3 — trailing**. First engine to return an eligible intent wins; the loop does not
evaluate lower-precedence engines once a higher one succeeds. On success, the engine stashes pending
state (`m_pending_action_ticket`, `m_pending_action_intent`, `m_pending_position_before`, start
time/microseconds) and returns with `m_managing` still `true`; the caller (Integration's
`ManageAllPositionsViaExecution()`, per Program 14) drives the actual broker call through
`ExecuteAuthorizedPositionAction()` and returns the result via `CommitActionOutcome()`, which
translates Execution's own result record into Position's archival types and finally clears
`m_managing`.

## 5. Discovery items recorded for downstream phases

**Discovery Item 1 (feeds Phase 02 — break-even trigger audit).** `PGM-15-position-management.md`'s
own Responsibilities section states break-even "must require more than 'moved N points,' per the
repository audit brief — TP1 achieved, confirmed favorable structure break, minimum achieved R,
sufficient remaining distance, spread/commission allowance." The current implementation uses a single
risk-reward threshold (`current_rr >= break_even_trigger_risk_reward`), which is a scalar R-multiple
rather than a raw points count — arguably better than the literal "N points" the audit brief warns
against — but it is still exactly one condition, with no TP1/structure-break/remaining-distance/
spread-commission checks layered on top. Phase 02 must determine, against the project's own
institutional standard, whether a single well-chosen RR threshold satisfies the "more than moved N
points" requirement or whether this is an under-specified condition requiring remediation.

**Discovery Item 2 (feeds Phase 05 — management-during-lockout audit).** No code anywhere in this
file references any "trading authority closed," "new-entry disabled," or similar lockout flag —
`Start()`, `Stop()`, and `SelectPendingAction()` have zero dependency on Entry/Risk's own
authorization state. By construction, Position itself has no code path that would stop managing
already-open positions when new-entry authority closes; whether existing positions in fact continue
to be managed in that state depends entirely on whether Integration's own runtime coordinator keeps
calling `ManageAllPositionsViaExecution()` regardless of Entry/Risk's lockout state — a fact this file
alone cannot confirm. Phase 05 must trace Integration's `ProcessTick()` and surrounding lockout logic
directly.

**Discovery Item 3 (resilience note, not a defect).** `m_managing` is a single engine-wide lock (not
per-ticket) held from `SelectPendingAction()` until `CommitActionOutcome()` runs. If a process
restart occurs between these two calls, `m_managing` resets naturally via `Initialize()`, but there is
no in-process recovery path for an abandoned pending action within a single running instance — this
was already the subject of Program 14 Phase 07's own discovery item (an explicit real-position
`SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome` regression case), which
Program 15's own test plan should include per that program's certification report.

## 6. No confirmed defect

Phase 01 is a structural-inventory phase; no defect classification is made here. All three findings
above are carried forward as scoped questions for Phases 02 and 05 respectively.

## Next step

Phase 02: break-even trigger audit — resolve Discovery Item 1 against the project's own
institutional standard, and build a unit test proving a "moved N points but no other condition met"
scenario does not trigger break-even (or documenting why the current RR-threshold design already
satisfies the standard).
