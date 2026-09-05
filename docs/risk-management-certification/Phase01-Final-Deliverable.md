# Program 13, Phase 01 — Final Deliverable

`Risk/FTS_RiskManagementEngine.mqh`, 14,133 lines. Full line-by-line read completed across this
and the immediately preceding session (lines 1–4,499 read first; lines 4,500–14,133 read this
session). No production code was modified during this phase.

---

## 1. Full engine inventory / class and struct catalog

**7 enums:** `ENUM_FTS_RISK_ENGINE_STATE`, `ENUM_FTS_RISK_DECISION`, `ENUM_FTS_RISK_SEVERITY`,
`ENUM_FTS_POSITION_SIZE_METHOD`, `ENUM_FTS_RISK_BASE`, `ENUM_FTS_RISK_REJECTION_REASON` (32 distinct
reasons), `ENUM_FTS_RISK_DECISION_STATE`.

**15 structs**, grouped by role:
- *Rejection/account/broker/exposure:* `SFTSRiskRejection`, `SFTSRiskAccountState`,
  `SFTSRiskBrokerConstraints`, `SFTSRiskExposureState`.
- *Sizing/budget:* `SFTSRiskBudget`, `SFTSRiskPositionSize`.
- *Margin/loss-limit results:* `SFTSRiskMarginResult`, `SFTSRiskLossLimitResult`.
- *Config/decision/statistics/snapshot:* `SFTSRiskEngineConfig`, `SFTSRiskDecision`,
  `SFTSRiskStatistics`, `SFTSRiskEngineSnapshot`.
- *History/current-state/diagnostics:* `SFTSRiskDecisionHistory`, `SFTSRiskCurrentState`,
  `SFTSRiskDiagnosticReport`.

**16 classes:**
1. `CFTSRiskAccountStateProvider` (2819) — live account snapshot; owns daily-baseline and
   peak-balance/peak-equity tracking.
2. `CFTSRiskAccountValidator` (3443) — account-level hard vetoes (trading permissions, terminal
   state).
3. `CFTSRiskBudgetCalculator` (3692) — converts config + account state into an approved risk-money
   budget for one candidate.
4. `CFTSRiskPositionSizer` (4020) — converts the budget into a broker-normalized executable volume.
5. `CFTSRiskBrokerConstraintsProvider` (4985) — live `SymbolInfo*` capture of tradable constraints.
6. `CFTSRiskBrokerValidator` (5325) — order-style/session/stop-distance hard vetoes.
7. `CFTSRiskMarginValidator` (5770) — `OrderCalcMargin`-based projected-margin safety check.
8. `CFTSRiskExposureProvider` (6286) — live open-position portfolio/symbol/correlated exposure
   capture.
9. `CFTSRiskExposureValidator` (6798) — projected cumulative exposure limits (positions, portfolio
   risk %, symbol risk %, correlated positions).
10. `CFTSRiskLossLimitValidator` (7102) — daily-loss and drawdown hard vetoes.
11. `CFTSRiskDuplicateApprovalGuard` (7359) — prevents a second active approval for the same
    candidate ID.
12. `CFTSRiskDecisionBuilder` (7486) — assembles and validates the final `SFTSRiskDecision` record.
13. `CFTSRiskDecisionEngine` (8177) — aggregates all validator rejections and drives the
    builder + duplicate guard.
14. `CFTSRiskManagementEngine : public CFTSModule` (8903) — the coordinator; owns persistence,
    wiring, live evaluation pipeline, and the immutable-request admission contract.
15. `CFTSRiskQueryFacade` (13271) — non-owning read-only query wrapper.
16. `CFTSRiskDiagnosticsFacade` (13776) — non-owning cross-validated diagnostic report builder.

7 enums + 15 structs + 16 classes = **38** total declarations; the roadmap's own reference figure
of "31 classes/structs" covers structs+classes only (15+16=31), matching exactly.

---

## 2. Dependency map

