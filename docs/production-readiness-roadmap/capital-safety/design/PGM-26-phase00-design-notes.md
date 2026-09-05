# PGM-26 Phase 00 — Design Reads & Per-Phase Design Notes

**Status:** COMPLETE · **Date:** 2026-08-24
**Method:** targeted full-context reads of every region this program will touch, anchored
against the 2026-08-24 audit. All line numbers below were re-verified in the current tree
during this phase (several had drifted from the audit snapshot; corrections recorded in §0).

---

## 0. Read inventory and audit corrections

Read in full or in design-relevant depth:

| Region | Anchors verified |
|---|---|
| `Core/FTS_DurablePersistenceFoundation.mqh` (463 ln, full) | SaveAndVerify read-after-write receipt (315–397); partial-commit store delegation (400–455); schema `270336` |
| `Core/FTS_PostExecutionRecoveryContract.mqh` (400 ln, full) | `CFTSDurablePartialCommitStore`: per-record CSV + index + completion archive + read-after-write verify + mandatory flush (156–398); record FSM validation (67–90); `HighestRecordId` identity restore (355–363) |
| `Risk/FTS_RiskManagementEngine.mqh` | Provider members (2822–2833); `ResetDailyBaseline` (2847–2860, peak untouched); `UpdatePeaks` ratchet-only (2865–2878); `Initialize` bootstrap-to-current + explicit SetPeakState expectation comment (2971–2983); day-rollover resets daily only (3114–3124); daily-loss math equity-vs-daily-start (3130–3141); drawdown math vs peaks (3143–3154); provider `SetDailyBaselines` ratchets peaks up from daily values (3304–3321); provider `SetPeakState` absolute override, initialized-gated (3329–3365); engine wrappers `SetDailyAccountBaselines`:11750 / `SetAccountPeakState`:11778 |
| `Portfolio/FTS_PortfolioEngine.mqh` | `SetAccountPeakState` documented for exactly this restore use (REM-P18-001 comment 15931–15937; body 15938–15956) delegating to `m_account_engine.SetPeakState` |
| `Execution/FTS_TradeExecutionEngine.mqh` | `CancelPendingOrder` full body (14563–14831); transaction synchronizer Process (16564–16689 region) |
| `Position/FTS_PositionManagementEngine.mqh` | `ApplySuccessfulActionMetadata` definition (**16564–16645 — lives in Position**, not Execution as the audit approximated); `CommitActionOutcome` full (17840–18362) incl. post-success `RefreshPositionFromBroker` (18140) |
| `Integration/FTS_SystemIntegrationEngine.mqh` | `LoadInitialRecoveryExpectedState` (16381); `CompleteStartupRecovery` (16681–16810+): expected-load → RecoverFromBroker(EA_INITIALIZATION) → single startup Portfolio refresh (16773) with stage validation (16806+) |

**Corrections to the findings register (accuracy fixes, severity unchanged):**

1. **F-009 (cancel robustness)** — the audit overstated the gap. `CancelPendingOrder`
   *does* perform bounded in-call retries via `m_retry_controller.Evaluate` with
   `Sleep(delay)` between attempts and per-attempt race re-checks (14718–14830).
   The true gap is **post-exhaustion escalation**: on final failure it returns `false`
   with an error string only (14808–14825); no reconciliation flag is raised and the
   caller (Integration `RefreshStandingCandidates`) treats failure as non-fatal, leaving
   a resting broker order while the local candidate expires. Phase 06 is redesigned
   accordingly (§6).
2. **F-006 (partial-close commit semantics)** — materially de-risked. After any successful
   action, Position refreshes the managed position **from the broker**
   (`CommitActionOutcome` → `RefreshPositionFromBroker`, 18140–18188), so volumes never
   diverge from broker truth. The residual defect is narrower: `ApplySuccessfulActionMetadata`
   marks a partial-exit rung `FTS_PARTIAL_EXIT_COMPLETED` whenever the action was
   classified successful (16604–16614) — including DONE_PARTIAL closes where
   `executed_close_volume < requested_close_volume` — with no remainder policy. Both
   volumes ARE recorded per-rung (16617–16622). Phase 04 narrowed to rung-completion
   policy + invariants (§4).

No other audit claims changed. F-001/F-002/F-003/F-007 confirmed exactly as registered.

---

## 1. Phase 01 design — Capital-state durable persistence (F-001)

**New file:** `Core/FTS_CapitalStatePersistence.mqh` (schema `FTS_CAPITAL_STATE_V1`,
version int distinct from all existing schemas; registry of schema versions to be kept in
the design dir to prevent collision — next free value assigned at implementation time).

