# Phase 02 — Core/Visualization Layering Correction (F4)

**Status: COMPLETE. Compile-verified 0 errors, 0 warnings (MetaEditor64.exe /compile, 2026-07-22).**

## Scope

`Core/FTS_VisualizationRenderContext.mqh` currently `#include`s `Visualization/FTS_VisualizationEngine.mqh`
to reuse four payload struct definitions it does not own: `SFTSVisualizationMarketAnalysis`,
`SFTSVisualizationTradePlan`, `SFTSVisualizationPositionSnapshot`, `SFTSVisualizationRuntimeStatus`.
This phase relocates those struct definitions (and anything they transitively depend on, e.g.
`SFTSVisualizationStructureMarker`, `SFTSVisualizationFairValueGapZone` if referenced by them) into
`Core/FTS_VisualizationRenderContext.mqh`, and repoints `Visualization/FTS_VisualizationEngine.mqh` to
include Core for these types instead of defining them.

## Preconditions (must be read before editing)

- Full read of `Visualization/FTS_VisualizationEngine.mqh` struct section to enumerate every field and
  every transitive struct dependency of the four types being moved — a partial move that misses a
  dependent struct will not compile.
- Confirm no other file already defines a struct with the same name (duplicate-definition risk once
  relocated) via `grep -rn "^struct SFTSVisualization" --include="*.mqh" .`
- Re-read `Core/FTS_VisualizationRenderContext.mqh` and `Core/FTS_VisualizationSnapshotCoordinator.mqh`
  (already read in full during Phase 00) to confirm exactly which of the moved types they reference, so
  the relocation doesn't break their existing `Validate()`/`BuildFingerprint()` logic.

## Implementation steps

1. Cut the four struct definitions (and confirmed transitive dependents) out of
   `Visualization/FTS_VisualizationEngine.mqh`.
2. Paste them into `Core/FTS_VisualizationRenderContext.mqh`, placed before their first use in that
   file, preserving field order and logic exactly (no semantic changes).
3. Remove `#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>` from
   `Core/FTS_VisualizationRenderContext.mqh`.
4. Add `#include <Failure_To_Success/Core/FTS_VisualizationRenderContext.mqh>` to
   `Visualization/FTS_VisualizationEngine.mqh` (or confirm it already has a path to Core types it can
   extend — check `Core/FTS_Types.mqh` is still included directly since Visualization also uses it for
   other purposes).
5. Verify include-guard (`#ifndef`/`#define`) consistency — no double-definition errors when both files
   are included together via `Integration/FTS_SystemIntegrationEngine.mqh`.
6. Re-run the full include-graph extraction and confirm `Core/` has zero remaining dependencies on
   any file outside `Core/`.

## Note on sequencing

This phase has no technical dependency on Phase 01 (different files entirely). It is sequenced second
only so that Phase 01's EventBus wiring — the higher-value fix — lands and is verified independently
before a second, unrelated change set is introduced, keeping each verified compile checkpoint small and
attributable to one change.

## Out of scope for this phase

- No change to Visualization's rendering logic, object lifecycle, or dashboard behavior.
- No change to the render-context provenance/fingerprint validation logic itself — only where the payload types are defined.

## What was actually done

- Confirmed the precise dependency closure by direct read, not assumption: 7 enums
  (`ENUM_FTS_VISUALIZATION_STRUCTURE_TYPE`, `_ANALYSIS_DIRECTION`, `_LIQUIDITY_TYPE`,
  `_ORDER_BLOCK_TYPE`, `_FVG_TYPE`, `_TRADE_DIRECTION`, `_HEALTH`) and 10 structs
  (`SFTSVisualizationStructureMarker`, `LiquidityLevel`, `OrderBlockZone`, `FairValueGapZone`,
  `MarketAnalysis`, `TakeProfit`, `TradePlan`, `PartialCloseRecord`, `PositionSnapshot`,
  `RuntimeStatus`) — confirmed via targeted grep that `SFTSVisualizationPart6GContext` and the
  various `*Result` types were NOT referenced by either Core file and correctly stayed put.
- Moved all 17 in dependency order into `Core/FTS_VisualizationRenderContext.mqh`, in the same
  interleaved positions relative to what stays (Part6GContext, MarketAnalysisResult,
  PositionResult, TradePlanResult, Dashboard* structs all remain in Visualization untouched).
- The six `FTS_VISUALIZATION_MAX_*` array-size constants used by the moved structs are also used
  extensively elsewhere in Visualization (its own engine-class internals, unrelated rendering code)
  — confirmed by grep before deciding **not** to move them, only duplicate them with `#ifndef`
  guards in both files so either include order is safe.
- Removed `#include Visualization/FTS_VisualizationEngine.mqh` from
  `Core/FTS_VisualizationRenderContext.mqh`; added `#include Core/FTS_VisualizationRenderContext.mqh`
  to `Visualization/FTS_VisualizationEngine.mqh`.
- **Caught and fixed a real issue mid-implementation:** the first compile pass came back with 6
  `warning 30: macro ... redefinition` (0 errors) — MQL5 warns on identical macro redefinition, not
  just conflicting redefinition, contrary to what I'd assumed. Fixed by wrapping Visualization's
  original six `#define` lines in matching `#ifndef` guards.

## Acceptance criteria

- [x] `grep -oP '#include\s+["<]\K[^">]+' Core/FTS_VisualizationRenderContext.mqh` shows no path under `Visualization/`.
- [x] `grep -rln "#include.*Visualization/" Core/` returns nothing — confirmed zero remaining Core→Visualization dependencies anywhere in `Core/`.
- [x] Root EA compiles with 0 errors, 0 warnings — verified via `MetaEditor64.exe /compile`: `Result: 0 errors, 0 warnings, 47396 ms elapsed`.
- [ ] Visualization renders identically before/after on a fixed chart/session — not yet performed (requires a runtime/Strategy Tester session); this was a pure type relocation with no field or logic changes, so no behavioral difference is expected.
