# Progress — Market Data, Timeframe & Indicator Synchronization Certification

**Status: IN PROGRESS.** Started 2026-07-22 following Program 3 reaching COMPILE_CERTIFIED.

## Phase 01 — Market Data acquisition audit — COMPLETE, no correctness defect found

`MarketData/FTS_MarketDataEngine.mqh` read in full (2,222 lines).

**Closed-vs-forming bar distinction:** correctly implemented. `m_rates[]` is series-ordered
(`ArraySetAsSeries(true)`, index 0 = newest). `include_current_bar` config flag governs
`FirstUsableShift()` (returns 1 if false, else 0) and `usable_bars` (`count-1` if excluding current bar).
`BuildBar()` sets `bar.current_bar=(shift==0)`. `Refresh()` compares the freshly-copied bar-0 timestamp
against the cached bar-0 timestamp: identical → still forming, update in place via `UpdateCurrentBar()`;
different → the old bar-0 just closed and a new one started forming, triggers a full reload via
`LoadFullHistory()`. This is the standard, correct MT5 idiom for this distinction.

**Bar acquisition never produces synthetic prices:** confirmed — every path (`LoadFullHistory`,
`UpdateCurrentBar`, `Refresh`) uses real `CopyRates()` calls only; no interpolation/synthesis anywhere.

**Cache correctness:** `FindBarShift()`'s binary search verified correct for a descending-by-index
(index 0 = most recent) array — traced both branches (`middle_time > bar_time` → `left=middle+1`;
`middle_time < bar_time` → `right=middle-1`) against the actual index/time ordering, confirmed sound.
`CopyCachedRates`/`CopyBars` bounds-checking confirmed safe (`available = cache_count - start_shift`,
no out-of-bounds path).

**Conclusion: no defect found for this phase's specific audit question.** One real, separate finding was
made during this read — a redundant `CopyRates()` call — but it belongs to Phase 02 (performance), not
this phase's correctness scope; recorded there instead of here.

## Phase 02 — Market Data performance audit — COMPLETE (real fix applied, compile-verified)

**Finding:** `Refresh()` calls `CopyRates(symbol, timeframe, 0, 1, latest)` to detect whether a new bar
has started. When it has **not** (the common case, every non-new-bar tick), it discards that `latest[]`
array and calls `UpdateCurrentBar()`, which immediately calls `CopyRates(symbol, timeframe, 0, 1, latest)`
**again** — an avoidable, duplicate 1-bar history-cache round-trip on every single non-new-bar refresh.
This does not violate the phase's "no full-history rescans" criterion (`LoadFullHistory()` only ever
triggers on a genuine new bar), but it does violate the more precise wording also present in this
phase's own acceptance criteria: "`CopyRates` calls are bounded and **not repeated unnecessarily per
tick**."

**Fix:** changed `UpdateCurrentBar()` to accept the already-copied latest bar as a parameter instead of
re-fetching it, and updated `Refresh()` to pass its own `latest[0]` through instead of discarding it.
This halves `Refresh()`'s `CopyRates` call count on every non-new-bar tick (1 call instead of 2), with no
behavior change — the same data is used, just fetched once.

**Compile-verified:** standalone scratch script instantiating `CFTSMarketDataEngine` — 0 errors,
0 warnings, 725 ms elapsed; full root `Failure_To_Success.mq5` rebuild — 0 errors, 0 warnings,
51349 ms elapsed. Confirmed no other file calls `UpdateCurrentBar()` (grep, zero external callers)
before changing its signature.

## Phase 03 — Timeframe mapping audit — COMPLETE, no defect found

Targeted read of `TimeframeEngine/FTS_TimeframeEngine.mqh`'s as-of mapping logic (not the full
9,980 lines — this phase's specific audit question only concerns the mapping methods themselves):
`MapTimestampToTimeframe()`'s caller path (~line 5220), `CFTSTimeframeCacheRegistry::FindExactOpenTimeAt()`/
`FindNearestOlderOpenTimeAt()` (~line 3945/3963), and their underlying per-cache implementations
`FindExactOpenTime()`/`FindNearestOlderOpenTime()` (~line 3299/3349).

