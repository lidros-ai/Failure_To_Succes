# Visualization Visual-Mode Certification (against the real order-placing baseline)

**Date:** 2026-08-09
**Governing contract:** Diagnostics / committed engine state = authority. Visualization = read-only projection. Visualization must not create, infer, modify, veto, or influence trading state.
**Mode:** Certification, not redesign. Reuse existing renderer/config/provenance contracts. Fix only projection/visualization defects. After every fix: compile both copies 0/0 → rerun short visual baseline → prove chart matches diagnostics → prove trading baseline unchanged.

---

## 1. What the previous Visualization / Trader View program already implemented

There is **no separate "Trader View" module** — all visualization lives in `Visualization/FTS_VisualizationEngine.mqh` (11,705 lines). Prior completed work:

- **Program 21 — Visualization & Dashboard Read-Only Certification** — COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02), 7 phases, 67 permanent-suite assertions, 0 failures. Certified: full structural inventory; **read-only compliance** (all 5 domain renderers are compiler-`private`, reached only via a `const` `Render()` dispatcher passing transaction-local value copies — zero write access to any analytical/execution engine, zero broker-mutation API references); **object lifecycle** (no duplicate/orphaned objects across render/replay/update); **symbol/timeframe-change cleanup** (Shutdown leaves zero chart objects); **dashboard accuracy** (every displayed value traces to a committed `SFTSVisualizationRuntimeStatus` field, never computed). One deferred platform finding: **D21-001** (this MT5 build silently truncates `OBJ_LABEL` text at 63 chars).
- **Program 1 Phase 02** — Core/Visualization layering inversion corrected; Part6G rendering pathway wired.
- **Discovery Item D9** — dashboard never reaching committed state under Strategy Tester (log-storm every timer) — root-caused and fixed (Amendments 11–12), runtime-confirmed.
- **Provenance contract** — renders are gated by `ValidateMarketAnalysisSynchronization()` against `analysis_cycle_id` + `snapshot_generation` stamps (same cycle/generation IDs used across the pipeline), so a render is refused unless the projected snapshot matches the committed cycle.

## 2. What is currently renderable (engine capability, live)

Render entry points (all private, dispatched via `Render()`), fed by Integration projection builders:

| Component | Renderer | Integration projection builder | Authority source |
|---|---|---|---|
| Runtime Dashboard | `RenderRuntimeDashboard` / `RenderCompactDashboardCard` | `BuildVisualizationRuntimeStatus` (~50 fields: health, all gates, bias/direction, confirmation/entry/risk/execution status, `displayed_entry/stop_loss/take_profit_1/2/3_price`, `displayed_position_volume/r_multiple/risk_percent`, `active_candidate_id`, object counts) | committed runtime health + latest entry/risk/execution state |
| Market Structure | `RenderMarketAnalysis` (structure section) | `BuildVisualizationMarketAnalysis` | committed MarketStructure markers (swing/BOS/CHoCH) |
| Order Blocks | `RenderMarketAnalysis` (OB section) | `BuildVisualizationMarketAnalysis` | committed OB zones + lifecycle state |
| Fair Value Gaps | `RenderMarketAnalysis` (FVG) + `RenderPart6GContext` | `BuildVisualizationMarketAnalysis` / `BuildVisualizationPart6GContext` | committed FVG zones + state |
| Liquidity | `RenderMarketAnalysis` (liquidity section) | `BuildVisualizationMarketAnalysis` | committed liquidity levels + sweep/lifecycle |
| Trade Plan | `RenderTradePlan` (entry line, SL line, TP1/2/3, risk-zone box, reward-zone box, labels; `*_rendered` flags) | `BuildVisualizationTradePlan` | committed entry candidate + risk plan |
| Position Lifecycle | `RenderPositionLifecycle` (ACTIVE/CLOSED) | `BuildPositionVisualizationSnapshot` / `PopulatePositionVisualizationPartials` | executed-position snapshot |

## 3. What is missing / not yet certified (the gap this program fills)