**Pattern:** reuse the proven `CFTSDurablePartialCommitStore` discipline (per-file write,
mandatory `flush_after_write` enforced by config Validate, read-after-write verification,
fingerprint tamper-check, validate-on-load reject-fail-closed) simplified to a
**single-record store** (one file `Failure_To_Success\Capital\FTS_CapitalState.csv`,
no index needed).

**Improvement over plan-persistence:** write via temp file + `FileMove` rename for
atomicity (the truncate-in-place weakness, F-010's mechanism, is not replicated here);
rename failure ⇒ keep previous file, report failure (fail-closed, no silent loss).

**Record fields:** `schema_version, record_fingerprint, account_login, currency,
trading_day_start, daily_start_balance, daily_start_equity, peak_balance, peak_equity,
day_key, updated_time, writer_revision`. Fingerprint = FNV-1a over the numeric identity
fields (same convention as existing fingerprints).

**Write triggers (throttled, never per-tick):**
- On peak ratchet advancement (detect by comparing pre/post values inside the two engine
  wrappers after a successful set/update — implemented as an explicit
  `PersistCapitalState()` call from Integration at the same commit points where gates are
  recomputed, plus timer-path sampling at configurable cadence, default 300 s);
- On trading-day rollover detection (after `ResetDailyBaseline`);
- During root shutdown checkpoint stage (before `Stop()`, alongside the existing
  checkpoint CSV write).

**Load/restore rules (fail-closed direction preserved):**

| Condition | Behavior |
|---|---|
| `MQLInfoInteger(MQL_TESTER)` true | Persistence fully bypassed (load skipped, saves suppressed). Tester accounts are per-run synthetic; leaking a prior run's peaks would corrupt limits. Same precedent as the Amendment-24 throttle bypasses. |
| No file / corrupt / fingerprint mismatch / schema mismatch | Log warning, rebootstrap-to-current (today's behavior). Counted statistic surfaced in health. |
| `account_login` mismatch | Discard silently-with-log (account switched); rebootstrap. |
| Persisted `trading_day_start` == today's resolved start | Full restore: `risk.SetDailyAccountBaselines(day,bal,eq)` then `risk.SetAccountPeakState(pb,pe)`; `portfolio.SetAccountPeakState(pb,pe)`. Order matters: baselines-first (its peak ratchet is superseded by the absolute peak call that follows). |
| Persisted day older than today | Restore **peaks only** (`SetAccountPeakState` ×2); daily baselines intentionally left to the provider's normal rollover bootstrap — restoring yesterday's daily-start into a new day would misstate today's daily-loss base. |

**Insertion point (Integration):** inside `CompleteStartupRecovery`, immediately AFTER the
startup Portfolio refresh stage-validation block passes (post-16810) and BEFORE
management-only evaluation / gate synchronization. Rationale: engines are initialized
(wrapper precondition), recovery has reconciled broker truth, and the Portfolio refresh has
already ratcheted its in-memory peaks — our absolute restore wins as the last writer
before any limit evaluation. Failure to restore when a valid file exists ⇒
`CloseRuntimeGates()` + startup failure (fail-closed).

**Tests:** unit — roundtrip, corrupt-file, wrong-login, wrong-schema, tester-bypass,
older-day peaks-only; scenario — restart mid-drawdown proves `drawdown_percent` identical
across restart; regression — certified first-trade window byte-identical (persistence is
write-side in live mode only; tester unaffected).

---

## 2. Phase 02 design — Execution send-outbox (F-002, F-005)

**New file:** `Core/FTS_ExecutionOutboxContract.mqh` — structurally a sibling of
`CFTSDurablePartialCommitStore`: per-record CSV (`Failure_To_Success\Outbox\FTS_ExecOutbox_<id>.csv`)
+ index + completion archive + read-after-write verify + mandatory flush. Record id
allocator restores from `HighestRecordId` (proven pattern).

**Record (`FTS_EXEC_OUTBOX_V1`):** `record_id, schema_version, outbox_fingerprint,
kind (ENTRY|POSITION_ACTION|CANCEL), approved_plan_id, execution_record_id_pre,
symbol, magic, action, order_type, requested_volume, price, sl, tp,
request_fingerprint (FNV over canonicalized request fields), created_time,
resolved_time, resolution (NONE|BROKER_ACCEPTED|BROKER_REJECTED|ORDER_GONE),
broker_retcode, order_ticket (when known), valid`.

**Write points — exactly three, each immediately before its OrderSend:**
executor entry send (9372 site), position-action send (12757 site), cancel send
(14754 site). Resolution written immediately after retcode classification in the same
call stack. A record left unresolved ⇒ the crash window.

**Startup orphan scan (new step in `CompleteStartupRecovery`, before
`LoadInitialRecoveryExpectedState`):** discover unresolved records, then classify:
- Live pending order matching request fingerprint/proxy (magic+symbol+type+price±epsilon):
  **adopt** → register as Recovery expected position/order context (this closes F-005:
  a pre-restart pending that later fills now has provenance, so no UNMANAGED_EXPOSURE veto).
- Deal/history evidence of acceptance within window: mark BROKER_ACCEPTED, archive.
- No trace: mark UNKNOWN ⇒ set `reconciliation_required` (existing halt path) with an
  explicit incident message. Never auto-retry the send (a re-send could duplicate an
  order that actually reached the broker).

**Tester:** outbox active in-memory only; disk writes suppressed under
`MQL_TESTER` (consistent with Phase 01; tester has no meaningful restart-mid-run semantics
for this purpose and per-send file IO would pollute hot paths).

**Tests:** unit FSM (write→resolve, discover, classify branches); scenario A/B from the
program file (kill-restart with unfilled pending; kill-restart after fill); injection test
forcing an unresolvable record ⇒ trading halted with named incident.

---

## 3. Phase 03 design — Margin-mode gate + controlled ratchet resolution (F-003, F-004)

**Margin-mode gate (Integration-owned composition concern):** during `Configure`
(or earliest Initialize stage), read `ACCOUNT_MARGIN_MODE`; policy table:
HEDGING ⇒ proceed; NETTING / unknown ⇒ fail startup with explicit operator-facing reason
("v1.0 supports hedging accounts only; netting reversals produce DEAL_ENTRY_INOUT events
this ledger cannot represent"). Also logged once at Start. Config override deliberately
NOT provided in v1.0 (an opt-in to unsupported behavior is a footgun).

**Resolution writer (Lifecycle):** archives stay immutable — resolution is an **append-only
sidecar journal** (`Failure_To_Success\Recovery\FTS_ReconciliationResolutions.csv`),
never a mutation of archived records. New Lifecycle API:
`ResolveArchivedReconciliation(source, evidence, operator_token, result, err)` requiring:
non-empty evidence string, operator token equal to a new const root token (not an input;
deliberate friction), and target record identity. `CurrentReconciliationRequired`
(17192) additionally loads the resolution journal (cached, invalidated on append) and
suppresses flags that have a matching resolution entry. Every resolution prints a
full-visibility log line. Default posture remains: nothing auto-resolves; INOUT-class
records are explicitly NOT auto-resolvable even manually (they indicate an unsupported
account mode — with Phase 03's gate they cannot occur on permitted accounts).

**Tests:** unit — mode table, refusal message; resolution journal roundtrip, suppression
logic, evidence requirements; scenario — simulated INOUT record halts trading, manual
resolution of a non-INOUT record restores, INOUT refuses resolution.

---

## 4. Phase 04 design — Partial-close remainder policy + churn mitigation (F-006, F-008)

**Rung completion policy — decision requested from operator, recommendation Option B:**
- **Option A (remainder re-arm):** DONE_PARTIAL leaves rung
  `FTS_PARTIAL_EXIT_PARTIALLY_COMPLETED` and `SelectPendingAction` may re-fire the rung
  for the remainder. More aggressive; changes ladder semantics and adds selection-order
  complexity.
- **Option B (recommended):** ladder semantics formally defined as *"each rung attempts a
  close of X% once"*; DONE_PARTIAL still completes the rung, but CommitActionOutcome gains
  an explicit under-close branch: when `executed_close_volume + 1e-12 < requested_close_volume`,
  the cycle result carries `under_close=true` + volumes, a dedicated statistic increments,
  and the summary line names it. No silent absorption; analytics-visible (feeds PGM-29).
- Either way: new invariant asserted in `CommitActionOutcome` — sum of executed close
  volumes across rungs ≤ original volume (+epsilon), violation ⇒ reconciliation_required.

**Exposure-veto churn (F-008):** in Position `ProcessTradeTransaction` volume-increase
detection, add a provenance-matched fast path: when the increasing deal's
`DEAL_POSITION_ID` matches a managed position AND magic/symbol match AND the deal arrives
within the same broker execution burst as a tracked action/pending-fill context
(config-gated `allow_provenanced_volume_growth`, default **true**; conservative fallback
preserves today's veto), classify as expected growth → update registry volume without
raising `m_safety_veto` (reconciliation flag still evaluated normally).

**Tests:** interpreter-driven unit tests for DONE_PARTIAL closes (under-close branch,
invariant), churn scenario (two rapid fills of one pending ⇒ no veto with fast path;
veto preserved when provenance missing).

---

## 5. Phase 05 design — Execution↔Approval interlocks (F-007)

Config-validation additions (fail at Configure):
- `run_order_check==false` rejected when `require_risk_approval==true`.
- `attach_stop_loss==false` rejected when the authorization carries an approved plan with
  non-zero SL (checked at intent-bind time in the ownership coordinator, which already
  embeds `CFTSExecutionPlanIntegrityValidator`).
Request-builder equality check: built request `sl`/`tp` must equal the approved plan's
SL/TP within normalization tolerance (points-derived epsilon used elsewhere for price
identity); deviation ⇒ integrity failure before OrderCheck (extends the existing 38-reason
integrity contract rather than adding a parallel validator).

**Tests:** validation reject-matrix unit tests; end-to-end mismatch abort test.

---

## 6. Phase 06 design — Cancel exhaustion escalation (F-009, corrected)

`CancelPendingOrder` keeps its internal RetryController loop unchanged. Changes:
- Result struct gains `retry_exhausted` + `escalation_required` (set when the loop exits
  via the no-retry branch with `order_was_pending==true` and the ticket was NOT appended
  to cancel history).
- Integration `RefreshStandingCandidates` on `escalation_required`: raise the Position
  engine's reconciliation flag via its public path (or Integration-level
  `MarkReconciliationRequired` equivalent), emit a counted, throttled warning naming the
  ticket, and KEEP the `m_active_pending_*` projection pinned (already the case) until the
  next timer `Reconcile()` observes the order gone/filled and clears state. Duplicate-order
  protection therefore rests on explicit flagged state, not on silence.

**Tests:** injection-forced retcode exhaustion ⇒ escalation observed, projection pinned,
Reconcile clears after manual removal; benign races unchanged (13/13-style suite re-run).

---

## 7. Consolidated test matrix

| Phase | Unit | Scenario/Integration | Regression guard |
|---|---|---|---|
| 01 | roundtrip/corrupt/login/day/tester | restart-mid-drawdown | certified-window trade byte-compare |
| 02 | outbox FSM | kill-restart unfilled / filled; UNKNOWN halt | first-trade path unchanged |
| 03 | mode table; resolution journal | INOUT halt + manual resolution | Lifecycle suites re-run |
| 04 | under-close branch; invariant | double-fill churn | ladder suites re-run |
| 05 | reject matrix | mismatch abort | execution suites re-run |
| 06 | exhaustion struct | forced-exhaustion drill | PendingOrderCancellation suite |

## 8. Operator decisions (2026-08-24 — all four resolved; Phase 01 unblocked)

1. **Rung under-close policy: Option B CONFIRMED** — complete-once semantics with explicit
   under-close telemetry; remainder is never automatically re-armed (duplicate/unexpected
   execution risk rejected by operator).
2. **Capital-state sampling cadence: 300 s CONFIRMED** as the default.
3. **Netting accounts: hard refusal CONFIRMED** — no override input in v1.0; safety
   boundary stays deterministic.
4. **Execution outbox: terminal-local CONFIRMED** — not FILE_COMMON, consistent with the
   isolation/recovery design of the other durable stores.

Implementation may proceed on Phases 01–02 with these as binding constraints.

## 9. Phase 01 implementation record (2026-08-24)

**Landed:** `Core/FTS_CapitalStatePersistence.mqh` (new); Integration wiring at five
points (include+member+Configure beside the partial-commit store; fail-closed restore in
`CompleteStartupRecovery` between recovery success and the startup Portfolio refresh;
300 s throttled sampling in facade `ProcessTimer`; forced persist in facade `Stop()` after
`CloseRuntimeGates()`). Unit test `Tests/Unit/CapitalState/FTS_Test_CapitalState_Phase01.mq5`
(17 assertions). Both EA copies compile 0 errors / 0 warnings; SHA256-identical.

**Deltas discovered during implementation (recorded for future phases):**
1. MQL5 `FileMove` takes FOUR parameters `(src, src_common, dst, mode)` — no separate
   destination-common flag (first compile failed on the 5-arg form).
2. `FolderCreate` is idempotent (returns false when the directory exists); the
   folder-existence probe was removed in favor of unconditional create + `ResetLastError()`.
3. Stop-persist failure is **non-fatal to shutdown** by explicit decision: worst case is a
   loss window bounded by the 300 s sampling cadence (degrades to pre-fix behavior, never
   an unsafe direction), while restore remains fail-closed at startup. Rationale recorded
   here because it deviates from "any persistence failure fails closed" — the asymmetry is
   intentional: restore protects against *acting without memory*; runtime saves are telemetry.
4. Restore clamps persisted peaks up to current balance/equity before applying, so a new
   high-water mark made while the EA was down is never regressed; the subsequent startup
   Portfolio refresh ratchets only upward on top of that.

**Pending operator runtime steps for Phase 01 CERTIFIED status:** run the unit script via
chart attach; execute the restart-mid-drawdown scenario; certified-window regression
trade-plan byte-compare.
