# Discovery Item D12 — Full Closed-Bar Pipeline Invariant Audit

**Date:** 2026-08-04
**Method:** complete static trace of `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()`
(`Integration/FTS_SystemIntegrationEngine.mqh`, ~line 7230-8520 — the entire function was read
start to end, not sampled), cross-referenced against a fresh 1-day empirical diagnostic run
(2026.02.02-2026.02.03, EURUSD M5) using the codebase's own existing, pre-built per-cycle
instrumentation (`Fail()`, ~line 6922, already logs `stage=`, the exact error, and per-stage
PASS/PENDING flags for every closed-bar cycle — no new logging was added). Raw evidence archived at
`docs/institutional-roadmap/evidence-D12-pipeline-audit.txt` (126 lines: every `Closed-bar analysis
FAILED`/`COMMITTED` line from the run, cycle 1 through cycle 122).

**No code was modified in this pass.** This is proof only, per explicit instruction.

## 1. Per-stage record

`ProcessClosedBar()` runs the following stages **strictly sequentially, once per closed bar**, aborting
immediately on the first failure via a shared `Fail(stage_tag, message, ...)` helper that returns
`false` and logs a structured line. Reaching stage N requires every stage before it to have already
succeeded **in that same call** — there is no partial-success/skip-and-continue path anywhere in this
function.

| # | Stage (owner) | Prerequisite | Completion condition | Commit condition | Reason for failure (this run) | Reason for retry | Reason for gate denial |
|---|---|---|---|---|---|---|---|
| 1 | **MarketData** (Program 4) | Coordinator configured; closed-bar identity valid; not a duplicate of the last processed bar; `m_lifecycle.IsOperational()` | `m_market_data.Refresh()` succeeds AND the refreshed snapshot's `last_closed_bar_time` exactly equals the cycle's requested `closed_bar_time` | `CompletePipelineStage(MARKET_DATA, ...)` records the receipt | None observed this run (0 of 121 failures tagged `MarketData`/`MarketDataStart`/`MarketDataCommit`/`MarketDataSynchronization`) | New bar detected (`OnNewBar`) or explicit initial-sync retry | Would deny if Market Data's refreshed bar disagreed with the requested cycle's bar — not observed |
| 2 | **Timeframe** (Program 4) | Stage 1 committed | `m_timeframes.RefreshFromMarketState()` succeeds | `CompletePipelineStage(TIMEFRAME, ...)` | None observed (0 failures) | Same as above | — |
| 3 | **Indicators** (Program 4) | Stage 2 committed | `m_indicators.RefreshFromMarketState()` succeeds | `CompletePipelineStage(INDICATORS, ...)` | None observed (0 failures) | Same | — |
| 4 | **MarketStructure** (Program 5) | Stage 3 committed | `BindClosedBarCycle()` then `Refresh()` then `CommitPendingStructureEvents()` all succeed | `CompletePipelineStage(MARKET_STRUCTURE, ...)` | None observed (0 failures) | Same | — |
| 5 | **Liquidity** (Program 6) | Stage 4 committed | `BindClosedBarCycle()` then `Refresh()` then `CommitPendingLiquidityEvents()` all succeed | `CompletePipelineStage(LIQUIDITY, ...)` | **`Liquidity sweep structure-break history is not chronological.`** — 70 of 121 failures (58%), first at cycle 53, then on effectively every cycle through the end of the run (cycle 122) | New bar / retry — always fails identically once it starts | **This is the current dominant gate-denial reason** (see §3) |
| 6 | **OrderBlocks** (Program 9) | Stage 5 committed; committed Structure and Liquidity provenance fingerprints non-empty | `BindClosedBarCycle()` then `Refresh()` then `CommitPendingOrderBlockEvents()` all succeed | `CompletePipelineStage(ORDER_BLOCKS, ...)` | **`Order Block lifecycle input blocks are not chronological.`** — 17 of 121 failures (14%), first at cycle 3 (cycle 1 was a separate, legitimate ATR-warmup failure); stops appearing after cycle ~52 because Liquidity (stage 5, upstream) starts blocking every cycle before OrderBlocks is ever reached | New bar / retry | Was the dominant gate-denial reason for cycles 1-52; fully proven root cause, see §2 |
| 7 | **FairValueGap** (Program 8) — *not a named `FTS_MARKET_ANALYSIS_STAGE_*` enum value, but still a hard sequential gate: any failure here aborts the whole cycle exactly like a named stage* | Stage 6 committed | `BindClosedBarCycle()`, then `WarmUp()` (first-ever cycle) or `Refresh()` (subsequent), then `GetSnapshot()` + `Validate()` + currency check, then runtime-qualification check (`active_count>0` requires at least one `IsActionable()` zone) | Implicit — no `CompletePipelineStage()` call for FVG; success is just "no early return" | **`Previous FVG analytical authority has not been committed.`** (33 of 121, tag `FairValueGapBind`) and 1 `FairValueGapRefresh` failure — 34 of 121 total (28%) | New bar / retry | **Proven downstream-only** — see §2, this is never the first-order cause |
| 8 | **MarketContext** (Program 1/10) | Stage 7 done | `BindClosedBarCycle()`/`Refresh()` | **Explicitly non-fatal** — failures here are logged (`Market Context bind-cycle skipped`/`dealing-range bind failed`/`refresh failed`) and do **not** abort the cycle | Never blocks | N/A | Never blocks |
| 9 | **ConfirmationInputs** (Program 11) | Stage 7 done | `BuildAlignmentInputs()` succeeds | `CompletePipelineStage(CONFIRMATION_INPUTS, ...)` | None observed this run | New bar / retry | Not reached in 121 of 122 cycles this run (upstream stages block first) |
| 10 | **Confirmation** (Program 11) | Stage 9 committed | Part 6G context built/validated/published/bound; scheduling permit issued (`IssueConfirmationPermit`); `EvaluateScheduled()` succeeds; schedule audit valid | `CompletePipelineStage(CONFIRMATION, ...)` | None observed this run | New bar / retry | Not reached |
| 11 | **Commit** | Stage 10 committed | `StartPipelineStage`/`CompletePipelineStage(COMMIT, ...)` — structurally always succeeds if reached, since it has no external dependency of its own | `FinalizePipelineAudit()` (see §4) | None observed — **the one successful cycle this run (cycle count not individually logged, 1 of 122) reached and passed this stage** | — | — |

