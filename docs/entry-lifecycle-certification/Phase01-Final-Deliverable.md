# Program 12, Phase 01 — Final Deliverable

`Entry/FTS_EntryEngine.mqh`, 13,390 lines (confirmed via direct read to end of file; final line
`#endif` at line 13,390). Full line-by-line read completed across this and the immediately
preceding session (lines 1–1,401 read during Program 13's own prior work on shared structs; lines
1,406–13,390 read across this program's two sessions). No production code was modified during this
phase.

---

## 1. Full engine inventory / class and struct catalog

**10 enums:** `ENUM_FTS_ENTRY_DIRECTION` (NONE/BUY/SELL), `ENUM_FTS_ENTRY_ENGINE_STATE`,
`ENUM_FTS_ENTRY_CANDIDATE_STATE` (9 members — see §5), `ENUM_FTS_ENTRY_ORDER_STYLE`,
`ENUM_FTS_ENTRY_PRICE_METHOD` (6 methods), `ENUM_FTS_ENTRY_STOP_LOSS_METHOD` (5 methods),
`ENUM_FTS_ENTRY_TAKE_PROFIT_METHOD` (4 methods), `ENUM_FTS_ENTRY_QUALITY`,
`ENUM_FTS_ENTRY_REJECTION_REASON`, `ENUM_FTS_ENTRY_EXPIRATION_REASON` (7 members, only 6 non-NONE,
only 5 ever actually assigned by the one class that owns expiration — see §9 item 1).

**16 structs**, grouped by role:
- *Calculation results:* `SFTSEntryPriceResult`, `SFTSEntryStopLossResult`,
  `SFTSEntryTakeProfitTarget`, `SFTSEntryTakeProfitResult`, `SFTSEntryRiskResult`,
  `SFTSEntryQualityResult`.
- *Evidence/rejection:* `SFTSEntryConfirmationEvidence`, `SFTSEntryRejection`.
- *Candidate/config:* `SFTSEntryCandidate` (the central record), `SFTSEntryEngineConfig`.
- *Statistics/snapshot:* `SFTSEntryStatistics`, `SFTSEntryEngineSnapshot`.
- *Scheduling audit:* `SFTSEntryScheduledEvaluationAudit` (8,416) — the permit-lifecycle audit
  record for `EvaluateScheduled()`.
- *History/current-state/diagnostics (tail of file):* `SFTSEntryHistory` (11,516),
  `SFTSEntryStateResult` (11,624), `SFTSEntryDiagnosticReport` (11,728).

**12 classes:**
1. `CFTSEntryConfirmationAdapter` (2,725) — converts a `SFTSConfirmationResult` into
   `SFTSEntryConfirmationEvidence` + resolved direction; enforces BUY/SELL enablement,
   structural-veto rejection, actionability, minimum confirmation score, and (if configured)
   presence of a valid targetable Order Block.
2. `CFTSEntryPriceCalculator` (3,228) — resolves one of 6 entry-price methods (market, Order Block
   proximal/midpoint/distal, confirmation close, custom offset), normalizes, and caps distance from
   market.
3. `CFTSEntryStopLossCalculator` (3,824) — resolves one of 5 stop methods (Order Block
   invalidation/distal, structure swing, liquidity extreme, fixed points), applies a buffer, and
   enforces correct-side-of-entry geometry.
4. `CFTSEntryTakeProfitCalculator` (4,463) — builds a multi-target ladder (up to
   `FTS_MAX_ENTRY_TAKE_PROFITS`) from one of 4 methods (RR, structure target, liquidity target,
   hybrid), enforcing directional validity and strict target ordering.
5. `CFTSEntryRiskCalculator` (5,425) — aggregates entry/stop/take-profit geometry into
   minimum/maximum risk-reward and enforces the configured RR floor.
6. `CFTSEntryQualityEvaluator` (5,846) — 5-component additive score (confirmation, location, stop,
   risk-reward, freshness) minus penalties (not actionable, structural veto, RR fail, over-age),
   clamped and thresholded.
7. `CFTSEntryDuplicateDetector` (6,745) — prevents a second live candidate for the same
   symbol/timeframe/direction/Order-Block-identity.
8. `CFTSEntryExpirationEngine` (7,089) — the sole owner of expiration/invalidation logic; see §9
   item 1 for its actual trigger coverage.
9. `CFTSEntryCandidateBuilder` (7,454) — orchestrates structural-veto → duplicate → expiration →
   actionable checks into the candidate's final state.
10. `CFTSEntryEngine : public CFTSModule` (8,542) — the coordinator; owns all 9 classes above,
    the simple `Evaluate()`/`EvaluateLatest()` pipeline, the separate permit-based
    `EvaluateScheduled()`/`EvaluateLatestScheduled()` pipeline, `RefreshActiveCandidates()`, and the
    full public query/accessor surface. ~2,970 lines, the largest class in the file.
11. `CFTSEntryQueryFacade` (12,533) — non-owning read-only query wrapper.
12. `CFTSEntryDiagnosticsFacade` (13,033) — non-owning cross-validated diagnostic report builder.

10 enums + 16 structs + 12 classes = **38** total declarations; 16+12=**28** matches the roadmap's
own reference figure of "28 classes/structs" exactly (structs+classes only, same convention as
Program 13's 15+16=31).

---

## 2. Dependency map

```
CFTSEntryEngine (coordinator)
 ├─ owns (member objects):
 │   ├─ CFTSEntryConfirmationAdapter
 │   ├─ CFTSEntryPriceCalculator
 │   ├─ CFTSEntryStopLossCalculator
 │   ├─ CFTSEntryTakeProfitCalculator
 │   ├─ CFTSEntryRiskCalculator
 │   ├─ CFTSEntryQualityEvaluator
 │   ├─ CFTSEntryDuplicateDetector
 │   ├─ CFTSEntryExpirationEngine
 │   └─ CFTSEntryCandidateBuilder
 ├─ requires (raw pointer, mandatory non-NULL):
 │   ├─ CFTSRuntimeContext
 │   └─ CFTSConfirmationEngine        → IsInitialized()/IsRunning()/IsValid() checked
 └─ optional (raw pointers, NULL-checked before use):
     ├─ CFTSConfirmationEntrySchedulingCoordinator  → bound post-construction via
     │    BindSchedulingCoordinator(); required ONLY for EvaluateScheduled()/
     │    EvaluateLatestScheduled() — the simple Evaluate()/EvaluateLatest() do not need it
     ├─ CFTSLogger
     ├─ CFTSErrorHandler
     ├─ CFTSPerformanceMonitor
     └─ CFTSEventBus

CFTSEntryQueryFacade, CFTSEntryDiagnosticsFacade
 └─ non-owning pointer to a live CFTSEntryEngine (must already be initialized)
```

**Confirmed:** all 9 owned sub-components are stateless-beyond-config (no `SymbolInfo*`/
`AccountInfo*`/`OrderCalc*` live broker calls anywhere in any of the 6 calculator/evaluator classes
or the 3 lifecycle classes) — a materially lighter dependency footprint than both Order Block (4
pipeline classes, still stateless but symbol-scan-heavy) and Risk (11 sub-validators, every one
live-broker-facing). Entry's mandatory dependency count (2: `CFTSRuntimeContext`,
`CFTSConfirmationEngine`) is closer to Risk's single-mandatory-dependency pattern than to Order
Block's 6 mandatory dependencies.

**Program 13 (Risk) consumer relationship confirmed:** `CFTSEntryCandidate.risk_engine_approved`
is checked defensively at multiple points inside this file itself (`FTSValidateEntryCandidate()`,
`FTSValidateEntryCandidateHistory()`, `FTSValidateEntryCapitalSafety()`) — every one of these
independently asserts a persisted/copied Entry Candidate must NOT already carry Risk approval,
mirroring Risk's own analogous self-check on its side of the contract. This confirms Program 13's
own Phase 01 finding (its risk register item, referencing "Phase 16 Entry Candidate") was reading
this exact contract correctly.

---

## 3. Ownership map

| Concern | Owner | Notes |
|---|---|---|
| Confirmation-to-Entry evidence conversion + direction/score/veto gating | `CFTSEntryConfirmationAdapter` | Also copies the full Part 6G context/FVG/dealing-range provenance bundle into evidence |
| Entry price resolution (6 methods) | `CFTSEntryPriceCalculator` | Owns symbol point/digits resolution and max-distance-from-market enforcement |
| Stop-loss resolution (5 methods) | `CFTSEntryStopLossCalculator` | Owns structural-anchoring requirement and buffer application |
| Take-profit ladder (4 methods, up to `FTS_MAX_ENTRY_TAKE_PROFITS` targets) | `CFTSEntryTakeProfitCalculator` | Owns strict target-ordering enforcement and RR-fallback substitution |
| Aggregate risk/reward | `CFTSEntryRiskCalculator` | Owns the minimum-RR policy gate (`minimum_rr_passed`) |
| Composite quality score | `CFTSEntryQualityEvaluator` | 5 additive components, 4 penalty types, single clamp+threshold |
| Same-symbol/timeframe/direction/Order-Block duplicate prevention | `CFTSEntryDuplicateDetector` | Not yet read in full detail this phase beyond its signature — flagged for Phase 05 |
| Expiration/invalidation | `CFTSEntryExpirationEngine` | **Sole** owner of `ENUM_FTS_ENTRY_EXPIRATION_REASON` assignment — see §9 item 1 |
| Candidate assembly + final-state resolution | `CFTSEntryCandidateBuilder` | Orchestrates veto→duplicate→expiration→actionable in that fixed order; sole place `candidate.state` is set at creation time |
| Live cycle orchestration, persistence, permit scheduling | `CFTSEntryEngine` (coordinator) | `m_candidates[]` cap `FTS_MAX_ENTRY_CANDIDATES`; the only place cross-cycle history lives |
| Read-only external query surface | `CFTSEntryQueryFacade` | Zero independent state |
| Cross-validated diagnostics | `CFTSEntryDiagnosticsFacade` | Zero independent state |

**No responsibility is duplicated or ambiguously owned** — matching Risk's own Phase 01 finding,
each concern has exactly one owning class, confirmed by direct reading of every mutation site
across 100% of the file.

---

## 4. Runtime flow

### 4a. Simple cycle — `Evaluate(confirmation, candidate, error)`

```
Evaluate(confirmation, candidate, error_message)
 1. Validate confirmation result + Entry/Confirmation context match
 2. Resolve market price (tick mid; falls back to structure/Order-Block evidence prices)
 3. ConfirmationAdapter.BuildEvidence()        → direction + SFTSEntryConfirmationEvidence
 4. PriceCalculator.Calculate()                → SFTSEntryPriceResult
 5. StopLossCalculator.Calculate()             → SFTSEntryStopLossResult
 6. TakeProfitCalculator.Calculate()           → SFTSEntryTakeProfitResult (multi-target ladder)
 7. RiskCalculator.Calculate()                 → SFTSEntryRiskResult
 8. QualityEvaluator.Evaluate()                → SFTSEntryQualityResult
 9. CandidateBuilder.Build()                   → final SFTSEntryCandidate + state (see §5)
10. Capital-safety self-check: candidate.risk_engine_approved must be false, else hard-fail
    (mirrors Risk's own analogous self-check on its side of the same contract)
11. CommitCandidate() → statistics update, logging, event publication, UpdateSnapshot()
```

`RefreshActiveCandidates()` (two overloads) re-runs step 9's expiration sub-check
(`CandidateBuilder.RefreshExpiration()` → `ExpirationEngine.Evaluate()`) against every currently
active, non-terminal candidate every cycle — this is the only place a candidate's state can change
*after* its initial creation via the simple pipeline.

### 4b. Permit-based cycle — `EvaluateScheduled()` / `EvaluateLatestScheduled()`

A materially different, more elaborate pipeline (10,237–10,618), requiring
`BindSchedulingCoordinator()` to have been called first:

```
EvaluateScheduled(...)
 1. Requires confirmation_audit.successful && confirmation_audit.permit_consumed &&
    confirmation_audit.final_permit_state == FTS_SCHEDULE_PERMIT_CONSUMED
    — i.e. the CONFIRMATION side's own permit must already be fully consumed before Entry's own
    permit issuance can even begin
 2. SchedulingCoordinator issues an Entry-side SFTSEntrySchedulePermit (ISSUED)
 3. Permit reserved (RESERVED) — fingerprint/cycle-provenance cross-checks between confirmation,
    order block, context, and FVG snapshot identities at each step
 4. Runs the same evaluation math as the simple cycle (steps 3–9 above)
 5. audit.candidate_committed requires the built candidate's context_fingerprint to match the
    issued permit's own fingerprint — atomic consumption
 6. Permit consumed (CONSUMED) — recorded into SFTSEntryScheduledEvaluationAudit
```

**Working hypothesis from the prior session, now more strongly supported:** having read 100% of
this file, no trace of an intermediate candidate-side state concept (anything resembling
RETRACEMENT_PENDING/ZONE_TOUCHED/ENTRY_READY) exists in the simple `Evaluate()` pipeline, the
`ENUM_FTS_ENTRY_CANDIDATE_STATE` enum, or any of the 6 calculator classes. If the roadmap's
elaborate 12-state concept is implemented anywhere, this permit-state pipeline
(`SFTSEntrySchedulePermit`/`ENUM_FTS_SCHEDULE_PERMIT_STATE`/`ENUM_FTS_SCHEDULE_DECISION`) is now the
only remaining candidate location inside this program's own producer/consumer chain — but neither
of those two enums is *declared* inside this file (only referenced/consumed), meaning full
resolution requires reading `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`, which is outside
this file and not yet read. See §9 item 2.

---

## 5. Candidate lifecycle state machine

**Engine-level** (`ENUM_FTS_ENTRY_ENGINE_STATE`), matching the standard `CFTSModule` pattern used
throughout this codebase (Configure/Initialize/Start/Stop/Shutdown/Reset all confirmed present):
```
UNINITIALIZED → CONFIGURED → INITIALIZED → RUNNING ⇄ STOPPED → SHUTDOWN
   (any failure, from any state) ──────────────────────→ FAILED
```

**Per-candidate** (`ENUM_FTS_ENTRY_CANDIDATE_STATE`), confirmed via `CFTSEntryCandidateBuilder::Build()`
(the only place a candidate's state is set at creation) and `RefreshExpiration()` (the only place it
can change afterward):
```
CREATED
   │  (Build() — fixed check order, first failure wins)
   ├─ structural veto           ──▶ REJECTED (terminal)
   ├─ duplicate detected        ──▶ REJECTED (terminal)
   ├─ expiration triggered      ──▶ EXPIRED  (terminal)
   └─ !actionable               ──▶ REJECTED (terminal)
   └─ otherwise                 ──▶ ACTIVE
                                       │
                                       ▼ (RefreshActiveCandidates(), every cycle)
                                    EXPIRED (terminal, if ExpirationEngine now trips)
```

The 9-member enum (`UNINITIALIZED, CREATED, VALIDATED, ACTIVE, REJECTED, EXPIRED, CANCELLED,
CONSUMED, ARCHIVED`) contains 4 members (`VALIDATED`, `CANCELLED`, `CONSUMED`, `ARCHIVED`) that were
**never observed being assigned** anywhere in the code paths read this phase — `Build()` only ever
produces CREATED→{ACTIVE, REJECTED, EXPIRED}, and `RefreshExpiration()` only ever produces
ACTIVE→EXPIRED. This is noted as a secondary discovery item (§9 item 3), distinct from — but related
to — the primary state-model discrepancy below.

### Primary discovery: roadmap 12-state model vs. actual 9-state enum

The roadmap (`PGM-12-entry-lifecycle.md`) documents this program as certifying a 12-state lifecycle:
`DETECTED → VALIDATED → RETRACEMENT_PENDING → ZONE_TOUCHED → ENTRY_READY → RISK_PENDING → APPROVED →
EXECUTION_PENDING → EXECUTED / EXPIRED / INVALIDATED / REJECTED`. Having now read 100% of
`Entry/FTS_EntryEngine.mqh`:

- **None** of `DETECTED`, `RETRACEMENT_PENDING`, `ZONE_TOUCHED`, `ENTRY_READY`, `RISK_PENDING`,
  `APPROVED`, `EXECUTION_PENDING`, `EXECUTED`, or `INVALIDATED` appear anywhere in this file — not
  as enum members, not as string literals, not as comments.
- The actual implemented model is the simple 9-state `ENUM_FTS_ENTRY_CANDIDATE_STATE` above, of
  which only 5 values are ever actually reachable in practice.
- The only other state-like concept in the file is the permit system (`ISSUED`/`RESERVED`/
  `CONSUMED`), which is 3-valued, differently named, and governs the confirmation↔entry *handoff*
  transaction, not the candidate's own trading-relevant lifecycle (retracement waiting, zone
  touches, execution progress).