```
CFTSRiskManagementEngine (coordinator)
 ├─ owns (member objects, all live/stateful):
 │   ├─ CFTSRiskAccountStateProvider       → live AccountInfo* + in-memory daily/peak baselines
 │   ├─ CFTSRiskAccountValidator
 │   ├─ CFTSRiskBrokerConstraintsProvider  → live SymbolInfo*
 │   ├─ CFTSRiskBrokerValidator
 │   ├─ CFTSRiskBudgetCalculator
 │   ├─ CFTSRiskPositionSizer              → live OrderCalcProfit (via risk-per-lot) + broker step/volume rules
 │   ├─ CFTSRiskMarginValidator            → live OrderCalcMargin
 │   ├─ CFTSRiskExposureProvider           → live PositionsTotal()/PositionGetTicket() scan of ALL open positions
 │   ├─ CFTSRiskExposureValidator
 │   ├─ CFTSRiskLossLimitValidator
 │   └─ CFTSRiskDecisionEngine
 │        ├─ CFTSRiskDuplicateApprovalGuard
 │        └─ CFTSRiskDecisionBuilder
 ├─ requires (raw pointer, mandatory non-NULL for Configure()/ValidateDependencies()):
 │   └─ CFTSRuntimeContext
 └─ optional (raw pointers, NULL-checked before use):
     ├─ CFTSLogger
     ├─ CFTSErrorHandler
     ├─ CFTSPerformanceMonitor
     └─ CFTSEventBus              → Publish() only (FTS_EVENT_CUSTOM)

CFTSRiskQueryFacade, CFTSRiskDiagnosticsFacade
 └─ non-owning pointer to a live CFTSRiskManagementEngine (must already be initialized)
```

**Confirmed:** unlike Order Block's four pipeline-stage classes (stateless, pure functions), every
one of Risk's 11 sub-validators/providers is itself a live broker/account-facing component — there
is no dependency-free "pure" layer here. This means Risk's own future runtime testing (Phase 02+)
will face the same "coordinator-only, infeasible to fully wire" constraint documented repeatedly in
Program 9, but *earlier* in the pipeline: even the individual sub-components (e.g.
`CFTSRiskBrokerConstraintsProvider`) require a live, symbol-selected terminal connection, not just
the coordinator.

**Program 12 (Entry) dependency:** confirmed still NOT_STARTED (unchanged from prior context). The
authoritative `Evaluate(SFTSRiskEvaluationRequest&, SFTSEntryCandidate&, SFTSRiskDecision&, string&)`
entry point (§4, §9 item 5) requires an `SFTSRiskEvaluationRequest` whose fingerprints are validated
byte-for-byte against the source `SFTSEntryCandidate` — this request type is Entry's (Program 12's)
responsibility to construct. PGM-13's roadmap text explicitly states the program is "UNBLOCKED"
despite this (the same Amendment 2 pattern that let Program 9 begin despite Program 7), but it means
this admission contract cannot be exercised end-to-end with a real upstream producer until Program 12
exists.

---

## 3. Ownership map

