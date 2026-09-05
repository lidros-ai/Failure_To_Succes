# Phase 06 — MarketContext Activation and Event-Type Reconciliation (F8, corrected)

**Status: Parts A, B, and C all COMPLETE, compile-verified 0 errors, 0 warnings (both first attempts).
This program (core-foundation-contracts) has no further planned code changes; only runtime/Strategy
Tester verification remains, across Phases 04 and 06.**

## Why this is separate from Phase 01, and different from what F8 originally said

The Phase 00 audit originally described F8 as "Integration publishes `FTS_EVENT_CONTEXT_RANGE_COMMITTED`
on MarketContext's behalf instead of MarketContext self-publishing" — implying a one-line fix (move the
publish call into MarketContext). Direct reads during Phase 01 prerequisite work found this description
was wrong in an important way:

1. **`CFTSMarketContextEngine` is never instantiated anywhere in the repository** (confirmed:
   `grep -rn "CFTSMarketContextEngine\b" --include="*.mqh" --include="*.mq5" .` returns only the class's
   own declaration and constructor). There is no dealing range, no premium/discount classification, and
   no `SFTSMarketContextSnapshot` produced anywhere in the running system today — this is the same class
   of problem as Previous-Period-Levels (Phase 05), not a proxy-publish problem.
2. **The event Integration actually publishes as `FTS_EVENT_CONTEXT_RANGE_COMMITTED`
   (`Integration/FTS_SystemIntegrationEngine.mqh` ~line 7658-7686) has nothing to do with MarketContext.**
   It fires on a locally-built `confirmation_context` struct whose fingerprint is composed only from
   Structure/Liquidity/OrderBlock/FVG fingerprints (confirmed: no range/premium/discount/equilibrium/
   dealing field appears anywhere in `confirmation_context`, via
   `grep -n "confirmation_context\." Integration/FTS_SystemIntegrationEngine.mqh | grep -i "range\|premium\|discount\|equilibrium\|dealing"`
   returning nothing). This publish call sits directly inside a `Fail(...)`-guarded path that
   `CFTSConfirmationEngine::BindCommittedContext()` depends on immediately afterward — it is live,
   load-bearing code for the current Confirmation pipeline, not a discardable proxy.

So this phase has two genuinely separate parts, and they must not be conflated:

- **Part A — activate MarketContext** (the dead engine, matching Phase 05's pattern for Previous-Levels).
- **Part B — resolve the event-type naming collision** without touching the live Confirmation-context
  gating path.

## Decision on Part B (made directly, not left open)

Renaming or repointing Integration's existing `FTS_EVENT_CONTEXT_RANGE_COMMITTED` publish for the
Confirmation-context signal risks breaking the one Confirmation gating path that currently works, for
the benefit of a dead engine that isn't even running yet. That is not an equal trade-off. The decision:
**allocate a new, distinct event type** (next available value in `ENUM_FTS_EVENT_TYPE`, e.g.
`FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED = 31`) for MarketContext's actual dealing-range commit once it
is wired up in Part A, and leave `Integration/FTS_SystemIntegrationEngine.mqh`'s existing use of
`FTS_EVENT_CONTEXT_RANGE_COMMITTED` for the Confirmation-context signal completely untouched.

## Scope addendum (2026-07-22, added during Phase 05)

While wiring Previous-Period-Levels (Phase 05), a "wire it into Visualization" item turned out to depend
on a struct this phase already owns: `Visualization/FTS_VisualizationEngine.mqh`'s `previous_levels` field
(line 1344) belongs to `SFTSVisualizationPart6GContext` (line 1332), which bundles `previous_levels`
together with `market_context` — MarketContext's own dealing-range snapshot. `Integration` never
populates this struct or calls Visualization's `RenderPart6GContext()` (line 9227) or its owning member
`part6g_context` (referenced at lines 3214/6976/7468) at all. **Part C below** (added to this phase's
scope) is therefore: once MarketContext is activated (Part A) and given a way to reach Confirmation and
Visualization, assemble `SFTSVisualizationPart6GContext` from both this engine's `SFTSMarketContextSnapshot`
and the Phase-05-activated `CFTSTimeframeEngine::GetPreviousPeriodLevelsSnapshot()`, and find (or justify
adding) the correct public entry point to feed it into Visualization's internal render pathway.

## Scope

**Part A:**
- Instantiate `CFTSMarketContextEngine` somewhere in the pipeline between Market Structure (which
  provides `source_structure_event_id`/`source_structure_fingerprint` for `BindCommittedDealingRange()`)
  and Confirmation (which should consume its `SFTSMarketContextSnapshot` for premium/discount evidence,
  per audit finding 12/section 12 of the original repository audit). Integration is the natural owner
  (it already composes every other analytical engine), but this needs confirmation against Integration's
  actual closed-bar cycle order before implementation — not assumed.
- Call `Configure()`/`Initialize()`/`Start()` during the appropriate startup phase, `BindClosedBarCycle()`
  + `BindCommittedDealingRange()` once Structure commits a new range, and `Refresh()` on tick/bar
  updates for location tracking.
- Add `#include <Failure_To_Success/Core/FTS_EventBus.mqh>` and an injected `m_event_bus` member to
  `MarketContext/FTS_MarketContextEngine.mqh`, mirroring Liquidity's pattern (same as Phase 01/05).
- Publish the new `FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED` from inside `BindCommittedDealingRange()`
  after `candidate.Validate()` and the internal `AddEvent()` call succeed, using `candidate.fingerprint`.

**Part B:**
- Add `FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED = 31` to `Core/FTS_EventBus.mqh`'s `ENUM_FTS_EVENT_TYPE`
  and its `EventTypeToString()` switch.
- Extend `PublishCommittedContextEvent()`'s accepted-type guard (~line 2210-2214) to include the new
  type, following the exact pattern already used for the other four.
- Do not modify `Integration/FTS_SystemIntegrationEngine.mqh`'s existing `FTS_EVENT_CONTEXT_RANGE_COMMITTED`
  call site at all.

## Preconditions (must be read before editing)

- `Integration/FTS_SystemIntegrationEngine.mqh`'s full closed-bar cycle order (where Structure, Liquidity,
  OrderBlock, FVG, and Confirmation are each invoked) — not yet read in full (23,261-line file) — needed
  to determine exactly where MarketContext's `BindClosedBarCycle`/`BindCommittedDealingRange`/`Refresh`
  calls should be inserted.