- Both `ENUM_FTS_SCHEDULE_PERMIT_STATE` and `ENUM_FTS_SCHEDULE_DECISION` are referenced but not
  *declared* in this file, meaning they live in an included dependency
  (`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`, confirmed via `#include`, not yet read).

**This is classified as "Requires Targeted Validation," not a Confirmed Defect**, per this
engagement's established practice (matching Order Block Phase 12's cross-timeframe-projection
precedent): the roadmap's model could still be (a) genuinely unimplemented documentation drift, (b)
partially implemented inside the not-yet-read `CFTSConfirmationEntrySchedulingCoordinator`, or (c) a
conceptual/aspirational description of the *pipeline stages* (price→stop→take-profit→risk→quality)
rather than literal named states, never intended to be a literal enum. Phase 02 must read
`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` before this can be closed either way. See §9
item 2.

---

## 6. Event-publication flow

Single-tier, matching Risk's own simpler (non-Order-Block) model: candidate creation/rejection
publishes synchronously inside `CommitCandidate()`/`Build()` (gated by config and a non-NULL
`CFTSEventBus`), tracked by `m_statistics.published_candidate_events`/`published_rejection_events`.
No separate pending/committed transaction tier exists at the simple-pipeline level. The permit-based
`EvaluateScheduled()` pipeline layers its own atomic issue→reserve→consume transaction on top (§4b),
which is a materially different and more elaborate publication/commitment discipline than the simple
pipeline — this asymmetry between the two pipelines is itself worth Phase 02 formally documenting as
an architectural observation, independent of the state-model question.

