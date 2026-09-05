# Program 9, Phase 01 — Full Engine Inventory (in progress)

File: `OrderBlock/FTS_OrderBlockEngine.mqh`, 23,055 lines. See `coverage-ledger.md` for exact line-range
tracking. Classification vocabulary used throughout: confirmed architecture / confirmed dependency /
confirmed ownership / potential concern / requires targeted validation / confirmed defect.

---

## Domain enums (lines 56-203, 12 enums) — confirmed architecture

`ENUM_FTS_ORDER_BLOCK_DIRECTION` (NONE/BULLISH/BEARISH), `_SCOPE` (UNKNOWN/INTERNAL/EXTERNAL), `_CLASS`
(UNKNOWN/CONTINUATION/REVERSAL/BREAKER/MITIGATION — 4 semantic categories beyond the base
bullish/bearish), `_SOURCE_TYPE` (how the origin candle was selected — currently only
`FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE`/`STRUCTURE_BREAK_ORIGIN` used in code seen so far; **requires
targeted validation** whether other source-type values are ever produced), `_BOUNDARY_MODE`
(FULL_CANDLE/BODY_ONLY/hybrid — consumed directly in `BuildZone()`), `_CONFIRMATION_MODE` (4 policy
modes: STRUCTURE_ONLY/LIQUIDITY_ONLY/STRUCTURE_AND_LIQUIDITY/STRUCTURE_OR_LIQUIDITY — consumed in
`ResolveRequirements()`/`EvaluateConfirmationPolicy()`), `_MITIGATION_MODE`, `_INVALIDATION_MODE`
(**not yet seen consumed — requires targeted validation** once LifecycleEngine is reviewed), `_STATE`
(lifecycle state machine — full transition audit deferred to LifecycleEngine review), `_EVENT_TYPE`,
`_STRENGTH`, `_ENGINE_STATE`.

## Reference/composite structs (lines 204-969) — confirmed architecture

- `SFTSOrderBlockStructureReference` — immutable snapshot of the justifying BOS/CHOCH event
  (`break_type`, `break_direction`, `previous_trend`/`resulting_trend`, `broken_swing_time`/`type`,
  `broken_level`, `confirmation_price`, `penetration_distance`, `close_confirmed`, `confirmed`, `valid`).
  Built by `CFTSOrderBlockCandidateDetector::BuildStructureReference()` via a straight field-copy from a
  validated `SFTSStructureBreakEvent` — **confirmed dependency** on Market Structure's own event shape.