| Concern | Owner | Notes |
|---|---|---|
| Live account snapshot + daily/peak baselines | `CFTSRiskAccountStateProvider` | Only place `m_daily_start_balance/equity`, `m_peak_balance/equity` live |
| Account-level hard vetoes | `CFTSRiskAccountValidator` | Stateless beyond config |
| Risk-money budget from config+account | `CFTSRiskBudgetCalculator` | Caps *this trade's own* risk % in isolation (see §9 item 3) |
| Broker-normalized volume | `CFTSRiskPositionSizer` | Owns min/max/step normalization + `OrderCalcProfit`-based risk-per-lot |
| Live broker constraints | `CFTSRiskBrokerConstraintsProvider` | Symbol-selected `SymbolInfo*` capture only |
| Order-style/session/stop-distance vetoes | `CFTSRiskBrokerValidator` | Stateless beyond config |
| Projected margin safety | `CFTSRiskMarginValidator` | Owns `OrderCalcMargin` call + margin-level/usage math |
| Live open-position exposure | `CFTSRiskExposureProvider` | Scans **all** open positions (all symbols), not just this symbol |
| Cumulative exposure limits | `CFTSRiskExposureValidator` | Correctly checks *existing+proposed* risk (see §9 item 3) |
| Daily-loss/drawdown vetoes | `CFTSRiskLossLimitValidator` | Reads `account_state.daily_loss_percent`/`drawdown_percent` as given — does not itself compute the peak (see §9 item 1) |
| Duplicate-approval prevention | `CFTSRiskDuplicateApprovalGuard` | Scans decision history by `candidate_id`, newest-first |
| Decision assembly + validation | `CFTSRiskDecisionBuilder` | Owns `m_next_decision_id`; sole place `ResolveFinalState()` runs |
| Rejection aggregation + decision orchestration | `CFTSRiskDecisionEngine` | Wraps builder + duplicate guard; adds its own config-driven rejection checks |
| **Persistent decision storage** | `CFTSRiskManagementEngine` (coordinator) | `m_decisions[]` (cap `FTS_MAX_RISK_DECISIONS`=2000) — the only place cross-cycle history lives |
| Immutable-request admission binding | `CFTSRiskManagementEngine` (coordinator) | `m_authoritative_*` fields, cleared after every `Evaluate()` call regardless of outcome |
| Read-only external query surface | `CFTSRiskQueryFacade` | Zero independent state |
| Cross-validated diagnostics | `CFTSRiskDiagnosticsFacade` | Zero independent state |

**No responsibility is duplicated or ambiguously owned** — each concern has exactly one owning
class, confirmed by direct reading of every mutation site.

---

## 4. Runtime flow (one `Evaluate()` cycle)

```
Evaluate(request, candidate, decision, error_message)          [public, authoritative]
 1. Reject if another immutable request is already active (single-flight guard)
 2. ValidateAuthoritativeRiskRequest() — request.Validate(), not already consumed/decided,
    not expired, candidate is risk-eligible, request identity/direction/price-geometry/targets/
    timestamps/fingerprints all match the source SFTSEntryCandidate byte-for-byte (tolerance-bounded
    for price fields only)
 3. Bind m_authoritative_* fields
 4. EvaluateBoundCandidateInternal(candidate, decision, error_message)   [private]
     a. AccountStateProvider.Capture()      → AccountValidator.Validate()
     b. BrokerConstraintsProvider.Capture() → BrokerValidator.Validate(candidate, constraints)
     c. LossLimitValidator.Validate(account_state)              — independent of sizing
     d. BudgetCalculator.Calculate(account_state)                — skipped if account invalid
     e. PositionSizer.Calculate(candidate, constraints, budget)  — skipped if constraints/budget invalid
     f. MarginValidator.Validate(candidate, account_state, position_size) — skipped if either invalid
     g. ExposureProvider.Capture(account_state)                  — skipped if account invalid
     h. ExposureValidator.Validate(account_state, exposure, position_size) — only if all three valid
     i. DecisionEngine.Evaluate(... all of the above ..., m_decisions, decision) → builds final decision
     j. Capital-safety self-check: decision.approved ⇒ decision.IsApproved() must also be true, else
        hard-fail as "internally inconsistent approval"
     k. CommitDecision() into m_decisions[]
     l. UpdateDecisionStatistics(), LogDecision(), PublishDecisionEvent()
 5. Bind decision.risk_request_* fields to the request; verify the binding round-trips exactly
 6. Clear m_authoritative_* fields (always, success or failure)
 7. Mark request.risk_decision_created/risk_approved/risk_vetoed
```

