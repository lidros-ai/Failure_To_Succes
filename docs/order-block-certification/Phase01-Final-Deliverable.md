# Program 9, Phase 01 — Final Deliverable

`OrderBlock/FTS_OrderBlockEngine.mqh`, 23,056 lines. Full line-by-line read completed —
see `coverage-ledger.md` for the exact range-by-range accounting and `phase01-inventory.md` for the
detailed per-class findings this document summarizes. No production code was modified during this phase.

---

## 1. Full engine inventory / class and struct catalog

**12 enums:** `ENUM_FTS_ORDER_BLOCK_DIRECTION`, `_SCOPE`, `_CLASS`, `_SOURCE_TYPE`, `_BOUNDARY_MODE`,
`_CONFIRMATION_MODE`, `_MITIGATION_MODE`, `_INVALIDATION_MODE`, `_STATE`, `_EVENT_TYPE`, `_STRENGTH`,
`_ENGINE_STATE`, plus `ENUM_FTS_ORDER_BLOCK_COMMIT_STATE` (13 total, one embedded mid-file).

**23 structs**, grouped by role:
- *Reference/composite:* `SFTSOrderBlockStructureReference`, `SFTSOrderBlockLiquidityReference`,
  `SFTSOrderBlockOrigin`, `SFTSOrderBlockDisplacement`, `SFTSOrderBlock` (the master composite),
  `SFTSOrderBlockEvent`.
- *Commit/snapshot:* `SFTSCommittedOrderBlockEvent`, `SFTSCommittedOrderBlockSnapshot`.
- *Config/statistics/snapshot:* `SFTSOrderBlockEngineConfig`, `SFTSOrderBlockStatistics`,
  `SFTSOrderBlockEngineSnapshot`.
- *Pipeline-stage results:* `SFTSOrderBlockCandidateDetectionResult`, `SFTSOrderBlockConfirmationDecision`,
  `SFTSOrderBlockConfirmationResult`, `SFTSOrderBlockLifecycleUpdate`, `SFTSOrderBlockLifecycleResult`,
  `SFTSOrderBlockScoreBreakdown`, `SFTSOrderBlockScoredBlock`, `SFTSOrderBlockScoringResult`.
- *History/diagnostics:* `SFTSOrderBlockHistory`, `SFTSOrderBlockEventHistory`,
  `SFTSOrderBlockStateResult`, `SFTSOrderBlockDiagnosticReport`.

**7 classes:**
1. `CFTSOrderBlockCandidateDetector` — candidate detection (origin/break selection, displacement, zone
   construction).
2. `CFTSOrderBlockConfirmationEngine` — structure/liquidity confirmation policy.
3. `CFTSOrderBlockLifecycleEngine` — historical bar-by-bar replay (touch/mitigation/invalidation/expiry).
4. `CFTSOrderBlockScoringEngine` — 10-component weighted quality scoring.
5. `CFTSOrderBlockEngine : public CFTSModule` — the coordinator; owns persistence, wiring, and commit.
6. `CFTSOrderBlockQueryFacade` — non-owning read-only query wrapper.
7. `CFTSOrderBlockDiagnosticsFacade` — non-owning cross-validated diagnostic report builder.

23 structs + 7 classes = **30**, matching the roadmap's own Phase 1 audit reference exactly.

---

## 2. Dependency map