- Confirm whether `Confirmation/FTS_ConfirmationEngine.mqh` has any existing (currently unreachable)
  logic expecting `SFTSMarketContextSnapshot` as premium/discount evidence, so activating MarketContext
  doesn't silently change Confirmation's gate behavior without a matching test.

## Part C — COMPLETE

**What was found by reading `RenderPart6GContext()` and its surrounding code first:** the Visualization
side was never broken — `CFTSVisualizationEngine::Render(const SFTSVisualizationRendererRequest
&context, ...)` already correctly branches on `context.part6g_available` and calls
`RenderPart6GContext(part6g_context, ...)` when true (confirmed at 5 call sites total; Integration calls
`Render()` for market analysis, trade plan, position, and dashboard rendering). The entire gap was on
the Integration side: `RenderCommittedVisualizationMarketAnalysis()` builds `SFTSVisualizationRendererRequest`
correctly for market analysis but calls `context.Reset()` and never touches `part6g_available` or
`part6g_context` afterward — leaving them permanently at their reset `false`/empty state. `SFTSVisualizationPart6GContext`
itself (`fvg_snapshot_committed` + `market_context_committed` + `previous_levels_committed`, all
required together by its own `Validate()`) confirmed the earlier hypothesis: it bundles exactly the
three sources this program's other phases activated — FVG (Phase 01), Previous-Levels (Phase 05), and
MarketContext (Phase 06 Parts A/B). Before those phases, two of the three sources didn't exist as
running engines, so this genuinely could not have been wired correctly any earlier.

**What was implemented:** a new `BuildVisualizationPart6GContext()` function in
`Integration/FTS_SystemIntegrationEngine.mqh`, called from `RenderCommittedVisualizationMarketAnalysis()`.
It pulls `m_fair_value_gap_engine.GetSnapshot()`/`GetZone()`/`ZoneCount()` for the FVG zones,
`m_market_context_engine.GetSnapshot()` for the dealing range, and
`m_timeframe_engine.GetPreviousPeriodLevelsSnapshot()` for D/W/M levels, builds a fingerprint, and only
sets `context.part6g_available=true` if **all three** sources are available and the assembled context
passes its own `Validate()` — matching the struct's own all-or-nothing contract. If either MarketContext
or Previous-Levels isn't ready yet (e.g. early in a fresh account's history), Part6G simply doesn't
render that cycle; it never fails the market-analysis render itself, consistent with both being
supplementary evidence per Phases 05/06's own tolerance policy.