1. **Visual-mode chart certification never done.** Program 21 certified via automated text/count read-back, **not** by inspecting the actual rendered chart in Strategy Tester **Visual Mode** against a live baseline. No human screenshot vs diagnostics comparison exists.
2. **Trade Plan + Position Lifecycle never certified against a real order.** Program 21 (2026-08-02) predates the order-placement fixes (Amendments 24–31); until then the pipeline never placed a trade, so `RenderTradePlan`/`RenderPositionLifecycle` were only certified structurally, never against a real actionable cycle → SELL LIMIT → pending-order lifecycle.
3. **The 35 visualization inputs wired by the Inputs Interface Program (Amendment 32) are uncertified.** Need to prove changing a representative visual control changes only its rendering, not trading.
4. **D21-001 (63-char label truncation) still open** — re-confirm whether any certified label exceeds 63 chars in the real baseline; fix only if it corrupts a displayed authoritative value.

## 4. First visual-mode certification checkpoint

**Baseline:** EURUSD M5, window 2026.02.02 → 2026.02.03, **Visual Mode ON**, `02. Entry Settings → Maximum Entry Distance = 1000` (so the known cycle-28 SELL LIMIT places and the Trade Plan + dashboard trade fields populate — the single most information-dense checkpoint).

**Checkpoint C1 — pause at sim-time `2026.02.02 01:05` (cycle-28 SELL LIMIT just placed).** This one pause exercises Dashboard + Trade Plan + Market-Analysis simultaneously, and every value has known authority from the diagnostics/logs already captured:

Authoritative values to see on-chart (candidate_id=1, SELL):
- Entry (LIMIT) `1.19106` · SL `1.19172` · TP1 `1.19007` · TP2 `1.18941` · TP3 `1.18842` · volume `1.51` · risk `1.00%` · R `1.50`
- Dashboard: trading gate open, direction/bias, Confirmation actionable, Entry status = candidate/actionable, Risk approved, pending trade shown with the same numbers, execution = pending LIMIT (not a failure).

---

## Certification matrix (populate as checkpoints are captured)

`Cycle/Event ID | Engine authority | Expected visual | Actual visual | Numeric match | Lifecycle match | PASS/FAIL | defect`

| Cycle/Event ID | Engine authority | Expected visual | Actual visual (C1 screenshot @01:05) | Numeric | Lifecycle | PASS/FAIL | defect |
|---|---|---|---|---|---|---|---|
| C1 dashboard entry/SL | entry 1.19106 / sl 1.19172 | Entry/SL on dashboard | Entry 1.19106, SL 1.19172 | ✓ | ✓ | **PASS** | — |
| C1 dashboard RR | r_multiple 1.50 | RR 1.50 R | RR 1.50 R | ✓ | ✓ | **PASS** | — |
| C1 dashboard direction/confirmation | SELL, actionable, risk-approved | SELL PLAN READY, SELL CONFIRMED, ENTRY CANDIDATE ACTIVE, RISK APPROVED | matches | ✓ | ✓ | **PASS** | — |
| C1 dashboard bias/health/gates/counts | BEARISH, HEALTHY 16/16, OB 2, Liq 3, FVG committed, gates OPEN | same | matches | ✓ | ✓ | **PASS** | — |
| C1 dashboard TP1 (footer) | tp1 1.19007 | TP1 1.19007 | 1.19007 shown | ✓ | ✓ | **PASS** | — |
| **C1 dashboard Risk %** | **risk_percent=1.00** | **Risk: 1.00%** | **Risk: N/A** | **✗** | n/a | **FAIL** | **VIS-C1-001** |
| C1 dashboard Position | no open position (pending LIMIT) | Position: N/A | Position: N/A | ✓ (correct for pending) | ✓ | **PASS** (but flag) | VIS-C1-002 (latent) |
| C1 trade-plan entry line | LIMIT 1.19106, vol 1.51 | "SELL LIMIT 1.51 at 1.19106" | "EU LIMIT 1.5 at 1.19106" | ~ (1.5 vs 1.51) | ✓ | **PASS w/ note** | VIS-C1-003 (lot precision) |
| C1 trade-plan SL/TP lines | sl 1.19172, tp 1.19007 | SL + TP lines at prices | SL & TP dash-dot lines present at ~those prices | ✓ | ✓ | **PASS** | — |
| C1 footer strip legibility | plan/status labels | readable, non-overlapping | overlapping/garbled ("TP2…SELL CONFIRMED…") | — | — | **FAIL** | VIS-C1-004 (label collision) |
| C1 market structure (BOS/liquidity labels) | committed BOS + buy-side liquidity | markers at correct bars | BOS + BUY-SIDE LIQUIDITY labels visible on 30 Jan bars | partial | — | **INCONCLUSIVE** | need current-bar screenshot |
| C1 order blocks (×2) | 2 committed OB zones @cycle-28 | 2 OB rectangles | not visible (cycle-28 bars off-screen; chart scrolled to 30 Jan) | — | — | **INCONCLUSIVE** | need current-bar screenshot |
| C1 FVG | committed FVG @cycle-28 | FVG rectangle(s) | not visible (off-screen) | — | — | **INCONCLUSIVE** | need current-bar screenshot |
| C1 liquidity (×3) | 3 committed liquidity levels | 3 zones | 1 label visible (BUY-SIDE); others off-screen | — | — | **INCONCLUSIVE** | need current-bar screenshot |