```
CFTSOrderBlockEngine (coordinator)
 ├─ owns (member objects, stateless between calls):
 │   ├─ CFTSOrderBlockCandidateDetector   (no live engine dependency — pure function of bars/breaks/ATR)
 │   ├─ CFTSOrderBlockConfirmationEngine  (no live engine dependency — pure function of candidates/liquidity events)
 │   ├─ CFTSOrderBlockLifecycleEngine     (no live engine dependency — pure function of blocks/bars)
 │   └─ CFTSOrderBlockScoringEngine       (no live engine dependency — pure function of blocks/market price/trend)
 ├─ requires (raw pointers, ALL mandatory non-NULL for Configure()/ValidateDependencies()):
 │   ├─ CFTSRuntimeContext
 │   ├─ CFTSMarketDataEngine
 │   ├─ CFTSIndicatorEngine
 │   ├─ CFTSTimeframeEngine        → CopyBars()
 │   ├─ CFTSMarketStructureEngine  → CopyBreaks(), Trend()
 │   └─ CFTSLiquidityEngine        → CopyEvents(), CopyCommittedLiquidityEventsForTransaction()
 └─ optional (raw pointers, NULL-checked before use):
     ├─ CFTSLogger
     ├─ CFTSErrorHandler
     ├─ CFTSPerformanceMonitor
     └─ CFTSEventBus              → Publish(), PublishCommittedOrderBlockEvent()

CFTSOrderBlockQueryFacade, CFTSOrderBlockDiagnosticsFacade
 └─ non-owning pointer to a live CFTSOrderBlockEngine (must already be initialized)
```

**Confirmed:** unlike the 4 pipeline-stage classes (deliberately dependency-free, matching Program 7's own
engine-isolated testing philosophy), the full coordinator's dependency graph is heavy and absolute — 6
mandatory external engine pointers. This mirrors the exact constraint Program 5's own dedicated test file
already documented as infeasible to fully wire in this project's current state, and directly justifies
Program 7's earlier decision to test Order Block's displacement migration at the CandidateDetector level
rather than attempt full-coordinator runtime testing.

---

## 3. Ownership map

| Concern | Owner | Notes |
|---|---|---|
| Candidate detection (origin/break selection, displacement, zone geometry) | `CFTSOrderBlockCandidateDetector` | Stateless; own `m_next_candidate_id` only |
| Structure/liquidity confirmation policy | `CFTSOrderBlockConfirmationEngine` | Stateless; own `m_next_event_id` only |
| Historical lifecycle replay (touch/mitigation/invalidation/expiry) | `CFTSOrderBlockLifecycleEngine` | Stateless; own `m_next_event_id` only |
| Quality scoring | `CFTSOrderBlockScoringEngine` | Fully stateless |
| **Persistent block/event storage** | `CFTSOrderBlockEngine` (coordinator) | `m_persistent_blocks[]`/`m_persistent_events[]` — the *only* place cross-cycle state lives |
| Pending→committed event transaction | `CFTSOrderBlockEngine` (coordinator) | `m_pending_order_block_events[]`/`m_committed_order_block_events[]`/`m_committed_order_block_snapshot` |
| Closed-bar provenance binding | `CFTSOrderBlockEngine` (coordinator) | 7 `m_bound_*` fields, via `BindClosedBarCycle()` |
| ATR sourcing | `CFTSOrderBlockEngine` (coordinator) | Live `iATR` handle, `m_atr_period`/`m_atr_handle` |
| Read-only external query surface | `CFTSOrderBlockQueryFacade` | Zero independent state |
| Cross-validated diagnostics | `CFTSOrderBlockDiagnosticsFacade` | Zero independent state |

**No responsibility is duplicated or ambiguously owned** — each concern has exactly one owning class,
confirmed by direct reading of every mutation site.

---

## 4. Runtime flow (one `Refresh()` cycle)

```
Refresh()
 1. CopyBars()                                        [TimeframeEngine]
 2. CopyBreaks()                                       [MarketStructureEngine]  — 0 breaks: successful no-op return
 3. BuildATRValues()                                   — only if require_atr_confirmation
 4. CandidateDetector.Detect()                         — 0 candidates: successful no-op return
 5. CopyLiquidityEventsForConfirmation()                [LiquidityEngine]      — always attempted, any confirmation_mode
 6. CopyCommittedLiquidityEventsForConfirmation()       [LiquidityEngine]
 7. ConfirmationEngine.Confirm() (full overload)       — 0 accepted: successful no-op return
 8. AssignPersistentBlockIds() + RemapEventBlockId()
 9. ResolveMarketPrice()                               — live tick, 3-tier fallback
10. ScoringEngine.Score()  [INITIAL — transient, feeds step 11 only]
11. BuildLifecycleInput()                              — merge persistent + new, dedupe by (origin_time, break_time, direction)
12. LifecycleEngine.Process()                          — full historical replay since each block's activation_time
13. ScoringEngine.Score()  [FINAL — this is what gets persisted]
14. CommitBlocks()                                     — into m_persistent_blocks, preserving IDs on re-match
15. CommitEvents(confirmation_result.events)           — CAN FAIL THE WHOLE CYCLE, see Risk Register #1
16. CommitEvents(lifecycle_result.events)              — CAN FAIL THE WHOLE CYCLE, see Risk Register #1
17. RebuildLifecycleStatistics() + UpdateSnapshot()
```