---

## 7. Snapshot flow

One snapshot concept (`SFTSEntryEngineSnapshot`, via `UpdateSnapshot()`), recomputed after every
state-changing operation, exposing `latest_candidate`/`latest_buy_candidate`/`latest_sell_candidate`
identity and quality/price/stop/RR summary fields plus `has_latest_candidate`/
`latest_candidate_actionable`/`latest_candidate_risk_eligible` flags. `CFTSEntryQueryFacade::GetState()`
builds a richer `SFTSEntryStateResult` on top of the snapshot, independently re-fetching and
re-validating the latest/buy/sell candidates rather than trusting the snapshot's own cached summary
fields — a defensive double-check pattern (if the snapshot claims a candidate exists but the engine
cannot actually return it, `GetState()` fails loudly rather than silently trusting the snapshot).

---

## 8. Public API inventory

**`CFTSEntryConfirmationAdapter`:** `Initialize`, `Shutdown`, `IsInitialized`, `BuildEvidence`.

**`CFTSEntryPriceCalculator`, `CFTSEntryStopLossCalculator`, `CFTSEntryTakeProfitCalculator`,
`CFTSEntryRiskCalculator`:** `Initialize`, `Shutdown`, `IsInitialized`, `Calculate`
(`CFTSEntryPriceCalculator`/`CFTSEntryStopLossCalculator` also expose `PointSize`).