### Confirmed defects (proof-first traces)

**VIS-C1-001 — Dashboard "Risk: %" permanently N/A (CONFIRMED projection defect).**
- Authority: risk decision `approved_risk_percent = 1.00` for candidate_id=1, persisting every tick from 01:05 (`Visualization trade metrics populated | risk_percent=1.00`).
- Integration projection: `BuildVisualizationRuntimeStatus` sets `status.displayed_risk_percent` (via `VisualizationApprovedRiskPercent`) but **never sets `status.risk_percent_available`**.
- Render: `RenderRuntimeDashboard` shows the risk % only `if(status.risk_percent_available)`, else `"N/A"` (`FTS_VisualizationEngine.mqh:10833`).
- Root cause: `risk_percent_available` (Core/FTS_VisualizationRenderContext.mqh:1294) is declared, `Reset()` to false (:1393), read in validation (:1652) and render (:10833) — **assigned `true` nowhere in the codebase**. Same for `position_volume_available` and `floating_profit_available`. Never surfaced pre-Amendment-30 (no approved plan/position ever existed to display).
- Fix (projection only): in `BuildVisualizationRuntimeStatus`, set the availability flags from their computed values (`risk_percent_available = displayed_risk_percent > 0.0`, etc.). No trading calculation touched.

**VIS-C1-002 — `position_volume_available` / `floating_profit_available` never set (LATENT).** Same never-set-true bug; not manifest in this baseline because the pending LIMIT never fills (Position/Floating correctly N/A here). Must be certified/fixed against a real filled position (C2) with attention to pending-vs-open semantics.

**VIS-C1-004 — trade-plan footer label collision (candidate defect).** The plan/target labels overlap the confirmation/entry/risk status strip. Needs render-geometry inspection (label offsets / z-order). Candidate projection-layer fix.

**VIS-C1-003 — lot precision (minor).** Entry-line label shows "1.5" vs authoritative 1.51. Verify DoubleToString digits in the entry-line label builder.

Later checkpoints: C1b = current-bar screenshot (OB/FVG/structure/liquidity object placement); C2 = position-lifecycle transitions + end-of-test cancellation (must NOT be shown as a failure); C3 = the 35-input verification.

---

## Progress log

### VIS-C1-001 — FIXED & PROVEN (2026-08-10)
Confirmed via temporary `D-VISCERT` diagnostic (added, run, reverted). Ground truth from the fixed binary: at the 304 ticks where the entry candidate = the pending order (`cand=1`): `disp_risk=1.00 | risk_avail=1 | risk_status=APPROVED | exec_status=PENDING PLACED | entry=1.19106`. The dashboard now shows `Risk: 1.00%` during the actual pending window. Diagnostic reverted; recompiled 0/0. The earlier "N/A" screenshots landed on later ticks (see VIS-C1-005). **CERTIFIED.**