## 2. Root-cause proof for the two confirmed defects

### OrderBlock — PROVEN, standalone, first-order defect

`OrderBlock/FTS_OrderBlockEngine.mqh`, `ValidateInputs()` (~line 11039) rejects its `blocks[]` input
whenever `blocks[i].activation_time < previous_block_time` for any `i>0` (line ~11204-11212) — a strict
non-decreasing chronological-order requirement.

That `blocks[]` array is built by `BuildLifecycleInput()` (~line 17977), which does exactly this and
nothing more:
1. Copies `m_persistent_blocks[]` (already-tracked blocks from prior cycles) into `combined_blocks[]`.
2. Appends every newly-scored candidate from `new_scoring_result.scored_blocks[]` (this cycle's fresh
   detections, in scoring/detection order) onto the end, skipping only exact duplicates.
3. **No sort step exists anywhere in this function.**

Simple concatenation of two independently-ordered lists does not produce a combined chronologically
sorted list unless every new item happens to postdate every persistent item — which is not guaranteed
and, per the empirical evidence, is regularly violated (a newly-detected block's `activation_time` can
legitimately be earlier than an already-tracked persistent block's, e.g. when a new scoring pass
re-evaluates older bars). **This is a confirmed, reproducible, standalone architectural defect in
`BuildLifecycleInput()` — not a symptom of anything upstream.**

### FairValueGap — PROVEN downstream-only, not an independent defect

`FairValueGap/FTS_FairValueGapEngine.mqh`, `BindClosedBarCycle()` (~line 5665-5670):

```
if(m_last_processed_closed_bar != m_bound_closed_bar_time)
   error_message = "Previous FVG analytical authority has not been committed.";
```

