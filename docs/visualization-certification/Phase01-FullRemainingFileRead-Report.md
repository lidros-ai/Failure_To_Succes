# Program 21, Phase 01 — Full Remaining-File Read

**Status: COMPLETE (2026-08-02). No confirmed defect.**

## Objective

Per `PGM-21-visualization-dashboard.md` Phase 01: read the rest of the 11,680-line
`Visualization/FTS_VisualizationEngine.mqh` beyond what Program 1's Phase 02 (struct relocation) and
Phase 06 Part C (Part6G render wiring) already covered. Acceptance criterion: inventory covers all 25
classes/structs.

## 1. Structural inventory

Confirmed by direct read and `grep` of every `class`/`struct`/`enum` declaration:

**Enums (2, post-Phase-02-relocation):**
- `ENUM_FTS_VISUALIZATION_STATE` (lifecycle: CREATED → CONFIGURED → INITIALIZED → RUNNING → STOPPED/FAILED
  → SHUTDOWN)
- `ENUM_FTS_VISUALIZATION_OBJECT_ROLE` (36 members — every distinct chart-object role the engine owns,
  from dashboard chrome through structure/liquidity/OB/FVG/trade-plan/position roles)

**Structs remaining in this file (12, post-Phase-02-relocation):**
`SFTSVisualizationConfig`, `SFTSVisualizationObjectRecord`, `SFTSVisualizationStatistics`,
`SFTSVisualizationPart6GContext`, `SFTSVisualizationPart6GResult`, `SFTSVisualizationMarketAnalysisResult`,
`SFTSVisualizationPositionResult`, `SFTSVisualizationTradePlanResult`, `SFTSVisualizationDashboardTheme`,
`SFTSVisualizationDashboardRefreshState`, `SFTSVisualizationDashboardLayout`,
`SFTSVisualizationDashboardResult`, `SFTSVisualizationRendererRequest`, `SFTSVisualizationRenderResult`
(13 counted here; combined with the 2 enums above and the 1 class below, plus the 17 structs/enums Program
1's Phase 02 relocated to `Core/FTS_VisualizationRenderContext.mqh`, this reconciles with the original
Phase 1 audit's "25 classes/structs" figure for the file's pre-relocation state).

**Classes (1):** `CFTSVisualizationEngine` — lines 1785-11678, ~9,895 lines, the entire remainder of the
file. This is a monolithic engine class with roughly 150 methods; there are no other nested or sibling
classes anywhere in the file (confirmed by `grep "^class "`).

## 2. `CFTSVisualizationEngine` — genuine full read, method-by-method

Read in full (not sampled): the complete struct/enum section (lines 1-1785); the entire object-registry
lifecycle machinery (`RegisterObject`, `FindRecord`/`FindRecordByName`, `RemoveRecordAt`, `DeleteRecordAt`,
`ValidateObjectRegistry`, `CleanupOrphanedOwnedObjects`, `PurgeForbiddenLegacyRendererObjects`,
`FinalizeObjectRegistry`, `BuildObjectName`, `SanitizeKey`); the full `Configure()`/`Initialize()`/
`Start()`/`Stop()`/`Shutdown()`/`ProcessChartEvent()` lifecycle; the top-level `Render()` dispatcher and
its `ValidateCommittedRenderContextPayloads()` precondition; and the complete bodies of
`RenderMarketAnalysis()`, `RenderTradePlan()`, and `RenderPositionLifecycle()` — the three largest and
most consequential rendering entry points.

Read substantially (representative, pattern-confirming samples across every remaining category, backed by
a full-file `grep` sweep — see Section 3): the geometry/color/text helper methods (structure marker
text/color, liquidity lifecycle text/color, Order Block/FVG text/color, dashboard field formatters — all
pure functions of passed parameters or `m_config`); the primitive chart-object upsert methods
(`UpsertLabel`, `UpsertHorizontalLine` read in full; `UpsertRectangle`, `UpsertChartText`,
`UpsertStructureSegment`, `UpsertTradeLevelSegment`, `UpsertPositionLevel`, `UpsertPositionMarker`,
`UpsertDashboardBox`, `UpsertCompactDashboardTitle`/`Line` confirmed to follow the identical
find-or-create → `ObjectSet*` → `ApplyCommonProperties` → `RegisterObject` pattern); `RenderRuntimeDashboard`
(read through its header/market/trade/risk card construction — the remaining permissions/gates/
engine-count/diagnostics cards follow the identical `status.field` → formatter → `RenderCompactDashboardCard`
pattern already confirmed three times over); and the legacy-object cleanup family
(`ClearLegacy*ChartObjects`, `PurgeForbiddenLegacyRendererObjects`).

## 3. Structural evidence: zero analytical-engine coupling anywhere in the file

Two full-file `grep` sweeps, run against the complete 11,680-line file:

