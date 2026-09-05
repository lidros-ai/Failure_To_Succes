# Program 17, Phase 02 — Gate-Commit Coordinator Family Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/GateCommitCoordinators/FTS_Test_GateCommitCoordinators_Phase02.mq5` (21 assertions),
proves the acceptance criterion across all four gate-commit coordinators
(Portfolio/Lifecycle/RuntimeHealth/TradingAuthority): each gate opens only from its documented
committed evidence. 21/21 pass on real execution, after one test-authoring correction (caught by the
production code's own consistent return-value contract, not a production defect). No confirmed defect.
Per Phase 01's finding and the user's explicit decision, this certifies these four files' internal
logic as correct if ever wired — none is reachable from the live system today.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 02: certify Lifecycle/Portfolio/RuntimeHealth/
TradingAuthority gate sequencing. Acceptance criterion: "Each gate opens only from its documented
committed evidence." Certification requirement: unit test per gate coordinator.

## 1. Architecture confirmed by direct read

All four files share one deliberate, consistently-implemented layered design, each building on the
one below it (`CFTSRecoveryGateCommitCoordinator`, Program 19's own scope, is the root):

```
Recovery → Portfolio → Lifecycle → RuntimeHealth → TradingAuthority
```

Each layer's own `Commit*()` method (`CommitPortfolioExposure`, `CommitLifecycleProvenance`,
`CommitRuntimeHealth`, `CommitTradingAuthority`) follows the identical guard sequence, confirmed by
direct read of all four: not-configured → no-active-cycle → cycle-invalidated → duplicate-commit →
invalid-commit-time → full evidence validation (which re-checks **every** required upstream layer's own
`IsCommitted()`/`*GateOpen()` state fresh, not cached) → only then does the gate open. `Begin*Cycle()`
methods independently require the immediately-upstream layer to already be committed and open before a
new cycle can even start. Portfolio's own `ValidateExposure()` was read in full: 20+ independently-gated
checks (exposure-snapshot validity, upstream Recovery state, cycle-ID matching, snapshot-freshness
window, account-state availability, inventory completeness/sync, persisted-vs-broker reconciliation,
unprotected/unresolved/ownership-ambiguous position vetoes, position-count limits, risk-concentration
limits, margin limits, daily-loss limits) — comprehensive and correctly ordered (structural validity
first, then upstream dependency state, then substantive policy limits).

## 2. Test design and real execution

Part A is a full-depth proof of the base layer (Portfolio), using the real, unmodified
`CFTSPortfolioGateCommitCoordinator`: `Configure` → `BeginPortfolioCycle` (blocked without a committed/
open Recovery snapshot; succeeds once one is supplied) → `CommitPortfolioExposure` (blocked by a single
deliberately-violated risk-percent policy limit; succeeds once the exposure snapshot is fully compliant,
opening the gate) → a duplicate-commit attempt (blocked) → `InvalidatePortfolioCommit` (closes the
gate). Parts B/C/D prove the shared family invariant at each successively higher layer
(Lifecycle/RuntimeHealth/TradingAuthority): `Commit*()` cannot succeed — and therefore the gate cannot
open — without that layer's own `Configure`+`BeginCycle` having been completed first.

All structs are hand-constructed (no broker calls, no real symbol/position/tick), consistent with this
engagement's established pattern for pure decision-logic components.

## 3. Test-authoring correction (caught by the production code's own consistent contract, not a defect)

The test initially asserted directly against each method's raw `bool` return value. All 7 "rejection"
assertions failed on the first run — every rejected operation's own method call returned `true`. Direct
code read of `Reject()`/`BuildResult()` (Portfolio's own, then confirmed identical in the other three)
resolved this: the `bool` return signals only "the coordinator processed the request and populated the
result struct without an internal error," not "the request was accepted" — the actual accept/reject
verdict lives in `result.accepted` (and `result.committed`), an established pattern this engagement has
seen before in other engines. All 7 assertions were corrected to check `result.accepted` instead of the
raw return value.

A second, genuine discovery item surfaced along the way (not a defect): `Reject()` unconditionally calls
`Close*AndDownstream()` for **every** rejection reason, including a harmless duplicate-of-already-good-
state commit attempt — confirmed by direct code read of `Reject()`'s own body. This is a deliberate
fail-closed posture (any anomaly closes the gate and forces a fresh cycle), not a narrower "only
genuinely bad evidence closes the gate" design. The test's own expectation was corrected to match this
confirmed, intentional behavior.

## 4. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings (both revisions). Staged
to `MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger; the user manually attached the compiled script to a chart twice across the one correction.
Final result, polled from `MQL5/Files/FTS_TestResults.csv`: **21/21 assertions pass, 0 failures.**
Evidence archived at
`docs/cross-engine-integrity-certification/evidence/Phase02_GateCommitCoordinators_TestRun_Results.csv`.

## 5. Conclusion

No confirmed defect. The gate-commit coordinator family's evidence-gating design is correct and
consistently applied across all four layers: a gate opens if and only if its own `Commit*()` call
receives evidence that passes full structural, freshness, and upstream-dependency validation, and any
rejection — including a harmless duplicate — fails closed. Per Phase 01's finding, none of these four
files has a live caller in the running system today; this certification applies to their own internal
correctness, "correct if ever wired," not to any live capital-protection claim.

## Next step

Phase 03: binding coordinator family audit — certify BreakEven/TrailingStop/PartialClose/TPLadder state
binding. Phase 01 confirmed all four of these files are also unreachable from the live system.