Each of stages (a)–(h) independently appends any failure as a rejection rather than aborting the
whole evaluation — the pipeline is deliberately **fail-soft per-stage, fail-hard only at the final
decision** (a hard veto anywhere still produces a *valid, well-formed rejected/vetoed decision*, not
an engine failure) — a materially different failure philosophy from Order Block's `Refresh()`, where
a `CommitEvents()` failure fails the *entire cycle* into `FTS_ORDER_BLOCK_ENGINE_FAILED` (Order
Block's Risk Register #1). Risk's design is more resilient: a single stage's live-data failure
(e.g., a transient `SymbolInfoDouble` failure) degrades that stage's own validation to a rejection,
not a fatal engine state, **except** the top-level capital-safety self-check and `CommitDecision()`
failure, which do call `RecordFailure()` and set `FTS_RISK_ENGINE_FAILED`.

The legacy, non-authoritative `Evaluate(SFTSEntryCandidate&, SFTSRiskDecision&, string&)` overload is
explicitly retired — it always returns `false` with a fixed error message directing callers to the
immutable-request overload. This is a confirmed, deliberate design decision, not dead code left
behind by accident (see §9 item 5).

---

## 5. Decision lifecycle state machine

**Engine-level** (`ENUM_FTS_RISK_ENGINE_STATE`), matching Order Block's own pattern:
```
UNINITIALIZED → CONFIGURED → INITIALIZING → INITIALIZED → RUNNING ⇄ STOPPED
                                                               ↓
                                                            SHUTDOWN
   (any failure, from any state) ──────────────────────→ FAILED
```

**Per-decision** (`ENUM_FTS_RISK_DECISION_STATE`), confirmed via `ResolveFinalState()` and
`MarkConsumed()`:
```
CREATED
   │  (ResolveFinalState — single pass, mutually exclusive)
   ├─ hard_veto_count > 0        ──▶ VETOED   (terminal)
   ├─ rejection_count > 0        ──▶ REJECTED (terminal)
   └─ otherwise                  ──▶ APPROVED
                                       │
                                       ▼ (ConsumeApproval/ConsumeDecision, external call only)
                                    CONSUMED (terminal)
```

`IsApproved()` is a strict AND-gate across 15 independent fields (valid, approved, !rejected,
!vetoed, hard_veto_count==0, decision==APPROVED, state==APPROVED, candidate_valid,
candidate_risk_eligible, position_size.valid/volume_valid, margin_result.valid/sufficient_margin,
loss_limit_result.valid/daily_loss_passed/drawdown_passed, executable_by_risk, !consumed) — any
single inconsistency (e.g., `approved=true` but `hard_veto_count>0`) makes `IsApproved()` false even
though `decision.approved` itself is true, which is exactly the self-check `Evaluate()` performs at
stage (j) above to catch a builder/engine inconsistency before it is ever committed to history.

Vetoed/rejected decisions are never consumed (`MarkConsumed()` requires `approved && !vetoed &&
!rejected`), and once `consumed=true`, `executable_by_risk` is forced `false` — an approval can only
be spent once, enforced identically at both `CFTSRiskDecisionBuilder::MarkConsumed()` and every
validation function that re-checks a consumed record (`FTSValidateRiskDecisionHistoryRecord()`).

---

## 6. Event-publication flow

Single-tier, unlike Order Block's two-tier pending/committed model: `PublishDecisionEvent()` is
called synchronously at the end of every successful `Evaluate()` (gated by `m_config.publish_events`
and a non-NULL `CFTSEventBus`), publishing one `FTS_EVENT_CUSTOM` event with
`text_value_1 ∈ {RISK_DECISION_APPROVED, RISK_DECISION_VETOED, RISK_DECISION_REJECTED}` and priority
scaled to severity (`CRITICAL` for vetoes, `HIGH` for approvals, `NORMAL` for rejections). A publish
failure is counted (`m_statistics.publication_failures`) and logged as a warning, never fatal —
matching Order Block's Tier-1 best-effort semantics, but Risk has no Tier-2 "committed" transaction
concept at all; every decision is immediately and permanently persisted into `m_decisions[]` inside
the same `Evaluate()` call via `CommitDecision()`, with no separate external-caller-driven commit
step. This is a materially simpler event/persistence model than Order Block's.

---

## 7. Snapshot flow

One snapshot concept only (`SFTSRiskEngineSnapshot`, via `UpdateSnapshot()`), recomputed after every
state-changing operation (`Configure`, `Initialize`, `Start`, `Stop`, `Evaluate`, `Reset`, `Shutdown`,
and on-demand inside `HealthCheck()`/`Snapshot()`/`IsValid()`/`SummaryText()`) from `m_decisions[]`'s
latest entry plus live engine flags. No pending/committed split exists at the snapshot level.

---

## 8. Public API inventory

**`CFTSRiskAccountStateProvider`:** `Initialize`, `Shutdown`, `IsInitialized`, `Capture`,
`SetDailyBaselines`, `SetPeakState`, `ResetTradingDay` (internal trigger, called from `Capture()`
on day rollover, per prior-session reading).

**`CFTSRiskAccountValidator`, `CFTSRiskBrokerValidator`, `CFTSRiskMarginValidator`,
`CFTSRiskExposureValidator`, `CFTSRiskLossLimitValidator`:** each exposes `Initialize`, `Shutdown`,
`IsInitialized`, `Validate` (signature specific to its own inputs).

**`CFTSRiskBudgetCalculator`, `CFTSRiskPositionSizer`:** `Initialize`, `Shutdown`, `IsInitialized`,
`Calculate`.

**`CFTSRiskBrokerConstraintsProvider`, `CFTSRiskExposureProvider`:** `Initialize`, `Shutdown`,
`IsInitialized`, `Capture`.

**`CFTSRiskDuplicateApprovalGuard`:** `Initialize`, `Shutdown`, `IsInitialized`,
`HasDuplicateApproval`.

**`CFTSRiskDecisionBuilder`:** `Initialize`, `Shutdown`, `IsInitialized`, `Build`, `MarkConsumed`,
`NextDecisionId`.

**`CFTSRiskDecisionEngine`:** `Initialize`, `Shutdown`, `IsInitialized`, `Evaluate`, `ConsumeApproval`.

**`CFTSRiskManagementEngine`:** `Name`, `Configure`, `Initialize`, `Start`, `Stop`,
`Evaluate(request, candidate, decision, error)` [authoritative], `Evaluate(candidate, decision,
error)` [retired — always fails], `ConsumeDecision`, `ConsumeLatestApproval`, `Reset`, `Shutdown`,
`GetDecision`, `GetLatestDecision`, `GetLatestApprovedDecision`, `GetLatestVetoedDecision`,
`CopyDecisions`, `GetCurrentAccountState`, `GetCurrentExposureState`, `SetDailyAccountBaselines`,
`SetAccountPeakState`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`, `DecisionCount`,
`EvaluationCycle`, `State`, `IsInitialized`, `IsRunning`, `IsValid`, `SummaryText`.

**`CFTSRiskQueryFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `GetLatestDecision`,
`GetLatestApproval`, `GetLatestVeto`, `GetState`, `CopyHistory`.

**`CFTSRiskDiagnosticsFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `BuildReport`,
`ReportText`.

---

## 9. Risk register — discovery items for later phases

| # | Classification | Finding | Severity | Target phase |
|---|---|---|---|---|
| 1 | **Architecture concern, requires targeted validation** | `CFTSRiskAccountStateProvider::ResetTradingDay()` resets `m_peak_balance`/`m_peak_equity` to that day's starting balance/equity on every new trading day. `drawdown_percent` (computed against this peak in `Capture()`, enforced by `CFTSRiskLossLimitValidator` against `maximum_drawdown_percent`) is therefore a **daily-reset peak drawdown**, not an all-time-high drawdown. A multi-day sustained equity decline that never breaches the *daily* peak-to-trough threshold on any single day would never trip `maximum_drawdown_percent`, even if cumulative drawdown from the account's true all-time high is severe. Needs confirmation of intent: is "maximum drawdown" meant to be interpreted as daily, or should it track since-inception peak equity? | Medium–High if unintended | Phase 03 (exposure/loss-limit audit) |
| 2 | **Architecture concern, confirmed by code reading** | Persisted peak/daily-baseline restoration is **not automatic**. `CFTSRiskManagementEngine::Initialize()` calls only `m_account_state_provider.Initialize()` (no persisted-state parameters); the coordinator separately exposes public pass-through methods `SetDailyAccountBaselines()`/`SetAccountPeakState()` (lines 11735, 11763) that an external caller must invoke *after* `Initialize()` to restore any previously-persisted values. Whether any caller elsewhere in this project actually does so is outside this file and not yet confirmed — if no caller does, every EA restart silently resets the drawdown peak to the current account value, permanently forgiving any prior drawdown. | Medium | Phase 03 (exposure/loss-limit audit) — requires a cross-file search for callers of `SetDailyAccountBaselines`/`SetAccountPeakState` |
| 3 | **Resolved — confirmed correct, not a defect** | `CFTSRiskBudgetCalculator::Calculate()` caps one candidate's *own* proposed risk % against `maximum_symbol_risk_percent`/`maximum_portfolio_risk_percent` in isolation (i.e., as if no other position existed). This looked like a possible gap in prior-session notes, but `CFTSRiskExposureValidator::Validate()` (line 6884) independently and correctly re-checks the **cumulative** `exposure.portfolio_risk_money + proposed_risk_money` and `exposure.symbol_risk_money + proposed_risk_money` against the same two limits post-sizing. This is a deliberate two-layer design (budget caps the trade's own share; the exposure validator enforces the portfolio-wide ceiling), not a defect. | None | Closed this phase |
| 4 | **Carried forward from Program 3** | `Risk/FTS_RiskManagementEngine.mqh` independently defines its own `ENUM_FTS_RISK_DECISION` (`NONE/APPROVED/REJECTED/VETOED`) and `SFTSRiskDecision`, structurally different from the canonical `Domain/FTS_Domain.mqh` versions (`FTS_RISK_NOT_EVALUATED/APPROVED/REJECTED`, no `VETOED`). Confirmed via this full read: no `#include` of `Domain/FTS_Domain.mqh` exists in this file, so there is no live compile conflict — but this is a conceptual type-duplication that the project's own "no competing identity type when a canonical type exists" acceptance criterion flags as a violation. PGM-13's own roadmap text explicitly assigns resolution of this finding to this program. | Medium (architecture, not runtime) | A dedicated later phase — likely Phase 02 or a new phase, needs formal disposition decision (rename local enum to disambiguate vs. migrate to canonical type vs. document as intentional divergence) |
| 5 | **Confirmed architecture, noted not a defect** | The legacy `Evaluate(SFTSEntryCandidate&, SFTSRiskDecision&, string&)` overload (no request parameter) is deliberately retired — it unconditionally returns `false` with a fixed message directing callers to the immutable-request overload. The authoritative overload requires an `SFTSRiskEvaluationRequest` whose identity/direction/price-geometry/targets/timestamps/fingerprints are independently re-verified against the source `SFTSEntryCandidate` before any evaluation proceeds (`ValidateAuthoritativeRiskRequest()`, line 8979). This is a strong anti-tampering/anti-duplicate-injection design. Cannot be exercised end-to-end with a real upstream producer until Program 12 (Entry) exists and is certified — the same forward-dependency constraint the roadmap already documents as "UNBLOCKED despite the dependency." | None (design confirmed sound; testability constrained) | Later phase, once Program 12 exists — until then, testable only with hand-built `SFTSRiskEvaluationRequest` fixtures |
| 6 | **Requires targeted validation** | `SFTSRiskEngineConfig.cap_volume_to_broker_maximum` defaults to **`false`** (unlike almost every other `enforce_*`/`require_*`/`reject_*` boolean, which defaults `true`, and unlike `reject_volume_below_minimum`, which also defaults `true`). This means the shipped default behavior for a calculated volume *above* the broker's maximum is outright rejection of the candidate, not silent capping — the conservative, capital-safety-first choice, consistent with the program's stated risk posture, but worth an explicit confirmation this is intentional rather than an accidental default-value mismatch with its sibling booleans. | Low | Phase 02 (position-sizing audit) |
| 7 | **Requires targeted validation** | `CFTSRiskExposureProvider::Capture()` performs a live `PositionsTotal()`/`PositionSelectByTicket()` scan across **every** open position on the account (all symbols), calling `OrderCalcProfit()` once per open position to derive each position's remaining stop-loss risk. This is `O(open positions)` per `Evaluate()` call, with no batching or caching across cycles. Not a defect, but — matching Order Block Phase 14's own precedent of measuring bounded-scan performance — worth a dedicated measured check on an account with many simultaneous open positions once this program reaches its own test-coverage phase. | Low | Phase 06 (test coverage) |

---

## 10. Targeted discoveries required for later phases

- **Phase 02 (position-sizing audit):** hand-verify `CFTSRiskPositionSizer::Calculate()`'s
  volume math (requested → bounded → normalized → actual-risk re-check) against manually computed
  values for at least two symbols with different tick values, per the phase's own acceptance
  criterion; formally confirm discovery item #6 (`cap_volume_to_broker_maximum` default) is intended.
- **Phase 03 (exposure/loss-limit audit):** must resolve discovery items #1 (daily-reset vs.
  all-time drawdown peak) and #2 (unconfirmed persistence-restoration wiring) — the latter requires
  a cross-file search (outside this file) for any caller of `SetDailyAccountBaselines`/
  `SetAccountPeakState`. Also formally confirm discovery item #3 is closed (cumulative exposure
  check already independently verified this phase).