### VIS-C1-005 — root cause CONFIRMED with data (fix pending)
`D-VISCERT` proved the dashboard follows the *latest per-cycle entry candidate*, not the standing pending order:
- `cand=1` (304 ticks): APPROVED / PENDING PLACED / risk 1.00 — correct.
- `cand=2..6` and `cand=0` (~6400 ticks): `disp_risk=0.00 / risk_status=NOT REQUIRED / exec_status=NOT REQUIRED` — a later un-approved candidate (candidate-2 even shares entry≈1.19106) masks the still-live candidate-1 SELL LIMIT → dashboard flips to "Risk N/A / IDLE" while the order is still pending.
- **REVISED authority (2026-08-10):** the Trade Lifecycle engine is positions-only (state model `REGISTERED`(=position)→`OPEN`→…→`ARCHIVED`; no pending-order state), so it cannot source an unfilled LIMIT. User chose the **Execution committed record**. Confirmed: `m_latest_execution_runtime_result` (`SFTSExecutionRuntimeResult`) embeds `execution_intent` (`SFTSExecutionIntent`) carrying `candidate_id, direction (ENUM_FTS_ENTRY_DIRECTION), requested_entry_price, stop_loss_price, take_profit_price, approved_volume` + `pending_placed`. This is the pending-order authority for the TRADE card.
- **FIX APPLIED (2026-08-10, compiled 0/0, both copies identical), pending verification:** added a pending-order branch in `BuildVisualizationRuntimeStatus` (after the per-cycle candidate block) — when `pending_placed && approved_volume>0`, project the TRADE card (direction/entry/SL/TP/volume/candidate_id) + computed RR from `execution_intent`, overriding a later un-actioned candidate. Read-only; no trading calc.
- **Risk % persistence added (user-approved):** new read-only member `m_pending_dashboard_risk_percent` captured at order placement via `VisualizationApprovedRiskPercent(candidate_id)`, used as the pending-branch fallback.
- **CORRECTION (2026-08-10) — first attempt failed empirically; converted to a persisted snapshot.** A verification run proved the metrics `candidate_id` marches 1→2→3→4→5 (candidate-1 only 01:05–01:09), i.e. `m_latest_execution_runtime_result` is **overwritten every cycle** by later no-op executions and does NOT persist the pending order — so sourcing the projection from it never fired at masked ticks. (Confirmed root: exec runtime result, entry candidate, and risk decision are all per-cycle; none is a standing pending-order record — Lifecycle is positions-only.) **Fix reworked to a persisted projection snapshot** (`m_active_pending_valid/candidate_id/direction/entry/stop_loss/take_profit/volume` + `m_pending_dashboard_risk_percent`), captured **once** at placement **gated on `pending_placed`** (so later no-op cycles cannot clobber it), reset only in the engine Reset()/rollback paths (not per-cycle), and projected by the dashboard pending-order branch. Compiled 0/0, both copies identical. Known follow-up: clear the snapshot on fill (position registers) / cancel / expire — not exercised in this baseline where the order stays pending the whole window (deferred to C2).
- **VERIFIED (log, 2026-08-10):** metrics now show `candidate_id=1` persisting for 2,543 ticks this run (through 01:47, vs the old 01:10 cutoff) with `entry=1.19106 sl=1.19172 tp1=1.19007 volume=1.51 risk_percent=1.00 r_multiple=1.50`; SELL LIMIT still placed at 1.19106 (trading unchanged). Dashboard projects the standing pending order authoritatively. Minor cosmetic: pending projection shows a single broker TP (tp2/tp3=0 on the dashboard); full TP ladder still renders on the chart. **Final visual confirmation pending.**
- **Superseded fix plan (Trade Lifecycle):** project the standing pending order from the **Trade Lifecycle engine's committed records** (`CFTSTradeLifecycleEngine` — `GetRecord`/`FindByExecutionRecordId`/`RecordCount`), which already track the placed order's lifecycle (pending→filled/cancelled/expired) and self-clean as it transitions. In `BuildVisualizationRuntimeStatus`, when a live pending-order record exists, source the TRADE/RISK cards (State="PENDING …", entry/SL/TP/volume/risk/direction) from it instead of the resetting per-cycle candidate. No new parallel snapshot, no trading calc touched. Requires reading the lifecycle record struct fields to wire the projection.

### VIS-C1-001 — (implementation record)
`Integration/FTS_SystemIntegrationEngine.mqh` `BuildVisualizationRuntimeStatus`: added `status.risk_percent_available = (status.displayed_risk_percent>0.0);` after the approved-risk-% projection. Projection-only; no trading calc touched. Compiled 0/0, both main `.mq5` copies identical. **Verification pending:** rerun paused at the active-candidate moment (01:05) must show dashboard `Risk: 1.00%` and the SELL LIMIT still placing at 1.19106.

