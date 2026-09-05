# Program 21, Phase 05 — Dashboard Accuracy Audit

**Status: COMPLETE (2026-08-02). No confirmed code defect in Visualization's own logic. One confirmed
platform-behavior finding (silent OBJ_LABEL text truncation), documented and deferred per explicit user
decision. 13/13 real-execution assertions pass.**

## Objective

Per `PGM-21-visualization-dashboard.md` Phase 05: verify every displayed value traces to a real committed
snapshot field. Acceptance criterion: no dashboard value is inferred or hardcoded where a committed value
should be shown. Certification requirement: unit test passes.

## 1. Completing the `RenderRuntimeDashboard()` read

Phase 01 had read the method's header/market/trade/risk card construction (lines 10472-10871). This phase
completed the read through the method's end (line 11104): the Order Block, Fair Value Gap, and Liquidity
cards, and the footer. Every value confirmed traces directly to a `status.` field (the passed-in
`SFTSVisualizationRuntimeStatus`) — `status.order_block_count`, `status.liquidity_level_count`,
`status.market_analysis_gate_open`, `status.confirmation_status`/`entry_status`/`risk_status`/
`execution_status`, `status.active_candidate_id`, `status.displayed_take_profit_price`/`_2_price`/
`_3_price`, `status.evaluation_time` — formatted via the pure text/color helpers already catalogued
(`DashboardFieldLine`, `GateText`, `DashboardTextStatusColor`, etc.), never computed. The struct's own
header comment (`Core/FTS_VisualizationRenderContext.mqh`, line 1287-1289) states this design intent
explicitly: *"These are populated by SystemIntegration from their owning runtime engines. Visualization
formats and displays them but never recalculates them."*

## 2. Real-execution proof

New permanent test:
`Tests/Unit/Visualization/DashboardAccuracy/FTS_Test_Visualization_DashboardAccuracy_Phase05.mq5`.
Renders a hand-built `SFTSVisualizationRuntimeStatus` with uniquely-tagged marker values through the real
engine, then reads back the **actual rendered chart-object text** via `ObjectGetString(OBJPROP_TEXT)` —
not the engine's own internal state — and compares it byte-for-byte to the exact string those same source
fields should produce.

The primary target is the dashboard footer's right-hand cell: a verbatim `StringFormat("CONF %s | ENTRY
%s | RISK %s | EXEC %s", ...)` of four status fields with zero numeric or geometric transformation — the
least-transformed, most direct case in the whole rendering path. **Result: byte-for-byte match, real
execution, confirmed after a correction (Section 3).**

## 3. Significant finding: silent 63-character truncation of `OBJ_LABEL` text (platform behavior)

The test's first attempt (using long, uniquely-tagged marker strings) failed:
`THE_CORE_PROOF_footer_right_traces_to_committed_status_fields` reported the actual rendered text was
truncated mid-word at exactly 63 characters, even though `ObjectSetString(OBJPROP_TEXT)` had reported
`result=true, error=0`.

Investigated with an isolated diagnostic script
(`Tests/Unit/Visualization/DashboardAccuracy/FTS_Diag_ObjLabelTextLength.mq5`) that creates a raw
`OBJ_LABEL` via bare `ObjectCreate`/`ObjectSetString`/`ObjectGetString` calls with **zero** connection to
`CFTSVisualizationEngine` or any FTS code. Real execution against the live terminal confirmed the
identical 63-character truncation on the raw object: `test_text length=79` →
`ObjectSetString(...) result=true error=0` → `read_back length=63`, cut off mid-word. A grep of
`FTS_VisualizationEngine.mqh` for any truncation logic applied to *text* content (as opposed to the
already-documented 63-char *name* truncation in `BuildObjectName()`) found none — confirming this is a
genuine MT5 terminal-build platform behavior, not a defect in Visualization's own code.

**Practical risk**: nothing in the production code currently guards dashboard text against this ceiling.
With realistic short status words the footer typically stays under 63 characters, but any dashboard
`OBJ_LABEL` text field that grows past it — a longer real status string, a busier footer-left line, a
denser card line — would be silently and invisibly cut off for the trader, since `ObjectSetString` reports
success regardless.

**User decision (2026-08-02, AskUserQuestion)**: "Document as confirmed finding, defer the fix
(Recommended)." No production code change this session. The test's marker strings were shortened to stay
safely under the confirmed ceiling so the intended acceptance criterion (traceability) could be
demonstrated cleanly, independent of this separate platform-behavior finding. Re-run: 13/13 pass.

## 4. Conclusion

**No confirmed defect in Visualization's own rendering logic.** Every dashboard value traced to this
phase's audit — across the full `RenderRuntimeDashboard()` method (Phase 01 + this phase) and confirmed by
real execution reading back actual rendered chart-object text — derives directly from a committed
`SFTSVisualizationRuntimeStatus` field, never inferred or hardcoded.

**One confirmed, real platform-behavior finding is carried forward, undecided beyond "document and
defer"**: MT5 `OBJ_LABEL` objects on this terminal build silently truncate `OBJPROP_TEXT` at 63 characters
with no error signal, and Visualization's dashboard rendering code has no guard against it. This is
recorded here as a discovery item for a future remediation pass (e.g., adding an explicit
length-safety/ellipsis guard before every dashboard `ObjectSetString(OBJPROP_TEXT, ...)` call, or widening
susceptible fields' object type), not addressed in this program.

## Next step

Phase 06: test coverage — consolidate and batch-verify the full permanent Program 21 test suite (Phase 03,
04 ×2, and 05) in a single real-execution run.