Any step's failure calls `RecordFailure()`, which unconditionally sets the whole engine's
`m_state = FTS_ORDER_BLOCK_ENGINE_FAILED`.

---

## 5. Lifecycle state machine

**Engine-level** (`ENUM_FTS_ORDER_BLOCK_ENGINE_STATE`):
```
UNCONFIGURED → CONFIGURED → INITIALIZING → INITIALIZED → RUNNING ⇄ STOPPED
                                                              ↓
                                                           SHUTDOWN
   (any failure, from any state) ──────────────────────→ FAILED
```

**Per-block** (`ENUM_FTS_ORDER_BLOCK_STATE`), confirmed via direct reading of every transition site:
```
CANDIDATE
   │  (ConfirmationEngine.ConfirmCandidate — both sub-transitions happen in ONE call,
   │   no externally-observable window at CONFIRMED)
   ▼
CONFIRMED ──(same call)──▶ ACTIVE
                             │
              ┌──────────────┼───────────────┬─────────────────┐
              ▼              ▼               ▼                 ▼
      PARTIALLY_MITIGATED  (touch only,   INVALIDATED       EXPIRED
      (non-terminal,        stays ACTIVE)  (terminal)        (terminal)
       can still progress)                     │                 │
              │                                ▼                 ▼
              ▼                          ARCHIVED (optional, same-bar cascade,
      FULLY_MITIGATED (terminal)                  gated by config)
              │
              ▼
      ARCHIVED (optional, same-bar cascade, gated by !preserve_mitigated_blocks)
```

Priority order per bar, confirmed: **expiry checked before invalidation/mitigation on the same bar**;
mitigation percent is monotonically non-decreasing (a lower reading than already recorded is a no-op, so
a price retracement can never "un-mitigate" a block); a block already terminal on input is
short-circuited entirely (never re-processed, never re-emits events).

---

## 6. Event-publication flow

**Tier 1 — in-memory, per-`Refresh()`:** Confirmation emits `CONFIRMED`+`ACTIVATED`; Lifecycle emits
`TOUCHED`/`PARTIAL_MITIGATION`/`FULL_MITIGATION`/`INVALIDATED`/`EXPIRED`/`ARCHIVED`. Both event sets pass
through `CommitEvents()` → `QueuePendingOrderBlockEvent()` (fingerprinted, idempotent, provenance-gated —
see Risk Register #1) → best-effort `PublishOrderBlockEvent()` to the EventBus (`FTS_EVENT_CUSTOM`; a
publish failure is logged, not fatal).