**Compile-verified 0 errors, 0 warnings on the first attempt** (`43282 ms elapsed`).

## Out of scope for this phase

- No change to MarketContext's dealing-range/premium-discount calculation logic itself (already read in
  full during Phase 00/01 prerequisite work — the logic is complete and correct, just never invoked).
- No change to Integration's Confirmation-context signal (Part B's whole point is to leave it alone).
- No change to FVG (Phase 01) or Previous-Period-Levels (Phase 05).

## What was actually implemented

**Ownership decision:** Integration owns instantiation, exactly as anticipated, but through two existing
coordinator classes rather than directly — `CFTSMarketAnalysisLifecycleCoordinator` (nested inside
`Integration/FTS_SystemIntegrationEngine.mqh`) owns Configure/Initialize/Start/Stop/Shutdown for every
analytical engine including now MarketContext, and `CFTSMarketAnalysisRuntimeCoordinator` (a separate
nested class) owns the per-closed-bar-cycle `ProcessClosedBar()` orchestration. Both needed extending.

**Where MarketContext sits in the cycle:** immediately after FVG's runtime qualification completes and
before `StartPipelineStage(FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS, ...)` — the same "post-Order-
Blocks, pre-Confirmation-Inputs" slot FVG itself occupies (there is no dedicated pipeline-stage enum
value for either FVG or Context; both run as siblings in that gap).

**Dealing-range source:** `Market Structure`'s committed swing-level protected high/low
(`GetProtectedHigh(FTS_PIVOT_OWNER_SWING, ...)` / `GetProtectedLow(FTS_PIVOT_OWNER_SWING, ...)`) — these
are exactly the "confirmed structural anchors" the original repository audit's section 12 requires,
not an arbitrary chart extreme. Direction is derived from `result.primary_trend` (already computed
earlier in the same cycle from `m_structure.Trend()`), mapped to `ENUM_FTS_DEALING_RANGE_DIRECTION`.
Reference price for `Refresh()` (premium/discount location) is the live bid via
`SymbolInfoDouble(m_symbol, SYMBOL_BID)` — deliberately *not* the closed bar's own close: location
classification is inherently "where does current price sit relative to the committed structural range,"
which is a live-price question, unlike the range's own anchors, which are correctly historical/committed.

**Tolerance policy:** if either protected pivot is unavailable, or `BindClosedBarCycle`/
`BindCommittedDealingRange`/`Refresh` fails, the failure is logged (`PrintFormat`) but does not veto the
cycle — MarketContext is supplementary premium/discount evidence, not a mandatory gate, matching the
same policy already applied to Previous-Period-Levels in Phase 05.

**All touch points mirrored from FVG's existing pattern:** `#include`, `m_event_bus` member,
`publish_events` config field, `Configure()` overload (2-arg delegates to 3-arg, so nothing else could
break), member declaration + constructor/reset initialization + Configure/Initialize/Start/Stop/Shutdown
+ aggregate configured/initialized/running flags in `CFTSMarketAnalysisLifecycleCoordinator`, member +
`Configure()` extension + null-check in `CFTSMarketAnalysisRuntimeCoordinator`, and both outer call sites
in `CFTSSystemIntegrationEngine` updated to pass `GetPointer(m_market_context_engine)`.

## Acceptance criteria

- [x] `grep -rn "CFTSMarketContextEngine\b" --include="*.mqh" .` shows real instantiation: `CFTSMarketContextEngine m_market_context_engine;` inside the outer `CFTSSystemIntegrationEngine`, referenced by pointer in both nested coordinators.
- [x] `grep -rn "FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED" --include="*.mqh" .` shows the new enum value (31), its `EventTypeToString()` case, its `PublishCommittedContextEvent()` guard extension, and a real publish call site inside `MarketContext/FTS_MarketContextEngine.mqh`'s `BindCommittedDealingRange()`.
- [x] `Integration/FTS_SystemIntegrationEngine.mqh`'s existing `FTS_EVENT_CONTEXT_RANGE_COMMITTED` call site (still exactly one occurrence) is untouched — confirmed by grep, not just by intent.
- [x] Root EA compiles with 0 errors, 0 warnings — clean on the **first** compile attempt of this whole multi-file change set (`48866 ms elapsed`).
- [ ] Runtime smoke test showing a real, non-placeholder `SFTSMarketContextSnapshot` with `range_available=true` — not yet performed, requires a live MT5/Strategy Tester session (consistent with Phase 04's still-open runtime-verification items).
