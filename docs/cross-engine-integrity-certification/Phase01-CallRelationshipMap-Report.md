# Program 17, Phase 01 — Full Inventory and Call-Relationship Mapping

**Status: COMPLETE (2026-08-01). Resolves Discovery Item D3. Major finding: of the 26 `Core/`-folder
files this program's own roadmap entry names (the roadmap's own summary says "25 files" but its own
enumerated list contains 26 filenames — a minor documentation arithmetic slip, noted but not a code
defect), only 10 are reachable from the live, running system (root EA → Integration engine, the only
call chain this codebase actually wires). The remaining 16 files' primary classes are never
instantiated anywhere in the entire repository — not as a class member, not as a local variable, not as
a pointer, not even by each other — outside their own class declaration. This includes the entire
`*GateCommitCoordinator` family (Lifecycle/Portfolio/RuntimeHealth/TradingAuthority) and the entire
`*BindingCoordinator` family (BreakEven/TrailingStop/PartialClose/TPLadder) — i.e., every file this
program's own Phase 02 and Phase 03 were scoped to certify. This is a structural/wiring finding, not
(yet) classified as a functional defect; it fundamentally reshapes what "certification" can mean for
Phases 02-08 and is presented for a user decision before those phases proceed.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 01: read all (26) files; build the actual call
graph between them. Acceptance criterion: "Map covers all 26 files with no unresolved reference."
Formally tracked as Discovery Item D3 (Amendment 1) — "may not be resolved by assumption — only by a
complete call graph... with no unresolved reference."

## 1. File inventory (exhaustive, exact)

The roadmap's own "Architectural owner" section enumerates 26 distinct filenames (verified by direct
count) despite labeling the count "(25 files)" — a minor documentation arithmetic discrepancy in the
roadmap text itself, not a code issue. All 26 files exist on disk, confirmed via direct listing; total
40,921 lines:

| File | Lines |
|---|---|
| `FTS_ApprovedPlanExecutionRequestAdapter.mqh` | 708 |
| `FTS_ApprovedTradePlan.mqh` | 1,653 |
| `FTS_BreakEvenStateBindingCoordinator.mqh` | 1,101 |
| `FTS_BrokerConstraintExecutionIntentAdapter.mqh` | 823 |
| `FTS_ClosedBarCoordinator.mqh` | 1,001 |
| `FTS_ClosedBarRuntimeCoordinator.mqh` | 2,570 |
| `FTS_ConfirmationEntrySchedulingCoordinator.mqh` | 1,853 |
| `FTS_DurablePersistenceFoundation.mqh` | 463 |
| `FTS_EntryCandidateRiskAdapter.mqh` | 1,982 |
| `FTS_ExecutionLifecycleRegistrationAdapter.mqh` | 1,416 |
| `FTS_ExecutionOwnershipConsumptionCoordinator.mqh` | 1,156 |
| `FTS_ExecutionPlanIntegrity.mqh` | 1,498 |
| `FTS_FinalClosureIntegrationCoordinator.mqh` | 1,424 |
| `FTS_LifecycleGateCommitCoordinator.mqh` | 2,114 |
| `FTS_MarketAnalysisRoutingCoordinator.mqh` | 3,077 |
| `FTS_OrphanTransactionHandlingCoordinator.mqh` | 1,448 |
| `FTS_PartialCloseTransactionBindingCoordinator.mqh` | 1,298 |
| `FTS_PortfolioGateCommitCoordinator.mqh` | 2,019 |
| `FTS_PositionRegistrationIntegrationCoordinator.mqh` | 1,440 |
| `FTS_RiskDecisionApprovedPlanAdapter.mqh` | 951 |
| `FTS_RuntimeHealthGateCommitCoordinator.mqh` | 2,487 |
| `FTS_TPLadderBindingCoordinator.mqh` | 1,128 |
| `FTS_TradePlanPersistence.mqh` | 2,376 |
| `FTS_TradeTransactionAuthoritativeRouter.mqh` | 1,506 |
| `FTS_TradingAuthorityGateCommitCoordinator.mqh` | 2,330 |
| `FTS_TrailingStopStateBindingCoordinator.mqh` | 1,099 |