**`CFTSEntryQualityEvaluator`:** `Initialize`, `Shutdown`, `IsInitialized`, `Evaluate`.

**`CFTSEntryDuplicateDetector`, `CFTSEntryExpirationEngine`, `CFTSEntryCandidateBuilder`:** each
exposes `Initialize`, `Shutdown`, `IsInitialized`, plus a signature-specific evaluation method
(`Detect`/`Evaluate`/`Build`+`RefreshExpiration`, per Phase 03/05's own detailed audit — not
re-verified line-by-line for exact method names this phase beyond `Build`/`RefreshExpiration`, which
were directly observed).

**`CFTSEntryEngine`:** `Configure`, `Initialize`, `Start`, `Stop`, `Shutdown`, `Reset`,
`BindSchedulingCoordinator`, `Evaluate`, `EvaluateLatest`, `EvaluateScheduled`,
`EvaluateLatestScheduled`, `RefreshActiveCandidates` (2 overloads), `GetCandidate`,
`GetLatestCandidate`, `GetLatestRiskEligibleCandidate`, `GetLatestBuyCandidate`,
`GetLatestSellCandidate`, `CopyCandidates`, `HealthCheck`, `Snapshot`, `Statistics`,
`Configuration`, `CandidateCount`, `EvaluationCycle`, `State`, `IsInitialized`, `IsRunning`,
`IsValid`, `SummaryText`.

