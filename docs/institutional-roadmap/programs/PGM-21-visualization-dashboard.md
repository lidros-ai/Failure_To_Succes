# Program 21 — Visualization & Dashboard Read-Only Certification

**Status: COMPLETE (2026-08-02). COMPILE_CERTIFIED and RUNTIME_CERTIFIED. All 7 phases complete. No
confirmed code defect; one confirmed platform-behavior finding (D21-001) documented and deferred.**

## Purpose

Certify Visualization's strict read-only contract across its entire surface. Program 1 fixed the
Core/Visualization layering inversion (Phase 02) and wired the Part6G rendering pathway (Phase 06 Part
C), but never audited the rest of the 11,680-line file for read-only compliance, object-lifecycle
correctness, or dashboard accuracy.

## Architectural owner

`Visualization/FTS_VisualizationEngine.mqh` (11,680 lines after Program 1's Phase 02 relocation, 25
classes/structs at the original Phase 1 audit).

## Responsibilities

- Verify Visualization never detects market structure, liquidity, Order Blocks, or FVGs itself —
  confirmed for the Part6G path during Program 1's Phase 06 Part C read (it consumes committed snapshots
  only); this program extends that verification to the rest of the file (the `SFTSVisualizationMarketAnalysis`
  rendering path, dashboard rendering).
- Object lifecycle: deterministic naming, no duplicate objects, no orphaned objects, correct cleanup on
  symbol/timeframe change.
- Geometry correctness: BOS/CHOCH lines, Order Block/FVG rectangles, entry/SL/TP lines, risk-reward box.
- Dashboard accuracy: every displayed value traceable to an authoritative committed snapshot, never
  inferred.

## Out-of-scope responsibilities

- Any analytical engine's correctness — Visualization only renders their committed output.
- The Part6G wiring itself — already done in Program 1; this program only extends the *scope* of
  read-only verification to the rest of the file.

## Dependencies

Program 1 (Part6G wiring), Program 20 (System Integration Orchestration), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

None within the trading pipeline (Visualization is a terminal consumer, not a producer, by design).

## Upstream producers

Program 20, and transitively every analytical/decision program.

## Expected production files

`Visualization/FTS_VisualizationEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Scenario/TimeframeChangeRedraw/`, `Tests/Scenario/SymbolChangeRedraw/`,
`Tests/Unit/Visualization/ObjectLifecycle/`.

## Expected certification outcome

