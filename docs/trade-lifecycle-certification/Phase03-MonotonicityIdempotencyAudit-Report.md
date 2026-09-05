# Program 16, Phase 03 — Monotonicity/Idempotency Audit

**Status: COMPLETE (2026-08-01). New permanent scenario test,
`Tests/Scenario/DuplicateClosedBarCallback/FTS_Scenario_DuplicateClosedBarCallback.mq5` (24
assertions), proves the acceptance criterion: a duplicated closed-bar callback does not double-apply a
transition, exercised against both public transition entry points
(`SynchronizeManagedPosition()`/`TransitionExplicitly()`) of the real, unmocked
`CFTSTradeLifecycleTransitionCoordinator`. 24/24 pass on real execution, after two test-authoring
corrections (both caught by the production coordinator working correctly, not production defects). No
confirmed defect.**

## Objective

Per `PGM-16-trade-lifecycle.md` Phase 03: verify no lifecycle transition can move backward or apply
twice. Acceptance criterion: "A duplicated closed-bar callback does not double-apply a transition."
Certification requirement: scenario test (`DuplicateClosedBarCallback`) passes.

## 1. Test design

`CFTSTradeLifecycleTransitionCoordinator` (Part 3) operates entirely on hand-constructed
`SFTSManagedPosition`/`SFTSTradeLifecycleTransitionRequest` structs — no broker calls, no real
symbol/position/tick required — so this scenario is a pure, no-mock proof against the real production
coordinator class. A "duplicated closed-bar callback" is modeled two ways, matching each of its two
public entry points' own realistic failure mode:

- **`SynchronizeManagedPosition()`** (the position-state-driven path an Integration-level closed-bar
  callback would actually use — re-derive lifecycle state from the latest managed-position snapshot
  every bar) called twice with an **unchanged** managed-position snapshot, simulating the callback
  firing twice for the same bar close and observing identical broker state both times.
- **`TransitionExplicitly()`** (the broker-transaction-driven path Phase 02's Transaction Synchronizer
  uses for authoritative closes) called twice with the **identical pre-transition request**, simulating
  a callback that captured lifecycle state once, then replayed the same request a second time without
  having observed its own first call's effect on the canonical registry.

## 2. Part A — `SynchronizeManagedPosition()` duplicate proof

Registered an OPEN lifecycle, then synchronized it to PROTECTED (a broker-attached stop). A second,
identical `SynchronizeManagedPosition()` call with the exact same managed-position snapshot correctly
returned `state_changed=false`, classified `FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE`, with the
canonical lifecycle remaining at PROTECTED. `GetTransitionStatistics()` confirmed exactly 1
`applied_transitions` and exactly 1 `protection_transitions` after the duplicate call — the duplicate was
not double-counted.

## 3. Part B — `TransitionExplicitly()` duplicate proof

Closed the PROTECTED lifecycle via an explicit TAKE_PROFIT request (PROTECTED→CLOSED, applied). A second
call replaying the **identical** request object (`current_state` still says PROTECTED, since it was
never refreshed) was correctly rejected — the underlying `CFTSTradeLifecycleStateMachine::ApplyTransition()`
staleness guard fired with a "current state is stale" message. The canonical lifecycle, re-fetched via
`GetByLifecycleId()`, remained CLOSED (not reverted, not double-transitioned), and `transition_count`
was confirmed at exactly 3 (registration=1, OPEN→PROTECTED=2, PROTECTED→CLOSED=3) — a double-applied
replay would have produced 4.

## 4. Part C — formal state-transition graph guard

An explicit CLOSED→OPEN request (correctly-supplied `current_state=CLOSED` this time, isolating the
graph check from the staleness guard) was rejected by `FTSValidateTradeLifecycleTransition()`'s own
terminal-state rule ("Closed Trade Lifecycle may only transition to archived").

## 5. Part D — volume-invariant guard

A second lifecycle was registered, then `SynchronizeManagedPosition()` was called with a managed position
reporting **increased** `current_volume` (1.5 vs. the registered 1.0) — correctly rejected as an exposure
increase, never silently accepted.

## 6. Test-authoring corrections (both caught by the production code working correctly)

Two corrections were made during real-execution runs, both traced to the test's own incorrect
assumptions, not production defects:

1. **Timestamp source mismatch**: the test's hand-built `SFTSTradeLifecycleTransitionRequest.request_time`
   fields initially used `TimeCurrent()` (local/chart time), while the coordinator's own internally-built
   requests use `FTSTradeLifecycleSafeCurrentTime()` (prefers `TimeTradeServer()`, the broker's own —
   frequently several hours ahead of local time). This produced a false "transition time moved backward"
   rejection on the first explicit-close call. Fixed by using `FTSTradeLifecycleSafeCurrentTime()` for
   all hand-built request timestamps, matching the production code's own time source exactly.
2. **Test's own volume-accounting bug**: the inflated managed-position fixture for the exposure-increase
   test computed `realized_closed_volume` from a formula (`1.0 - current_volume`) that went negative once
   `current_volume` exceeded the hardcoded `1.0`, tripping `FTSValidateManagedPosition()`'s own numeric
   guard before the Lifecycle-specific exposure check could even run. Fixed by setting
   `realized_closed_volume=0.0` explicitly on the inflated fixture.
3. **Transition-count expectation off-by-one**: the test initially expected `transition_count==2` after
   two real state changes, not accounting for `FTSBuildTradeLifecycleFromManagedPosition()`'s own
   registration-time initialization to `1`. Corrected to the accurate expectation of `3`.

## 7. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings (each revision). Staged to
`MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger; the user manually attached the compiled script to a chart three times across the two
corrections above. Final result, polled from `MQL5/Files/FTS_TestResults.csv`: **24/24 assertions pass,
0 failures.** Evidence archived at
`docs/trade-lifecycle-certification/evidence/Phase03_DuplicateClosedBarCallback_TestRun_Results.csv`.

## 8. Conclusion

No confirmed defect. Of Phase 01's five documented monotonicity/idempotency layers, this phase directly
exercised and confirmed three (formal state-transition graph, volume invariants, optimistic-concurrency
staleness guard); the remaining two (deal-ticket deduplication, terminal-state duplicate-confirmation
short-circuit) require a real broker deal in history to exercise end-to-end and were already documented
architecturally in Phase 01 via direct code read — consistent with the same real-transaction-prohibition
constraint Phase 02 documented for the mapping layer.

## Next step

Phase 04: partial-commit/restart-mismatch audit — verify detection correctly sets
reconciliation-required and closes trading authority. Phase 01 identified the exact mechanism
(`TRANSACTION_UNKNOWN_LIFECYCLE` when a closing deal references a position ticket absent from the
registry — the literal shape of a post-restart empty-registry scenario — feeding
`CurrentReconciliationRequired()` → `EvaluateHealth()` → `IsOperational()=false`).
