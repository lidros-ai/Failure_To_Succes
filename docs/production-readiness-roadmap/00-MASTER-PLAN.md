# FTS Master Production-Readiness Plan

**Document class:** Generation-2 execution roadmap (extends the frozen institutional roadmap)
**Date:** 2026-08-24
**Basis:** Full-repository audit — 71 source files (~301,000 lines), all 47 Core contracts,
all engine clusters, all certification registers, Tests infrastructure, and Master Roadmap
Amendments 1–41. Findings referenced below as F-xxx are evidenced in
[`AUDIT-FINDINGS-REGISTER.md`](AUDIT-FINDINGS-REGISTER.md).

---

## 1. Where the project actually stands (state of the union)

### 1.1 What is proven working (do not regress any of this)

| Capability | Evidence |
|---|---|
| Full Confirmation→Entry→Risk→Execution→OrderSend pipeline places real orders | Amendment 30: first SELL LIMIT executed (retcode 10009); gates 1–16 all cleared |
| Entry-order lifecycle layers 1–3 + candidate cancellation | Amendments 38–40; LifecycleRegistrationGap scenario 19/19; PendingOrderCancellation 13/13; A41 partial run: zero UNKNOWN_LIFECYCLE across 8+ transactions |
| FVG same-bar retry tolerance | Amendment 41 fix at `FairValueGap/FTS_FairValueGapEngine.mqh:5766-5797`; FVGClosedBarRetry scenario 7/7 |
| OB duplicate collapse preserving certified trade | Amendment 34 (VIS-UP-001), both dedup sites verified in code (`FTS_OrderBlockEngine.mqh:6421-6442`, `18120-18158`) |
| M15 trading unblocked via ATR-relative entry cap | Amendment 35; M15 pending orders placed live |
| Programs 1–24 compile+runtime certified | Roadmap Complete Program List + per-domain evidence CSVs |
| Inputs interface reorganized; every visible input audited | Amendment 32; INPUTS-INTERFACE-AUDIT.md |

### 1.2 What the audit found standing between here and production

Five themes, converted to programs:

1. **Capital safety has restart holes** (P0). Drawdown peaks and daily-loss baselines
   bootstrap to *current* equity on every start and their restore APIs have zero callers
   (F-001) — a restart resets loss limits exactly when capital is impaired. Duplicate
   suppression around OrderSend is entirely in-RAM (F-002): a crash between broker
   acceptance and record archival permits re-entry at the same signal. Netting accounts
   are unsupported but undetected (F-003); permanent reconciliation ratchets have no
   automated clearing path (F-004); a pending order placed before a restart that later
   fills leaves real exposure flagged UNMANAGED with the EA halted (F-005).
2. **A capacity wall blocks long validation and live operation** (P0). The three
   persistent analysis stores (structure points / liquidity sweeps / order blocks +
   events, caps 5,000, append-only, fail-closed at cap) empirically deadlocked a live
   run (216 failures, zero recovery) and were deliberately deferred as Blocker 6
   (Amendments 22–23). Nothing longer than ~a week of M15 bars can be validated until
   aging/pruning exists (F-021). Recovery's expected-position capacity shares the class
   (F-024).
3. **The four SMC engines are siblings, not twins** (P1). Only FVG tolerates the
   legitimate same-bar/newer-cycle retry that Integration's advance-only-after-success
   design produces; Structure/Liquidity/OB re-run full refresh where touch counters,
   mitigation ratchets and statistics can double-apply (F-011). OB bind lacks FVG's
   partial-overwrite guard (F-012); sweep confirmation accepts any same-direction break
   within a 1,500-bar window regardless of proximity (F-013); dedup tolerances differ
   between the two OB paths (F-014); MS bind identity omits bar time (F-015).
4. **Observability is partly theater** (P1). The EventBus has zero production subscribers
   — every published event is dead-lettered (F-026). The analytics engine receives only
   recovery samples; trade/equity/execution/risk producers live solely inside two unwired
   Core coordinators, so reports/dashboards show EMPTY_DATASET and health reads STALE
   forever (F-028). The indicator engine is fully dormant (F-027). ~15–18K lines of
   foundation contracts — including the entire five-stage gate-commit chain and closed-bar
   pipeline FSM — compiled but unreachable, so the safety properties they demonstrate are
   not what executes (F-025).