## 2. Methodology

Given this phase's own objective is a **call-relationship map**, not per-file algorithmic correctness
(that is Phases 02-08's job on whichever files turn out to matter), the audit method matches the
question being asked: (a) the static `#include` graph among all 26 files, giving the compile-time
dependency shape; (b) exhaustive repository-wide grep for every primary class name declared in each
file, to find every instantiation site (member declaration, pointer member, local variable) anywhere in
the codebase; (c) for each instantiation found, a recursive reachability check — is the *host* file
itself reachable from `Integration/FTS_SystemIntegrationEngine.mqh` (the only file the root EA,
`Failure_To_Success.mq5`, actually includes and initializes)? This was repeated to a fixed point (no
newly-discovered live host in the last pass) rather than stopping at depth one, since an early,
overly-shallow pass incorrectly concluded `FTS_ExecutionPlanIntegrity.mqh` was unreachable before a
one-hop-deeper check found it instantiated inside `CFTSApprovedPlanExecutionRequestAdapter` (itself
confirmed live).

## 3. Static `#include` dependency graph

```
FTS_ApprovedPlanExecutionRequestAdapter.mqh  → Types, OperationResult, ApprovedTradePlan, ExecutionPlanIntegrity
FTS_ApprovedTradePlan.mqh                    → Types, OperationResult
FTS_BreakEvenStateBindingCoordinator.mqh     → Types, OperationResult, TradePlanPersistence, Position, Lifecycle
FTS_BrokerConstraintExecutionIntentAdapter   → Types, OperationResult, ApprovedPlanExecutionRequestAdapter, Execution
FTS_ClosedBarCoordinator.mqh                 → Types, OperationResult
FTS_ClosedBarRuntimeCoordinator.mqh          → Types, OperationResult
FTS_ConfirmationEntrySchedulingCoordinator   → Types
FTS_DurablePersistenceFoundation.mqh         → Execution, Position, TradePlanPersistence, PersistentLifecycleRecoveryHandoffCoordinator, PostExecutionRecoveryContract
FTS_EntryCandidateRiskAdapter.mqh            → Types, OperationResult, TradingAuthorityGateCommitCoordinator
FTS_ExecutionLifecycleRegistrationAdapter    → Types, OperationResult, ApprovedTradePlan, Execution, Position, Lifecycle
FTS_ExecutionOwnershipConsumptionCoordinator → Types, OperationResult, ApprovedTradePlan, ApprovedPlanExecutionRequestAdapter, BrokerConstraintExecutionIntentAdapter, Execution
FTS_ExecutionPlanIntegrity.mqh               → Types, OperationResult, ApprovedTradePlan
FTS_FinalClosureIntegrationCoordinator       → Types, OperationResult, TradePlanPersistence, Position, Lifecycle, Portfolio, Analytics
FTS_LifecycleGateCommitCoordinator.mqh       → Types, OperationResult, RecoveryGateCommitCoordinator, PortfolioGateCommitCoordinator
FTS_MarketAnalysisRoutingCoordinator.mqh     → Types, OperationResult, ClosedBarRuntimeCoordinator
FTS_OrphanTransactionHandlingCoordinator     → Types, OperationResult, TradeTransactionAuthoritativeRouter
FTS_PartialCloseTransactionBindingCoordinator→ Types, OperationResult, TradePlanPersistence, Position, Lifecycle
FTS_PortfolioGateCommitCoordinator.mqh       → Types, OperationResult, RecoveryGateCommitCoordinator
FTS_PositionRegistrationIntegrationCoordinator → Types, OperationResult, ApprovedTradePlan, ExecutionLifecycleRegistrationAdapter, TradePlanPersistence, Portfolio, Analytics
FTS_RiskDecisionApprovedPlanAdapter.mqh      → Types, OperationResult, EntryCandidateRiskAdapter, ApprovedTradePlan, Risk
FTS_RuntimeHealthGateCommitCoordinator.mqh   → Types, OperationResult, RecoveryGateCommitCoordinator, PortfolioGateCommitCoordinator, LifecycleGateCommitCoordinator
FTS_TPLadderBindingCoordinator.mqh           → Types, OperationResult, TradePlanPersistence, Position
FTS_TradePlanPersistence.mqh                 → Types, ApprovedTradePlan
FTS_TradeTransactionAuthoritativeRouter.mqh  → Types, OperationResult
FTS_TradingAuthorityGateCommitCoordinator    → Types, OperationResult, RecoveryGateCommitCoordinator, PortfolioGateCommitCoordinator, LifecycleGateCommitCoordinator, RuntimeHealthGateCommitCoordinator
FTS_TrailingStopStateBindingCoordinator      → Types, OperationResult, TradePlanPersistence, Position, Lifecycle
```

`Integration/FTS_SystemIntegrationEngine.mqh` itself directly `#include`s only 8 of these 26:
`ExecutionPlanIntegrity`, `ConfirmationEntrySchedulingCoordinator`, `TradingAuthorityGateCommitCoordinator`,
`EntryCandidateRiskAdapter`, `RiskDecisionApprovedPlanAdapter`, `ApprovedPlanExecutionRequestAdapter`,
`BrokerConstraintExecutionIntentAdapter`, `ExecutionOwnershipConsumptionCoordinator`,
`DurablePersistenceFoundation` — but, critically, **`#include` alone does not imply the file's class is
ever instantiated** (confirmed directly: `TradingAuthorityGateCommitCoordinator.mqh` is `#include`d by
Integration yet its class is never instantiated anywhere — the include exists for header-level
type/enum sharing only, verified by full-repository grep for the class name finding zero instantiation
sites at all).

## 4. Reachability classification (the actual call-relationship map)

### LIVE — reachable from the root EA's actual running system (10 of 26 files)

| File | Class(es) | How it's reached |
|---|---|---|
| `FTS_ConfirmationEntrySchedulingCoordinator.mqh` | `CFTSConfirmationEntrySchedulingCoordinator` | Owned value member `m_confirmation_entry_scheduler` on Integration's outermost engine class (line ~11527); its pointer is passed via `GetPointer()` into the inner runtime coordinator's `Initialize()` (`m_scheduler`, line ~6639/7135) |
| `FTS_EntryCandidateRiskAdapter.mqh` | `CFTSEntryCandidateRiskAdapter` | Owned member `m_entry_risk_adapter` (Integration, line ~8770) |
| `FTS_RiskDecisionApprovedPlanAdapter.mqh` | `CFTSRiskDecisionApprovedPlanAdapter` | Owned member `m_risk_plan_adapter` (Integration, line ~8771) |
| `FTS_ApprovedPlanExecutionRequestAdapter.mqh` | `CFTSApprovedPlanExecutionRequestAdapter` | Owned member `m_plan_request_adapter` (Integration, line ~9291) |
| `FTS_BrokerConstraintExecutionIntentAdapter.mqh` | `CFTSBrokerConstraintExecutionIntentAdapter` | Owned member `m_broker_intent_adapter` (Integration, line ~9292) |
| `FTS_ExecutionOwnershipConsumptionCoordinator.mqh` | `CFTSExecutionOwnershipConsumptionCoordinator` | Owned member `m_ownership_coordinator` (Integration, line ~9293) |
| `FTS_DurablePersistenceFoundation.mqh` | `CFTSDurablePersistenceFoundation`, `CFTSBrokerPositionSnapshotAuthority` | Both owned members directly on Integration (lines ~11596-11597) |
| `FTS_ApprovedTradePlan.mqh` | `CFTSApprovedTradePlanBuilder`, `CFTSApprovedTradePlanValidator` | `Builder` is an owned member `m_builder` inside the (live) `CFTSRiskDecisionApprovedPlanAdapter`; `Validator` is a local variable inside a method of the (live) `CFTSExecutionOwnershipConsumptionCoordinator` |
| `FTS_ExecutionPlanIntegrity.mqh` | `CFTSExecutionPlanIntegrityValidator` | Owned member `m_integrity_validator` inside the (live) `CFTSApprovedPlanExecutionRequestAdapter` |
| `FTS_TradePlanPersistence.mqh` | `CFTSTradePlanPersistenceRepository`, `CFTSTradePlanPersistenceBuilder` | `Repository` is an owned member `m_repository` inside the (live) `CFTSDurablePersistenceFoundation`; `Builder` is in turn an owned member `m_builder` inside `Repository` itself (two-hop chain, both ends confirmed live) |

### UNREACHABLE — zero instantiation anywhere in the entire repository (16 of 26 files)

For each class below, an exhaustive `grep -rn "ClassName [a-zA-Z*]"` across every `.mqh`/`.mq5` file in
the repository, excluding the class's own declaration line, returns **zero results** — no member
declaration, no pointer member, no local variable, no constructor call, anywhere, by anything, including
each other:

| File | Class | Notes |
|---|---|---|
| `FTS_BreakEvenStateBindingCoordinator.mqh` | `CFTSBreakEvenStateBindingCoordinator` | The Program 15 Phase 01 mechanism this class's own name implies exists elsewhere; Position's actual break-even state lives entirely inside `Position/FTS_PositionManagementEngine.mqh` itself (certified, Program 15), never touching this file |
| `FTS_TrailingStopStateBindingCoordinator.mqh` | `CFTSTrailingStopStateBindingCoordinator` | Same pattern as above, for trailing stops |
| `FTS_PartialCloseTransactionBindingCoordinator.mqh` | `CFTSPartialCloseTransactionBindingCoordinator` | Same pattern, for partial closes |
| `FTS_TPLadderBindingCoordinator.mqh` | `CFTSTPLadderBindingCoordinator` | Same pattern, for the TP ladder |
| `FTS_PositionRegistrationIntegrationCoordinator.mqh` | `CFTSPositionRegistrationIntegrationCoordinator` | — |
| `FTS_FinalClosureIntegrationCoordinator.mqh` | `CFTSFinalClosureIntegrationCoordinator` | — |
| `FTS_ExecutionLifecycleRegistrationAdapter.mqh` | `CFTSExecutionLifecycleRegistrationAdapter` | — |
| `FTS_MarketAnalysisRoutingCoordinator.mqh` | `CFTSMarketAnalysisRoutingCoordinator` | Itself unreachable, but *does* instantiate `CFTSClosedBarRuntimeCoordinator *m_closed_bar_runtime` internally — a dead chain, not a live one, since the entry point never runs |
| `FTS_ClosedBarRuntimeCoordinator.mqh` | `CFTSClosedBarRuntimeCoordinator` | Only ever referenced by the (unreachable) `MarketAnalysisRoutingCoordinator` above |
| `FTS_ClosedBarCoordinator.mqh` | `CFTSClosedBarCoordinator` | Distinct from, and not to be confused with, `Core/FTS_ClosedBarRuntimeCoordinator.mqh` above or the live `Integration/CFTSRuntimeEventCoordinator`'s own internal new-bar gating (which is a different mechanism entirely, certified across Programs 9-15's own new-bar-gated pipelines) |
| `FTS_OrphanTransactionHandlingCoordinator.mqh` | `CFTSOrphanTransactionHandlingCoordinator` | This program's own Phase 06 target |
| `FTS_TradeTransactionAuthoritativeRouter.mqh` | `CFTSTradeTransactionAuthoritativeRouter` | Only ever referenced by the (unreachable) `OrphanTransactionHandlingCoordinator` above |
| `FTS_PortfolioGateCommitCoordinator.mqh` | `CFTSPortfolioGateCommitCoordinator` | This program's own Phase 02 target (gate-commit family) |
| `FTS_LifecycleGateCommitCoordinator.mqh` | `CFTSLifecycleGateCommitCoordinator` | Same |
| `FTS_RuntimeHealthGateCommitCoordinator.mqh` | `CFTSRuntimeHealthGateCommitCoordinator` | Same |
| `FTS_TradingAuthorityGateCommitCoordinator.mqh` | `CFTSTradingAuthorityGateCommitCoordinator` | Same; note this file *is* directly `#include`d by Integration (see Section 3) — the include is for shared type/enum content only, confirmed by the class itself never being instantiated anywhere |

