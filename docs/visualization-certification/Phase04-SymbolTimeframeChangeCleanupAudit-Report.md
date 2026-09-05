# Program 21, Phase 04 — Symbol/Timeframe-Change Cleanup Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. 34/34 real-execution assertions pass (17 + 17,
across two permanent test files).**

## Objective

Per `PGM-21-visualization-dashboard.md` Phase 04: verify correct object cleanup and redraw on symbol or
timeframe change. Acceptance criterion: constructed symbol/timeframe-change scenarios leave no orphaned
objects. Certification requirement: scenario tests pass.

## 1. Scope carried forward from Program 20 Phase 05

Program 20 Phase 05 established, by direct code read and real execution, that this entire architecture —
Integration and everything it owns, including Visualization — has no in-process symbol/timeframe
re-synchronization mechanism. Both dimensions are handled exclusively via MT5's own full EA
unload/reload (`OnDeinit` then a fresh `OnInit`). Phase 01 of this program additionally confirmed
`SFTSVisualizationConfig` carries no `symbol`/`timeframe` field at all — Visualization is fully
chart-agnostic at construction time; it only validates a payload's symbol/timeframe against the live
chart's own `ChartSymbol()`/`ChartPeriod()` at render time. A script cannot change the live chart's own
symbol or period out from under itself mid-run, so — exactly as in Program 20 Phase 05 — the achievable,
honest real-execution proof is: prove `Shutdown()` genuinely leaves zero orphaned chart objects, and that
a freshly-reconstructed instance starts clean and renders correctly with no cross-instance contamination.

## 2. Test design and real-execution evidence

Phase 01 already established `Shutdown()`'s cleanup chain by direct code read: `Stop()` (if running) →
`ClearAll()` (deletes every registered object via `DeleteRecordAt()`, then calls
`CleanupOrphanedOwnedObjects()` — a full chart-level `ObjectsTotal()` scan for anything with the engine's
own prefix not already in the registry) → `PurgeForbiddenLegacyRendererObjects()` (another full
chart-level scan). This phase proves that chain empirically, using a verification method **independent of
the engine's own bookkeeping**: both permanent test files count real chart objects directly via
`ObjectsTotal()`/`ObjectName()` filtered by a dedicated test-only prefix, never trusting `ObjectCount()`
or the internal registry alone.

Two permanent test files were built, one per roadmap-named expected-test directory, sharing the identical
proof:

- `Tests/Scenario/SymbolChangeRedraw/FTS_Scenario_SymbolChangeRedraw_Phase04.mq5` — 17 assertions.
- `Tests/Scenario/TimeframeChangeRedraw/FTS_Scenario_TimeframeChangeRedraw_Phase04.mq5` — 17 assertions.

Each: confirms zero prefixed objects exist before the test starts; boots Instance A for real
(`Configure`→`Initialize`→`Start`), asserts its object registry starts empty right after `Initialize()`;
renders one displayable structure marker, confirming via direct `ObjectsTotal()` count that real chart
objects were actually created; calls `Shutdown()` and asserts **zero** real chart objects with the test
prefix remain anywhere on the terminal (**the core proof**); then repeats the full cycle with a brand-new
Instance B, additionally confirming it boots, renders, and shuts down cleanly with no contamination from
Instance A, leaving the chart clean again at the end.

**Result: 17/17 and 17/17 assertions pass, real execution, first attempt on both files.**

## 3. Conclusion

**No confirmed defect.** `Shutdown()`'s cleanup chain, already characterized by direct code read in Phase
01, is now confirmed by real execution at the terminal level (not just the engine's own internal
registry): after `Shutdown()`, zero chart objects with the engine's prefix remain, for both the symbol and
timeframe dimensions of this criterion, and a freshly-constructed instance boots and renders correctly
with zero contamination from a prior instance. This closes the loop MT5's own full-reload restart pattern
depends on — whatever the platform reconstructs after a symbol/timeframe-driven reload starts from a
verifiably clean chart.

## Next step

Phase 05: dashboard accuracy audit — verify every displayed dashboard value traces to a real committed
snapshot field, extending the `RenderRuntimeDashboard()` read from Phase 01 (header/market/trade/risk
cards) to the remaining permissions/gates/engine-count/diagnostics cards, then building a permanent unit
test proving no value is inferred or hardcoded where a committed value should be shown.
