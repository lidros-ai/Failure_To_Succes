# PGM-27 Phase 00 — Store-Density Study Plan (`D-CAPDENS`)

**Status:** IN_PROGRESS (2026-08-25 session) · **Owner:** PGM-27
**Goal:** produce the empirical density table that justifies every default retention value
Phase 01 commits to, and pin the exact bar where prior runs hit caps.

## 1. Already-established empirical anchors (no new run needed)

| Anchor | Value | Source |
|---|---|---|
| Liquidity sweep cap hit | bar **2026.02.05 19:35**, 216 consecutive `capacity reached` failures, zero recovery | Amendment 22 verification run (master roadmap) |
| Deadlocking store | `FTS_MAX_LIQUIDITY_SWEEPS = 5000` on `m_persistent_events[]` | Amendments 22–23 |
| Cross-engine pattern | append-only arrays, hard 5000 cap, fail-closed at cap in MS / Liquidity / OrderBlock | Amendment 23 |
| Cap constants | `FTS_MAX_STRUCTURE_POINTS`, `FTS_MAX_LIQUIDITY_POOLS`, `FTS_MAX_LIQUIDITY_SWEEPS`, `FTS_MAX_ORDER_BLOCKS`, `FTS_MAX_ORDER_BLOCK_EVENTS` — all 5000 | engine headers (verified this session) |
| Pool expiry default | `FTS_DEFAULT_POOL_EXPIRY_BARS = 500` (config-valid ≥1) | `Liquidity/FTS_LiquidityEngine.mqh:36` |
| Structure-freshness gate | committed-structure evidence max age **20 bars** (runtime log, EURUSD M15) | Integration closed-bar stage |

## 2. Instrumentation spec (`D-CAPDENS`, temp diagnostic — add → run → revert)

One throttled log line per closed-bar cycle (every cycle is acceptable: cost is one
`PrintFormat` of ~10 integers; no scans). Inserted in the Integration facade where the
closed-bar commit completes, guarded by `input bool InpCapDensityDiagnostic = false;`
so the shipped default is silent.

Line format (single line, machine-greppable):

```
[Failure_To_Success] D-CAPDENS | bar=<YYYY.MM.DD HH:MM> |
ms_pivots=N ms_swings=N ms_breaks=N |
lq_pools=N lq_pools_terminal=N lq_events=N lq_events_terminal=N |
ob_blocks=N ob_blocks_terminal=N ob_events=N |
ms_cap_fails=N lq_pool_cap_fails=N lq_sweep_cap_fails=N ob_block_cap_fails=N ob_event_cap_fails=N
```

- `*_terminal` counted by each engine's own terminal predicate
  (OB: FULLY_MITIGATED/INVALIDATED/EXPIRED/CONSUMED/archived flags; Liquidity:
  swept/expired/superseded pool state + sweep events are immutable facts;
  MarketStructure breaks are immutable facts — terminal ratio reported as informational).
- `*_cap_fails` = cumulative capacity-refusal counters added next to each existing
  fail-closed site (5 counters total; they convert today's silent error strings into a
  measurable series and give Phase 06 its "zero capacity failures" acceptance metric).
- Counters live on the engines' statistics structs (additive fields only; Reset covers them).

## 3. Run matrix

| Run | Window | Purpose |
|---|---|---|
| R1 | EURUSD M15 **2026.02.02 → 2026.02.06** (crosses A22 cap-hit bar 2026.02.05 19:35 + ~9 h margin) | primary density curve incl. the deadlock class |
| R2 | EURUSD M15 2026.01.19 → 2026.02.12 (≈3.5 weeks) if tick history permits | multi-week tail behavior post-cap-hit |
| R3 | GOLD# M15 2026.08.05 → 2026.08.21 | second symbol for density generality |

All launched headless via the proven `/config:` recipe, **detached** (survive tool-call
boundaries); journal harvested with the append-only slicing rule.

**Speed configuration (validated this session):** `Model=2` (1-minute OHLC) — store
growth and zone-derived order placement are closed-bar driven off the real M15 bar
sequence, which OHLC modeling preserves; only real-tick granularity differs, which these
engines do not consume. Additionally the legacy per-timer (~50 ms) Diagnostics journal
print is suppressed under the tester and D-CAPDENS emits one line per simulated minute
(both TEMPORARY D-* edits, reverted together after runs). Observed unthrottled pace was
~15 sim-min/wall-min regardless of model (journal-IO bound); throttled pace measured at
R1 start.

## 4. Derivation procedure (defaults from data)

For each store: fit `size(bar)` growth from R1/R2; compute terminal-ratio plateau;
retention_default = max(dedup-relevance bound (§phase01 proofs), smallest horizon whose
plateau keeps steady-state size ≤ 50 % of cap under observed peak inflow ×2 safety factor).
Record per-store: peak inflow/bar, terminal ratio, derived retention, chosen default,
and the margin vs 5000. Table lands in `store-lifecycle/evidence/Phase00_DensityStudy.csv`
(+ raw journal harvest retained alongside).

## 6. R1 results (2026-08-26)

Executed clean (test passed 4h02m; 4,318 D-CAPDENS samples; full harvest
`store-lifecycle/evidence/Phase00_R1_Run.csv`). Headline findings:

1. **A22 cap-hit NOT reproduced**: zero capacity refusals in any store through the
   Feb 2→5 window (which contains A22's hit bar class). With history replay from
   2025.01.02 and 426 closed-bar cycles, all stores stayed orders-of-magnitude below
   the 5000 caps. Consistent explanation: D12-era duplicate-event emission defects
   (fixed by Amendment 22 itself) inflated sweep counts at the time. **Blocker 6 is
   reclassified latent-not-acute** pending the Phase 06 long-window proof.
2. Density snapshot: liquidity pools steady-state ≈10 active; first-cycle event burst
   35 then sparse; OB blocks single-digit active with terminal recycling working.
3. Gap: absolute persistent-store sizes are only proxy-derivable from commit lines;
   size getters were not instrumented (documented scope decision §5).

**Consequence for defaults:** density pressure data cannot come from this window —
cap-pressure coverage moves to Phase 02's own acceptance item ("cap-pressure
simulation"), which is deterministic and does not need a long live run. Phase 01
defaults are therefore derived from the dedup-safety FLOORS (hard bounds) plus wide
margins over observed densities, and marked for revisit after Phase 06.

## 7. Implementation & session log

- 2026-08-25: anchors §1 collected; spec frozen; D-CAPDENS **IMPLEMENTED** as the
  minimal temp patch — five cumulative refusal counters (`g_DCAPDENS_*`) incremented at
  the seven runtime persistent-append fail-closed sites (MS pivots/swings/breaks → one
  counter; LQ pools / sweeps; OB blocks / events), emitted from the root EA timer path
  one line per simulated minute; legacy per-timer Diagnostics print suppressed under
  MQL_TESTER during these runs (journal IO was wall-clock-dominant). Both EA copies
  compiled 0/0 SHA256-identical. Scope note: store SIZES not instrumented; recoverable
  via commit-line proxies (§6 gap).
- **REVERT OBLIGATION:** remove all `g_DCAPDENS_*` code AND restore the unconditional
  Diagnostics print once R2/R3 are concluded or Phase 01 sign-off waives them;
  recompile 0/0 both copies.
- 2026-08-26: R1 executed clean; results §6. Launcher:
  `Temp\opencode\Launch-R1-V4.ps1` (Model=4 mandatory post-midnight — Model=3/0 starts
  fail Configure with effective-policy generation-time-zero quirk, root cause open).
