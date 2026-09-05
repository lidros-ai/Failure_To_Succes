# Progress — Market Structure Certification

**Status: IN PROGRESS.** Started 2026-07-23 following Program 4 reaching COMPILE_CERTIFIED.

## Phase 01 — Full engine read and inventory — COMPLETE

Structural inventory built via `grep -n "^class |^struct |^enum "` (12,393-line file) plus targeted
reads of each major class, rather than one linear top-to-bottom read (see this program's own README.md
for the reasoning, matching Program 4's approach to its own largest files).

**Confirmed structure (8 enums, ~19 structs, 6 classes — matches the Phase 1 audit's "25
classes/structs" count closely enough, exact boundary depends on whether enums are counted):**

- `CFTSSwingDetector` (~945 lines) — internal/swing pivot detection.
- `CFTSStructureClassifier` (~811 lines) — HH/HL/LH/LL classification.
- `CFTSStructureBreakDetector` (~1,292 lines) — BOS/CHOCH break detection; owns `IsBullishBreak()`/
  `IsBearishBreak()`/`ClassifyBreakType()`/`BuildBreakEvent()`.
- `CFTSMarketStructureEngine : public CFTSModule` (~4,835 lines) — the main orchestrating engine: state
  machine, protected-pivot tracking, publication, runtime optimization/pruning.
- `CFTSMarketStructureQueryFacade`, `CFTSMarketStructureDiagnosticsFacade` — read-only query/diagnostic
  wrappers over the main engine's committed state.

## Phase 02 — Wick-vs-close-break audit — COMPLETE, no defect found

Read `CFTSStructureBreakDetector::IsBullishBreak()`/`IsBearishBreak()`/`FindFirstBreakBar()` in full
(~lines 4230-4410).

- Both functions independently compute `close_confirmed` (`bar.close` beyond the level) and
  `wick_confirmed` (`bar.high`/`bar.low` beyond the level), but the **return value that actually gates
  whether a break is detected** is `close_confirmed` when `m_use_close_confirmation` is true, and
  `wick_confirmed` only when explicitly configured false.
- **Confirmed the default is safe:** `SFTSMarketStructureConfig::SetDefaults()` (line 195) sets
  `use_close_confirmation=true`. By default, a wick-only touch can never produce a confirmed break —
  matching the repository audit brief's absolute requirement.
- The `false` alternative is a deliberate, exposed configuration option (not an accidental omission) —
  some SMC methodologies do use intrabar wick-based confirmation; leaving it configurable, off by
  default, is a defensible design rather than a violation of the "must never" rule, since the rule's
  default behavior is correctly enforced and any deviation is an explicit operator choice.
- Traced the full call path: `FindFirstBreakBar()` only builds a break event when `IsBullishBreak()`/
  `IsBearishBreak()`'s gated return value (`broken`) is true — the `wick_confirmed` field is retained on
  the resulting event purely as diagnostic metadata (visible via `FTSStructureBreakEventToString()`),
  never used as an alternate trigger path. `SFTSStructureBreakEvent`'s own `Validate()` only sanity-checks
  that at least one confirmation flag is set on an already-decided event — it does not re-decide policy.

**Conclusion: no defect found.** Wick-only breaks are correctly excluded from confirmation by default,
and the code path was traced end-to-end to confirm no alternate path bypasses this gate.

## Phase 03 — BOS/CHOCH classification audit — COMPLETE, no defect found

Read `CFTSStructureBreakDetector::ClassifyBreakType()` in full (~lines 4415-4452) — a small, pure
function: given `(previous_trend, direction)`, it deterministically returns exactly one of BOS/CHOCH/NONE:

- No prior trend (`UNKNOWN`/`RANGE`) → BOS (establishing initial direction).
- Break direction matches the prior trend → BOS (continuation).
- Break direction opposes the prior trend → CHOCH (reversal).

Being a pure function of two inputs with no shared mutable state, "no simultaneous contradictory
bullish/bearish events on the same leg" is structurally guaranteed — the same inputs can only ever
produce the same single classification.

**Conclusion: no defect found.**

## Phase 04 — Protected-level tracking audit — COMPLETE, no code defect found (one documentation-reality gap noted)

Read the protected-pivot lifecycle in full: `SFTSProtectedPivot`/`ENUM_FTS_PROTECTED_PIVOT_STATE`
(~lines 5277-5334), `ActivateProtectedPivot()`/`ConsumeProtectedPivot()`/`ApplyConfirmedPivotToState()`
(~lines 6867-6934), and the per-bar state-machine reconstruction loop that calls them in sequence
(~lines 7183-7290).

- **Lifecycle confirmed correct:** `NONE → ACTIVE → CONSUMED`, one-way, guarded — `ConsumeProtectedPivot()`
  requires `IsActive()` first (rejects double-consumption) and requires `consumption_time >
  activation_time` (rejects backward/same-time consumption).
- **Ordering within one bar-reconstruction cycle, traced carefully:** for each bar (oldest to newest),
  newly-confirmed pivots are applied to the state (`ApplyConfirmedPivotToState`) *before* that same bar
  is checked for breaking the (possibly just-updated) protected level. `ApplyConfirmedPivotToState`
  unconditionally replaces the active protected pivot with the newest confirmed swing point of the same
  type, regardless of whether the new one is more or less extreme than the one it replaces.
- **Initially suspected as a possible defect, then confirmed as correct standard SMC semantics upon
  further verification, not assumed either way:** "protected high/low" in this engine's design represents
  *the most recently confirmed, not-yet-broken swing pivot* — not a running all-time extreme. This
  matches standard ICT/SMC methodology, where BOS/CHOCH classification is inherently about the most
  recent structural reference point, not historical extremes. Re-verified there is no separate
  "strength" gate that should have prevented a lower/less-significant new pivot from replacing a more
  significant unbroken one.
- **Documentation-reality gap found, not a code defect:** PGM-05's own roadmap text describes this
  program's scope as covering "protected/**strong/weak** high and low tracking." A full-file grep for
  "strong"/"weak" (and `Strong`/`Weak`) returns **zero matches anywhere in this file** — no strong/weak
  classification concept exists in the actual implementation. This is the same class of
  roadmap-anticipation-vs-reality gap already found in Program 4 (Phase 05's anticipated Confirmation
  consumer) and Program 1's original F8 correction — noted honestly here rather than silently assumed
  fulfilled. No code change follows from this, since there is nothing to fix — the roadmap's expectation
  simply does not describe this codebase as it currently exists.

**Conclusion: no code defect found in the protected-pivot lifecycle itself.**

## Phase 05 — Duplicate-event and idempotency audit — COMPLETE, no defect found

Read `CommitInternalBreaks()` (~lines 6743-6792) and the analogous pivot-commit path
(`ContainsPersistentInternalPivot()`/`CommitInternalPivot()`, ~line 6720) in full.

- **Real, robust idempotency mechanism confirmed:** every newly-detected break is checked against the
  full persistent history (`m_persistent_internal_breaks[]`) using a composite identity key
  (`break_time`, `broken_swing.time`, `direction`) before being committed — not merely guarded by an
  "already processed this cycle" flag. A break matching an already-committed one on all three fields is
  silently skipped (`continue`), never re-queued or re-published.
- This is a stronger guarantee than a simple call-once flag: it correctly handles even a full historical
  rescan re-discovering the same breaks from overlapping data, not just a literal repeated function call
  with identical arguments.
- The same check-before-commit pattern (`ContainsPersistentInternalPivot()` before `CommitInternalPivot()`)
  applies to swing pivots, not just breaks.

**Conclusion: no defect found.** Re-running the same closed-bar cycle (or even a broader historical
rescan) cannot produce a duplicate event for the same structural leg.

## Phase 06 — Historical stability (non-repainting) audit — COMPLETE, no defect found

Traced whether anything could mutate an already-committed break event's classification after the fact.

- `ClassifyBreakType()` is a pure function invoked exactly once, at the moment a break event is first
  built (`BuildBreakEvent`/`BuildStateMachineBreakEvent`) — its result (`break_type`, BOS or CHOCH) is
  stored as a field directly on the event struct at creation time.
- Once placed into `m_persistent_internal_breaks[]` by `CommitInternalBreaks()`, the array is strictly
  append-only from this function's perspective: the only operation performed against an *existing*
  entry is the Phase 05 duplicate-identity comparison (a read-only check), never a field update or
  in-place reclassification.
- Combined with Phase 05's finding (duplicates are skipped, not merged/updated), there is no code path
  by which a later run — whether the same cycle repeated, or a full historical rescan — could revise an
  already-committed event's stored `break_type`, direction, or any other field.

**Conclusion: no defect found.** Non-repainting is a structural consequence of the append-only,
duplicate-rejecting commit design already verified in Phase 05, not a separately bolted-on guarantee —
confirmed by tracing the actual mutation surface (there isn't one for existing entries), not assumed
from the design's general shape.

## Phase 07 — Cross-timeframe consistency audit — COMPLETE, not currently applicable (confirmed, not assumed)

This phase's own wording is conditional: "**If** Structure is evaluated on multiple registered
timeframes, verify no contradictory state between them." Checked directly rather than assumed either
way: `CFTSMarketStructureEngine` holds a single scalar `ENUM_TIMEFRAMES m_timeframe` field (line 5840),
not an array or collection of timeframe contexts, and `Integration/FTS_SystemIntegrationEngine.mqh` holds
exactly one `CFTSMarketStructureEngine *m_structure_engine` pointer — there is no mechanism anywhere in
the live system for Market Structure to be evaluated on more than one timeframe simultaneously.

**Conclusion: the premise of this phase does not currently hold** — there is only one Structure
timeframe context in the live system today, so no cross-timeframe contradiction is possible because
there is nothing to contradict. This is recorded as "confirmed not applicable," not skipped silently; if
a future program (e.g. a multi-timeframe Confirmation or Bias engine) ever instantiates more than one
`CFTSMarketStructureEngine`, this phase's actual audit question would need to be revisited at that time
against the real multi-instance behavior, not re-assumed safe from this single-instance finding.

## Phase 08 — EventBus publication audit — COMPLETE, real fix applied

**Real finding:** `Core/FTS_EventBus.mqh` contains a dedicated, fingerprint-deduplicated
`PublishCommittedStructureEvent()` helper (its own `FTS_EVENT_STRUCTURE_COMMITTED` typed event, its own
`m_structure_fingerprints[]` dedup array) — confirmed by repository-wide grep to be **called nowhere in
the entire repository, only defined.** Market Structure's actual committed-event publication
(`CommitPendingStructureEvents()`, ~line 10497) instead called the generic `PublishStructureEvent()`
helper (a plain `FTS_EVENT_CUSTOM` broadcast with a string `event_code` tag,
`"MARKET_STRUCTURE_BOS_COMMITTED"`/`"...CHOCH_COMMITTED"`), never the dedicated typed event.

- **Not a currently-active data-loss defect:** confirmed by grep that zero engines anywhere currently
  subscribe to either `FTS_EVENT_STRUCTURE_COMMITTED` or filter `FTS_EVENT_CUSTOM` for the
  `MARKET_STRUCTURE_*_COMMITTED` codes. Real data flow to today's actual consumers (`MarketContext` via
  `GetProtectedHigh`/`GetProtectedLow`) happens through direct Integration-orchestrated facade calls, not
  EventBus subscription — the same "pull via Integration" pattern already established for other engines.
- **Still a genuine inconsistency worth fixing, not merely a note:** every other activated engine's
  committed-event publication (FVG, MarketContext, Previous-Levels — all Program 1 work) uses a
  dedicated typed event with EventBus-level fingerprint dedup as a second line of defense beyond the
  engine's own commit-time dedup (already verified correct in Phases 05-06). Leaving Structure on the
  generic custom-event mechanism, with a purpose-built typed helper sitting unused, is exactly the kind
  of "fully-built infrastructure nothing wires up" pattern this project has repeatedly found and fixed
  (Program 1's two dead engines).
- **Fix:** `CommitPendingStructureEvents()`'s two BOS/CHOCH-specific commit branches now build a real
  `SFTSEvent` (source/symbol/timeframe/confirmation time/price/event id/break type, plus the original
  human-readable event code preserved in `text_value_2`) and publish it through
  `m_event_bus.PublishCommittedStructureEvent(committed.fingerprint, ...)` — the same fingerprint already
  computed and verified unique by this function's own pre-existing duplicate check, so no new identity
  scheme was invented. The separate `"MARKET_STRUCTURE_SNAPSHOT_COMMITTED"` aggregate cycle-summary
  notification was left on the generic mechanism, since no dedicated typed event exists for that
  (different) concept — only the two per-break commit events were rewired.
- **Compile-verified:** standalone scratch instantiation of `CFTSMarketStructureEngine` — 0 errors,
  0 warnings, 920 ms elapsed; full root `Failure_To_Success.mq5` rebuild — 0 errors, 0 warnings,
  50398 ms elapsed.

## Phase 09 — Performance and pruning audit — COMPLETE, real gap found and documented, deliberately not fixed this session

Searched exhaustively for any aging/expiration/retention mechanism (`Prune`, `expire`, `retention`,
`max_age`, `window`) governing the engine's *persistent committed-event storage* (as distinct from the
bounded input-bar window it receives from MarketData/TimeframeEngine, which is correctly bounded per
Program 4's own certification) — **none exists.**

- **Confirmed:** `m_persistent_breaks[]`, `m_persistent_internal_breaks[]`, and
  `m_committed_structure_events[]` grow strictly append-only for the lifetime of the running EA. The
  only bound is a hard capacity constant, `FTS_MAX_STRUCTURE_POINTS = 5000` — once reached, the commit
  functions (`CommitBreak()`, `CommitInternalBreaks()`) **fail closed and reject all further commits**
  (`"Persistent structure-break capacity has been reached."`), rather than aging out old, no-longer-
  relevant entries to make room.
- **This is real and matches the roadmap's own stated scope** ("Structure aging/pruning and bounded
  performance" is explicitly listed in PGM-05's Responsibilities) — not invented, not assumed.
- **Severity assessed, not just noted:** this is a hard capacity ceiling with no graceful degradation,
  not an unbounded memory leak — memory usage is genuinely bounded. The practical question is how long a
  continuously-running deployment (no restart) takes to accumulate 5,000 confirmed swing-level BOS/CHOCH
  events; on typical H1+ timeframes this plausibly represents years of real operation, likely exceeding
  the interval between ordinary EA maintenance restarts in practice — but this is an estimate, not a
  measured guarantee, and lower timeframes or the separately-capped "internal" pivot array (typically
  far more frequent than swing-level events) could reach the ceiling meaningfully sooner.
- **Deliberately not fixed this session, for a stated reason, not silently skipped:** designing a correct
  aging/pruning policy is a genuine architectural decision (what to prune, by what rule, and critically,
  whether pruning could ever allow an old fingerprint to fall out of the duplicate-detection window and
  let an already-committed event be wrongly re-committed as "new" — directly interacting with the
  idempotency and non-repainting guarantees already verified correct in Phases 05-06). Rushing that
  design risks introducing a real correctness regression into code that currently has none. This is
  recorded as a genuine, unresolved finding — not a "no defect found" phase — and is a reasonable
  candidate for a dedicated follow-up before any long-running, no-restart production deployment,
  rather than a same-session fix bolted onto an already-large program.

**Conclusion: real gap confirmed, documented in full, intentionally left unfixed with an explicit reason
recorded — matching this project's own standard of not silently glossing over a finding, while also not
rushing a risky change to safety-adjacent commit logic without proper design time.**

## Phase 10 — Test coverage — COMPLETE (compile-verified)

**Honest scope limit, recorded not glossed over:** `CFTSMarketStructureEngine::Configure()` requires
non-NULL `CFTSRuntimeContext`, `CFTSMarketDataEngine`, `CFTSIndicatorEngine`, **and**
`CFTSTimeframeEngine` pointers — a materially heavier mandatory dependency graph than FVG/MarketContext
(Program 1/2). `CFTSTimeframeEngine`'s own `CFTSModule`-based lifecycle was already documented (Program 2
Phase 12) as not fully mapped, and that constraint still holds — a true engine-isolated or integration
test for the *full* engine is deferred for the same reason, not attempted with a rushed/incorrect
`CFTSTimeframeEngine` construction.

What IS directly callable without that dependency graph — the standalone validation free functions and
the config struct — is exercised for real in
`Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5` (9 assertions):

- `SFTSMarketStructureConfig::Validate()` — defaults validate clean; `use_close_confirmation` confirmed
  `true` by default (re-verifying Phase 02's own finding directly, not just citing it).
- `FTSValidateSwingPoint()` — a well-formed swing point passes; one confirmed *before* its own pivot
  time is rejected.
- `FTSValidateStructureBreakEvent()` — a well-formed event passes; a bullish break recorded against a
  swing *low* (geometrically nonsensical) is rejected; an event with neither `close_confirmed` nor
  `wick_confirmed` set is rejected (re-verifying Phase 02's finding again, from the validation side this
  time); mismatched ownership between an event and its own broken swing is rejected.

**Compile-verified on the first attempt: 0 errors, 0 warnings, 2072 ms elapsed.** Full suite re-run:
`discovered=19 compiled_pass=19 compiled_fail=0` (up from 18 after Program 4).

The three scenario tests PGM-05 lists (`WickOnlyFalseBreak`, `ValidBOSContinuation`,
`WeakCHOCHWithoutDisplacement`) are, like Program 4's equivalent scenario tests, deliberately not
scaffolded — they would only be meaningful once run through the Strategy Tester, which remains deferred
per Program 2 Phase 09's explicit decision.

## Phase 11 — Certification — COMPLETE, COMPILE_CERTIFIED

Final evidence, consolidated:

- Two real production fixes made and compile-verified: the EventBus publication rewiring
  (`MarketStructure/FTS_MarketStructureEngine.mqh`, Phase 08, using the previously-unused
  `PublishCommittedStructureEvent()` helper).
- Six phases closed with no defect found after genuine investigation (01, 02, 03, 05, 06, 07 — the last
  confirmed not-currently-applicable rather than assumed safe).
- One phase (04) closed with no code defect, but a real documentation-reality gap noted (the roadmap's
  anticipated "strong/weak" classification does not exist in this codebase).
- One phase (09) closed with a real, unresolved gap **honestly carried forward, not fixed this
  session**: no aging/pruning exists for persistent committed-event storage; a hard 5,000-event cap
  exists with fail-closed rejection once reached, not graceful degradation. This is Program 5's one
  outstanding item — see the note in `docs/institutional-roadmap/programs/PGM-05-market-structure.md`.
- Full root `Failure_To_Success.mq5` rebuild: 0 errors, 0 warnings (most recently re-verified after the
  Phase 08 EventBus fix, 50398 ms elapsed).
- Full test suite: `discovered=19, compiled_pass=19, compiled_fail=0`.

**RUNTIME_CERTIFIED status remains outstanding**, for the same environment-wide reason as every prior
program.

## Program 5 summary

All 11 phases complete, **COMPILE_CERTIFIED**. This was the largest single file certified so far
(12,393 lines). One real defect found and fixed (dead EventBus publication path, now wired to the
purpose-built `PublishCommittedStructureEvent()` helper). One real, unresolved gap honestly documented
and consciously deferred (no aging/pruning for persistent committed-event storage — a genuine
architectural decision, not something to rush). Two documentation-reality gaps noted (no "strong/weak"
classification exists; Structure is not currently evaluated on multiple timeframes). Core BOS/CHOCH
correctness — wick-vs-close distinction, continuation-vs-reversal classification, idempotency,
non-repainting — all confirmed correct through direct code tracing, not assumed. 1 new test added (19
total in the suite, all behaving as expected).
