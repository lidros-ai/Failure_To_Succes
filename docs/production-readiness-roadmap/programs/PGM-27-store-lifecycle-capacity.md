# PGM-27 — Persistent Store Lifecycle & Capacity (Blocker 6)

**Status:** IN_PROGRESS (started 2026-08-25) · **Priority:** P0 · **Findings closed:** F-021, F-024
**Session note 2026-08-25:** orientation verified at file level (all five cap constants +
append/fail-closed sites located; A22/A23 anchors reconfirmed — cap-hit bar 2026.02.05 19:35,
Liquidity sweeps store); Phase 00 study plan committed
(`store-lifecycle/design/PGM-27-phase00-density-study-plan.md`, D-CAPDENS spec + run matrix
R1–R3); Phase 01 policy design drafted
(`store-lifecycle/design/PGM-27-phase01-retention-policy-design.md` — per-store rules,
amortized on-commit prune trigger, determinism guarantee, dedup-safety proof shapes P-OB-1 /
P-LQ-1 / P-MS-1 / P-VIS-1; numeric defaults PENDING(P00)). D-CAPDENS patch queued behind the
PGM-26 M15 regression occupying the single tester instance.
**Owner:** MarketStructure / Liquidity / OrderBlock / Recovery engines
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; a multi-week empirical run crossing
the previously-deadlocking window class with zero capacity failures.

## Purpose

Remove the append-only capacity wall that gates all long-window validation and any live
operation longer than roughly one week of M15 bars. The three analysis stores cap at
5,000 entries, fail closed at the cap, and were empirically proven to deadlock a live run
(216 consecutive failures, zero recovery — Amendments 22–23 deferred the fix as Blocker 6).
This program designs and implements aging/pruning/eviction that preserves every safety
property the stores back: duplicate detection, idempotency, provenance fingerprints, and
monotonic identity.

## Responsibilities

1. A single cross-engine retention policy design (per-store parameters, shared vocabulary).
2. Implementation per engine: Structure points, Liquidity pools+sweeps+events,
   OrderBlock blocks+events.
3. Recovery expected-position registry pruning (F-024).
4. Empirical long-window proof.

## Out of scope

Changing detection algorithms or tolerances (PGM-31); changing commit/publish semantics
(PGM-28); compressing or externally archiving raw history beyond terminal-state retention.

## Design constraints (binding)

- **Prune only terminal-state records** (consumed/invalidated/expired/archived/fully
  mitigated) older than a retention horizon; ACTIVE/PARTIALLY_MITIGATED records are never
  evictable except by their own lifecycle rules.
- **Duplicate-detection integrity:** dedup keys reference recent origin candles; pruned
  records are beyond duplicate-relevance by construction (retention ≥ max lookback used
  by `ContainsDuplicateCandidate`, merge dedup, and liquidity pool matching). Prove this
  per engine in its phase.
- **Idempotency:** pruning must be deterministic given identical inputs (same bar sequence
  → same prune decisions) so bit-identical reruns stay possible for regression baselines.
- **Monotonic IDs/fingerprints never reused; counters never reset.**
- **Fail-closed remains:** if pruning cannot keep up with inflow (pathological regime),
  the store still refuses at cap rather than evicting live state.
- Config-exposed knobs (retention bars/horizons) with validation; defaults chosen from
  empirical density data gathered in Phase 01.

## Dependencies / consumers

- Depends on: none (parallel-safe with 26/28/33). PGM-28.03 (sorted-copy contracts)
  should land before or with 27.02–27.04 to keep enumeration order stable during pruning.
- Consumers: PGM-25 Phases 03–05 (multi-year windows), live operation.
- Upstream: Detection pipelines produce events; Visualization consumes newest-window
  slices (verify render filters unaffected).

## Expected production files

- `MarketStructure/FTS_MarketStructureEngine.mqh` (point store pruning)
- `Liquidity/FTS_LiquidityEngine.mqh` (pool/sweep/event retention + superseded-pool cleanup)
- `OrderBlock/FTS_OrderBlockEngine.mqh` (block/event archival pruning)
- `Recovery/FTS_RecoveryEngine.mqh` (expected-position registry pruning of resolved items)
- `Config/FTS_Configuration.mqh` (retention config sections + validation)

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 00 | Density study | Instrumented read-only diagnostic (`D-CAPDENS`): across a representative multi-week M15 window record store sizes over time, event densities per bar, terminal-state ratios, and the exact bar where prior runs hit caps | Data table committed under `store-lifecycle/evidence/`; default retention values derived and justified — **SUBSTANTIALLY COMPLETE (2026-08-26)**: D-CAPDENS implemented+run (R1 EURUSD Feb2→5 clean PASS 4h02m; evidence `store-lifecycle/evidence/Phase00_R1_Run.csv`). **HEADLINE: A22 cap-hit NOT reproduced — zero refusals in all stores** (Blocker 6 reclassified latent-not-acute; consistent with D12-era duplicate-event inflation since fixed). Density snapshot tiny vs caps. Cap-pressure validation formally moves to Phase 02's deterministic simulation; defaults derived floor-based (see Phase 01). Size-getter instrumentation gap documented. |
| 01 | Cross-engine policy design | One design document defining per-store retention rules, prune triggers (on-commit amortized, bounded work per cycle — no full scans on tick), determinism guarantees, and dedup-safety proofs per store | Design reviewed against constraint list above; sign-off recorded — **READY FOR SIGN-OFF (2026-08-26)**: mechanics + proof shapes complete; concrete defaults filled (2000-bar horizons all stores, B=64/cycle) from dedup floors + R1 densities; `REVISIT-AFTER-PH06` marker on numbers |
| 02 | Structure points pruning | Implement oldest-terminal-first eviction within retention window; bound prune work per refresh; statistics counters | Unit tests incl. cap-pressure simulation; dedup-safety proof vs swing lookback (strength ≤500 ⇒ window bound); M5/M15 snapshot parity on short certified window (structure commits unchanged pre-cap) |
| 03 | Liquidity pruning | Pool lifecycle already expires (500 bars); extend to sweep/event log retention + superseded-pool reconciliation interplay; ensure `CopyEvents` consumers (OB provenance) unaffected for retained window | Unit tests; OB bind provenance resolution succeeds across prune boundary; snapshot parity check |
| 04 | OrderBlock pruning | Archival pruning of FULLY_MITIGATED/INVALIDATED/EXPIRED/CONSUMED blocks + events beyond retention while preserving active-block continuity and `BuildLifecycleInput` merge correctness | Unit tests incl. merge-across-pruned-origin case; Phase16 full suite re-run green |
| 05 | Recovery registry pruning (F-024) | Prune expected-position entries once positions reach terminal closure AND their partial-commit/outbox obligations are resolved (coordinates with PGM-26.02 outbox states) | Unit tests; restart scenario with many historical trades shows stable registry size |
| 06 | Long-window empirical proof | Multi-week M15 run (≥3 weeks simulated) crossing the Amendment-22 deadlock timestamp class; zero capacity failures; zero new reconciliation vetoes; performance profile of prune cost per cycle | Run log archived; evidence CSV; comparison vs pre-fix behavior documented |
| 07 | Certification | Consolidated suite (all four engines' full certification suites re-run) + register update | All green; F-021/F-024 CLOSED; Blocker 6 formally retired via roadmap amendment |

## Risks / notes

- The dedup-safety proofs are the heart of this program — a wrong retention bound can
  resurrect VIS-UP-001-class duplicates or break REM-002 scope gating. When in doubt,
  retain more.
- Prune cadence must be amortized/bounded per closed-bar cycle (never O(store) on tick).
