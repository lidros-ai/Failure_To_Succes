# Program 21, Phase 03 — Object Lifecycle Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. 20/20 real-execution assertions pass.**

## Objective

Per `PGM-21-visualization-dashboard.md` Phase 03: verify deterministic naming and no duplicate/orphaned
objects. Acceptance criterion: a repeated render cycle never accumulates duplicate objects. Certification
requirement: unit test passes.

## 1. Test design

New permanent test:
`Tests/Unit/Visualization/ObjectLifecycle/FTS_Test_Visualization_ObjectLifecycle_Phase03.mq5`. Constructs
and drives the real `CFTSVisualizationEngine` against the live chart (real `Configure`/`Initialize`/
`Start`, real chart-object creation via `Render()`, real `Shutdown()` cleanup). Performs no trading of any
kind.

Renders a single committed Market Analysis context — one active, displayable Swing-High structure
marker — through the real engine three times in a row:

1. **Fresh render** of a brand-new committed context. Records the object count and a full registry copy.
2. **Identical idempotent replay** — the exact same marker identity, same price, same cycle. Asserts the
   object count is unchanged from step 1 (**the core proof**) and the registry still contains zero
   duplicate names and zero duplicate `(role, logical_key)` pairs.
3. **In-place update** — the same marker identity (`marker_id`) with a different price. Asserts the object
   count is still unchanged from step 1 (proving the existing chart object was updated, not
   deleted-and-recreated) and the registry remains duplicate-free.

A final check confirms deterministic naming directly: the marker's registered object name is identical
across the first and third render (same role + same logical key derived from the same `marker_id`).

## 2. Real-execution result

**20/20 assertions pass**, after one test-authoring correction (Section 3). The core proof
(`THE_CORE_PROOF_no_growth_on_identical_rerender`) and the in-place-update proof
(`no_growth_on_in_place_update`) both passed on the corrected run, along with all duplicate-name and
duplicate-ownership checks across all three renders and the deterministic-naming check.

## 3. Test-authoring correction (not a production defect)

The first attempt found `ObjectCount()==0` after a render that itself reported `successful=true` and
`market_analysis_processed=true` — i.e., the render pipeline ran cleanly but created zero chart objects.
Root-caused by reading `ShouldRenderStructureMarker()` (line 4095) in full: a non-break structure marker
is only displayable if its text (from `StructureMarkerText()`) is either a "significant swing label"
(`HH`/`HL`/`LH`/`LL`) or a "raw swing label" (`SH`/`SL`) *and* `show_raw_swing_labels` is enabled (default
`false`). My hand-built test marker left `label` empty, so `StructureMarkerText()` fell through to the raw
`"SH"` derived from `structure_type` alone — filtered out by the default config. Fixed by setting
`structure_markers[0].label="HH"` (Higher High), a realistic, always-displayable classification. This is
exactly the config-driven display-gating behavior Phase 01 already catalogued, not a defect — the fix
simply builds more representative test data.

## 4. Conclusion

**No confirmed defect.** The object-registry mechanism documented in Phase 01 (`RegisterObject()`'s
find-or-create-by-deterministic-name pattern, `ValidateObjectRegistry()`'s duplicate-name and
duplicate-ownership hard checks) is now confirmed by real execution, not just static reading: a repeated
render of an identical committed context never grows the object count, an in-place update of the same
logical object updates it rather than duplicating it, and the deterministic object-naming scheme is
stable across independent render calls.

## Next step

Phase 04: symbol/timeframe-change cleanup audit — verify correct object cleanup and redraw on a
symbol/timeframe change, building on Program 20 Phase 05's established finding that this architecture
handles symbol/timeframe changes exclusively via MT5's own full program reload (`Shutdown()` then a fresh
`Configure()`/`Initialize()`/`Start()`), not an in-process re-synchronization path.