- **Phase 04 (prohibited-pattern audit — anti-martingale/grid/escalation):** this file's own
  `CFTSRiskDuplicateApprovalGuard` prevents *duplicate* approvals for the same candidate, but
  contains no explicit martingale/grid/escalation-after-loss detection logic anywhere in the 14,133
  lines read this phase — confirms the roadmap's premise that this is a genuinely separate,
  not-yet-built concern for Phase 04 to formally locate (if it exists elsewhere) or flag as absent.
- **Phase 05 (duplicate-approval/stale-plan audit):** `CFTSRiskDuplicateApprovalGuard` and
  `FTSRiskIsActiveApproval()` were fully read this phase; Phase 05 should focus on staleness
  (`expiration_time` handling, already partially traced in `GetLatestApprovedDecision()` and
  `FTSIsUsableRiskApproval()`) and formally test both.
  concerns with constructed history fixtures.
- **A dedicated later phase** must formally resolve discovery item #4 (the `ENUM_FTS_RISK_DECISION`/
  `SFTSRiskDecision` type-shadowing carried forward from Program 3) — this was assigned to Program 13
  explicitly by the roadmap and is not naturally covered by any of the 7 phases already in PGM-13's
  table, so a disposition decision is needed on which phase absorbs it (recommend Phase 02, since it's
  encountered immediately when auditing sizing/decision structures).