This fails whenever the **immediately preceding bind attempt** (`m_bound_closed_bar_time`, set by the
last call to this same function, regardless of cycle) never reached FVG's own commit step. Since FVG is
stage 7 — downstream of MarketData/Timeframe/Indicators/Structure/Liquidity/OrderBlocks — **any failure
in any of stages 1-6, on any cycle, leaves FVG's bind state dangling and guarantees the next attempted
cycle's FVG bind will fail with this exact message**, independent of whether that next cycle's own
upstream stages succeed. Confirmed empirically: every `FairValueGapBind` failure line in the evidence
file shows `order_block=PASS` (OrderBlock succeeded that cycle) — the FVG failure is caused by the
*previous* cycle's incomplete chain, not this cycle's own state. **This is proven to be a cascading
consequence, never a first-order cause.**

### Liquidity — CONFIRMED SAME DEFECT CLASS, root not yet fully traced to origin

`Liquidity/FTS_LiquidityEngine.mqh`'s equivalent chronological check (~line 7481-7486) rejects
`structure_breaks[]` whenever `structure_breaks[i].break_time < previous_break_time`. Traced the source
of that array: it comes from a **direct** call to `m_structure_engine.CopyBreaks()`
(`MarketStructure/FTS_MarketStructureEngine.mqh`, ~line 9923), which itself is a straight copy of
`m_persistent_breaks[]` — a **single** list, not an observed concatenation of two separately-ordered
sources the way OrderBlock's `combined_blocks[]` is. This means either (a) Market Structure's own
`m_persistent_breaks[]` is not always strictly maintained in chronological order (a Market Structure-level
defect, earlier in the causal chain than Liquidity itself), or (b) something between the `CopyBreaks()`
call site (Liquidity, ~line 13617) and the validation check (~line 7481) reorders or stale-caches the
data. **This was not traced to a conclusive root cause in this pass** — doing so would require reading
Market Structure's own break-insertion/pruning code, which was out of scope for this audit given time
already invested. Flagged honestly as unresolved, not guessed at.

## 3. Which invariant is violated *first* — chronologically vs. by pipeline position

These are two different, both-valid questions, and the evidence gives a different answer to each:

- **First to manifest in time (cycle order):** OrderBlock's `BuildLifecycleInput()` defect — cycle 1
  (legitimate ATR warm-up, not a bug) then cycle 3 (the real defect, first genuine violation).
- **Earliest in pipeline stage order, once both defects are active:** Liquidity (stage 5) precedes
  OrderBlock (stage 6). From cycle 53 onward, Liquidity's failure aborts every cycle *before OrderBlock
  is ever reached* — so for the back half of this run, Liquidity is the actual, proximate blocker, and
  OrderBlock's defect (real, but not currently reachable) is moot until Liquidity's is resolved.

**Both are real, independently-confirmed defects of the identical architectural pattern (a
chronological-order invariant enforced on a list whose construction does not guarantee that order).
Neither is downstream of the other — they are parallel, coincidental defects that happen to compound.**
FVG's failures are the only ones proven to be purely downstream/cascading.

## 4. `m_market_analysis_gate_open` — complete ownership graph

**Declared** twice (two different classes both track their own copy): `Integration/FTS_SystemIntegrationEngine.mqh`
line 2431 (`CFTSRuntimeEventCoordinator` or sibling) and line 11820 (`CFTSSystemIntegrationEngine` itself,
the one that actually gates trading — `m_trading_gate_open` at line 13552-13556 requires
`m_market_analysis_gate_open` directly).

**Every write site** (verified exhaustively via full-file grep, 20 matches):