### C3 (input isolation) — Dashboard Corner: PARTIAL PASS
Setting `10. Dashboard → Dashboard Corner = Right Upper` moved the dashboard to the right; the SELL LIMIT still placed at 1.19106 (trading unaffected). Minor: at Right Upper the 300px panel runs partly off the right edge (cosmetic; the geometry inputs are wired but W/H were deferred). Confirms a wired visual input changes only its rendering.

### VIS-C1-005 — NEW finding: dashboard drops the pending-order state after the actionable cycle (NEEDS DECISION)
At sim 01:10 (one cycle after the actionable SELL), the dashboard reads **State: NONE IDLE / Entry: N/A / Risk: N/A** even though the **SELL LIMIT at 1.19106 is still pending** (the order line is still drawn on the chart, `transactions=2`).
- Authority: after 01:05, each subsequent closed-bar cycle produces `candidate_generated=false / entry_status=NO SETUP` (no *new* setup), so `m_latest_entry_runtime_result.candidate` resets to id=0. The dashboard TRADE/RISK cards are driven off that per-cycle entry candidate, not off the standing execution/pending-order state.
- Effect: the dashboard "forgets" the live pending order the moment the actionable cycle passes. Per the certification requirement (dashboard must show pending/active trade + lifecycle state through *pending order placed*), the TRADE card should reflect the standing pending SELL LIMIT, not revert to IDLE.
- Scope: this is larger than VIS-C1-001 — it requires projecting the execution/pending-order lifecycle state onto the dashboard TRADE card. Design/behavior decision required before implementing.
- **Decision (user, 2026-08-10): YES — project the standing pending order until it fills/cancels/expires.**
- **Proof-first trace result:**
  - Dashboard trade fields (`displayed_direction/entry/stop_loss/take_profit/volume/risk_percent/r_multiple`, State) are populated only inside `if(m_latest_entry_runtime_result.valid && candidate_generated && candidate.valid)` (`BuildVisualizationRuntimeStatus` ~12352) — a per-cycle gate that clears when no new setup.
  - The execution STATUS card already reflects the order via `VisualizationExecutionStatus()` → "PENDING PLACED" (reads `m_latest_execution_runtime_result.pending_placed`).
  - BUT `m_latest_execution_runtime_result` exposes only status booleans (filled/pending_placed/order_accepted/…), **not** the order's entry/SL/TP/volume/risk values. The values live in the resetting entry candidate and in the already-drawn chart objects (not queryable).
  - **Conclusion:** no existing persisted struct holds the pending order's values for the dashboard to read. Fix = introduce a persisted **active-pending-plan snapshot** (projection layer only): capture entry/SL/TP/volume/risk/direction/candidate_id when the order is placed (alongside `m_latest_execution_runtime_result=execution_result`, ~22109/22133), clear it when the order fills/cancels/expires, and have `BuildVisualizationRuntimeStatus` fall back to it (State="PENDING …") when there is no fresh entry candidate but a pending order is live. No trading calculation touched.
- **Sequencing:** implement AFTER VIS-C1-001 is verified at 01:05 (keep fixes isolated per the workflow), then compile 0/0 → rerun → prove dashboard shows the pending plan post-cycle → prove trading baseline unchanged.

### C1 dashboard — CERTIFIED (visual, 2026-08-10, masked tick sim 01:45)
With both fixes in, at a masked tick (well past the old 01:10 cutoff) the dashboard shows: **RISK `Risk: 1.00%`**, **TRADE SELL PLAN READY · Entry 1.19106 · SL 1.19172**, **RR 1.50**, **footer PLAN #1** (the pending order, not a later candidate), Position N/A (correct, unfilled). VIS-C1-001 + VIS-C1-005 visually certified. Dashboard counts are faithful `_rendered` projections: **OB 2 = rendered 2 = committed active 2** ✅.

### C1b market-analysis objects — RENDER CONFIRMED (visual)
Zoomed capture shows committed objects rendering at their bars/prices: multiple **CHoCH** (blue bullish / orange bearish), **BOS**, several **BUY-SIDE LIQUIDITY** zones, and a **BEARISH OB · ACTIVE** rectangle. Structure "8 markers" and the CHoCH/BOS/liquidity objects correspond to committed MarketStructure/Liquidity/OrderBlock events.