- `SFTSOrderBlockLiquidityReference` — immutable snapshot of the confirming Liquidity sweep, but *only*
  populated by `CFTSOrderBlockConfirmationEngine::BuildLiquidityReference()`, which requires the
  analytical `SFTSLiquiditySweep` to match an **immutable committed** `SFTSCommittedLiquidityEvent`
  field-for-field (`IsCommittedLiquidityMatch()`) — a materially stronger provenance guarantee than
  structure reference gets (which trusts the passed-in break event directly, no committed cross-check
  seen yet in the code reviewed so far). **Potential concern, requires targeted validation:** confirm
  whether structure references ever get an equivalent committed cross-check elsewhere (e.g. inside the
  main coordinator's `CommitBlocks()`, not yet reviewed) — if not, this is a real asymmetry between how
  rigorously the two confirmation legs are provenance-verified.
- `SFTSOrderBlockOrigin` — the selected origin candle's own OHLC/time/shift plus `source_type`.
- `SFTSOrderBlockDisplacement` — Program 7's migration target; fully audited in Program 7 Phase 07.
- `SFTSOrderBlock` — the master composite: identity, direction/scope/class/source_type/state/strength,
  embedded `origin`/`displacement`/`structure_reference`/`liquidity_reference`, base/execution zone
  geometry (reconstructed compression base vs. refined executable sub-zone — two distinct geometries,
  confirmed architecture), 10 lifecycle timestamps (candidate/confirmation/activation/first_touch/
  partial_mitigation/full_mitigation/invalidation/archival/expiry/last_update), zone price levels,
  scoring fields, 8 boolean lifecycle flags (untouched/mitigated/fully_mitigated/invalidated/archived/
  expired/active/valid) plus `structure_confirmed`/`liquidity_confirmed`/`displacement_confirmed`.
  **Confirmed ownership:** this single struct is the entire lifecycle's state carrier — no separate
  "block" vs. "state" object; every stage (candidate/confirm/lifecycle/score) mutates the same struct
  shape.
- `SFTSOrderBlockEvent` — the in-memory (pre-commit) lifecycle event record.

## Commit/snapshot structs (lines 1054-1308) — confirmed architecture, requires targeted validation on usage

- `ENUM_FTS_ORDER_BLOCK_COMMIT_STATE` — mirrors the commit-state pattern already seen in Liquidity's
  `SFTSCommittedLiquidityEvent` (Program 6) and FVG's committed-zone pattern (Program 7/8): analytical →
  committed → published pipeline.
- `SFTSCommittedOrderBlockEvent` — the immutable, post-commit event record (**not yet seen constructed**
  — construction site is presumably in the main coordinator's `CommitEvents()`, not yet reviewed).
- `SFTSCommittedOrderBlockSnapshot` — the immutable, post-commit snapshot record (**not yet seen
  constructed** — presumably `UpdateSnapshot()` in the main coordinator, not yet reviewed).

## `SFTSOrderBlockEngineConfig` (lines 1309-1768) — confirmed architecture

~35 fields covering history/origin-search sizing, displacement thresholds (audited fully in Program 7),
zone padding/invalidation buffer, mitigation percentages, minimum accepted score, 8 feature-toggle
booleans (detect_bullish/bearish/internal/external/continuation/reversal/breaker/mitigation blocks),
4 requirement booleans (require_closed_bars/displacement/atr_confirmation/body_confirmation), 2
cross-engine requirement booleans (require_structure_confirmation/require_liquidity_confirmation —
**confirmed dependency**: these presumably feed `ResolveRequirements()`'s policy, but `ResolveRequirements()`
as read switches on `confirmation_mode` only, not these two booleans directly — **potential concern,
requires targeted validation**: are `require_structure_confirmation`/`require_liquidity_confirmation`
actually consumed anywhere, or is `confirmation_mode` the sole real gate and these two fields are
dead/vestigial config? Flagged for later verification once the rest of the config's consumers are found），
lifecycle-behavior booleans (invalidate_on_boundary_break/expire_old_blocks/preserve_mitigated_blocks/
archive_invalidated_blocks), scoring/event/logging toggles, and the 4 mode enums. `SetDefaults()`/
`Validate()` both read; defaults match the values already documented in Program 7's audit
(`FTS_DEFAULT_MIN_DISPLACEMENT_POINTS=5`, `ATR_RATIO=1.0`, `BODY_RATIO=0.50`, `ORIGIN_SEARCH_BARS=12`, etc).

## `SFTSOrderBlockStatistics` (lines 1769-1992) — confirmed architecture

~40 counters/timestamps covering the full pipeline (scan→candidate→confirm→score→lifecycle→publish).
Already exercised directly in Program 7's Phase 07 candidate-level testing
(`candidates_detected`/`candidates_rejected` fields verified against real data).

## Standalone validation functions (lines 2870-4182) — confirmed architecture

`FTSValidateOrderBlockDisplacement`, `FTSValidateOrderBlock`, `FTSValidateOrderBlockCandidateDetectionResult`,
and others — each a pure, deterministic struct-consistency checker (no I/O, no engine state), matching the
same "coherence checker, not a threshold gate" pattern already documented for FVG in Program 7. Full text
of `FTSValidateOrderBlockDisplacement` and `FTSValidateOrderBlock`'s opening clauses read during Program 7;
`SFTSOrderBlockCandidateDetectionResult`'s own `Reset()`/`HasCandidate()` read directly this phase.

---

## `CFTSOrderBlockCandidateDetector` (lines 4183-7196) — COMPLETE

**Responsibility:** turn a stream of `SFTSStructureBreakEvent` records into fully-formed `SFTSOrderBlock`
candidates (state = `FTS_ORDER_BLOCK_CANDIDATE`), each carrying origin, displacement, structure reference,
and initial zone geometry. Owns no cross-candidate lifecycle state — purely a per-break-event, per-call
transformation.

**Owned state:** `m_symbol`, `m_point_size`, `m_tick_size`, `m_zone_padding_price`,
`m_invalidation_buffer_price`, `m_next_candidate_id` (monotonic, never reset except by `Shutdown()`),
`m_config` (copy, not reference), `m_initialized`, plus 7 `m_selected_base_*` scratch fields used to pass
origin-search results from `FindOriginBarIndex()` into `BuildCandidate()` (a same-call side-channel, not
persistent state — reset at the top of every `FindOriginBarIndex()` call).

**Inputs/dependencies:** `SFTSTimeframeBar[]` (real bars, caller-supplied), `SFTSStructureBreakEvent[]`
(caller-supplied — this class has **zero direct dependency on a live Market Structure engine instance**,
confirmed architecture, confirmed via Program 7's own successful engine-isolated testing), `double
atr_values[]` (caller-supplied, optional — `atr_count` may be 0), `SFTSOrderBlockEngineConfig`.

**Outputs:** `SFTSOrderBlockCandidateDetectionResult` (candidates array + ~20 counters), mutates the
caller's `SFTSOrderBlockStatistics` in place.

**Mutation points:** none outside its own scratch/counter state and the output parameters — no file I/O,
no EventBus, no logger dependency beyond optional `Print`/`PrintFormat` gated by `m_config.log_candidates`.

**Lifecycle transitions:** produces exactly one state, `FTS_ORDER_BLOCK_CANDIDATE` — no transitions owned
here.

**Transaction boundaries:** none — single-pass, no rollback concept needed (a failed `Detect()` call
simply returns `false` with `result.succeeded=false`; no partial-candidate leakage since candidates are
built into a temporary array and only copied to `result.candidates` after the full loop succeeds, or freed
entirely on early-exit error paths — **confirmed architecture**, verified by reading every early-return
path in `Detect()`).

**Event interactions:** none — no publishing.

**Snapshot interactions:** none.

**Public API:** `Initialize(symbol, config, error)`, `Shutdown()`, 4 overloads of `Detect()` (with/without
ATR input, with/without a `SFTSMarketStructureBreakHistory` wrapper), `IsInitialized()`, `Symbol()`,
`PointSize()`, `TickSize()`, `ZonePaddingPrice()`, `InvalidationBufferPrice()`, `NextCandidateId()`.

**Invariants (confirmed via direct reading):**
- `origin_bar_index > break_bar_index` always (validated at multiple points: `BuildDisplacement()`'s own
  guard, `FindOriginBarIndex`'s search bounds).
- A candidate's `structure_confirmed` is set unconditionally `true` at build time and `liquidity_confirmed`
  unconditionally `false` — these are **not** the real confirmation-engine verdicts, just placeholders
  reflecting "a structure break was associated" (guaranteed by construction) vs. "no liquidity evidence
  considered at this stage" (Confirmation is a separate, later stage). **Confirmed architecture**, but
  worth flagging explicitly for Phase 03 (Structural association audit) so nobody mistakes this
  candidate-stage placeholder for the real confirmation verdict.
- Duplicate rejection (`ContainsDuplicateCandidate`) uses a price-tolerance (`max(tick_size,
  zone_padding_price)`) comparison — **requires targeted validation**: exact comparison fields not fully
  transcribed in this pass; revisit if Phase 10 (duplicate/overlap resolution audit) needs the precise
  rule.

**Compile/runtime risks:** none found — every array access seen is preceded by a bounds/validity check;
temporary-array allocation failures are handled as hard errors, not silently swallowed.

**Suspicious logic requiring later investigation:** none found in this class. The three scoring/selection
algorithms (`EvaluateOriginImpulseCandidate`'s coherence score, `EvaluateBaseReconstructionCandidate`'s
multi-bar base reconstruction, `RefineExecutableZone`'s compression-cluster refinement) are all bounded
(max 3-6 bars), deterministic, and internally consistent — no evidence of the "generic last opposing
candle" anti-pattern the program's own Purpose section warns against; origin selection is explicitly
evidence-scored (ATR ratio, body ratio, directional coherence, compactness, adverse-excursion penalty),
not a naive nearest-candle heuristic. This directly satisfies Phase 02's own acceptance criterion in
advance, though Phase 02 must still perform its own formal, dedicated pass.

---

## `SFTSOrderBlockConfirmationDecision` / `SFTSOrderBlockConfirmationResult` (lines 7201-7480) — confirmed architecture

Decision struct carries the full policy-evaluation trail per candidate: which mode was active, what
evidence was available/required/accepted, the *index* of the matched analytical liquidity event AND the
*index* of its independently-matched committed counterpart (two separate lookups — see below), plus a
human-readable rejection reason. Result struct aggregates ~20 counters plus the 3 output arrays
(confirmed_blocks/decisions/events).

---

## `CFTSOrderBlockConfirmationEngine` (lines 8047-10300) — IN PROGRESS (through line 8929)

**Responsibility (confirmed so far):** convert `FTS_ORDER_BLOCK_CANDIDATE`-state blocks into confirmed
blocks by cross-checking structural and liquidity evidence against policy.

**Confirmed dependency:** liquidity confirmation requires an analytical `SFTSLiquiditySweep` AND an
independently-verified, immutable `SFTSCommittedLiquidityEvent` matching it field-for-field
(`IsCommittedLiquidityMatch()`: symbol, timeframe, pool_id, event_type, event_time↔confirmation_bar_time,
swept_side↔side, price within 1e-7 tolerance) — this is real cross-engine provenance verification, not a
bookkeeping-only gate (contrast with FVG's `BindClosedBarCycle()`, which Program 7 found only checks
non-emptiness, not live cross-engine state). **Confirmed architecture**, materially different rigor level
than FVG's provenance model — worth noting for Program 9's own eventual "confirmation-stage parity"
concerns carried forward from Program 7.

**ValidateInputs (fully read):** requires candidates already in `FTS_ORDER_BLOCK_CANDIDATE` state, not
active, not terminal, chronologically ordered, no duplicate `order_block_id`; liquidity events validated
via `FTSValidateLiquiditySweep`, symbol/timeframe-matched, chronologically ordered.

**Directional/temporal/structural compatibility (fully read):**
`IsLiquidityDirectionCompatible` — maps liquidity event type (SWEEP/GRAB vs. BREAKOUT) and side to Order
Block direction, requiring an *opposite*-side sweep (bullish OB needs sell-side liquidity swept) for
SWEEP/GRAB, but a *same*-side breakout with matching break direction for BREAKOUT events — **confirmed
architecture**, directionally sound (a bullish reversal is confirmed by sell-side liquidity being taken
out, consistent with SMC theory), but flagged **requires targeted validation** to confirm this exact
mapping against the repository's own SMC documentation/brief in a later phase, since getting this backwards
would silently accept wrong-direction confirmations.
`IsLiquidityTimeCompatible` — liquidity event must fall between the origin candle's time and the
candidate's own candidate_time (i.e., within the displacement leg's own window) — confirmed architecture.
`IsLiquidityStructureCompatible` — additional cross-check when the liquidity event itself carries
structure-confirmation metadata (BREAKOUT must match OB direction; GRAB must be tied to a CHOCH, not BOS)
— confirmed architecture, a real, non-trivial semantic gate, not a rubber stamp.

**FindBestLiquidityEvent** — selects the temporally-nearest compatible event (smallest
`candidate_time - event_time`), tracking `found_directional_candidate` separately from the final match so
rejection reasons can distinguish "no directionally-compatible event at all" from "a compatible one existed
but failed time/structure checks" — confirmed architecture, good diagnostic design.

**BuildDecision (partial, through line 8929):** resolves policy requirements, checks structure
availability, finds+cross-verifies the best liquidity match (including an explicit ambiguous-match
short-circuit that immediately rejects if more than one committed event matches the same analytical event
— confirmed architecture, a real safety property preventing a single sweep from confirming multiple
candidates via provenance confusion), evaluates the policy, and builds a categorized rejection reason.
## `CFTSOrderBlockConfirmationEngine` — COMPLETE (lines 8047-10296)

**Responsibility:** convert `FTS_ORDER_BLOCK_CANDIDATE`-state blocks into `FTS_ORDER_BLOCK_ACTIVE` blocks
(note: not just `CONFIRMED` — see lifecycle finding below), publishing exactly two events per accepted
candidate (`CONFIRMED` then `ACTIVATED`).

**Owned state:** `m_symbol`, `m_next_event_id` (monotonic), `m_config`, `m_initialized`. No cross-call
candidate/block state — every `Confirm()` call is a complete, independent batch operation over whatever
candidates it's given (confirmed architecture: this class is stateless with respect to *which* blocks it
has already confirmed; the caller/coordinator owns that persistence).

**Inputs/dependencies:** `SFTSOrderBlock[]` (candidates, from `CFTSOrderBlockCandidateDetector`),
`SFTSLiquiditySweep[]` (analytical liquidity evidence — caller-supplied, no live Liquidity engine
dependency, same pattern as CandidateDetector), `SFTSCommittedLiquidityEvent[]` (immutable, committed
liquidity provenance — **confirmed dependency**, this is the one place in the two classes read so far
that requires genuinely *committed*, not just analytical, cross-engine evidence).

**Outputs:** `SFTSOrderBlockConfirmationResult` (confirmed_blocks + decisions + events + ~20 counters),
mutates caller's `SFTSOrderBlockStatistics`.

**Mutation points:** none beyond output parameters and its own two owned scalars — same clean,
side-effect-free shape as CandidateDetector.

**Lifecycle transitions (confirmed architecture, important finding):** `ConfirmCandidate()` performs
**two** state transitions in one call: `CANDIDATE → CONFIRMED` (builds and emits a `CONFIRMED` event),
immediately followed by `CONFIRMED → ACTIVE` (builds and emits an `ACTIVATED` event) — both inside the same
function invocation, both events appended to the same result array. There is **no externally observable
window** where a block sits in `CONFIRMED` state; every block that survives `Confirm()` exits as `ACTIVE`.
This is worth carrying into the Phase 01 lifecycle state-machine diagram precisely as documented (not
assumed) — a block's *persisted* history contains both events, but its *state* value transitions straight
through CONFIRMED to ACTIVE within one Confirm() call.

**Transaction boundaries:** same all-or-nothing pattern as CandidateDetector — temporary arrays, freed on
any hard error, final arrays only populated after the full loop succeeds and passes
`FTSValidateOrderBlockConfirmationResult`. Per-candidate rejection (via `decision.accepted==false`) is not
a transaction failure — it's a normal, counted outcome; the batch only hard-fails on allocation errors or
malformed inputs.

**Event interactions:** builds `SFTSOrderBlockEvent` records (in-memory, pre-commit) — `CONFIRMED` and
`ACTIVATED` types — sorted chronologically (stable insertion sort, tie-broken by order_block_id then event
type) before being returned. No EventBus/committed-event interaction inside this class itself — that is
presumably the main coordinator's responsibility (not yet reviewed).

**Snapshot interactions:** none.

**Public API:** `Initialize`, `Shutdown`, 4 overloads of `Confirm()`, `IsInitialized`, `Symbol`,
`ConfirmationMode`, `NextEventId`.

**Invariants (confirmed via direct reading):**
- Liquidity confirmation requires BOTH a compatible analytical `SFTSLiquiditySweep` AND an independently
  matched, immutable `SFTSCommittedLiquidityEvent` (`IsCommittedLiquidityMatch`, 7-field comparison
  including price within 1e-7) — real cross-engine provenance verification, materially stronger than a
  bookkeeping-only gate.
- An ambiguous match (more than one committed event matching the same analytical event) causes immediate,
  unconditional rejection of that candidate — a real safety property against provenance confusion.
- `HasCompleteProvenance()` is re-checked on the built `liquidity_reference` even after a successful match,
  a genuine belt-and-suspenders re-verification, not just trusting the match function's own return value.

**Compile/runtime risks:** none found.

**Suspicious logic requiring later investigation (confirmed, not yet resolved):**
1. **Requires targeted validation.** The `Confirm(SFTSOrderBlockCandidateDetectionResult&,
   SFTSLiquidityEventHistory&, SFTSOrderBlockStatistics&, SFTSOrderBlockConfirmationResult&, string&)`
   overload (line 10213) has **no parameter for committed Liquidity events at all** — it always passes an
   empty array to the real `Confirm()`. Combined with the main `Confirm()`'s own hard gate
   (`liquidity_event_count>0 && committed_event_count<=0 && immutable_liquidity_required` → the *entire
   batch* fails, not just individual candidates), calling this specific overload with real liquidity
   history under a policy that requires liquidity confirmation would systematically fail. Full resolution
   requires finding every call site (main coordinator, not yet reviewed) — flagged for Phase 03 or a
   dedicated confirmation-provenance follow-up. **Not yet classified as a confirmed defect** — could be
   intentionally structure-only-safe, dead code, or a real gap; insufficient evidence yet.
2. Resolved (see coverage-ledger.md): `require_liquidity_confirmation` config field IS consumed (via
   `immutable_liquidity_required` inside `Confirm()`), contrary to the earlier "potential concern" flagged
   in the Config section. `require_structure_confirmation`'s consumption site is still unconfirmed.

---

## `SFTSOrderBlockLifecycleUpdate` / `SFTSOrderBlockLifecycleResult` (lines 10301-10945) — confirmed architecture

Update struct pairs `original_block`/`updated_block` (before/after snapshots for one scan), 7 event-type
counters, max-penetration/max-mitigation tracking, `changed`/`terminal` flags. Result struct aggregates
per-scan totals across all blocks. Validators (fully read) enforce: identifier/symbol/timeframe
immutability between original/updated, non-negative counters, chronological event ordering, event-total
consistency (`classified_event_count == total_event_count`, `evaluated + skipped == input_block_count`),
and a real invariant — **`update.terminal && terminal_event_type==NONE` is rejected**, and **`!update.changed
&& update.terminal` is rejected** (an unchanged update cannot claim to be terminal) — confirmed architecture,
a genuine, meaningful consistency guarantee, not a rubber-stamp check.

## `CFTSOrderBlockLifecycleEngine` (lines 10947-13150) — COMPLETE

**Responsibility:** replay real historical bars against every active block since its own activation time,
applying touch/partial-mitigation/full-mitigation/invalidation/expiry/archival transitions in the correct
priority order, one full pass per `Process()` call.

**Owned state:** `m_symbol`, `m_config`, `m_next_event_id` (monotonic), `m_initialized`. Same
stateless-between-calls shape as the other two engines — the caller owns block persistence.

**Inputs/dependencies:** `SFTSOrderBlock[]` (active blocks, from Confirmation or the coordinator's own
persisted store), `SFTSTimeframeBar[]` (real bars) — no live cross-engine dependency.

**Outputs:** `SFTSOrderBlockLifecycleResult` (one `SFTSOrderBlockLifecycleUpdate` per input block +
chronologically-sorted events), mutates caller's `SFTSOrderBlockStatistics`.

**Mutation points:** none beyond output parameters/owned scalars.

**Lifecycle transitions (confirmed architecture, formally documented for the state-machine diagram):**
Per block, per bar (walked **oldest→newest** within the block's own post-activation window — confirmed via
direct reading of the `for(bar_index=bar_count-1; bar_index>=0; bar_index--)` loop combined with the
series-order convention, i.e. a genuine forward-in-time historical replay, not a single-bar check), in this
exact priority order per bar:
1. **Expiry** (`age_bars > order_block_expiry_bars`, if `expire_old_blocks`) — terminal, breaks the loop
   immediately; checked *before* invalidation/mitigation on the same bar.
2. **Invalidation** (`BarInvalidatesBlock`, if `invalidate_on_boundary_break`) — terminal; optionally
   cascades into immediate **archival** on the same bar (if `!preserve...` — wait, actually
   `archive_invalidated_blocks`, a separate config field) within the same bar's processing.
3. **Touch** (first touch only emits an event; subsequent touches just update counters/timestamps
   silently) → **mitigation check** (penetration/percent, monotonically ratcheted — a bar with a *smaller*
   mitigation percent than already recorded is a no-op, confirmed architecture, sound design preventing a
   price retracement from "un-mitigating" a block) → **full mitigation** (terminal, optionally cascades
   into archival) or **partial mitigation** (non-terminal, emitted at most once per block per `Process()`
   call via `partial_event_emitted`).

A block already terminal on input is short-circuited entirely (`skipped_terminal_block_count`, no bar loop
run) — confirmed architecture, an efficiency/correctness guarantee (terminal blocks never get
double-processed or re-emit events).

**Transaction boundaries:** same all-or-nothing temporary-array pattern as the other two engines.

**Event interactions:** builds up to 6 event types (`TOUCHED`, `PARTIAL_MITIGATION`, `FULL_MITIGATION`,
`INVALIDATED`, `EXPIRED`, `ARCHIVED`), deduplicated via `AppendUniqueEvent` (keyed on
order_block_id+event_time+event_type), sorted chronologically before return. No EventBus/commit interaction
here — coordinator's responsibility (not yet reviewed).

**Snapshot interactions:** none.

**Public API:** `Initialize`, `Shutdown`, 2 overloads of `Process()` (blocks array directly, or straight
from a `SFTSOrderBlockConfirmationResult`), `IsInitialized`, `Symbol`, `MitigationMode`,
`InvalidationMode`, `NextEventId`.

**Invariants (confirmed via direct reading):**
- Mitigation percent is monotonically non-decreasing across a single `Process()` call's bar walk (a bar
  computing a *lower* mitigation percent than already recorded is explicitly skipped, not applied).
- Expiry is checked strictly before invalidation/mitigation on the same bar — a block can never be
  reported as "invalidated" or "mitigated" on the exact same bar it also exceeded its age limit; expiry
  wins.
- `ApplyArchival()` is only ever called as a same-`Process()`-call cascade immediately following
  invalidation or full mitigation (gated by `archive_invalidated_blocks`/`!preserve_mitigated_blocks`
  respectively) — there is **no standalone "archive an old terminal block later" path in this class**.
  **Requires targeted validation:** confirm whether the main coordinator has a separate, later archival
  sweep for blocks that became terminal in a *previous* `Process()` call without archival enabled at the
  time (not yet reviewed).

**Compile/runtime risks:** none found.

**Suspicious logic requiring later investigation:** none found in this class's own logic — genuinely
careful, priority-ordered, monotonic state machine.

---

## `SFTSOrderBlockScoreBreakdown`/`ScoredBlock`/`ScoringResult` (lines 13155-14095) — confirmed architecture

Breakdown struct: 10 named score components + terminal_penalty + raw_total + normalized_total. Validators
are exceptionally thorough: per-component weight-ceiling boundaries (structure≤15, liquidity≤10,
displacement≤15, parent_base≤10, executable_refinement≤15, origin_quality≤8, freshness≤8, mitigation≤8,
proximity≤5, trend_alignment≤6 — summing to exactly 100 at max, confirmed architecture, a genuinely
weighted scoring model, not arbitrary numbers), component-sum-must-equal-raw_total cross-check,
`terminal_penalty` must be ≤0, `normalized_total` must be in range. Scored-block validator enforces
`block.score == breakdown.normalized_total` and a **bidirectional** accepted-consistency check: accepted
requires (targetable AND score≥minimum); NOT accepted + targetable + score≥minimum is *also* an error
(catching the inverse mistake, not just the obvious one). Scoring-result validator independently
recomputes highest/lowest/average score and every "highest index" field from the raw scored_blocks array
and requires exact agreement — this is real, load-bearing self-consistency verification, not decorative.

## `CFTSOrderBlockScoringEngine` (lines 14099-15650) — COMPLETE

**Responsibility:** assign a deterministic 0-100 score to each block from 10 weighted components plus a
terminal penalty, resolve strength classification, and determine "accepted" (== targetable AND
score≥minimum).

**Owned state:** `m_symbol`, `m_config`, `m_point_size`, `m_tick_size`, `m_initialized`. Same
stateless-between-calls shape as the other three engines.

**Inputs/dependencies:** `SFTSOrderBlock[]` (active blocks from Lifecycle), `market_price` (caller-supplied
— **confirmed dependency**: this class does NOT fetch its own market price, matching the same
no-live-engine-dependency pattern as the other 3 stages), `ENUM_FTS_MARKET_TREND` (caller-supplied — where
this comes from is the coordinator's responsibility, not yet reviewed).

**Outputs:** `SFTSOrderBlockScoringResult`.

**Mutation points:** none beyond output parameters/owned scalars.

**Score component formulas (all read directly, not assumed):**
- **Structure** (0-15): 0 if not `structure_confirmed`/invalid; 15 for CHOCH, 13 for BOS. CHOCH scores
  higher than BOS — confirmed architecture, consistent with CHOCH typically being the rarer, more
  significant structural event in SMC theory (**requires targeted validation** against the repository's
  own SMC documentation to confirm this weighting is intentional, not incidental).
- **Liquidity** (0-10): 0 if not `liquidity_confirmed`; GRAB=10, SWEEP=9, BREAKOUT=6.
- **Displacement** (0-15): 3 sub-components (points/6, ATR-ratio/5, body-ratio/4) each scaled by
  ratio-to-configured-minimum, capped at their own sub-weight — reads `m_config`'s Program-7-audited
  threshold fields directly, confirming displacement scoring is coupled to the same configuration Program
  7 already certified.
- **Parent base quality** (0-10): overlap(5)+drift(3)+bar-count(2) — see coverage-ledger.md finding #3 on
  the `bars_component` branch shape, requires targeted validation against `EvaluateBaseReconstructionCandidate`'s
  `maximum_base_bars=6` cap.
- **Executable refinement** (0-15): rewards compression closest to a 60%-width-reduction sweet spot
  (`balanced_reduction`), plus overlap/drift/cluster-size sub-scores — mirrors `RefineExecutableZone`'s own
  geometry fields exactly (confirmed architecture, consistent naming/semantics across CandidateDetector and
  ScoringEngine).
- **Origin quality** (0-8): opposing-candle bonus + body-ratio quality (inverse of
  `maximum_origin_body_ratio`) + wick-ratio bonus.
- **Freshness** (0-8): linear decay from full score at age=0 to 0 at `order_block_expiry_bars`.
- **Mitigation** (0-8): 8 if untouched; 7→5 sliding through the partial-mitigation range; 4→0 sliding
  through partial-to-full range; 0 once terminal.
- **Proximity** (0-5): linear decay by point-distance from market price, capped at
  `max(100, order_block_expiry_bars)` points.
- **Trend alignment** (0-6): 6 for direction-matching a trending market, 0 for counter-trend, 4/2 for
  reversal-class/other blocks in a ranging market.
- **Terminal penalty**: -100 for any terminal state (invalidated/fully_mitigated/expired/archived), -50 for
  merely-inactive-but-not-terminal, 0 otherwise. Combined with `ClampScore()` (0-100 floor/ceiling), this
  guarantees every terminal block's `normalized_total` clamps to 0 — confirmed architecture, and since
  `minimum_accepted_score` defaults to 30.0 (>0), a terminal block can never be `accepted`, consistent
  with (and redundant to, as a second safety layer over) `IsTargetable()`.

**Lifecycle transitions:** none owned — pure scoring, no state mutation of the block's lifecycle fields
beyond `score`/`raw_score`/`strength`/`distance_from_market`.

**Transaction boundaries:** same all-or-nothing pattern; `Score()` validates every block up front and hard
-fails the batch on any single invalid block (no partial per-block skip-and-continue here, unlike
Confirmation's per-candidate rejection — rejection in Scoring is `accepted=false`, a normal counted
outcome, not a validation failure).

**Event/snapshot interactions:** none.

**Public API:** `Initialize`, `Shutdown`, 2 overloads of `Score()` (blocks array, or from a
`SFTSOrderBlockLifecycleResult`), `GetStrongestAcceptedBlock`, `GetNearestAcceptedBlock`, `IsInitialized`,
`Symbol`, `PointSize`, `TickSize`, `MinimumAcceptedScore`.

**Invariants (confirmed via direct reading):** `score == ClampScore(raw_total)` always;
`accepted == (IsTargetable() && score>=minimum)` always, independently re-verified by the result validator
across the whole batch, not just per-block.

**Compile/runtime risks:** none found.

**Suspicious logic requiring later investigation:** see coverage-ledger.md finding #3
(`ScoreParentBaseQuality`'s `bars_component` branch for base_bar_count 7-8, likely unreachable given the
6-bar reconstruction cap — not wrong, but worth confirming as dead code rather than leaving unexplained).

---

## `CFTSOrderBlockEngine` main coordinator (lines 15655-21012) — COMPLETE

**Responsibility:** own all persistent state (blocks, events, pending/committed transactions), wire the 4
stateless pipeline engines together each `Refresh()` cycle, manage the 6 external + 4 infrastructure
dependencies, and expose the full public consumer API.

**Owned state:** the 4 pipeline engines as direct member objects (not pointers) — `m_candidate_detector`,
`m_confirmation_engine`, `m_lifecycle_engine`, `m_scoring_engine`; `m_persistent_blocks[]`/
`m_persistent_events[]` (the actual cross-refresh-cycle state — the 4 pipeline engines are stateless
between calls, this coordinator is where blocks/events actually live); `m_pending_order_block_events[]`/
`m_committed_order_block_events[]`/`m_committed_order_block_snapshot` (the 2-phase commit/publish
machinery); 7 `m_bound_*` provenance fields (closed-bar transaction binding, mirrors FVG's
`BindClosedBarCycle()` pattern from Program 7); `m_atr_handle` (live `iATR` handle, own lifecycle via
`InitializeATR()`/`ReleaseATR()`); engine state machine (`m_state`, `m_configured`/`m_initialized`/
`m_running`).

**Inputs/dependencies (confirmed, not assumed):** 6 core engine pointers — `CFTSRuntimeContext`,
`CFTSMarketDataEngine`, `CFTSIndicatorEngine`, `CFTSTimeframeEngine`, `CFTSMarketStructureEngine`,
`CFTSLiquidityEngine` — **all unconditionally required non-NULL** by both `Configure()` and
`ValidateDependencies()` (read in full); 4 optional infrastructure pointers (`CFTSLogger`,
`CFTSErrorHandler`, `CFTSPerformanceMonitor`, `CFTSEventBus`) — all NULL-checked before use, genuinely
optional. This confirms Program 5's own documented infeasibility finding (heavy dependency graph) applies
identically to Order Block's full coordinator — consistent with Program 7's own scoping decision to test
at the CandidateDetector level rather than attempt full-coordinator runtime testing.

**Outputs:** `SFTSOrderBlockEngineSnapshot` (public read model), `SFTSOrderBlockStatistics` (cumulative
counters), committed/persistent blocks and events (queryable via `GetBlock`/`CopyBlocks`/`GetEvent`/
`CopyEvents`/etc).

**Mutation points:** `m_persistent_blocks`/`m_persistent_events` (via `CommitBlocks()`/`CommitEvents()`,
called once per `Refresh()`), `m_pending_order_block_events`/`m_committed_order_block_events`/
`m_committed_order_block_snapshot` (via `QueuePendingOrderBlockEvent()`/`CommitPendingOrderBlockEvents()`),
`m_atr_handle` (via `InitializeATR()`/`ReleaseATR()`), the 7 `m_bound_*` fields (via
`BindClosedBarCycle()`).

**Lifecycle transitions (engine-level, `ENUM_FTS_ORDER_BLOCK_ENGINE_STATE`):**
`UNCONFIGURED → CONFIGURED` (`Configure()`) `→ INITIALIZING → INITIALIZED` (`Initialize()`)
`→ RUNNING` (`Start()`) `↔ STOPPED` (`Stop()`) `→ SHUTDOWN` (`Shutdown()`); any operation failure at any
point calls `RecordFailure()`, forcing `→ FAILED` (confirmed: `RecordFailure()` unconditionally sets
`m_state = FTS_ORDER_BLOCK_ENGINE_FAILED`, read in full) — **this is the state the CONFIRMED DEFECT above
would force the engine into** on the first `CommitEvents()` failure caused by a structure-only-confirmed
block under non-default `confirmation_mode`.

**Runtime flow — `Refresh()`, the complete pipeline orchestrator, read start-to-finish in one pass:**
1. `CopyBars()` (via TimeframeEngine) — real closed bars.
2. `CopyBreaks()` (via MarketStructure engine) — real structural break events; zero breaks is a normal,
   successful no-op return (not an error).
3. `BuildATRValues()` — only populated if `require_atr_confirmation`.
4. `m_candidate_detector.Detect()` — with or without ATR depending on config; zero candidates is a normal
   successful no-op return.
5. `CopyLiquidityEventsForConfirmation()` + `CopyCommittedLiquidityEventsForConfirmation()` — always
   attempted regardless of `confirmation_mode` (mode only gates whether a fetch failure is fatal).
6. `m_confirmation_engine.Confirm()` — the **full** overload, always supplying both analytical and
   committed liquidity events; zero accepted candidates is a normal successful no-op return.
7. `AssignPersistentBlockIds()` + `RemapEventBlockId()` for every confirmation event.
8. `ResolveMarketPrice()` (live tick, 3-tier fallback: tick bid/ask average → tick.last → SYMBOL_BID →
   `iClose` shift-1).
9. **Initial** `m_scoring_engine.Score()` on the newly-confirmed blocks alone.
10. `BuildLifecycleInput()` — merges `m_persistent_blocks` (existing) with the newly-scored blocks,
    de-duplicating by (origin.candle_time, structure_reference.break_time, direction) — **not**
    order_block_id, confirmed architecture, presumably intentional re-detection handling.
11. `m_lifecycle_engine.Process()` — full historical replay since each block's own activation time.
12. **Final** `m_scoring_engine.Score()` on the lifecycle-updated blocks — this is the score that actually
    gets persisted; the "initial" score in step 9 is transient/intermediate only.
13. `CommitBlocks()` — merges into `m_persistent_blocks`, preserving persistent IDs for re-matched blocks.
14. `CommitEvents(confirmation_result.events)` then `CommitEvents(lifecycle_result.events)` — **two
    separate calls**, either one's failure aborts the whole `Refresh()` cycle (see CONFIRMED DEFECT).
15. `RebuildLifecycleStatistics()`, `UpdateSnapshot()`.

**Event-publication flow (two-tier, confirmed via direct reading):**
- **Tier 1 (in-memory, per-Refresh):** Candidate→Confirmed→Activated events (from Confirmation),
  Touch/PartialMitigation/FullMitigation/Invalidated/Expired/Archived events (from Lifecycle) — all land in
  `m_persistent_events[]` via `CommitEvents()`, which also calls `QueuePendingOrderBlockEvent()` per event,
  building `m_pending_order_block_events[]` (immutable, fingerprinted, provenance-gated — see CONFIRMED
  DEFECT) and, if `m_config.publish_events`, publishing a `FTS_EVENT_CUSTOM` to the EventBus via
  `PublishOrderBlockEvent()` (best-effort — a publish failure is logged but does **not** fail the commit).
- **Tier 2 (immutable commit, cross-cycle):** `CommitPendingOrderBlockEvents()` — a separate, explicitly
  transactional 6-stage function (validate transaction identity → stage+validate every pending event,
  checking Structure AND Liquidity provenance again independently → prepare/validate final snapshot →
  preflight storage capacity → publish each staged event via
  `m_event_bus.PublishCommittedOrderBlockEvent()` (hard failure here aborts the whole transaction, unlike
  Tier 1's best-effort publish) → final authoritative local commit with rollback guards on allocation
  failure). This function is **not called from `Refresh()`** — it takes `analysis_cycle_id`/
  `snapshot_generation`/`commit_time` as parameters, meaning it's driven externally (presumably by
  Integration/System coordination, not yet reviewed as it lives outside this file) — matching the same
  externally-driven closed-bar commit pattern already found for FVG in Program 7.

**Snapshot flow:** `UpdateSnapshot()` (called after every state-changing operation) recomputes
`m_snapshot` (`SFTSOrderBlockEngineSnapshot`) from `m_persistent_blocks`/`m_persistent_events` plus live
state flags — this is the *engine-level* public snapshot (`Snapshot()` accessor). Separately,
`GetPendingOrderBlockSnapshot()`/`CommitPendingOrderBlockEvents()` build/return the *transaction-level*
`SFTSCommittedOrderBlockSnapshot` (pending vs. committed) — two genuinely distinct snapshot concepts,
confirmed architecture, not overlapping.

**Public API (full list, confirmed via direct reading):** `Configure`, `SetATRPeriod`, `Initialize`,
`Start`, `Stop`, `Refresh`, `Reset`, `Shutdown`, `GetBlock`, `GetEvent`, `GetLatestEvent`,
`GetStrongestBlock`, `GetNearestBlock`, `CopyBlocks`, `CopyEvents`, `HealthCheck`, `Snapshot`,
`Statistics`, `Configuration`, `BlockCount`, `EventCount`, `State`, `RefreshCycle`, `ATRPeriod`,
`IsInitialized`, `IsRunning`, `IsValid`, `SummaryText`, `BindClosedBarCycle`,
`PendingOrderBlockEventCount`, `GetPendingOrderBlockSnapshot`, `CommitPendingOrderBlockEvents`,
`RejectPendingOrderBlockEvents`, `CopyCommittedOrderBlockEvents`, `GetCommittedOrderBlockSnapshot`.

**Invariants (confirmed):** `m_snapshot.operational` requires initialized+running+valid+
`active_block_count>0`; a block re-matched in `CommitBlocks()` preserves its original persistent
`order_block_id` (identity survives re-detection); `CommitPendingOrderBlockEvents()` never partially
commits — every stage either fully succeeds or fully rolls back (confirmed via explicit rollback-guard
code on the final resize).

**Compile/runtime risks:** none found beyond the already-documented CONFIRMED DEFECT.

**Suspicious logic requiring later investigation:** the CONFIRMED DEFECT (liquidity-provenance gating
inconsistent with `STRUCTURE_ONLY`/`STRUCTURE_OR_LIQUIDITY` confirmation modes) — see coverage-ledger.md
for the complete, fully-traced write-up.

## `CFTSOrderBlockQueryFacade` (lines 22055-22667) — COMPLETE

**Responsibility:** non-owning, read-only convenience wrapper around a `CFTSOrderBlockEngine*` pointer —
confirmed zero independent state or logic beyond input validation and result-shape assembly; every method
delegates directly to the real engine's own public accessors.

**Owned state:** `m_engine` (non-owning pointer), `m_initialized`.

**Public API:** `Initialize(engine, error)`, `Shutdown`, `IsInitialized`, `GetState` (aggregates strongest/
nearest bullish+bearish blocks + latest event into one `SFTSOrderBlockStateResult`), `GetStrongestBlock`,
`GetNearestBlock`, `GetLatestEvent`, `GetLatestTerminalEvent` (scans backward through `CopyEvents()`'s
output for the first terminal-type event), `CopyBlockHistory`, `CopyEventHistory`.

**Invariants/risks:** none found — purely additive convenience layer, no risk of divergence from the real
engine's own state since it holds no independent copies.

## `CFTSOrderBlockDiagnosticsFacade` (lines 22672-23055) — COMPLETE

**Responsibility:** non-owning wrapper producing one aggregated, cross-validated `SFTSOrderBlockDiagnosticReport`
combining snapshot + statistics + configuration + block-history + event-history, each independently
re-validated via its own standalone `FTSValidate*` function (not just trusted from the engine's own
internal state) — confirmed architecture, a genuine independent-verification diagnostic layer, not a
pass-through.

**Public API:** `Initialize(engine, error)`, `Shutdown`, `IsInitialized`, `BuildReport`, `ReportText`.

**Invariants:** `report.valid` requires ALL FIVE consistency checks (configuration/snapshot/statistics/
block-history/event-history) to pass AND `snapshot.valid` AND a non-empty summary text — a strict,
all-or-nothing consistency gate.

**Risks:** none found.

---

**PHASE 01 READING COMPLETE — 23,056 / 23,056 lines (100%).** See `coverage-ledger.md` for the exact
line-range accounting and `Phase01-Final-Deliverable.md` for the consolidated dependency map, ownership
map, lifecycle state machine, event/snapshot flow diagrams, public API inventory, risk register, and
coverage proof required at Phase 01 completion.
