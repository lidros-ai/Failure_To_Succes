# Phase 05 — Previous-Period-Levels Activation (split from F2b)

**Status: Core activation implemented and compile-verified. Visualization-wiring sub-item descoped —
see correction note below. Split out of Phase 01 by explicit decision on 2026-07-22.**

## Why this is separate from Phase 01

Phase 01 covers two purely mechanical fixes: adding a missing `#include` + `Publish()` call to two
engines that already run and already produce a committed snapshot every cycle. Previous-Period-Levels
is different in kind, not just degree: `CFTSPreviousPeriodLevels` (in
`TimeframeEngine/FTS_PreviousPeriodLevels.mqh`) is **never instantiated anywhere in the repository** —
confirmed by `grep -rn "CFTSPreviousPeriodLevels\b" --include="*.mqh" --include="*.mq5" .` returning
zero hits outside the class's own defining file. `Confirmation/FTS_ConfirmationEngine.mqh` and
`Visualization/FTS_VisualizationEngine.mqh` both `#include` the header (Visualization even has a
`SFTSPreviousPeriodLevelsSnapshot previous_levels` field at line 1344 waiting to be filled) but neither
ever constructs the class. There is no live producer to attach an event to — this phase must first
bring the subcomponent to life before Phase 01's original event-wiring idea can mean anything.

## Scope

- Instantiate `CFTSPreviousPeriodLevels` inside `TimeframeEngine/FTS_TimeframeEngine.mqh` — the correct
  owner per the class's own header comment ("this provider is a TimeframeEngine subcomponent").
- Call `Initialize()` once during TimeframeEngine's own initialization, and `Refresh()` on the
  appropriate cycle (needs a direct read of `FTS_TimeframeEngine.mqh`'s own refresh/closed-bar
  scheduling to determine the correct cadence — daily/weekly/monthly levels do not need refreshing on
  every bar of the base timeframe).
- Add `#include <Failure_To_Success/Core/FTS_EventBus.mqh>` and the `m_event_bus` injection pattern to
  `TimeframeEngine/FTS_TimeframeEngine.mqh` if not already sufficient for this purpose (TimeframeEngine
  already publishes at least one event type per the Phase 1 audit — confirm its existing pattern first).
- Publish `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` via `PublishCommittedContextEvent()` once a snapshot is
  successfully refreshed and validated (`GetPreviousPeriodLevelsSnapshot()` returns true).
- Wire the resulting snapshot to `Visualization/FTS_VisualizationEngine.mqh`'s existing
  `previous_levels` field so it stops being permanently empty.
- Confirm whether `Confirmation/FTS_ConfirmationEngine.mqh`'s `#include` of this header is otherwise
  used (Phase 00 audit found no reference beyond the `#include` line itself — if genuinely unused, this
  phase should either wire it in as real confluence evidence or flag the unused include as its own
  minor cleanup item).

## Preconditions (must be read before editing)

- `TimeframeEngine/FTS_TimeframeEngine.mqh` in full (9,870 lines) — not yet read. Needed to determine
  where a `CFTSPreviousPeriodLevels` member and its `Refresh()` call should live in the existing
  initialization/closed-bar-cycle structure, and to confirm its current EventBus publish pattern for
  consistency.
- Re-confirm via `Confirmation/FTS_ConfirmationEngine.mqh` and `Visualization/FTS_VisualizationEngine.mqh`
  whether either has partially-built logic expecting this snapshot that a simple grep for the class name
  would have missed (e.g. via the struct types directly rather than the class).

## Out of scope for this phase

- No change to the daily/weekly/monthly level calculation logic itself (`CFTSPreviousPeriodLevels`'s
  own `ReadCompletedPeriod()` — already correct, uses shift-1 completed bars, already read in full
  during Phase 01 prerequisite reads).
- No change to FVG/MarketContext EventBus wiring — that is Phase 01, already scoped separately.

## Implementation (done)