**Tier 2 — immutable commit, cross-cycle, externally driven:** `CommitPendingOrderBlockEvents()` — NOT
called from `Refresh()` itself; takes `analysis_cycle_id`/`snapshot_generation`/`commit_time` as
parameters, implying an external (Integration-level, outside this file) caller drives the actual commit,
matching the same closed-bar-commit pattern Program 7 found for FVG. A 6-stage transaction: validate
identity → stage+re-validate every pending event (Structure AND Liquidity provenance both independently
re-checked, see Risk Register #1) → prepare/validate final snapshot → preflight capacity → publish each
staged event (hard failure aborts the whole transaction here, unlike Tier 1's best-effort) → final commit
with explicit rollback guards.

---

## 7. Snapshot flow

Two genuinely distinct, non-overlapping snapshot concepts, confirmed via direct reading:
- **Engine-level** `SFTSOrderBlockEngineSnapshot` (`m_snapshot`, via `UpdateSnapshot()`) — recomputed after
  every state-changing operation from `m_persistent_blocks`/`m_persistent_events` plus live flags; the
  public `Snapshot()` accessor.
- **Transaction-level** `SFTSCommittedOrderBlockSnapshot` — pending version via
  `GetPendingOrderBlockSnapshot()`, committed version via `CommitPendingOrderBlockEvents()`/
  `GetCommittedOrderBlockSnapshot()`.

---

## 8. Public API inventory

**`CFTSOrderBlockCandidateDetector`:** `Initialize`, `Shutdown`, `Detect` (×4 overloads), `IsInitialized`,
`Symbol`, `PointSize`, `TickSize`, `ZonePaddingPrice`, `InvalidationBufferPrice`, `NextCandidateId`.

**`CFTSOrderBlockConfirmationEngine`:** `Initialize`, `Shutdown`, `Confirm` (×4 overloads),
`IsInitialized`, `Symbol`, `ConfirmationMode`, `NextEventId`.

**`CFTSOrderBlockLifecycleEngine`:** `Initialize`, `Shutdown`, `Process` (×2 overloads), `IsInitialized`,
`Symbol`, `MitigationMode`, `InvalidationMode`, `NextEventId`.

**`CFTSOrderBlockScoringEngine`:** `Initialize`, `Shutdown`, `Score` (×2 overloads),
`GetStrongestAcceptedBlock`, `GetNearestAcceptedBlock`, `IsInitialized`, `Symbol`, `PointSize`, `TickSize`,
`MinimumAcceptedScore`.

**`CFTSOrderBlockEngine`:** `Configure`, `SetATRPeriod`, `Initialize`, `Start`, `Stop`, `Refresh`, `Reset`,
`Shutdown`, `GetBlock`, `GetEvent`, `GetLatestEvent`, `GetStrongestBlock`, `GetNearestBlock`, `CopyBlocks`,
`CopyEvents`, `HealthCheck`, `Snapshot`, `Statistics`, `Configuration`, `BlockCount`, `EventCount`,
`State`, `RefreshCycle`, `ATRPeriod`, `IsInitialized`, `IsRunning`, `IsValid`, `SummaryText`,
`BindClosedBarCycle`, `PendingOrderBlockEventCount`, `GetPendingOrderBlockSnapshot`,
`CommitPendingOrderBlockEvents`, `RejectPendingOrderBlockEvents`, `CopyCommittedOrderBlockEvents`,
`GetCommittedOrderBlockSnapshot`.

**`CFTSOrderBlockQueryFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `GetState`,
`GetStrongestBlock`, `GetNearestBlock`, `GetLatestEvent`, `GetLatestTerminalEvent`, `CopyBlockHistory`,
`CopyEventHistory`.

**`CFTSOrderBlockDiagnosticsFacade`:** `Initialize`, `Shutdown`, `IsInitialized`, `BuildReport`,
`ReportText`.

---

## 9. Risk register

| # | Classification | Finding | Severity | Where fully traced |
|---|---|---|---|---|
| 1 | **Confirmed defect (config-dependent)** | `QueuePendingOrderBlockEvent()` and, independently, `CommitPendingOrderBlockEvents()`'s Stage 3 both unconditionally require `block.liquidity_confirmed`/non-empty liquidity provenance for *every* event of *every* block, regardless of `confirmation_mode`. Under `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY` or a `STRUCTURE_OR_LIQUIDITY` acceptance via the structure leg alone, a block can be validly confirmed/active with `liquidity_confirmed=false` — its events (including its own CONFIRMED/ACTIVATED events) then fail to queue, and because `CommitEvents()`'s single call site treats that failure as fatal for the *entire batch*, the whole `Refresh()` cycle fails and the engine enters `FTS_ORDER_BLOCK_ENGINE_FAILED`. **Masked entirely by the shipped default** (`confirmation_mode` defaults to `STRUCTURE_AND_LIQUIDITY`, under which every active block already has `liquidity_confirmed=true` by construction) — real and severe only if `confirmation_mode` is ever reconfigured. | High if triggered; zero under default config | coverage-ledger.md, "CONFIRMED DEFECT" section |
| 2 | Requires targeted validation | `ScoreParentBaseQuality()`'s `bars_component` branch for `base_bar_count` 7-8 appears unreachable given `EvaluateBaseReconstructionCandidate()`'s own 6-bar reconstruction cap — likely dead code, not wrong, unconfirmed | Low | coverage-ledger.md, finding #3 |
| 3 | Requires targeted validation | Structure-score weighting (CHOCH=15 > BOS=13) and liquidity-score weighting (GRAB=10 > SWEEP=9 > BREAKOUT=6) are internally consistent but not yet cross-checked against the repository's own SMC design documentation to confirm the ordering is intentional | Low | phase01-inventory.md, Scoring Engine section |
| 4 | Resolved, low residual risk | The `Confirm(SFTSOrderBlockCandidateDetectionResult&, SFTSLiquidityEventHistory&, ...)` overload (no committed-events parameter) is never called by the coordinator's own `Refresh()` — real risk only if some other, not-yet-found caller uses it directly | Very low | coverage-ledger.md, "Resolution of finding #1" |
| 5 | Confirmed architecture, noted not a defect | Candidate-stage `structure_confirmed=true`/`liquidity_confirmed=false` are placeholders reflecting construction guarantees, not the real Confirmation-stage verdict — flagged so Phase 03 doesn't mistake one for the other | None | phase01-inventory.md, CandidateDetector section |

---

## 10. Targeted discoveries required for later phases

- **Phase 02 (candidate detection audit):** already substantially pre-satisfied by this Phase 01 read —
  origin selection is evidence-scored (ATR ratio, body ratio, directional coherence, compactness, adverse
  excursion), not a generic "last opposing candle" heuristic. Phase 02 should still perform its own formal
  pass and regression-compare against a fixed dataset per its own acceptance criteria.
- **Phase 03 (structural association audit) or a dedicated confirmation/publication-consistency
  phase:** must resolve Risk Register #1 — decide the fix shape (loosen `QueuePendingOrderBlockEvent()`'s
  gate to check the block's own confirmation *requirement*, not an unconditional liquidity flag; or make
  `CommitEvents()` skip-and-continue per-event instead of aborting the batch) and implement + regression-test
  it under non-default `confirmation_mode` settings specifically, since default-config testing alone will
  never exercise this path.
- **Phase 04 (displacement association audit):** low incremental risk — Program 7 already deeply audited
  and migrated `BuildDisplacement()`; this phase's job is confirming Order Block's *consumption* of the
  displacement result (qualification thresholds, `displacement_confirmed` propagation) rather than the
  math itself.
- **Phase 05 (internal/swing ownership separation audit):** `ResolveScope()`'s exact logic was not
  independently deep-audited this phase (used only by name) — needs its own dedicated read.
- **Phase 10 (duplicate/overlap resolution audit):** `ContainsDuplicateCandidate()`'s exact
  price-tolerance comparison fields were noted but not fully transcribed — revisit for the precise rule.
- **Phase 13 (performance/bounded-scan audit):** `CFTSOrderBlockLifecycleEngine::Process()`'s per-block,
  per-bar replay is `O(blocks × bars)` per `Refresh()` call, unbounded by a lookback window beyond each
  block's own activation time — worth a dedicated measured-bounds check on an extended historical replay,
  per this phase's own acceptance criterion.

---

## 11. Exact coverage proof

- File: `OrderBlock/FTS_OrderBlockEngine.mqh`, confirmed 23,056 lines via direct read ending at `#endif`.
- Full range-by-range read log: `coverage-ledger.md` — every byte range from line 1 to line 23,056 is
  accounted for, either read directly (the overwhelming majority) or explicitly logged as a reviewed
  mechanical/repetitive section (e.g., long runs of `Reset()` field assignments), per the user's own
  accounting requirement.
- **23,056 / 23,056 lines = 100%.**
- All 12 enums, all 23 structs, all 7 classes read and inventoried — 30 classes/structs total, matching
  the roadmap's own Phase 1 audit reference exactly.
- No production file was modified during this phase.

**Phase 01 status: COMPLETE.**