**All four `*GateCommitCoordinator` files that Phase 02 was scoped to certify, and all four
`*BindingCoordinator` files (Break-Even/Trailing-Stop/Partial-Close/TP-Ladder) that Phase 03 was scoped
to certify, and the `OrphanTransactionHandlingCoordinator`/`TradeTransactionAuthoritativeRouter` pair
Phase 06 was scoped to certify, all fall in the unreachable set.**

## 5. Adjacent finding: the entire Program 19 Recovery-family cluster is also unreachable from Integration

Not this program's own scope (the roadmap explicitly excludes `*RecoveryGateCommitCoordinator`,
`*RecoveryHandoffRegistrationAdapter`, `*RecoveryReconciliationCoordinator`,
`*RestartRecoveryReconciliation`, `*PersistentLifecycleRecoveryHandoffCoordinator`,
`*PostExecutionRecoveryContract` and assigns them to Program 19), but directly relevant context for that
program's own future Phase 01: a grep for every one of those six Recovery-family name fragments across
both `Integration/FTS_SystemIntegrationEngine.mqh` and `Failure_To_Success.mq5` returns **zero matches**
in either file. This is worth flagging now, in this program's own report, since it means the `RecoveryGateCommitCoordinator`
file `FTS_LifecycleGateCommitCoordinator.mqh`/`FTS_PortfolioGateCommitCoordinator.mqh`/
`FTS_TradingAuthorityGateCommitCoordinator.mqh`/`FTS_RuntimeHealthGateCommitCoordinator.mqh` each
`#include` (Section 3) is *itself* also part of an unreached cluster, not a live upstream dependency this
program's own certification could lean on.