- **`FindNearestOlderOpenTime()`'s binary search traced and confirmed correct:** the cache array is
  series-ordered (index 0 = newest, descending time by increasing index). The search only ever records
  a candidate when `current_open_time <= timestamp` — by construction, it can never return a bar whose
  open time is after the reference timestamp. This is the exact "as-of" semantic the phase requires:
  no future-bar leakage is structurally possible from this method.
- **`FindExactOpenTime()`'s binary search traced and confirmed correct** (same descending-by-index
  comparison direction verified in Phase 01 for `MarketDataEngine::FindBarShift()`) — returns an exact
  match only, or explicitly invalid; never an approximate/future substitute.
- **Terminal fallback path** (`iBarShift(symbol, target_timeframe, requested_time, exact)`, used only
  when the cache doesn't already have the mapping): MT5's own `iBarShift()` with `exact=false` returns
  the bar whose open time is <= the requested time — the same not-future guarantee, confirmed via MT5's
  documented semantics, consistent with the cache's own behavior. An additional bounds check
  (`terminal_shift < metadata.copied_bars`) prevents trusting a terminal-reported shift beyond what this
  engine has itself verified as cached — a defensive consistency guard, not a leakage risk.

**Conclusion: no defect found.** The mapping logic itself cannot leak a future bar, given whatever
reference timestamp it is called with. (Whether every *caller* always supplies a genuinely-closed
reference time is a broader cross-engine question, addressed in Phase 07, not this phase's narrower
scope.)

## Phase 04 — New-bar detection audit — COMPLETE, no defect found

Read `CFTSTimeframeNewBarDetector` in full (~line 5499-5960): a dedicated, well-designed detector class,
separate from `MarketDataEngine`'s own simpler bar-0-timestamp comparison (Phase 01) — this one is keyed
by an explicit caller-supplied `detection_cycle` counter, not just a raw timestamp comparison.

- **Idempotency, directly verified:** `CheckContext()` checks
  `m_states[context_index].initialized && last_detection_cycle==detection_cycle` first — calling it
  twice with the *same* cycle number returns `new_bar=false` on the second call without re-evaluating,
  exactly the "fires exactly once per genuinely new bar" guarantee this phase requires.
- **First-observation handling:** an uninitialized context seeds its baseline and reports `new_bar=false`
  — correctly does not treat the initial observation itself as a "new bar" event.
- **Backward-time integrity guard:** if a context's newest bar time is ever found to be *older* than
  the last-seen time, this is treated as a hard error ("Timeframe current bar moved backward"), not
  silently absorbed — correct fail-closed behavior for what would otherwise be a data-integrity
  violation (e.g., a corrupted or rolled-back history cache).
- **Symbol/timeframe-change scenario:** confirmed (via `grep`, no `RegisterContext`/`AddContext`/
  `RemoveContext` methods exist) that timeframe contexts are a fixed set established once at
  initialization, not dynamically added/removed/reused at runtime — matching every other engine's
  architecture in this codebase (full teardown/reinitialize for a symbol/timeframe change, not live
  reconfiguration). Both `Initialize()` and `Shutdown()` unconditionally reset every context's detection
  state, so a genuine symbol/timeframe change (which necessarily goes through re-initialization in this
  architecture) cannot carry over stale `last_seen_open_time` values from a previous configuration.

**Conclusion: no defect found.** Detection is correctly idempotent per cycle and correctly reset across
any symbol/timeframe reconfiguration this architecture actually permits.

## Phase 05 — Previous-Period-Levels correctness review — COMPLETE, policy confirmed correct with real evidence

Read `TimeframeEngine/FTS_PreviousPeriodLevels.mqh` in full (762 lines) and traced `require_all_periods=false`'s
actual, real consequence through to its only current consumer.

- **What the flag controls:** `CFTSPreviousPeriodLevels::RebuildSnapshot()` sets
  `m_snapshot.valid = m_snapshot.synchronized && (!m_require_all_periods || m_snapshot.all_required_available)`.
  With `require_all_periods=true`, if even one of daily/weekly/monthly fails to read (e.g. insufficient
  MN1 history on a freshly-attached chart), the **entire** snapshot becomes invalid — no previous-levels
  data at all, even for periods that independently succeeded. With `require_all_periods=false` (Program
  1's choice), the snapshot can be valid with only some periods available; callers must check
  `daily_available`/`weekly_available`/`monthly_available` individually.
- **Traced the only real current consumer:** `Integration/FTS_SystemIntegrationEngine.mqh` (~line 17187)
  passes the whole snapshot through to Visualization's Part6G context with no per-period filtering of its
  own. `Visualization/FTS_VisualizationEngine.mqh`'s actual render logic (~lines 7820, 7852, 7884)
  **already independently checks `daily_available`/`weekly_available`/`monthly_available` before
  rendering each period** — it was written from the start to handle partial availability gracefully,
  rendering whichever periods happen to be ready rather than assuming all three always are.
  `SFTSPreviousPeriodLevelsSnapshot::Validate()` (in the levels file itself) is consistent with this: it
  only validates each period sub-struct `if` that period's `_available` flag is set.
- **Conclusion: `require_all_periods=false` is confirmed correct, not merely "seemed safer."** Given
  Visualization's real, already-existing per-period handling, `require_all_periods=true` would strictly
  degrade the user experience for no benefit — a single slow-to-synchronize period (commonly MN1 on a
  fresh symbol) would black out daily and weekly levels too, even though nothing about those failed.
- **Minor documentation-accuracy note, not a defect:** PGM-04's own phase description anticipated "real
  Confirmation/Visualization consumers" — confirmed by grep that **only Visualization currently consumes
  this snapshot; Confirmation does not** (zero references to `SFTSPreviousPeriodLevelsSnapshot` or
  `CFTSPreviousPeriodLevels` anywhere in `Confirmation/FTS_ConfirmationEngine.mqh`). The roadmap's
  anticipatory language does not yet match current reality — noted here rather than silently assumed
  fulfilled, matching this project's own evidence-over-assumption discipline. No code change needed;
  Confirmation is free to become a consumer in a future program without requiring this policy to change,
  since the flag's behavior is already correctly consumer-agnostic.

**No code change made — the existing policy and implementation are both confirmed correct.**

## Phase 06 — Indicator lifecycle audit — COMPLETE, no fix needed (one edge case reviewed and accepted)

Targeted read of `IndicatorEngine/FTS_IndicatorEngine.mqh`'s handle lifecycle: `CFTSIndicatorHandleFactory::Create()`/`Release()`
(~line 2001/2291), the registry wrapper `CreateHandle()`/`ReleaseHandle()`/`RecreateHandle()`/`ReleaseAll()`
(~line 2633-2888), `Reset()`/`Shutdown()` (~line 2893-2944), the engine-level `Shutdown()` (~line 6264),
and the `CopyBuffer()` retry logic (~line 3985-4070).

- **Handle create/release is correctly paired and defensive:** `Release()` unconditionally sets
  `handle=INVALID_HANDLE` after a successful release (preventing double-release) and no-ops safely if
  already invalid. `RecreateHandle()` releases the existing handle before creating a new one — no leak
  on re-creation. `ReleaseAll()`/`Reset()`/`Shutdown()` sweep every registered record on teardown.
- **`CopyBuffer()` usage is correct:** `ArraySetAsSeries(true)` set before copying, exact-count check
  (`copied_count==values_to_copy`, not just `>0`), and a bounded retry-with-delay loop for the standard
  MT5 gotcha (a freshly-created handle's buffer isn't immediately populated) — professional, correct
  pattern, no defect.
- **One edge case reviewed and explicitly accepted, not fixed:** if `IndicatorRelease()` itself ever
  fails (MT5 documents this as only occurring for an already-invalid or not-found handle), the specific
  failed handle number is discarded when the registry's `Reset()`/`Shutdown()` unconditionally clears
  every record afterward — meaning a genuine release failure would orphan that one native handle for the
  remainder of the terminal session, with no retry or tracked-leak list. The failure text does propagate
  (confirmed: `Integration/FTS_SystemIntegrationEngine.mqh` ~line 5864 captures and appends
  `IndicatorEngine::Shutdown()`'s error message into its own aggregated shutdown error), so this is not a
  *silent* failure project-wide — only an unrecoverable one for that specific handle. **Not fixed**,
  because the only two conditions MT5 documents as causing `IndicatorRelease()` to fail (invalid handle,
  already-released handle) are already structurally prevented by this file's own guards (the
  `handle!=INVALID_HANDLE` check before every release call, and clearing the field immediately after) —
  matching this project's own "don't add handling for scenarios that can't happen" principle. Documented
  here for transparency rather than silently assumed impossible.

**No code change made.**

## Phase 07 — Cross-engine synchronization audit — COMPLETE (real fix applied, compile-verified)

Read `Integration/FTS_SystemIntegrationEngine.mqh`'s per-closed-bar orchestration function,
`CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` (~line 6939), in full for its MarketData/
Timeframe/Indicator staging (Phase 07's scope stops at this layer's four engines; Structure/Liquidity/
etc. stages belong to later programs).

**What's already correct:** exactly one canonical `closed_bar_time` value is computed once by the
caller (`iTime(symbol, timeframe, 1)`), threaded through every stage's audit record
(`pipeline_audit.closed_bar_time`), baked into the cycle's and every stage's fingerprint
(`BuildPipelineFingerprint`/`BuildStageFingerprint`), and used for cycle-level duplicate suppression
(`closed_bar_time <= m_last_processed_closed_bar_time` → suppressed). MQL5's single-threaded, synchronous
execution model means no tick/timer event can interleave between the sequential
`m_market_data.Refresh()` → `m_timeframes.RefreshFromMarketState()` → `m_indicators.RefreshFromMarketState()`
calls within one `ProcessClosedBar()` invocation — there is no real concurrency-race window here.

**Real finding:** despite the above, nothing in the pipeline **explicitly verified** that MarketData's
own refreshed state (`Snapshot().last_closed_bar_time`) actually agreed with the asserted canonical
`closed_bar_time` before every later stage (Timeframe, Indicators, and beyond) proceeded to build on it.
The consistency was implicitly *trusted*, relying entirely on the platform's execution-model guarantee
rather than being *provably* checked in code — falling short of this phase's own acceptance wording,
"provably consistent," which implies an explicit assertion should exist, not just an unverified
assumption, however sound that assumption is.

**Fix:** added an explicit fail-closed check immediately after `m_market_data.Refresh()` succeeds and
before `CompletePipelineStage()` commits the Market Data stage: if `market_data_snapshot.valid` is false
or `market_data_snapshot.last_closed_bar_time != closed_bar_time`, the cycle now fails immediately with
a clear diagnostic (both timestamps rendered in the error message) via the same `Fail(...)` helper every
other stage in this function already uses — no new pattern introduced, no silent proceed-anyway path.
This makes the "one canonical reference time" guarantee a real, checked invariant rather than an
implicit assumption resting solely on MQL5's execution model.

**Compile-verified:** full root `Failure_To_Success.mq5` rebuild (this change touches Integration's
highest-traffic per-tick pipeline function) — **0 errors, 0 warnings, 49026 ms elapsed**.

## Phase 08 — Test coverage — COMPLETE (compile-verified)

Wrote three test files:

- `Tests/Unit/MarketData/FTS_Test_MarketDataEngine_Lifecycle.mq5` — full
  Configure→Initialize→Start→Refresh→Stop→Shutdown lifecycle on a real engine instance; asserts bar
  count meets the configured minimum, bar-0 is flagged current, and — directly exercising this
  program's own Phase 07 finding — that `Snapshot().last_closed_bar_time` matches a fresh, independent
  `iTime(_Symbol, _Period, 1)` call.
- `Tests/Unit/Timeframe/FTS_Test_PreviousPeriodLevels_PartialAvailability.mq5` — proves the
  `require_all_periods=false` contract this program's Phase 05 confirmed correct: a valid snapshot never
  claims `all_required_available=true` while any per-period flag is false, and any available period
  independently passes its own `Validate()`.
- `Tests/Integration/MarketData-to-Timeframe/FTS_Test_MarketData_PreviousLevels_Consistency.mq5` — wires
  `CFTSMarketDataEngine` and `CFTSPreviousPeriodLevels` together (no `Integration/` coordinator), asserting
  the previous daily period's close time never falls after MarketData's own current-bar time — a genuine
  two-engine consistency check. **Note:** `CFTSTimeframeEngine` itself was not instantiated here — Program
  2 Phase 12 already documented its `CFTSModule`-based multi-layer lifecycle was not fully mapped, and
  that constraint still holds; `CFTSPreviousPeriodLevels` (a directly-instantiable `TimeframeEngine`
  subcomponent) stands in as the real integration partner instead.
- **Three scenario tests listed in PGM-04's "Expected test files"** (`Tests/Scenario/TimeframeChange/`,
  `Tests/Scenario/SymbolChange/`, `Tests/Scenario/InsufficientHistory/`) **are deliberately not
  scaffolded** — they would only be meaningful once actually run through the Strategy Tester, and Program
  2 Phase 09 already established (by explicit user decision) that live Strategy Tester execution is
  deferred in this environment. Writing unexecuted placeholder scenario files for the sake of
  file-existence would not add real evidence; this is recorded as a conscious choice, not an oversight.

**All 18 tests in the full suite compile clean:** `FTS_TEST_RUN_DISCOVERY categories=Unit,Integration,Scenario,Regression discovered=18`
→ `FTS_TEST_RUN_SUMMARY discovered=18 compiled_pass=18 compiled_fail=0` (up from 12 before this program's
3 new tests; the 2 `_ExpectFail` regression fixtures continue to correctly fail as designed).

## Phase 09 — Certification — COMPLETE, COMPILE_CERTIFIED

Final evidence (already produced during Phases 07-08, re-cited here as this program's closing record,
per this project's own Certification Requirements standard):

- Full root `Failure_To_Success.mq5` rebuild: **0 errors, 0 warnings** (most recently re-verified after
  the Phase 07 Integration fix, 49026 ms elapsed).
- Full test suite: **discovered=18, compiled_pass=18, compiled_fail=0**.
- Two real production fixes made and compile-verified: the redundant-`CopyRates` performance fix
  (`MarketData/FTS_MarketDataEngine.mqh`, Phase 02) and the explicit cross-engine closed-bar consistency
  assertion (`Integration/FTS_SystemIntegrationEngine.mqh`, Phase 07).
- Three phases closed with no defect found after genuine investigation (Phases 01, 03, 04) and one
  phase (05) that confirmed an existing architectural policy decision was correct using real evidence
  rather than re-approving it by assumption.
- One narrow, low-probability edge case reviewed and explicitly accepted without a code change (Phase 06
  — `IndicatorRelease()` failure path), documented rather than silently ignored.

**RUNTIME_CERTIFIED status remains outstanding**, for the same environment-wide reason as Programs 1, 2,
and 3 — no MQL5 script or EA has actually been run and observed in this environment, only compiled.

## Program 4 summary

All 9 phases complete, **COMPILE_CERTIFIED**. This was the largest program certified so far (23,522
lines across 4 files, vs. Program 3's 2,162). Two real defects found and fixed (redundant CopyRates call;
missing explicit cross-engine time-consistency assertion). One architectural policy question
(`require_all_periods=false`) resolved with real evidence rather than assumption. One documentation-
accuracy gap noted (Confirmation does not yet consume Previous-Period-Levels, despite the roadmap's
anticipatory language). One edge case reviewed and accepted without a fix. 3 new tests added (18 total
in the suite, all compiling clean). RUNTIME_CERTIFIED remains outstanding project-wide.