5. **Operations are manual** (P1/P2). Two EA copies must be kept byte-identical by hand
   (F-035); integration dedup relies on single-slot keys (F-031); known-halt recovery is
   tribal knowledge; 15 documented status contradictions mislead newcomers (F-044).

### 1.3 Architecture truth map (what actually runs)

Verified by grep across the whole tree; this is the map future work must match or amend.

```text
Root EA Failure_To_Success.mq5 (thin facade, 17 input groups / 108 inputs)
  └─ Integration CFTSSystemIntegrationEngine (13 coordinators, ~24.7K lines)
       ├─ Tick route: RuntimeContext.Refresh → PositionManagement.ManageAllPositionsViaExecution
       │              → new-bar detection
       ├─ Closed-bar route (inline, single thread, fail-closed per stage):
       │    MarketData → Timeframe → [Indicators: DORMANT no-op] → MarketStructure
       │    → Liquidity → OrderBlocks → FVG → MarketContext → Confirmation(permit)
       │    → Entry(permit) → Risk → Execution(SOLE OrderSend authority)
       │    → PositionMgmt → Lifecycle → Recovery → Portfolio → Analytics(recovery only)
       │    m_last_processed_closed_bar_time advances only after ALL stages succeed;
       │    failed bars retry with fresh cycle_id (the A41 contract)
       ├─ Transaction route: tx-key dedup (single slot) → Execution sync → Position sync
       │    → Lifecycle sync → A39 flat→open backfill (Recovery + Lifecycle registration)
       │    → Portfolio refresh → health gate
       └─ Timer route: portfolio refresh, throttled recovery run, gated Position.Reconcile,
            analytics OnTimer, viz maintenance/initial-sync retry
Wired Core spine: ConfirmationEntrySchedulingCoordinator, ExecutionOwnershipConsumption-
Coordinator (+ ExecutionPlanIntegrity), adapter chain Candidate→Risk→Plan→Request→Intent,
DurablePersistenceFoundation, VisualizationSnapshotCoordinator.
UNWIRED Core fleet (phantom, F-025): GateCommit chain ×5, ClosedBar trio, BE/Trail/TP/
PartialClose binding coordinators, FinalClosure/Orphan/PositionRegistration coordinators,
restart-recovery chain, TradeTransactionAuthoritativeRouter, SnapshotCurrency,
ModuleManager (declared member, never driven), InstitutionalValidationHarness (member),
TesterQualification (root-owned instance IS used; harness probes not).
Dormant subsystems: IndicatorEngine (0 registrations), OptimizationEngine (declared only),
EventBus subscribers/queued mode (none), Analytics producers (recovery excepted).
```

Dependency direction remains clean end-to-end (Analysis never touches broker APIs;
Execution holds the only OrderCheck/OrderSend sites at `FTS_TradeExecutionEngine.mqh:
7319/12590` and `9372/12757/14754`; Visualization is read-only with zero trading calls).

---

## 2. Program list, dependencies, execution order

| # | Program | Priority | Depends on | Parallel-safe with |
|---|---|---|---|---|
| 26 | Capital-Safety & Durability Hardening | **P0** | none | 27, 28, 33 |
| 27 | Persistent Store Lifecycle & Capacity (Blocker 6) | **P0** | none | 26, 28, 33 |
| 28 | Closed-Bar Replay & Evidence Integrity | P1 | none (28.05 informs 31.01) | 26, 27, 33 |
| 29 | Analytics & Observability Wiring | P1 | 30.01 disposition for sampling location (may proceed inline) | 27, 31 |
| 30 | Foundation Contract Reconciliation | P2 | decisions informed by 26–29 outcomes | 32 |
| 31 | Detection Robustness & Timeframe Generalization | P1 | 28.05 (tolerance unification first) | 29, 33 |
| 32 | Configuration Authority Completion (closes D6) | P2 | 31.02 (policy guard co-designed) | 30 |
| 33 | Operational Readiness & Platform Hygiene | P1 | none | all |
| 25 | End-to-End Validation Phases 02–08 (existing) | terminal | 26+27+28 minimum before long-window phases; 32 (D6 closure) + 33.09 before sign-off | — |