## 6. No confirmed defect (yet) — this is a wiring/scope finding

Nothing in this phase found a functional bug in any of the 16 unreachable files' own internal logic —
that question was not asked this phase, and auditing algorithmic correctness of code with zero live
callers would not answer any question about the actual running system's behavior. What this phase
confirms, exhaustively and with no unresolved reference (satisfying Discovery Item D3's own stated
closure bar), is that 16 of the 26 files this program was scoped to certify are architecturally isolated
from the live system through the only call chain this codebase wires (root EA → Integration engine).
Whether this reflects (a) genuinely dead/superseded scaffolding safe to leave alone or remove, (b)
intentionally-deferred infrastructure awaiting a future wiring phase this repository's own roadmap
hasn't reached yet, or (c) a wiring omission that should be fixed, is a scope/priority decision, not a
code-correctness one — and materially changes what Phases 02, 03, and 06 (all three scoped entirely to
files in the unreachable set) can productively certify.

## Next step

This finding is presented for an explicit decision before Phase 02 begins: whether to (a) audit the
unreachable files' own internal logic anyway, on the basis that they may be wired in a future program
(documented as "correct-if-ever-wired" rather than "certified as protecting live capital," since they
protect nothing today), (b) treat the finding itself as this program's primary deliverable for the
files in question and move directly to auditing only the 10 confirmed-live files under Phase 04's
"Integration coordinator/adapter family" scope, or (c) something else the user specifies.