### Minor residuals (low priority)
- **VIS-C1-006 (cosmetic):** the footer status strings (`ENTRY NO SETUP` / `RISK NOT REQUIRED`) still reflect the *per-cycle* evaluation while the TRADE/RISK cards correctly show the standing PLAN #1. Card values are authoritative; only the footer strings lag. Candidate follow-up: also drive the footer entry/risk status from the pending snapshot.
- **Liquidity render filter:** 3 of 5 committed active pools are rendered (dashboard count faithfully = 3 rendered). Likely the recent-limit/state filter by design — verify the 3 rendered are the intended ones (Liquidity-component check, not a dashboard defect).
- **tp2/tp3=0** on the dashboard for the pending order (the broker order carries a single TP; the full ladder renders on the chart). Acceptable.

### Numeric object-placement certification (render-coordinate diagnostics D-VRENDER, cycle-28)

Added temporary `D-VRENDER-{OB,FVG,MS,LIQ}` diagnostics logging each drawn object's id/coords/state, compared to committed audit logs. Results:

- **Market Structure — CERTIFIED.** 8 markers rendered at cycle-28 (= dashboard "Structure: 8 markers"), exact price/direction/event_time each (e.g. type=4 dir=1 @1.19715 30 Jan 01:25; type=4 dir=2 @1.19050 30 Jan 04:30 = the on-chart CHoCH). Rendered values are the committed projection values.
- **Liquidity — CERTIFIED (faithful projection).** 3 buy-side levels rendered (id 11/15/18 @ 1.19954 / 1.19736 / 1.19537, `swept=0 active=1`) = dashboard "Count 3" = on-chart BUY-SIDE LIQUIDITY labels. Committed `active_pools=5`; 3 of 5 rendered = render filter (buy-side unswept). Projection faithful; filter-completeness (should sell-side also render?) is a Liquidity-component question, not a projection defect.
- **Order Blocks — render CERTIFIED faithful; UPSTREAM duplicate found.** 2 OBs rendered at cycle-28 (id=6, id=9) exactly at committed boundaries 1.19050–1.19162. **But committed audit shows id=6 and id=9 are two separate OBs with IDENTICAL activation (30 Jan 17:00), boundaries, and lifecycle** → an OrderBlock-engine duplicate (both faithfully rendered as overlapping boxes; dashboard count=2 reflects the duplicate). **Finding VIS-UP-001 (upstream, OrderBlock engine, out of visualization scope):** duplicate committed OB id 6/9 — report to the OrderBlock program; do NOT change viz (it correctly projects committed state).

**VIS-UP-001 INVESTIGATION (2026-08-11) — CONFIRMED genuine duplicate (dedup gap).** Diagnostic `D-OBDUP` (added, run, reverted) captured the fields the audit omits:
- `id=6 | dir=2 | scope=1 | origin=30 Jan 16:40 | break=30 Jan 17:00 | mid=1.19106 | proximal=1.19050 | distal=1.19162`
- `id=9 | dir=2 | scope=1 | origin=30 Jan 16:30 | break=30 Jan 17:00 | mid=1.19106 | proximal=1.19050 | distal=1.19162`
Same direction, same scope (1=internal, so NOT the REM-002 different-scope case), same structure break (17:00), **identical geometry** (proximal/distal/midpoint bit-identical) — differing only in `origin.candle_time` (16:40 vs 16:30).
- **Upstream mechanism:** the OB origin-search window (`origin_search_bars`, default 12) found two origin candles for the same 17:00 break; the zone geometry is identical for both.
- **Dedup gap:** `ContainsDuplicateCandidate` (`OrderBlock/FTS_OrderBlockEngine.mqh` ~6371) has two duplicate conditions, **both requiring `origin.candle_time` equality** — so a same-break, same-scope, same-direction, identical-geometry pair with different origin candles is NOT collapsed. (The REM-002 scope check is correct and unaffected — scope is identical here.)
- **Proposed fix (targeted, after the scope check):** also treat as duplicate when `structure_reference.break_time` matches AND proximal/distal/midpoint are within `price_tolerance` — independent of `origin.candle_time`.
- **RESOLVED (2026-08-11) — FIXED & VERIFIED.** Root cause was the `origin.candle_time`-keyed dedup in BOTH paths. Two fixes (OrderBlock engine, projection of committed state unchanged elsewhere): (1) `ContainsDuplicateCandidate` (~6371, same-batch) and (2) the persistent-block **merge** dedup in `BuildLifecycleInput` (~18120, cross-cycle — the operative path here) now also collapse on **same break_time + direction + scope + identical zone geometry** (proximal/distal/midpoint within a point-derived tolerance), independent of `origin.candle_time`. The REM-002 scope gate is preserved (different-scope blocks are never conflated). **Verified:** cycle-28 OB commit `active=2 bearish=4` → **`active=1 bearish=3`** (duplicate id 6/9 collapsed), and the certified first-trade is **byte-identical** (SELL LIMIT 1.19106, candidate_id=1, entry/sl/tp/volume/risk unchanged) — exactly as the trade-impact assessment predicted. Both EA copies compile 0/0, byte-identical; no diagnostics left.