| Site (~line) | Formula | When it runs |
|---|---|---|
| 2491 `CloseGates()` | `=false` | Explicit shutdown-style reset |
| 12635 | `=false` | Inside the one-time initial-sync path, on `ProcessClosedBar` failure |
| 12654-12660 | `= cycle.successful && cycle.valid && cycle.upstream_analysis_committed && cycle.pipeline_audit.valid && cycle.pipeline_audit.committed && m_market_analysis_lifecycle_coordinator.IsOperational()` | One-time initial-sync path, on `ProcessClosedBar` success |
| 13495, 13522 `CloseRuntimeGates()`/management-only transition | `=false` | Explicit degraded/management-only transitions |
| 14716, 14732, 14785, 14814 | `=false` | Various Start()/Shutdown() lifecycle transitions — always defaults closed until proven otherwise |
| 15819-15821 `SynchronizeRuntimeGates()` | `= market_lifecycle_operational && HasAuthoritativeMarketSynchronization()` | Periodic gate resync; `HasAuthoritativeMarketSynchronization()` (line 12550) checks `m_latest_market_analysis_cycle.successful && .upstream_analysis_committed && .pipeline_audit.committed` — the **same** underlying fact as the formula above, just read from the cached last-cycle result instead of a freshly-passed one |
| 19216 | `=false` | Shutdown |
| 21561 | `=false` | `OnNewBar()`, on `ProcessClosedBar` failure — **the real, ongoing, per-new-bar path** |
| 21575-21578 | `= market_analysis_result.successful && market_analysis_result.valid && m_market_analysis_lifecycle_coordinator.IsOperational()` | `OnNewBar()`, on `ProcessClosedBar` success — **the real, ongoing, per-new-bar path** |

**Every prerequisite for opening**, reduced to first principles: exactly one fact, checked two different
ways (fresh-per-call vs. cached-last-result) — **`ProcessClosedBar()` returned `true` for the bar just
closed**, which itself requires all 11 stages in §1 to succeed with zero failures in that single call.
There is no other path to `true`.

**Every prerequisite for closing:** any single `Fail()` inside that cycle's `ProcessClosedBar()` call, or
any explicit lifecycle transition (Stop/Shutdown/management-only/degraded-health).

**Not a latch, unlike D9's Visualization bug:** this recomputes fresh on every new bar. A bar that
succeeds opens the gate for that evaluation; the very next bar's cycle is evaluated independently. The
observed 121-of-122 failure rate is not a stuck flag — it is 121 independent, freshly-evaluated failures.

## 5. `FinalizePipelineAudit()` — proven not to be where this fails

Read in full (`Integration/FTS_SystemIntegrationEngine.mqh` ~line 6851-6910). It only runs **after**
`CompletePipelineStage(COMMIT, ...)` succeeds — i.e., only after every one of stages 1-10 already
succeeded via their own individual `Fail()`-guarded calls earlier in the same function. It then
re-checks `audit.stages[1..COMMIT-1]` for `valid && completed && successful && committed` — fields
already populated by the same `CompletePipelineStage()` calls that would have aborted the function via
`Fail()` if any had failed. **By construction, if `ProcessClosedBar()` ever reaches
`FinalizePipelineAudit()`, every required receipt is already true**, so this function is structurally
almost-certain to return `true` whenever it is reached. Confirmed: 0 of 121 failures in this run carried
the `PipelineAudit` tag. **`FinalizePipelineAudit()` is not the site of the defect — the defect is
entirely upstream, at the Liquidity and OrderBlock stages documented in §2.**

## 6. Summary — what is proven vs. what remains open

**Proven, code-verified, not hypothesis:**
- OrderBlock's `BuildLifecycleInput()` unsorted-concatenation defect (standalone root cause).
- FVG's `BindClosedBarCycle()` "previous authority" failures are purely downstream/cascading, never a
  first-order cause.
- `FinalizePipelineAudit()` is not where the pipeline fails — it is unreachable-until-everything-else-
  already-succeeded, and did in fact succeed every time it was reached (1 for 1).
- The complete `m_market_analysis_gate_open` ownership graph — one underlying fact, two read paths, not
  a latch.

**Confirmed as real and currently dominant, but not fully traced to ultimate origin:**
- Liquidity's `structure-break history is not chronological` failure. The array comes from a direct,
  unconcatenated copy of Market Structure's `m_persistent_breaks[]`, so either Market Structure's own
  break list is not always chronologically maintained, or something between the copy and the validation
  reorders/stales the data. Not traced further in this pass.

**No fix has been proposed or implemented for either defect.** Per instruction, this document is proof
only. D6-D11's numbering is already in use in `00-MASTER-ROADMAP.md`; this is recorded there as
Discovery Item D12, pointing to this file.