### Critical path

```text
Wave 1 (start immediately, parallel):
  PGM-26 (capital safety) ─┐
  PGM-27 (Blocker 6)      ─┼─► unblock long-window validation
  PGM-28 (replay uniform) ─┘
  PGM-33.01 docs reconciliation + .02 deployment sync (cheap, immediate)

Wave 2:
  PGM-29 (analytics/viz)   PGM-31 (robustness)   PGM-33 remainder

Wave 3:
  PGM-30 (wire-or-retire)  PGM-32 (config authority/D6)

Terminal:
  PGM-25 Phase 02 relaunch (M15 pilot + fixes integrated) → 03 regression suite
  → 04 walk-forward → 05 Monte Carlo → 06 sensitivity → 07 forward/demo → 08 sign-off
```

Rationale for wave ordering: everything that can corrupt a multi-week empirical result
(capacity wall, replay asymmetry, restart-resettable limits) must land **before** the
expensive validation phases, otherwise results must be discarded when the fixes land.

### In-flight item to fold in

The launched pilot `Tests/Scenario/.../FTS_Program25_M15_Phase02_Pilot_EURUSD.tester.ini`
(EURUSD M15, Feb 1–15) validates Amendments 35/39/40/41 together. Let it finish; record
results under `docs/end-to-end-validation/evidence/`. Its findings feed PGM-25 Phase 02
relaunch after Wave 1 lands. Its open follow-ups are already registered: aged-candidate
expiration proof (F-048 → PGM-28.07) and fill-scenario visualization cert (F-041 → PGM-29.05).

---

## 3. Acceptance definition for v1.0 production (mapped to programs)

| Readiness domain (Overview §Production Readiness) | Covered by |
|---|---|
| Capital safety (limits survive restart; no unauthorized exposure) | PGM-26 |
| Long-session correctness (no capacity deadlock; idempotent replay) | PGM-27, PGM-28 |
| Validation (tester, backtest, WFO, Monte Carlo, regression, forward) | PGM-25 Phases 02–08 |
| Trading correctness (deterministic, non-repainting, traceable) | certified PGM-05…12 + PGM-28 hardening |
| Broker execution (retcodes, partials, cancels, account modes) | PGM-26 (+ certified PGM-14/15) |
| Recovery (clean/partial-commit/orphan/restart scenarios) | PGM-26 + certified PGM-19 |
| Observability (complete diagnostics, truthful health/analytics) | PGM-29, PGM-33 |
| Configuration authority (every input owned and routed) | PGM-32 (D6 closure) |
| Operations (runbook, rollback, monitoring, deployment control) | PGM-33 |
| Codebase integrity (documented behavior = executed behavior) | PGM-30 |

No unreviewed high-severity finding may remain open at sign-off: every F-xxx in the
register must carry a disposition (fixed+evidence, explicitly accepted with rationale, or
archived-out-of-scope).

---

## 4. Standing engineering constraints (inherited, unchanged)

- Both EA copies byte-identical, compiled 0 errors / 0 warnings every change
  (PGM-33.02 automates the check; until then manual SHA256 compare).
- Temporary diagnostics named `D-*`: add → run → revert; never commit.
- Fail-closed direction only: uncertainty closes authority; management-only mode protects
  existing positions while new trading stays shut.
- Commit-then-publish discipline; immutable fingerprints; one-time plan consumption;
  Execution remains the sole broker-write authority.
- No AI runtime, no external network calls in v1.0.
- Tester input delivery: `[TesterInputs]` in `.tester.ini` does not apply in this
  environment — use the Inputs tab or `.set` files (Amendment 31 note).
- Strategy Tester reliability facts (Amendment 41): launch from the real install path
  `C:\Program Files\MetaTrader 5\terminal64.exe`; do not trust Git-Bash `tasklist`
  (false negatives) — use PowerShell `Get-Process`.

---

## 5. Evidence conventions for this roadmap

- Per-program evidence: `docs/production-readiness-roadmap/<program-domain>/evidence/
  <Phase>_<Subject>_TestRun_Results.csv` following the de-facto standard columns already
  used by the certification registers.