- `TimeframeEngine/FTS_TimeframeEngine.mqh`: added `#include Core/FTS_PreviousPeriodLevels.mqh` (correct
  path: `TimeframeEngine/FTS_PreviousPeriodLevels.mqh`), a `CFTSPreviousPeriodLevels m_previous_period_levels`
  member (value type, matching the class's existing sub-component pattern — `m_registry`, `m_synchronizer`,
  `m_mapper`, `m_new_bar_detector` are all value members too, not pointers), initialized in `Initialize()`
  right after `m_new_bar_detector.Initialize()` succeeds (`require_all_periods=false` — a deliberate,
  documented choice: a fresh account without a full month of history shouldn't make the whole snapshot
  invalid, just leave the missing period unavailable), and shut down in `Shutdown()`.
- Refreshed once per closed base-timeframe bar inside `RefreshAll()` (the correct cadence — D/W/M levels
  only change when a period actually completes, which the sub-component's own `Refresh()` already
  detects). A refresh failure is logged but does not fail `RefreshAll()` itself, matching the
  sub-component's own tolerance for partial availability.
- On a successful refresh, publishes `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` via
  `PublishCommittedContextEvent()`, gated by `m_config.publish_refresh_events && m_event_bus!=NULL`
  (reusing the engine's existing publish-gating config field rather than adding a new one).
- Added a public `GetPreviousPeriodLevelsSnapshot()` accessor on `CFTSTimeframeEngine` so any future
  consumer (Confirmation, Visualization, Integration) can retrieve the committed snapshot without
  reaching into the sub-component directly.

## Correction: Visualization-wiring sub-item descoped

While implementing the "wire the resulting snapshot into Visualization's `previous_levels` field"
acceptance item, direct reads found the original plan was based on an incomplete picture, the same way
F8 was. What actually exists:

- The `previous_levels` field at `Visualization/FTS_VisualizationEngine.mqh:1344` belongs to
  `SFTSVisualizationPart6GContext` (declared at line 1332) — **not** `SFTSVisualizationMarketAnalysis`,
  which is the struct `Integration::BuildVisualizationMarketAnalysis()` actually populates and has no
  `previous_levels` field at all. An edit was made assuming otherwise, caught before shipping (see
  compile log below), and reverted.
- `SFTSVisualizationPart6GContext` bundles `previous_levels` together with `market_context` (the
  MarketContext dealing-range data — the same engine Phase 06 activates) and is consumed by a distinct
  internal Visualization member (`part6g_context`, referenced at lines 3214/6976/7468) and a dedicated
  `RenderPart6GContext()` function (line 9227). `Integration/FTS_SystemIntegrationEngine.mqh` never
  references "Part6G" or "part6g" at all — this whole rendering pathway has no populator today, for the
  same underlying reason Phase 06 exists: it depends on MarketContext data that doesn't exist yet either.
- **Decision:** wiring Visualization's Part6G context correctly requires both this phase's snapshot and
  Phase 06's `SFTSMarketContextSnapshot` together, plus finding (or, if genuinely absent, justifying) the
  correct public entry point into Visualization's internal `part6g_context`/`RenderPart6GContext()` path.
  That is properly Phase 06's concern, not this one's — Phase 06's scope note has been updated to include
  it explicitly, so it isn't lost. This phase's own acceptance criteria below are adjusted accordingly.

## Acceptance criteria

- [x] `grep -rn "CFTSPreviousPeriodLevels\b" --include="*.mqh" .` shows an instantiation site inside `TimeframeEngine/FTS_TimeframeEngine.mqh`.
- [x] `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` has a real `PublishCommittedContextEvent()` call site.
- [ ] ~~Visualization's `previous_levels` field is populated~~ — **moved to Phase 06** (see correction above); the field in question belongs to `SFTSVisualizationPart6GContext`, not the struct this phase's data flows through.
- [x] Root EA compiles with 0 errors, 0 warnings — verified via `MetaEditor64.exe /compile` (see progress.md log for the exact result and the one real bug caught and fixed along the way: `CFTSLogger::Warn()` takes 3 parameters, not 4).
- [ ] Runtime smoke test showing non-zero, non-duplicate `PREVIOUS_LEVELS_COMMITTED` publish counts across a multi-day Strategy Tester run — not yet performed, requires a tester/attach session.
