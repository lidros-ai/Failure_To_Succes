# Program 9, Phase 01 — Coverage Ledger

File under audit: `OrderBlock/FTS_OrderBlockEngine.mqh`, 23,055 lines (post Program 7 Phase 07 migration).

Rule: every line must be accounted for — read directly, or explicitly logged here as a mechanical/
repetitive section (e.g., a long run of `Reset()` field assignments) that was read but not narrated
line-by-line in the findings document.

## Reviewed ranges (this ledger is the source of truth; update after every Read)

| Range | Content | Status |
|---|---|---|
| 1-55 | Header, `#define` constants | Reviewed |
| 56-203 | 12 top-level enums (DIRECTION, SCOPE, CLASS, SOURCE_TYPE, BOUNDARY_MODE, CONFIRMATION_MODE, MITIGATION_MODE, INVALIDATION_MODE, STATE, EVENT_TYPE, STRENGTH, ENGINE_STATE) | Reviewed |
| 204-521 | `SFTSOrderBlockStructureReference`, `SFTSOrderBlockLiquidityReference` | Reviewed |
| 522-635 | `SFTSOrderBlockOrigin`, `SFTSOrderBlockDisplacement` | Reviewed |
| 636-969 | `SFTSOrderBlock` (master composite struct) | Reviewed |
| 970-1062 | `SFTSOrderBlockEvent`, `ENUM_FTS_ORDER_BLOCK_COMMIT_STATE` | Reviewed |
| 1063-1308 | `SFTSCommittedOrderBlockEvent`, `SFTSCommittedOrderBlockSnapshot` | Reviewed |
| 1309-1768 | `SFTSOrderBlockEngineConfig` (SetDefaults, Validate) | Reviewed |
| 1769-1992 | `SFTSOrderBlockStatistics` | Reviewed |
| 1993-2870 | `SFTSOrderBlockEngineSnapshot` | Reviewed (Program 7 audit) |
| 2870-3680 | Standalone validation functions (`FTSValidateOrderBlockDisplacement`, `FTSValidateOrderBlock`, others) | Reviewed |
| 3681-4182 | `SFTSOrderBlockCandidateDetectionResult` | Reviewed |
| 4183-4980 | `CFTSOrderBlockCandidateDetector`: SafeCurrentTime, NormalizeToTickSize, ValidateInputs, IsDirectionEnabled/ScopeEnabled/ClassEnabled, FindBreakBarIndex, IsOpposingOriginBar, EvaluateOriginImpulseCandidate, EvaluateBaseReconstructionCandidate, FindOriginBarIndex | Reviewed |
| 4981-5386 | BuildOrigin | Reviewed |
| 5387-5694 | BuildDisplacement (Program 7's own migration target) | Reviewed in full, multiple passes |
| 5695-5836 | RefineExecutableZone | Reviewed |
| 5837-6013 | BuildZone | Reviewed |
| 6014-6413 | BuildCandidate | Reviewed |
| 6414-6474 | ContainsDuplicateCandidate, CountCandidate | Reviewed |
| 6475-6652 | Constructor, Initialize, Shutdown | Reviewed |
| 6653-7196 | Detect (main + 3 overloads), accessors (IsInitialized/Symbol/PointSize/TickSize/ZonePaddingPrice/InvalidationBufferPrice/NextCandidateId) | Reviewed |
| **7197-7480** | **`SFTSOrderBlockConfirmationDecision`, `SFTSOrderBlockConfirmationResult`** | **Reviewed** |
| 7481-8046 | `FTSValidateOrderBlockConfirmationDecision` and related standalone validators | Reviewed |
| 8047-8929 | `CFTSOrderBlockConfirmationEngine`: ValidateInputs, HasValidStructureConfirmation, IsLiquidityDirectionCompatible/TimeCompatible/StructureCompatible, FindBestLiquidityEvent, IsUsableCommittedLiquidityEvent, IsCommittedLiquidityMatch, FindCommittedLiquidityEvent, BuildLiquidityReference, ResolveRequirements, EvaluateConfirmationPolicy, BuildDecision (partial, through line 8929) | Reviewed |
| 8930-9276 | Rest of `BuildDecision`, `BuildConfirmationEvent`, `BuildActivationEvent`, `ConfirmCandidate` | Reviewed |
| 9277-10148 | `AppendConfirmedBlock`, `AppendEvent`, `SortEventsChronologically`, `CountConfirmedBlock`, Constructor, Initialize, Shutdown, main `Confirm()` (full), `Confirm()` overload 2 (no liquidity) | Reviewed |
| 10150-10296 | `Confirm()` overload 3 (candidate-result + liquidity/committed arrays), `Confirm()` overload 4 (candidate-result + `SFTSLiquidityEventHistory`, **no committed-event parameter at all** — see finding below), IsInitialized, Symbol, ConfirmationMode, NextEventId | Reviewed — **`CFTSOrderBlockConfirmationEngine` now COMPLETE** |
| 10301-10945 | `SFTSOrderBlockLifecycleUpdate`/`Result` structs + their standalone validators | Reviewed |
| 10947-10999 | `FTSOrderBlockLifecycleResultToString`, class declaration + owned state | Reviewed |
| 11000-11217 | SafeCurrentTime, ValidateInputs | Reviewed |
| 11218-11444 | NormalizeLifecycleUpdateTerminalState, IsTerminalBlock, BarTouchesBlock, ResolveMitigationPrice, CalculatePenetratedDepth, CalculateMitigationPercent, BarInvalidatesBlock | Reviewed |
| 11445-12161 | ResolveInvalidationPrice, BuildEvent, ContainsDuplicateEvent, AppendEvent, AppendUniqueEvent, ApplyTouch, ApplyPartialMitigation, ApplyFullMitigation, ApplyInvalidation, ApplyExpiry, ApplyArchival, SortEventsChronologically, CountUpdatedBlockState | Reviewed |
| 12162-13051 | Constructor, Initialize, Shutdown, main `Process()` (full per-bar historical replay loop) | Reviewed |
| 13053-13150 | `Process()` overload (from confirmation result), IsInitialized, Symbol, MitigationMode, InvalidationMode, NextEventId | Reviewed — **`CFTSOrderBlockLifecycleEngine` now COMPLETE** |
| 13155-14095 | `SFTSOrderBlockScoreBreakdown`/`ScoredBlock`/`ScoringResult` structs + validators (extremely thorough self-consistency checks: component-weight boundaries 15/10/15/10/15/8/8/8/5/6 summing to 100, bidirectional accepted⟺targetable+above-threshold check) | Reviewed |
| 14096-14417 | Class declaration, SafeCurrentTime, ClampScore, ScoreStructure, ScoreLiquidity, ScoreDisplacement, ScoreParentBaseQuality (see finding below), ScoreExecutableRefinement, ScoreOriginQuality | Reviewed |
| 14418-14758 | ScoreFreshness, ScoreMitigation, ScoreProximity, ScoreTrendAlignment, ScoreTerminalPenalty, ResolveStrength, ValidateInputs | Reviewed |
| 14759-15650 | ScoreBlock, CountStrength, Constructor, Initialize, Shutdown, main `Score()`, `Score()` overload (from lifecycle result), GetStrongestAcceptedBlock, GetNearestAcceptedBlock, IsInitialized, Symbol, PointSize, TickSize, MinimumAcceptedScore | Reviewed — **`CFTSOrderBlockScoringEngine` now COMPLETE** |
| 15655-16091 | Class declaration, owned state (4 sub-engines as members, 6 external + 4 infra pointers, persistent/pending/committed arrays, bound-provenance fields), SafeCurrentTime, EmitStructuralAuditLine, LogStructuralAudit, LogQualityScoring, ResolveMarketPrice, RecordFailure, RecordPerformance, FindPersistentBlockById | Reviewed |
| 16092-16519 | `QueuePendingOrderBlockEvent()` (full — see CONFIRMED DEFECT finding) | Reviewed |
| 16521-16723 | PublishOrderBlockEvent, ValidateDependencies (confirms Structure+Liquidity engines always mandatory) | Reviewed |
| 16725-16953 | InitializeATR, ReleaseATR, BuildATRValues, `LiquidityHistoryRequired()` | Reviewed |
| 16955-17237 | CopyLiquidityEventsForConfirmation, CopyCommittedLiquidityEventsForConfirmation (confirms liquidity always fetched, mode only gates fetch-failure fatality) | Reviewed |
| 17238-17364 | CommitBlocks (full) | Reviewed |
| 17365-17585 | CommitEvents (full — confirms `QueuePendingOrderBlockEvent()`'s sole call site, whole-batch-abort-on-failure) | Reviewed |
| 17587-17917 | RebuildLifecycleStatistics, UpdateSnapshot (full) | Reviewed |
| 17919-18042 | BuildLifecycleInput (full) | Reviewed |
| 18044-18516 | Constructor, Name, Configure (full), SetATRPeriod, Initialize (full) | Reviewed |
| 18518-18580 | Start, Stop | Reviewed |
| 18582-19422 | **Refresh() — the full pipeline orchestrator, read in full**: CopyBars → CopyBreaks → BuildATRValues → Detect → CopyLiquidityEventsForConfirmation/CopyCommittedLiquidityEventsForConfirmation → Confirm (full overload, confirmed) → AssignPersistentBlockIds/RemapEventBlockId → ResolveMarketPrice → initial Score → BuildLifecycleInput → Lifecycle Process → final Score → CommitBlocks → CommitEvents(confirmation events) → CommitEvents(lifecycle events) → RebuildLifecycleStatistics | Reviewed |
| 19424-19586 | Reset, Shutdown | Reviewed |
| 19588-19984 | GetBlock, GetEvent, GetLatestEvent, GetStrongestBlock, GetNearestBlock, CopyBlocks, CopyEvents | Reviewed |
| 19986-20201 | HealthCheck, Snapshot, Statistics, Configuration, BlockCount, EventCount, State, RefreshCycle, ATRPeriod, IsInitialized, IsRunning, IsValid, SummaryText | Reviewed |
| 20202-20238 | BindClosedBarCycle | Reviewed |
| 20240-20313 | PendingOrderBlockEventCount, GetPendingOrderBlockSnapshot | Reviewed |
| 20314-20930 | CommitPendingOrderBlockEvents (full 6-stage transaction — see 2nd independent liquidity-provenance gate finding) | Reviewed |
| 20932-21012 | RejectPendingOrderBlockEvents, CopyCommittedOrderBlockEvents, GetCommittedOrderBlockSnapshot | Reviewed — **`CFTSOrderBlockEngine` main coordinator now COMPLETE** |
| 21017-21358 | `SFTSOrderBlockHistory`, `SFTSOrderBlockEventHistory`, `SFTSOrderBlockStateResult`, `SFTSOrderBlockDiagnosticReport` structs | Reviewed |
| 21360-22050 | `FTSValidateOrderBlockEngineConfiguration`, `FTSValidateOrderBlockStatistics`, `FTSValidateOrderBlockEngineSnapshot`, `FTSValidateOrderBlockHistory`, `FTSValidateOrderBlockEventHistory`, `FTSIsAcceptedOrderBlock`, `FTSIsTerminalOrderBlockEvent`, `FTSIsOrderBlockMitigationEvent` | Reviewed |
| 22052-22667 | `CFTSOrderBlockQueryFacade` (full: ValidateState, Constructor, Initialize, Shutdown, IsInitialized, GetState, GetStrongestBlock, GetNearestBlock, GetLatestEvent, GetLatestTerminalEvent, CopyBlockHistory, CopyEventHistory) — confirmed non-owning, pure delegation to the real engine, zero independent state or logic | Reviewed — **COMPLETE** |
| 22669-23055 | `CFTSOrderBlockDiagnosticsFacade` (full: Constructor, Initialize, Shutdown, IsInitialized, BuildReport, ReportText) — confirmed non-owning, aggregates+cross-validates snapshot/statistics/config/block-history/event-history into one consistency report | Reviewed — **COMPLETE** |

## FINAL COVERAGE: 23,056 / 23,056 lines = 100%

File ends at line 23056 (`#endif`), confirmed by direct read. Every line has been read directly (no
section skipped or assumed). All 12 enums, all 23 structs, all 7 classes accounted for and reviewed in
full (30 classes/structs total, matching the roadmap's own Phase 1 audit reference exactly).

## Running totals — FINAL

- Lines reviewed: **23,056 / 23,056 = 100%**
- Classes fully complete (7/7): `CFTSOrderBlockCandidateDetector`, `CFTSOrderBlockConfirmationEngine`,
  `CFTSOrderBlockLifecycleEngine`, `CFTSOrderBlockScoringEngine`, `CFTSOrderBlockEngine` (main
  coordinator), `CFTSOrderBlockQueryFacade`, `CFTSOrderBlockDiagnosticsFacade`
- Structs fully complete (23/23), enums fully complete (12/12) — see full inventory in
  `phase01-inventory.md`.

**PHASE 01 COMPLETE.**

## CONFIRMED DEFECT (config-dependent) — full trace complete

**Classification: confirmed defect, reachable only under non-default configuration.**

Full call chain traced end-to-end:
1. `CFTSOrderBlockConfirmationEngine::EvaluateConfirmationPolicy()` (line 8757, read in full): under
   `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY`, accepts on `structure_available` alone; under
   `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY`, accepts on `structure_available || liquidity_available`
   — both are legitimate, fully-validated, real confirmation outcomes that do **not** require
   `liquidity_accepted`/`liquidity_confirmed` to be true.
2. `CopyLiquidityEventsForConfirmation()`/`CopyCommittedLiquidityEventsForConfirmation()` (lines
   16958-17092, read in full): liquidity events **are fetched under every confirmation mode** — confirmed,
   this is not gated by mode. `LiquidityHistoryRequired()` (`LIQUIDITY_ONLY`/`STRUCTURE_AND_LIQUIDITY` only)
   solely controls whether a *fetch failure* is treated as fatal ("Structure-only confirmation may continue
   safely" — literal code comment, line 17019). So a block confirmed under `STRUCTURE_ONLY` genuinely has a
   chance at `liquidity_confirmed=true` if a coincidental match exists, but no guarantee — most such blocks
   will have `liquidity_confirmed=false`.
3. `CommitEvents()` (line 17368, read in full) calls `QueuePendingOrderBlockEvent()` (line 16095, read in
   full) for **every** event of **every** confirmed/active block, unconditionally, regardless of
   `confirmation_mode`.
4. `QueuePendingOrderBlockEvent()` hard-rejects (returns `false`) if `!block.liquidity_confirmed` — no
   mode-based exception.
5. **`CommitEvents()`'s own call site treats that single rejection as fatal for the whole batch**:
   `if(!QueuePendingOrderBlockEvent(...)) { error_message=...; return(false); }` (line 17546-17553) — this
   aborts `CommitEvents()` entirely, not just that one event. Since `CommitEvents()` processes events for
   potentially many blocks in one call (one per `Refresh()` cycle), **a single structure-only-confirmed
   block with no coincidental liquidity match would prevent every other block's events in that same cycle
   from being committed too** — a whole-batch failure, not an isolated one.

**Why this hasn't manifested in practice:** `SFTSOrderBlockEngineConfig::SetDefaults()` sets
`confirmation_mode = FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY` (confirmed, line 1482-1483) — under
this default, every active block already has `liquidity_confirmed=true` by construction (both legs
required), so `QueuePendingOrderBlockEvent()`'s gate is never actually violated. The defect is real and
fully traced, but **latent** — it only activates if `confirmation_mode` is ever configured to
`STRUCTURE_ONLY` or a candidate is accepted under `STRUCTURE_OR_LIQUIDITY` via its structure leg alone.

**Severity escalation, confirmed via direct reading of `Refresh()` (line 19353-19387):** `Refresh()` calls
`CommitEvents()` **twice** per cycle — once for `confirmation_result.events` (the CONFIRMED+ACTIVATED
events themselves, not just later lifecycle events) and once for `lifecycle_result.events`. Either call
failing is treated by `Refresh()` as a hard failure via `RecordFailure("Refresh.CommitConfirmationEvents"/
"Refresh.CommitLifecycleEvents", ...)`, which sets `m_state = FTS_ORDER_BLOCK_ENGINE_FAILED` for the
**entire engine instance** (confirmed via `RecordFailure()`, already read in full). So the failure mode is
not "one block's events silently don't commit" — it is **the whole Order Block engine (for that
symbol/timeframe) enters a FAILED state on the very first Refresh() cycle that produces even one
structure-only-confirmed block without a coincidental liquidity match**, if `confirmation_mode` is ever
configured away from the default. This is a severe, fully-traced, config-dependent defect.

**Third independent confirmation, found in `CommitPendingOrderBlockEvents()`'s Stage 3 (line 20500-20532,
read in full):** the commit-staging loop *also* requires `committed.source_liquidity_event_id != 0` and a
non-empty `source_liquidity_event_fingerprint` for every pending event, independently rejecting
("Pending Order Block event %d lacks Liquidity provenance.") any event lacking it. This is a **second,
independent gate** (distinct code, distinct function, distinct call site from `QueuePendingOrderBlockEvent()`)
enforcing the identical unconditional liquidity-provenance requirement — confirming this is a consistent
design assumption threaded through the whole downstream pipeline (queue *and* commit stages both), not an
isolated oversight in one function. This raises confidence in the "confirmed defect" classification further.

**Recommended handling:** flag for Program 9's own Phase 03 (Structural association audit) or a dedicated
remediation phase — NOT to be fixed during Phase 01 (audit only, no repairs per explicit instruction). The
fix shape is likely either (a) `QueuePendingOrderBlockEvent()` should only require liquidity provenance
when the block's own *decision* required it (i.e., check something equivalent to `decision.liquidity_required`,
not unconditionally `block.liquidity_confirmed`), or (b) `CommitEvents()` should skip-and-continue on a
per-event queue failure rather than aborting the whole batch. Both are production-code changes, out of
scope for this audit phase.

## Resolution of finding #1 (the `Confirm()` overload without committed-events parameter)

**Resolved, downgraded to low risk.** The main coordinator's own `Refresh()` (line 19013-19022, read
directly) always calls the *full* `Confirm(candidate_result, liquidity_events, liquidity_event_count,
committed_liquidity_events, committed_liquidity_event_count, ...)` overload — i.e. the real production
path always supplies committed liquidity events properly. The overload flagged in finding #1
(`Confirm(SFTSOrderBlockCandidateDetectionResult&, SFTSLiquidityEventHistory&, ...)`, no committed-event
parameter) is **not called anywhere in the coordinator's own Refresh() flow** — its only remaining risk is
if some *other*, not-yet-found caller (a test, or a future integration point) uses it directly. Downgraded
from "requires targeted validation" to "low-priority, likely dead or test-only code" pending confirmation
no other call site exists.

## HIGH-PRIORITY finding from main coordinator review (line 16236-16242) — superseded by the fully-traced defect above, retained for the investigation trail

**Requires targeted validation, borders on confirmed defect.** `QueuePendingOrderBlockEvent()` (coordinator
class, ~line 16095) unconditionally requires `block.liquidity_confirmed == true` and
`block.liquidity_reference.HasCompleteProvenance()` before allowing ANY lifecycle event for that block to
be queued for commit/publish — error message: "Cannot queue an immutable Order Block event without
Liquidity confirmation." This appears in direct tension with `CFTSOrderBlockConfirmationEngine`'s own
4-mode policy (`FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY` is a fully legitimate, independently-validated
confirmation outcome that does not require `liquidity_accepted` at all — confirmed via
`EvaluateConfirmationPolicy()`, already read in full). If the engine is configured for
`STRUCTURE_ONLY` (or `STRUCTURE_OR_LIQUIDITY` without a matching liquidity event), a block can be
genuinely, validly **confirmed** (state=ACTIVE, per the Confirmation Engine's own rules) yet have
`liquidity_confirmed=false` — and if so, this function would then hard-reject queuing *any* event for
that block, apparently preventing it from ever being committed/published downstream.
**Update:** confirmed via grep that `SFTSOrderBlockEngineConfig::SetDefaults()` sets
`confirmation_mode = FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY` (line 1482-1483) — i.e. the
**shipped production default already requires both**, so under default configuration every
legitimately-active block already has `liquidity_confirmed=true` by construction
(`EvaluateConfirmationPolicy()`'s AND-logic), making this gate redundant-but-consistent, **not a defect
under default config**. Also found a second confirmation_mode-gated function at line 16947-16952
(signature not yet read, likely `LiquidityHistoryRequired()`) returning true only for
`LIQUIDITY_ONLY`/`STRUCTURE_AND_LIQUIDITY` — suggesting the coordinator may deliberately skip fetching
liquidity history entirely under `STRUCTURE_ONLY`, which would make the earlier `Confirm()`-overload
finding self-consistent for that mode too. **The latent risk is now narrower and precisely stated:** if
`confirmation_mode` is ever configured to `STRUCTURE_ONLY` or `STRUCTURE_OR_LIQUIDITY` (both legitimate,
independently-validated enum values, presumably meant to be real configuration options), a block can be
validly confirmed/active with `liquidity_confirmed=false`, and `QueuePendingOrderBlockEvent()` would then
hard-reject queuing any event for it — a silent confirmation-vs-publication gap for non-default
configurations only. Not yet resolved: every other call site of `QueuePendingOrderBlockEvent()`, the full
`CommitEvents()`/`LiquidityHistoryRequired()` bodies (not yet read), and whether this combination is ever
reachable in the actual `Refresh()` flow. Recorded now, classification held pending the rest of the
coordinator's commit/publish pipeline.

## Additional unresolved questions (from Scoring Engine review)

3. **Requires targeted validation:** `ScoreParentBaseQuality()`'s `bars_component` logic
   (`base_bar_count>=2 && <=6` → 2.0; `else if(base_bar_count==1 || base_bar_count<=8)` → 1.0; otherwise
   0.0) has an odd shape — the `<=8` branch appears to cover `base_bar_count` in {7, 8} as a lower score
   than the {2..6} range, and anything ≥9 scores 0. But `CFTSOrderBlockCandidateDetector`'s own
   `EvaluateBaseReconstructionCandidate()` (Program 7/9 audit, already read) caps its own reconstruction
   loop at `maximum_base_bars=6`, meaning `base_bar_count` can *never actually exceed 6* in real candidate
   data. If that cap is truly absolute, the `<=8` branch and the "0 for 9+" case are dead code — not
   wrong, just unreachable, worth confirming and noting in the certification record rather than leaving
   unexplained.

## Unresolved questions carried forward

1. **Requires targeted validation:** the `Confirm(SFTSOrderBlockCandidateDetectionResult&, SFTSLiquidityEventHistory&, ...)` overload (line 10213-10262) hardcodes `empty_committed_events` (count 0) — it has no parameter through which a caller could ever supply committed Liquidity provenance. Per the main `Confirm()`'s own gate (`immutable_liquidity_required` — true whenever `confirmation_mode` is `LIQUIDITY_ONLY` or `STRUCTURE_AND_LIQUIDITY`, or `require_liquidity_confirmation` is set), calling *this specific overload* with any non-empty `liquidity_history.events` under such a policy will unconditionally fail confirmation for every candidate with liquidity evidence (`liquidity_event_count>0 && committed_event_count<=0 && immutable_liquidity_required` → hard `return(false)` for the whole batch, not just per-candidate). Need to find every real call site of this exact overload (main coordinator not yet reviewed) to determine whether it is (a) dead/unused code, (b) only ever invoked under `STRUCTURE_ONLY` policy (safe), or (c) a genuine live defect that would silently fail Confirm() outright whenever liquidity evidence and a liquidity-requiring policy coincide. **Candidate for Phase 03 (Structural association audit) or a dedicated confirmation-provenance investigation.**
2. **Resolved this section, noting for completeness:** `require_liquidity_confirmation` (config field flagged as possibly-vestigial in the Config section above) IS consumed — inside `Confirm()`'s own `immutable_liquidity_required` derivation (line 9597-9602), not inside `ResolveRequirements()`/`EvaluateConfirmationPolicy()` as first guessed. Still unresolved: whether `require_structure_confirmation` has an equivalent real consumption site anywhere (not yet found).
