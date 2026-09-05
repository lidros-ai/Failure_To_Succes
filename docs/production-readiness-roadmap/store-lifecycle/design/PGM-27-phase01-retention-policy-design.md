# PGM-27 Phase 01 — Cross-Engine Retention Policy Design

**Status:** DRAFT (2026-08-25) — mechanics and proofs fixed; numeric defaults
`PENDING(P00)` pending the density study. Sign-off deferred until defaults land.
**Binding constraints source:** program file §Design constraints; phase table rows 02–05.

## 1. Shared vocabulary

- **Record**: one element of a persistent store array.
- **Terminal state**: record can never transition again by design
  (OB: FULLY_MITIGATED / INVALIDATED / EXPIRED / CONSUMED / archived;
  Liquidity pool: swept-expired / expired / superseded-and-reconciled;
  Liquidity sweep event: immutable fact, terminal at creation;
  MarketStructure break/pivot/swing: immutable fact, terminal at creation).
- **Retention horizon `H`** (per store, bars): records older than `H` bars AND terminal
  are evictable. Immutable-fact stores use `H` alone (they are born terminal).
- **Eviction rule**: oldest-first (by creation/bar key), bounded batch per cycle.
- **Prune trigger**: on-commit, amortized — prune pass runs inside the closed-bar commit
  path only, with a work budget `B` records/cycle (default 64). Never on tick.
  If budget exhausts before backlog clears, continue next cycle; store still refuses at
  cap if inflow outpaces pruning (fail-closed preserved).

## 2. Per-store rules

| Store | Array(s) | Terminal predicate | Dedup-relevance bound | Retention default |
|---|---|---|---|---|
| MarketStructure | `m_persistent_pivots/swings/breaks` | immutable facts | swing-detection lookback (strength ≤500 ⇒ bounded window) | **2000 bars** |
| Liquidity pools | `m_persistent_pools[]` | expired/swept-expired/superseded | pool matching window ≤ pool expiry (500 bars default) | **2000 bars** (≥4× expiry) |
| Liquidity sweeps | `m_persistent_events[]` | immutable facts | OB provenance binds reference recent sweeps only | **2000 bars** (matches pools) |
| OrderBlock blocks | `m_persistent_blocks[]` | FULLY_MITIGATED/INVALIDATED/EXPIRED/CONSUMED/archived | origin.candle_time + break_time + geometry vs freshness-capped candidates (**20 bars**) | **2000 bars** (100× freshness bound) |
| OrderBlock events | `m_persistent_events[]` | immutable facts | provenance resolution for retained window only | **2000 bars** (matches blocks) |

Prune work budget **B = 64 records/cycle**, amortized on-commit. All horizons
`PENDING(REVISIT-AFTER-PH06)` — R1 (2026-08-26) showed orders-of-magnitude headroom
under current densities (`store-lifecycle/evidence/Phase00_R1_Run.csv`: zero refusals,
single-digit active blocks, ~10 active pools), so these floors are conservative by
construction; cap-pressure validation is Phase 02's deterministic simulation.

Active/partially-mitigated records are NEVER evictable except by their own lifecycle
rules reaching terminal state (constraint honored structurally: eviction predicate =
`is_terminal(record) && age(record) > H`).

## 3. Determinism guarantee

Prune decisions depend only on `(record fields, current bar time, H, B)` — all pure
functions of the bar sequence. Identical replay ⇒ identical prunes ⇒ bit-identical
post-prune enumeration order (oldest-first removal preserves relative order of
survivors). Monotonic IDs/fingerprint counters are engine-level and untouched by
pruning (constraint honored).

## 4. Dedup-safety proofs (per store, to be completed with P00 numbers)

- **P-OB-1**: every dedup comparison involving a NEW candidate only reads persistent
  blocks with `break_time >= now - freshness_max` (freshness_max = 20 bars,
  confirmed from runtime rejection logs + Confirmation stage gate). With
  `H_ob ≥ k×freshness_max`, no evictable block is ever read by a dedup path. ✔ shape
  confirmed against `ContainsDuplicateCandidate` (candidate-array scoped),
  `BuildLifecycleInput` merge dedup, `FindPersistentBlockIndex`.
- **P-LQ-1**: pool matching only considers pools whose expiry has not lapsed
  (`pool_expiry_bars`, default 500). With `H_lqp ≥ pool_expiry_bars`, evicted pools are
  already invisible to matching. Sweep events referenced by OB provenance binds within
  retained window are never pruned (event retention ≥ block retention).
- **P-MS-1**: swing/break consumers read bounded recent windows (detection lookback ≤500);
  `H_ms ≥ lookback` makes pruning invisible to detection/classification.
- **P-VIS-1** (render safety): Visualization consumes newest-window slices; verify render
  filters unaffected post-prune in phases 02–04 snapshot-parity checks.

## 5. Fail-closed preservation

Capacity-refusal counters (added by P00 instrumentation, kept permanently) make the
"refuses at cap rather than evicting live state" behavior observable. Acceptance for
Phase 06 reuses them: zero capacity failures across the long window.

## 6. Open items

1. Numeric defaults per store (P00 runs R1–R3).
2. Confirm exact OB provenance read-window for sweep events (phase 03 task).
3. PGM-28.03 sorted-copy contract landing order (program file dependency note).