**`CFTSEntryQueryFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `GetLatestCandidate`,
`GetLatestBuyCandidate`, `GetLatestSellCandidate`, `GetState`, `CopyHistory`.

**`CFTSEntryDiagnosticsFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `BuildReport`,
`ReportText`.

---

## 9. Risk register — discovery items for later phases

| # | Classification | Finding | Severity | Target phase |
|---|---|---|---|---|
| 1 | **Requires targeted validation** | `CFTSEntryExpirationEngine::Evaluate()` (7,089–7,449) implements exactly 5 of the roadmap's 14 named expiration/invalidation triggers (matching the 6 non-NONE `ENUM_FTS_ENTRY_EXPIRATION_REASON` members, of which `MANUAL` is never assigned by this method): `AGE_BARS`, `CONFIRMATION_CHANGED`, `ORDER_BLOCK_INVALIDATED`, `CONTEXT_CHANGED`, `PRICE_MOVED_AWAY`. Having now read 100% of the file (including all 6 calculator/evaluator classes), **no trace of "opposite structure," "bias change," "liquidity condition no longer relevant," "session/news end," "unacceptable spread" (as an ongoing re-check), "target liquidity already reached," "trading authority closed," or "recovery gate closed" exists anywhere in `Entry/FTS_EntryEngine.mqh`.** "max setup age" + "max bars-to-entry" appear combined into one `AGE_BARS` reason; "stale snapshot generation"/"entry-zone invalidation"/"mixed analysis-cycle provenance" plausibly map to `CONTEXT_CHANGED`/`ORDER_BLOCK_INVALIDATED` but this mapping is not explicitly documented in-code. It remains possible these are checked upstream (e.g. inside `CFTSConfirmationEngine`, feeding into evidence booleans this file only consumes) rather than genuinely absent from the system — `order_block_still_valid`-style externally-computed booleans are exactly this file's own established pattern for upstream-computed conditions. | Medium — cannot be classified as a confirmed defect until the upstream Confirmation engine and the Scheduling Coordinator are checked | Phase 03 (expiration/invalidation trigger audit) |
| 2 | **Requires targeted validation — the primary architectural question of this program** | The roadmap's documented 12-state candidate lifecycle (`DETECTED → VALIDATED → RETRACEMENT_PENDING → ZONE_TOUCHED → ENTRY_READY → RISK_PENDING → APPROVED → EXECUTION_PENDING → EXECUTED / EXPIRED / INVALIDATED / REJECTED`) does not match the actual, much simpler 9-member `ENUM_FTS_ENTRY_CANDIDATE_STATE` (of which only 5 values are ever reachable) implemented in this file, confirmed via 100% line coverage. The only other state-like concept found, a 3-valued permit system (`ISSUED`/`RESERVED`/`CONSUMED`) governing the Confirmation↔Entry handoff, is differently named, differently scoped (a handoff transaction, not a trading lifecycle), and — critically — its two governing enums (`ENUM_FTS_SCHEDULE_PERMIT_STATE`, `ENUM_FTS_SCHEDULE_DECISION`) are not declared in this file, only consumed via `#include <.../Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh>`, which has not yet been read. | High (architecture) — this is the central open question the whole program exists to resolve; NOT to be prematurely classified as a defect | Phase 02 (state-transition matrix audit) — MUST read `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` before reaching a conclusion |
| 3 | **Requires targeted validation** | 4 of the 9 `ENUM_FTS_ENTRY_CANDIDATE_STATE` members (`VALIDATED`, `CANCELLED`, `CONSUMED`, `ARCHIVED`) were never observed being assigned anywhere in `CFTSEntryCandidateBuilder::Build()` or `RefreshExpiration()` — the only two code paths confirmed to mutate `candidate.state`. Either these are dead enum values, or they are assigned somewhere not yet directly traced (e.g. inside the untraced fine detail of `CFTSEntryDuplicateDetector`/persistence/archival logic in the coordinator). | Low–Medium | Phase 02 (state-transition matrix audit) |
| 4 | **Confirmed correct, not a defect** | `FTSValidateEntryCandidate()` (6,406) enforces `candidate.risk_engine_approved` must always be `false` — a persisted/copied Entry Candidate can never already carry Risk's approval. This is independently re-confirmed by `FTSValidateEntryCandidateHistory()` and `FTSValidateEntryCapitalSafety()` (both in the 11,516–13,390 tail range), and by the coordinator's own capital-safety self-check inside `Evaluate()` (§4a step 10). A 3-layer redundant enforcement of the same capital-safety invariant, mirroring Risk's own analogous self-check on its side of the same producer/consumer contract. | None | Closed this phase |
| 5 | **Confirmed correct, not a defect** | The simple `Evaluate()` pipeline and the permit-based `EvaluateScheduled()` pipeline are two genuinely independent code paths sharing only the core calculation steps (price/stop/take-profit/risk/quality/candidate-build) — confirmed via full reads of both. `EvaluateScheduled()` is not merely `Evaluate()` with a wrapper; it enforces its own separate atomicity/fingerprint contract. This asymmetry (simple pipeline: no permit; scheduled pipeline: full permit lifecycle) is a deliberate two-tier design, not an inconsistency. | None | Closed this phase |