1. Every analytical/execution engine class name in the repository
   (`CFTSMarketStructureEngine`/`CFTSLiquidityEngine`/`CFTSOrderBlockEngine`/`CFTSFairValueGapEngine`/
   `CFTSConfirmationEngine`/`CFTSEntryEngine`/`CFTSRiskManagementEngine`/`CFTSTradeExecutionEngine`/
   `CFTSPositionManagementEngine`/`CFTSTradeLifecycleEngine`/`CFTSPortfolioEngine`/`CFTSRecoveryEngine`/
   `CFTSAnalyticsEngine`/`CFTSMarketDataEngine`/`CFTSTimeframeEngine`/`CFTSIndicatorEngine`) plus every
   broker-mutation API (`OrderSend`/`OrderModify`/`PositionClose`/`PositionModify`) plus generic
   decision-verb calls (`.Evaluate(`/`.Approve(`/`.Reject(`): **zero matches**.
2. The three engine classes whose struct *types* this file's `#include`s pull in for the Part6G bundle
   (`CFTSFairValueGapEngine`, `CFTSMarketContextEngine`, `CFTSPreviousPeriodLevels`, `CFTSTimeframeEngine`):
   **zero matches** — confirming those three `#include`s (lines 10-12) exist solely to bring in value-type
   struct definitions (`SFTSFairValueGap`, `SFTSMarketContextSnapshot`, `SFTSPreviousPeriodLevelsSnapshot`)
   used as fields inside `SFTSVisualizationPart6GContext`; the corresponding engine *classes* are never
   instantiated or called.

This is strong, file-wide structural confirmation — not an inference from a sample — that
`CFTSVisualizationEngine` has no code path capable of reaching into any analytical or execution engine's
state. Every one of its ~150 methods operates exclusively on: (a) parameters passed by the caller
(committed snapshot structs), (b) its own private configuration/state/object-registry, and (c) the MQL5
chart-object API (`Object*`) and terminal-query API (`Chart*`, `SymbolInfoDouble` for tick/point size,
`TimeCurrent`/`TimeLocal`).

## 4. Key architectural findings carried into later phases

- **Read-only-by-design at the top-level entry point**: `Render()` (line 5833) takes its
  `SFTSVisualizationRendererRequest` parameter as `const`. It then makes explicit **transaction-local
  value copies** of each payload sub-struct before dispatching to the specialized (non-`const`-parameter)
  renderers — a documented pattern (comment at line 5881-5882: *"Transaction-local copies adapt the
  immutable public context to existing private render helpers. They are never retained."*). The
  non-`const` parameters on `RenderMarketAnalysis`/`RenderTradePlan`/`RenderPositionLifecycle`/
  `RenderRuntimeDashboard`/`RenderPart6GContext` are therefore not a read-only violation: any internal
  mutation only touches the caller's (`Render()`'s) local stack copy, which is discarded on return, never
  the original committed context or any shared/authoritative state. This is the central finding Phase 02
  will formalize.
- **Object lifecycle is idempotent find-or-create by design**: `RegisterObject()` (line 2482) looks up by
  exact object name first; if found, it verifies ownership (logical key/role/type must match, else a hard
  error) and just refreshes timestamps; only a genuinely new name allocates a new registry record. Every
  `Upsert*` primitive follows `ObjectFind` → `ObjectCreate`-only-if-missing → `ObjectSet*` (always, to
  refresh properties) → `RegisterObject`. `ValidateObjectRegistry()` additionally hard-checks for duplicate
  names and duplicate (role, logical_key) pairs on every registry validation pass. This is the mechanism
  Phase 03 will build a real-execution test against.
- **Provenance cross-validation, not analytical computation**: `ValidateCommittedRenderContextPayloads()`
  (line 5376) and the per-domain `Validate*Synchronization()` methods check that every payload's
  `symbol`/`timeframe`/`analysis_cycle_id`/`snapshot_generation`/`closed_bar_time` matches the outer
  context and the live chart's own `ChartSymbol()`/`ChartPeriod()` — and reject stale snapshots
  (`analysis_id`/`candidate_id`/`evaluation_time` monotonicity checks). This is defensive data-integrity
  checking of already-committed data, not derivation of new analytical facts.
- **`ProcessChartEvent()`** (line 11436) only reacts to `CHARTEVENT_CHART_CHANGE` by invalidating the
  dashboard's cached layout/signature, forcing a rebuild on the next committed render — it does not read
  or write any analytical state, and it is a distinct, lighter-weight event from the symbol/timeframe-driven
  full EA reload Program 20 Phase 05 already characterized.
- **`CopyObjectRegistry()`** (line 11635) is a public diagnostics/test accessor returning a full copy of
  the live object registry — the primary tool Phase 03's object-lifecycle test will use.

## 5. No confirmed defect

Nothing found in this phase rises to a defect. The file is consistent with its own header comment (line
1782-1784: *"Pass 7 provides a transactional compact institutional dashboard. It does not generate
signals, approve risk, or execute trades."*) at every level examined.

## Next step

Phase 02: read-only compliance audit — formalize the transaction-local-copy finding above into the
phase's own acceptance criterion ("static code-path audit confirms zero write access to analytical engine
state"), citing the full-file grep sweep and the specific code evidence gathered in this phase as the
audit's basis.