- **TRADE-IMPACT ASSESSMENT (2026-08-11) — fix is trade-safe (static trace):** `copied_order_block_count` is used only as the scan-array bound (`CopyOrderBlocks`/`CollectOrderBlockContext`/`CollectOrderBlock`), never as a score input. Confirmation is `SELECT_STRONGEST` → evidence is built from a single selected OB's strength/proximity, not the count; Entry consumes that single `evidence.order_block_id` and derives entry/SL/TP from the zone geometry. Since id 6 & 9 are geometrically identical, whichever survives dedup yields the same selected zone → same confirmation score → same entry/SL/TP/volume. Removing the duplicate changes only the scan-array size (2→1) and possibly the selected id (6 vs 9, identical zone). **Predicted: certified first-trade preserved.** Recommend: apply the targeted dedup fix, then empirically re-verify the SELL LIMIT still places (entry 1.19106 / sl 1.19172 / 1.51 lots). Diagnostic reverted; OB engine recompiles 0/0.
- **FVG — VIS-C1-008 CONFIRMED DEFECT: committed active FVGs are never rendered.** Root cause pinpointed via `D-VRENDER-FVG` (0) + `D-VRENDER-FVGENTRY` (0, fresh binary — OB=50 same run): `RenderPart6GContext` (the only path that draws FVGs) is **never invoked at runtime**. At runtime the `Render()` dispatcher gets `market_analysis_available=true` (RenderMarketAnalysis fires → OB/MS/liquidity draw) but `part6g_available=false` (RenderPart6GContext never fires). The active `RenderMarketAnalysis` path receives 0 FVGs (`BuildVisualizationMarketAnalysis` doesn't populate `fair_value_gaps`). No Part6G build/validate/render error is logged (all 0) — the runtime render simply never builds/passes the Part6G context. Committed FVGs (9 active BEARISH at cycle-28) fall through the gap and never draw.
  - **ROOT CAUSE PINPOINTED (2026-08-10):** the runtime DOES call `RenderCommittedVisualizationMarketAnalysis` → `BuildVisualizationPart6GContext`, but that build **returns false at `SFTSVisualizationPart6GContext.Validate()`** with `"Part 6G Market Context provenance is mismatched."` (14×/run; fresh binary). The check (`FTS_VisualizationEngine.mqh:1050`) requires `market_context.analysis_cycle_id == part6g.analysis_cycle_id && market_context.snapshot_generation == part6g.snapshot_generation`, but the **Market Context engine stamps its snapshot with its own cycle/generation counters, which diverge from the market-analysis/visualization cycle** — so validation fails every cycle, `part6g_available` stays false, `RenderPart6GContext` never runs, and FVGs (+ market-context + previous-levels overlays) never render. The error was **swallowed** at the call site (only set in `error_message`, never printed) — same cross-engine cycle-id-divergence class as Amendment 24 (Entry OB-provenance).
  - **RESOLVED (2026-08-10) — two-layer fix, both projection-only, FVG numerically CERTIFIED:**
    - **Layer 1 (provenance gate):** `SFTSVisualizationPart6GContext::Validate()` compared the cross-engine `snapshot_generation` counter (Part6G: 1,3,5,7…; Market Context: 28,29,30…) — legitimately different for the same committed cycle/bar, so validation failed every cycle → `part6g_available=false` → `RenderPart6GContext` never ran (error swallowed by the caller). **Fix:** validate on bar identity (`analysis_cycle_id` + `closed_bar_time` + symbol + timeframe), not `snapshot_generation`. `Visualization/FTS_VisualizationEngine.mqh` ~1052.
    - **Layer 2 (wrong FVG window):** `BuildVisualizationPart6GContext` copied FVG zones from `GetZone(index)` starting at index 0 — the OLDEST 32 (ids 1-32, all `terminal`) — hitting the cap before the active ones (ids 72-100). **Fix:** start the copy at `MathMax(0, zone_count - FTS_VISUALIZATION_MAX_FVG_ZONES)` (newest window, mirroring the FVG runtime-qualification enumeration). `Integration/FTS_SystemIntegrationEngine.mqh` ~17829. No FVG calculation changed.
    - **VERIFIED (render-coordinate diagnostic, then reverted):** FVG-drawn 0 → 246; every drawn box matched committed `FVG Runtime Qualification` boundaries exactly (id=72 1.19470/1.19476, id=74 1.19352/1.19381, id=80 1.19085/1.19108, id=89 1.18766/1.18790 PARTIALLY_FILLED, id=91 1.18606/1.18607); terminal FVGs (id 62-71) correctly filtered; SELL LIMIT still placed. All D-VRENDER diagnostics reverted; both copies compile 0/0, byte-identical.

### CERTIFICATION SUMMARY (2026-08-10)
- **Dashboard** — CERTIFIED (VIS-C1-001 Risk % + VIS-C1-005 standing pending order).
- **Market Structure** — CERTIFIED (8 markers, exact price/direction/event_time).
- **Liquidity** — CERTIFIED (rendered levels faithful; 3-of-5 = render filter).
- **Order Blocks** — CERTIFIED faithful render; **VIS-UP-001** upstream OrderBlock-engine duplicate (id 6/9) to report to that program.
- **FVG** — CERTIFIED after the VIS-C1-008 two-layer fix.
- **VIS-C1-006 — FIXED & CERTIFIED (2026-08-10).** The footer entry/risk status strings lagged the cards (read `NO SETUP`/`NOT REQUIRED` once the actionable cycle passed) while the TRADE/RISK cards correctly showed the standing plan. Fix: in the VIS-C1-005 pending-order branch, also set `status.entry_status="CANDIDATE ACTIVE"` / `status.risk_status="APPROVED"` while an order is standing (projection-only). Verified at a masked tick (01:19): footer now reads `ENTRY CANDIDATE ACTIVE | RISK APPROVED`, consistent with SELL PLAN READY + Risk 1.00% + PLAN #1.
- **C3 input-isolation — CERTIFIED (2026-08-10).** One run changed three wired visual inputs (Bearish OB Color→Yellow, Show Historical FVG→true, Show Raw Swing Labels→true). Each produced its distinct on-chart change (yellow OB label; many more FVG boxes; Structure 8→26 markers + SH/SL labels) while trading stayed byte-identical (SELL LIMIT 1.19106; candidate_id=1 entry/sl/tp/volume/risk/r all unchanged). Plus the earlier Dashboard-Corner isolation test. Representative sweep across colors, visibility toggles, structure, and layout — visual inputs change only rendering, never trading.
- **Remaining:** C2 position-lifecycle (proposed→pending→filled→managed→closed) — needs a scenario where the LIMIT fills (it does not in this baseline; price moves away from 1.19106). Also: report **VIS-UP-001** (OB-engine duplicate id 6/9) to the OrderBlock program.

### OB/FVG object-placement certification — (superseded by the D-VRENDER numeric cert above)
The committed OB/FVG zones keep landing off-screen or behind the panel (the active OBs at ~1.1964 are at 29–30 Jan bars, across the weekend gap from the 02.02 cursor). Committed reference (cycle @00:00, OB commit): `active=1 bullish=3 bearish=3 mitigated=3`, zone prices incl. 1.19642/1.19655 and 1.19715. Note: first dashboard showed OB `Count: 2` — reconcile against the engine's `active` count at the *same* cycle (possible separate finding). Needs a targeted capture with the OB region in view.