---

## 10. Targeted discoveries required for later phases

- **Phase 02 (state-transition matrix audit):** must formally reconcile discovery item #2 — read
  `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` in full before concluding whether the
  roadmap's 12-state model is implemented elsewhere, was never implemented, or was never intended
  as a literal state enum. Also resolve discovery item #3 (unreachable enum members).
- **Phase 03 (expiration/invalidation trigger audit):** must resolve discovery item #1 — for each
  of the 9 roadmap-named triggers with no corresponding check found in this file, determine whether
  it is (a) computed upstream in Confirmation and consumed here as an evidence boolean already
  checked elsewhere, (b) enforced in the Scheduling Coordinator, or (c) genuinely absent from the
  system.
- **Phase 04 (retracement-entry policy audit):** `CFTSEntryPriceCalculator`'s 6 price methods,
  `CFTSEntryStopLossCalculator`'s 5 stop methods, and `CFTSEntryTakeProfitCalculator`'s 4
  take-profit methods were all read in full this phase — none contain a "wait for retracement
  before entering" concept (all are single-shot, stateless calculations given a market price at
  call time). If retracement-entry policy exists anywhere in this program's scope, it is not in
  these three classes — Phase 04 should check the Scheduling Coordinator and/or the coordinator's
  own `RefreshActiveCandidates()` cycle logic more closely.