- Compile proof: MetaEditor output captured per phase (0 errors / 0 warnings).
- Scenario tests: stage `.ex5` to `Scripts/Failure_To_Success/`, attach to demo chart,
  assert via `FTS_TestResultReporter` (precedent: LifecycleRegistrationGap 19/19,
  PendingOrderCancellation 13/13, FVGClosedBarRetry 7/7).
- Long runs: raw logs archived to `Tester/logs/archive/<descriptive-name>_runYYYYMMDD.log`;
  summary + key excerpts into the program's evidence directory.

---

## 6. Risk acceptance register (pre-declared)

Items knowingly deferred by this plan, with rationale:

| Item | Disposition | Revisit trigger |
|---|---|---|
| Netting-account support beyond detection/refusal | Out of scope v1.0 (hedging assumed; explicit startup refusal added by PGM-26.03) | operator requirement for netted accounts |
| Management-only latch exit without restart | Accepted (safe direction); documented in runbook | operational pain evidence |
| Single-symbol concentration across parallel chart instances | Partially mitigated (account-wide exposure read); documented limitation | multi-chart deployment intent |
| EventBus subscriber rollout beyond telemetry-tap formalization | Decision inside PGM-30; default = formalize tap, delete queued mode | a concrete cross-engine reactive need |
| Legacy `CompareExecutionPlan` vs ExecutionPlanIntegrity duplication | Resolved by PGM-30 retirement pass | n/a |
| D-numbering skip (no D10) and duplicated D12 doc file | Canonicalized in PGM-33.08 documentation reconciliation | n/a |

---

## 7. Program file index

See [`programs/`](programs/):
`PGM-26-capital-safety-durability-hardening.md`,
`PGM-27-store-lifecycle-capacity.md`,
`PGM-28-replay-evidence-integrity.md`,
`PGM-29-analytics-observability-wiring.md`,
`PGM-30-foundation-contract-reconciliation.md`,
`PGM-31-detection-robustness-timeframe-generalization.md`,
`PGM-32-configuration-authority-completion.md`,
`PGM-33-operational-readiness-platform-hygiene.md`.

Each program file follows the established PGM format: purpose, owner, responsibilities,
out-of-scope, dependencies/consumers/upstream producers, expected production/test files,
expected certification outcome, and a complete phase table with acceptance criteria.

---

## 8. Change log

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-08-24 | Initial generation-2 roadmap created from full-repository audit; programs PGM-26…PGM-33 defined; findings F-001…F-048 registered. |

---

## 9. Proposed Amendment 42 (to be applied to `docs/institutional-roadmap/00-MASTER-ROADMAP.md`)

Per the frozen-baseline rule, adding programs requires a documented change. Proposed text
for the Roadmap Change Log (operator applies verbatim or amends):

> ### Amendment 42 - 2026-08-24 (Generation-2 roadmap: Programs 26-33 chartered from full-repository audit)
>
> **Why:** Following Amendment 41, a complete repository audit (all engines, all Core
> contracts, all registers) was performed to plan the path from "pipeline trades end-to-end"
> to "production-ready". It produced 48 evidenced findings (see
> `docs/production-readiness-roadmap/AUDIT-FINDINGS-REGISTER.md`). Eight new programs are
> required to close them before Program 25's expensive long-window validation phases.
>
> **Change:** Programs PGM-26 through PGM-33 are chartered, defined in
> `docs/production-readiness-roadmap/programs/`. Numbering continues the frozen sequence;
> no existing program is renumbered, merged, or split. Program 25 remains the terminal
> validation campaign; its Phases 02-08 now formally depend on PGM-26/27/28 completion
> (long-window validity) and PGM-32/33.09 (sign-off prerequisites).
>
> **Architectural evidence:** findings F-001..F-024 (capital/capacity/replay classes),
> F-025..F-030 (phantom foundation fleet measured at ~15-18K unreachable lines),
> F-031..F-048 (integration/config/observability/operations classes).
>
> **Affected programs:** PGM-25 (dependency additions), all Wave-1 programs (new).
> **Migration impact:** none (no persisted-format changes yet; PGM-26.01/26.02 introduce
> versioned durable records with explicit migration notes in their phases).
> **Dependency impact:** PGM-25 Phase 02+ blocked until PGM-26, PGM-27, PGM-28 certify.
