# FTS Institutional Implementation Roadmap

This directory is the permanent, frozen execution roadmap for the Failure_To_Success project, generated
entirely from the repository audit conducted in this engagement (the Phase 1 repository audit, and
`docs/core-foundation-contracts/` Phases 00-06). It governs all implementation, refactor, test, and
certification work from 2026-07-22 onward.

**Start here:** [`00-MASTER-ROADMAP.md`](00-MASTER-ROADMAP.md) — the complete program list, dependency
graph, critical path, execution order, recommended next program with justification, and open
architectural uncertainties.

## Programs

Each program has its own file in [`programs/`](programs/) with its full definition (purpose, owner,
responsibilities, out-of-scope, dependencies, consumers, upstream producers, expected production/test
files, expected certification outcome) and its complete phase table.

| # | Program | Status |
|---|---|---|
| 1 | [Core Foundation & Shared Contract Stabilization](programs/PGM-01-core-foundation-contracts.md) | IN PROGRESS — compile-certified, runtime pending |
| 2 | [Test Infrastructure & Harness Establishment](programs/PGM-02-test-infrastructure.md) | NOT_STARTED |
| 3 | [Configuration & Domain Contract Certification](programs/PGM-03-configuration-domain.md) | NOT_STARTED |
| 4 | [Market Data, Timeframe & Indicator Synchronization Certification](programs/PGM-04-market-data-timeframe-indicator.md) | NOT_STARTED |
| 5 | [Market Structure Certification](programs/PGM-05-market-structure.md) | NOT_STARTED |
| 6 | [Liquidity Certification](programs/PGM-06-liquidity.md) | NOT_STARTED |
| 7 | [Displacement Model Consolidation](programs/PGM-07-displacement-consolidation.md) | NOT_STARTED |
| 8 | [Fair Value Gap Certification](programs/PGM-08-fair-value-gap.md) | NOT_STARTED |
| 9 | [Order Block Certification](programs/PGM-09-order-block.md) | NOT_STARTED |
| 10 | [Directional Bias & Dealing-Range Certification](programs/PGM-10-bias-dealing-range.md) | NOT_STARTED |
| 11 | [Confirmation Engine Certification](programs/PGM-11-confirmation.md) | NOT_STARTED |
| 12 | [Entry Lifecycle Certification](programs/PGM-12-entry-lifecycle.md) | NOT_STARTED |
| 13 | [Risk Management Certification](programs/PGM-13-risk-management.md) | NOT_STARTED |
| 14 | [Broker Execution Authority Consolidation](programs/PGM-14-broker-execution-authority.md) | NOT_STARTED |
| 15 | [Position Management State Machine Certification](programs/PGM-15-position-management.md) | NOT_STARTED |
| 16 | [Trade Lifecycle Certification](programs/PGM-16-trade-lifecycle.md) | NOT_STARTED |
| 17 | [Cross-Engine Transaction & Gate Integrity Certification](programs/PGM-17-cross-engine-transaction-integrity.md) | NOT_STARTED |
| 18 | [Portfolio Certification](programs/PGM-18-portfolio.md) | NOT_STARTED |
| 19 | [Recovery & Restart Reconciliation Certification](programs/PGM-19-recovery.md) | NOT_STARTED |
| 20 | [System Integration Orchestration Certification](programs/PGM-20-system-integration.md) | NOT_STARTED |
| 21 | [Visualization & Dashboard Read-Only Certification](programs/PGM-21-visualization-dashboard.md) | NOT_STARTED |
| 22 | [Analytics & Diagnostics Certification](programs/PGM-22-analytics-diagnostics.md) | NOT_STARTED |
| 23 | [Offline Optimization Framework Certification](programs/PGM-23-offline-optimization.md) | NOT_STARTED |
| 24 | [Main Expert Advisor Entry Point Certification](programs/PGM-24-main-ea-entry-point.md) | NOT_STARTED |
| 25 | [End-to-End Strategy Validation & Production Certification](programs/PGM-25-end-to-end-validation.md) | NOT_STARTED |

## Rules governing this roadmap

- **No implementation without a program.** Every future change must map to a program and phase listed
  here.
- **Frozen baseline.** Programs and phases are not added, removed, merged, split, or renumbered without
  a documented change recorded in `00-MASTER-ROADMAP.md`'s Roadmap Change Log, including why,
  architectural evidence, affected programs, migration impact, and dependency impact.
- **No status inflation.** A program or phase is only marked IMPLEMENTED, TESTED, or CERTIFIED when the
  corresponding work has actually been done and verified — matching the standard already applied
  throughout Program 1 (every claim in `docs/core-foundation-contracts/` is backed by an actual compile
  log or grep verification, not an assertion).