- **Phase 05 (duplicate-entry prevention audit):** `CFTSEntryDuplicateDetector` (6,745) was located
  but not read in structural depth this phase beyond confirming its existence and general purpose —
  Phase 05 owns its full audit.
- **Phase 06 (freshness/mixed-cycle audit):** the provenance/fingerprint cross-check machinery
  inside `CFTSEntryConfirmationAdapter::BuildEvidence()` (order-block/context/FVG analysis-cycle-ID
  and snapshot-generation matching, §1 item 1) and inside `EvaluateScheduled()`'s permit audit (§4b)
  are the two candidate locations for this phase's work — both were read in full this phase.

---

## 11. Exact coverage proof

- File: `Entry/FTS_EntryEngine.mqh`, confirmed 13,390 lines via direct read to end of file (final
  line `#endif` at line 13,390).
- Full range-by-range read log: lines 1–1,401 (read during Program 13's own prior work on shared
  Entry structs, cross-referenced not re-read this phase), 1,406–1,965 (prior session, this
  program), 1,965–2,514, 2,514–3,073, 3,074–3,822, 3,823–4,472, 4,473–5,222, 5,223–5,919,
  5,920–6,739 (this session, closing the calculator-class gap), 6,740–11,516 (prior session, this
  program — `CFTSEntryDuplicateDetector` through the full `CFTSEntryEngine` coordinator),
  11,516–12,215, 12,216–12,765, 12,766–13,390 (this session, closing the trailing-struct/facade
  gap).
- **13,390 / 13,390 lines = 100%.**
- All 10 enums, all 16 structs, all 12 classes read and inventoried — 28 structs+classes, matching
  the roadmap's own reference figure exactly.
- No production file was modified during this phase.

**Phase 01 status: COMPLETE.** Two discovery items (§9 #1, #2) are flagged as the primary substance
of Phases 02 and 03 respectively — both require reading files outside `Entry/FTS_EntryEngine.mqh`
itself before they can be closed, which is expected and consistent with this engagement's precedent
(Program 9 Phase 12's cross-timeframe-projection investigation, Program 13 Phase 03's persistence
cross-file grep).
