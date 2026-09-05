# PGM-30 — Foundation Contract Reconciliation (Wire-or-Retire)

**Status:** NOT_STARTED · **Priority:** P2 · **Findings closed:** F-023, F-025, F-026, F-027, F-029, F-030
**Owner:** Core/ contracts + EventBus + IndicatorEngine + Integration membership
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; zero-behavior-change proofs
(byte-identical tester run where feasible); documented architecture = executed architecture.

## Purpose

Resolve the phantom-fleet problem: ~15–18K lines of hardened foundation contracts are
compiled into every build but never invoked — the entire five-stage gate-commit chain
(~10.5K lines), the closed-bar pipeline FSM trio (~6.6K), all four position-binding
coordinators, FinalClosure/OrphanTransaction/PositionRegistration coordinators, the
restart-recovery chain, TradeTransactionAuthoritativeRouter, SnapshotCurrencyValidator,
ModuleManager (declared member, never driven), plus a fully dormant IndicatorEngine and an
EventBus with zero production subscribers. Two parallel implementations of the same safety
choreography exist; only one runs. Every future audit and every new engineer pays this tax,
and drift between the documented contracts and executed inline logic compounds silently.

This program makes one decision per contract — **WIRE**, **RETIRE (archive)**, or
**ABSORB (extract the valuable invariants into the live path)** — then executes it.

## Responsibilities

1. Disposition register: one row per unwired class/member with rationale.
2. Archival mechanics per versioning strategy (move retired files outside active include
   paths; delete legacy types; strip dead members).
3. EventBus finalization; IndicatorEngine finalization; SnapshotCurrency finalization.
4. Compile-weight and review-surface reduction verification.

## Out of scope

Re-architecting the working inline pipeline to "adopt" coordinator designs wholesale
(behavior risk without need); any change to trading semantics.

## Dependencies / consumers

- Depends on: outcomes of PGM-26 (outbox may absorb parts of ExecutionLifecycleRegistrationAdapter),
  PGM-29.01 (sampling decision absorbs FinalClosure/PositionRegistration sampling roles).
- Consumers: everything downstream of reduced compile weight; all future audits.
- Parallel-safe with PGM-32.

## Expected production files

- `Core/*` (deletions/moves + possibly small absorptions)
- `Integration/FTS_SystemIntegrationEngine.mqh` (member removals)
- `IndicatorEngine/FTS_IndicatorEngine.mqh` (retain-and-wire OR archive)
- `Core/FTS_EventBus.mqh` (tap formalization / queued-mode removal)
- `Tests/…` (retired-class test archival)

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 01 | Disposition register | One table row per class/method from findings F-025–F-030 with decision + rationale. Defaults: RETIRE unless (a) a concrete near-term consumer exists, or (b) its invariant is currently enforced nowhere and cheaply absorbable | Register reviewed by operator; decisions signed |
| 02 | Archival execution | Move retired `.mqh` to `Archive/Foundation/<date>/` outside include paths; delete legacy `SFTSResult`/`SFTSRuntimeMetrics`; remove dead members (`m_optimization_engine`, dead facades/adapters, unused getters per F-030 list); retire corresponding orphaned tests to Archive | Repo compiles 0/0; grep proves zero references; binary-size/build-time delta recorded |
| 03 | EventBus finalization | Formalize telemetry-tap role in header documentation; delete queued mode + subscriber-management API if no consumer materializes; add ring aging or document wraparound semantics explicitly | Decision implemented; unit suite updated; zero production call-site changes required |
| 04 | IndicatorEngine finalization | Decision: (a) RETIRE (most likely — downstream computes from bar caches; ATR already computed deterministically in Domain lib), or (b) WIRE with first concrete consumer + policy flip + Ichimoku indexing contract doc | Either archived cleanly or wired with new consumer tests; ON_DEMAND no-op ambiguity eliminated |
| 05 | SnapshotCurrency finalization | Decide: adopt as shared freshness authority inside closed-bar pipeline validation (small absorption: validate producer metadata at commit points) vs RETIRE given engines enforce currency ad hoc | If absorbed: pipeline validation extended with tests; if retired: ad-hoc checks enumerated in one audit note so coverage is explicit |
| 06 | Dormant Save() hazard guard (F-023) | Whatever the repository disposition, add the overwrite guard to `TradePlanPersistenceRepository::Save()` (terminal-state records reject non-evidenced overwrites) since PGM-26 makes persistence more central | Unit test for guarded overwrite |
| 07 | Zero-behavior proof | Re-run consolidated regression suites; one certified-window tester run compared against pre-refactor baseline (trade plan byte-compare where applicable) | All green; baseline comparison recorded; findings F-023/F-025–F-030 CLOSED |

## Risks / notes

- The only acceptable outcome is fewer moving parts with identical behavior — any phase
  that would change trading behavior belongs in another program.
- Absorption candidates must carry their tests with them (e.g., if any binding-coordinator
  invariant is absorbed into Position commit paths, port its assertions).