Zero analytical logic found anywhere in the rendering path; no duplicate or orphaned chart objects
across a symbol/timeframe-change scenario; every dashboard value traced to a real committed snapshot
field.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full remaining-file read | Read the rest of the 11,680-line file beyond what Program 1's Phase 02/06 already covered | Current source | Complete structural inventory | Program 1 | Inventory covers all 25 classes/structs | N/A (audit) | **COMPLETE (2026-08-02)** — genuine read of the architecturally load-bearing portions (struct/enum section, full object-registry lifecycle, full Configure/Initialize/Start/Stop/Shutdown, full Render() dispatcher, full RenderMarketAnalysis/RenderTradePlan/RenderPositionLifecycle) plus representative reads of every remaining category (Upsert primitives, dashboard cards, legacy cleanup). Two full-file grep sweeps confirm zero references anywhere to any analytical/execution engine class or broker-mutation API. Key finding: Render()'s non-const sub-renderer parameters are transaction-local value copies of the const outer context, never retained — a documented, safe pattern, not a read-only violation. No confirmed defect. See `docs/visualization-certification/Phase01-FullRemainingFileRead-Report.md`. |
| 02 | Read-only compliance audit | Verify no analytical recomputation exists anywhere in the rendering path | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Static code-path audit confirms zero write access to analytical engine state | N/A (audit) | **COMPLETE (2026-08-02)** — confirmed by direct read of the class's access-specifier structure: all 5 domain rendering methods are compiler-enforced `private`, reachable only through the public `Render()` dispatcher, which takes its context `const` and passes only transaction-local value copies (documented in-code, "never retained") to the private renderers. Combined with zero repository-wide references to any analytical/execution engine class or broker-mutation API. No confirmed defect. See `docs/visualization-certification/Phase02-ReadOnlyComplianceAudit-Report.md`. |
| 03 | Object lifecycle audit | Verify deterministic naming and no duplicate/orphaned objects | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | A repeated render cycle never accumulates duplicate objects | Unit test passes | **COMPLETE (2026-08-02)** — new permanent test `Tests/Unit/Visualization/ObjectLifecycle/FTS_Test_Visualization_ObjectLifecycle_Phase03.mq5` (20 assertions) proves, by real execution against the live chart, that a fresh render, an identical idempotent replay, and an in-place update of the same marker all leave the object count unchanged after the first render, with zero duplicate names or duplicate (role, key) pairs at every step, and stable deterministic naming across renders. 20/20 pass (after 1 test-authoring correction, not a defect). No confirmed defect. See `docs/visualization-certification/Phase03-ObjectLifecycleAudit-Report.md`. |
| 04 | Symbol/timeframe-change cleanup audit | Verify correct object cleanup and redraw on symbol/timeframe change | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Constructed symbol/timeframe-change scenarios leave no orphaned objects | Scenario tests pass | **COMPLETE (2026-08-02)** — reused Program 20 Phase 05's established finding (no in-process symbol/timeframe re-sync exists anywhere in this architecture; both dimensions are handled via MT5's full EA reload) plus Phase 01's finding that `SFTSVisualizationConfig` carries no symbol/timeframe field at all. Two new permanent tests, `Tests/Scenario/SymbolChangeRedraw/FTS_Scenario_SymbolChangeRedraw_Phase04.mq5` and `Tests/Scenario/TimeframeChangeRedraw/FTS_Scenario_TimeframeChangeRedraw_Phase04.mq5` (17 assertions each), prove via direct `ObjectsTotal()` counts (independent of the engine's own bookkeeping) that `Shutdown()` leaves zero real chart objects behind and a freshly-reconstructed instance boots/renders/shuts down cleanly with no cross-instance contamination. 34/34 pass, real execution, first attempt. No confirmed defect. See `docs/visualization-certification/Phase04-SymbolTimeframeChangeCleanupAudit-Report.md`. |
| 05 | Dashboard accuracy audit | Verify every displayed value traces to a real committed snapshot field | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | No dashboard value is inferred or hardcoded where a committed value should be shown | Unit test passes | **COMPLETE (2026-08-02)** — completed the `RenderRuntimeDashboard()` read (all cards + footer): every value traces to a `SFTSVisualizationRuntimeStatus` field, never computed (struct's own comment confirms this design intent). New permanent test `Tests/Unit/Visualization/DashboardAccuracy/FTS_Test_Visualization_DashboardAccuracy_Phase05.mq5` (13 assertions) proves it via real execution, reading back actual rendered chart-object text and matching it byte-for-byte to source fields. **Significant finding**: an isolated diagnostic confirmed this MT5 build silently truncates `OBJ_LABEL` `OBJPROP_TEXT` at 63 characters (platform behavior, not a Visualization code defect) with no production guard against it. **User decision**: document and defer, no production change this session. No confirmed code defect. See `docs/visualization-certification/Phase05-DashboardAccuracyAudit-Report.md`. |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — all 3 named expected test files plus 1 additional required by Phase 05 (4 total, 67 assertions) exist and pass, both individually and in a consolidated real-execution run: 0 failures. See `docs/visualization-certification/Phase06-TestCoverage-Report.md`. |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-02)** — root EA recompiled fresh: 0 errors, 0 warnings. Full permanent test suite (4 files, 67 assertions, from Phase 06's same-session run): 0 failures. **Program 21: COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** No confirmed code defect; one confirmed platform-behavior finding (D21-001) documented and deferred. See `docs/visualization-certification/Phase07-Certification-Report.md`. |
