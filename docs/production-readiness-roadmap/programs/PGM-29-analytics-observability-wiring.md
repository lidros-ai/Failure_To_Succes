# PGM-29 — Analytics & Observability Wiring

**Status:** NOT_STARTED · **Priority:** P1 · **Findings closed:** F-028, F-041, F-042, F-047
**Owner:** Analytics engine + Integration sampling points + Visualization certification
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; analytics registries demonstrably
fed in a live tester run; visualization position-lifecycle (C2) certified through an
actual fill; health states truthful.

## Purpose

Make observability real. Today the analytics engine receives only recovery samples —
trade/equity/execution/risk producers live exclusively inside two Core coordinator classes
that are never instantiated (`FTS_FinalClosureIntegrationCoordinator.mqh:1228`,
`FTS_PositionRegistrationIntegrationCoordinator.mqh:1315`) — so reports show EMPTY_DATASET,
dashboards carry no performance rows, and analytics health reads WARNING/STALE forever.
Separately, the visualization's position-lifecycle certification (VIS-C2) and the
pending-snapshot clear-on-fill/cancel/expire path remain unproven because no certified
scenario ever filled a LIMIT order.

## Responsibilities

1. Choose and implement the sampling architecture (inline Integration commit-point calls
   vs adopting/wiring the two orphaned coordinators).
2. Equity/risk sample production on the timer path.
3. Truthful health semantics (distinguish "no trades yet" from "feed missing").
4. Determinism investigation of the two drifting diagnostic counters.
5. Visualization completion: C2 lifecycle scenario, VIS-C1-005 clear paths, VIS-C1-002
   availability flags, AttemptRecovery re-validation, label-truncation mitigation.

## Out of scope

New analytics metrics beyond existing registry schemas; dashboard redesign; EventBus
subscriber architecture (PGM-30 decides); PGM-33 logging hygiene.

## Dependencies / consumers

- Depends on: soft dependency on PGM-30.01 disposition for coordinator adoption decision;
  may proceed immediately via inline-sampling route if operator prefers minimal-risk path
  (recommended). Fill-scenario phase benefits from PGM-26.02 outbox (restart safety) but
  does not require it.
- Consumers: PGM-25 Phases 03–08 (all empirical reporting depends on real analytics),
  operations monitoring (PGM-33 runbook references these outputs).

## Expected production files

- `Integration/FTS_SystemIntegrationEngine.mqh` (sampling call sites at existing commit
  points: execution result, position registration, risk decision, closure)
- `Analytics/FTS_AnalyticsEngine.mqh` (health-semantics refinement only)
- `Visualization/FTS_VisualizationEngine.mqh` (availability flags, recovery validation)
- `Tests/Scenario/<FillLifecycle>/` new scenario

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 00 | Architecture decision record | Compare inline-sampling vs coordinator-adoption against: minimal diff to certified pipeline, testability, PGM-30 retirement impact | ADR committed; operator sign-off recorded |
| 01 | Trade + execution sample wiring | At the existing execution-result commit point and position-registration point, call `AddTradeSample`/`AddExecutionSample` with values already computed there (no recomputation); preserve exactly-once per event via existing cycle keys | Tester run with N trades shows N trade samples + matching execution samples; CSV export populated |
| 02 | Equity + risk sample wiring | Timer-path sampler: bounded-frequency account snapshot → `AddEquitySample`; risk decisions sampled at decision build (approved/vetoed/rejected with reason codes) | Multi-day run shows equity curve samples at configured cadence; risk sample counts match gate logs |
| 03 | Truthful health semantics | Analytics health distinguishes: NO_DATA_EXPECTED (engine armed, zero opportunities), OPERATIONAL (samples flowing), STALE (samples expected but absent), DEGRADED (partial) — reusing certified diagnostic-category vocabulary | Unit tests per state; live-run health reads OPERATIONAL during trading and NO_DATA_EXPECTED on quiet windows (not STALE) |
| 04 | Counter-drift determinism (F-047) | Investigate timer-event Δ≈66 / routing-failure Δ≈121 drift between bit-identical runs; root-cause (likely timer-edge vs bar-boundary nondeterminism); either fix or document as environmental with evidence | Root-cause note; fix landed or ACCEPTED rationale with repro script |
| 05 | Visualization lifecycle certification (F-041/F-042) | Build filling-LIMIT scenario (tighter entry distance or market-window selection so a pending fills): prove VIS-C2 proposed→pending→filled→managed→closed rendering incl. VIS-C1-005 snapshot clear-on-fill/cancel/expire; set VIS-C1-002 availability flags from computed values (mirror of VIS-C1-001 fix pattern); AttemptRecovery requires next-render success before claiming RUNNING | Scenario evidence CSV with per-stage render assertions; visual-mode spot check screenshots archived; register items closed |
| 06 | Certification | Consolidated analytics+viz suites re-run; one multi-day M15 tester run with full analytics export attached as evidence | All green; findings F-028/F-041/F-042/F-047 CLOSED |

## Risks / notes

- Sampling must not alter trading behavior: all call sites are post-commit, read-only
  consumers of already-committed results (same discipline as Visualization).
- The fill scenario doubles as the long-missing proof for Amendment 40's cancel-on-expire
  under a *filled*-order race — coordinate with PGM-28.07.