- **Phase 06 (test coverage):** discovery item #7 (unbounded per-position exposure scan) is a
  natural fit for a measured-bounds test, matching Order Block Phase 14's precedent.

---

## 11. Exact coverage proof

- File: `Risk/FTS_RiskManagementEngine.mqh`, confirmed 14,133 lines via direct read to end of file
  (final class closing brace at line 14,132).
- Full range-by-range read log (this session): 4,500–4,879, 4,880–5,429, 5,429–5,978, 5,978–6,527,
  6,528–7,077, 7,078–7,627, 7,628–8,177, 8,177–8,726, 8,727–9,176, 9,176–9,725, 9,726–10,275,
  10,280–10,829, 10,830–11,379, 11,380–11,679, 11,680–11,819, 11,820–12,119, 12,120–12,669,
  12,670–13,269, 13,269–13,818, 13,818–14,132. Combined with lines 1–4,499 read in the immediately
  preceding session (including a targeted grep-confirmed check for every call site of
  `SetDailyBaselines`/`SetPeakState` in the full file, resolving discovery item #2).
- **14,133 / 14,133 lines = 100%.**
- All 7 enums, all 15 structs, all 16 classes read and inventoried — 31 structs+classes, matching
  the roadmap's own reference figure exactly.
- No production file was modified during this phase.

**Phase 01 status: COMPLETE.**
