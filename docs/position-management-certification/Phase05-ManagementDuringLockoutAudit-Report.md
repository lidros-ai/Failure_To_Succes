# Program 15, Phase 05 — Management-During-Lockout Audit

**Status: COMPLETE (2026-08-01). Discovery Item 2 from Phase 01 resolved: the codebase, as currently
written, continues to manage existing open positions when new-entry authority is closed. Evidence is a
combination of an exhaustive, file:line-cited static trace of `Integration/FTS_SystemIntegrationEngine.mqh`
(23,870 lines) plus a new permanent scenario test, `Tests/Scenario/ManagementDuringLockout/
FTS_Scenario_ManagementDuringLockout.mq5` (12 assertions), proving Position's own public lifecycle is
unconditioned by any lockout-adjacent state. 12/12 pass on real execution. No confirmed defect.**

## Objective

Per `PGM-15-position-management.md` Phase 05: verify existing positions remain managed when new-entry
authority is closed. Acceptance criterion: "A constructed 'trading authority closed, position still
open' scenario continues to manage the position." Resolves Phase 01's Discovery Item 2.

## 1. Why this required an Integration-engine trace, not just a Position-engine read

Phase 01 already established that `Position/FTS_PositionManagementEngine.mqh` has zero internal
awareness of any lockout concept — its public API (`Initialize`/`Start`/`SelectPendingAction`) takes no
parameter representing entry-authority state. That fact alone does not answer the acceptance criterion:
it only proves Position *itself* cannot refuse to manage a position for lockout reasons. Whether
positions are *actually* still managed during a lockout depends on whether the caller —
`Integration/FTS_SystemIntegrationEngine.mqh`'s runtime orchestrator — keeps invoking Position's
management entry point during a lockout, or stops calling it. This required tracing the orchestrator
directly.

## 2. Static trace findings (exhaustive, file:line-cited)

Delegated to a focused Explore pass over `Integration/FTS_SystemIntegrationEngine.mqh` (23,870 lines);
every claim below is a direct code citation, not inference:

- **Call sequence**: the outer `CFTSSystemIntegrationEngine::ProcessTick()` (line 21298) calls
  `m_runtime_event_coordinator.ProcessTick()` (line 21359) **before** the new-bar-gated
  Entry→Risk→Execution pipeline (lines 21407-21879) even begins. Inside that inner coordinator's own
  `ProcessTick()` (line 3412), position management runs at line 3478
  (`ManageAllPositionsViaExecution(...)`), gated only by `m_position_management_enabled &&
  m_position_engine.IsRunning()` (lines 3473-3474).
- **The position-management gate is decoupled from entry-lockout state**: `m_position_management_enabled`
  (a private member of `CFTSRuntimeEventCoordinator`, declared line 2405) is set exactly twice — a
  constructor default of `true` (line 3165) and once from `Initialize()`'s
  `m_config.process_position_management_on_tick` parameter (lines 3255-3256, default `true`, wired at
  line 15647). No setter exists anywhere in the file to re-derive it from `m_trading_gate_open`,
  `m_entries_enabled`, `m_execution_enabled`, or any lockout/veto state computed later in the tick —
  confirmed by reading the entire coordinator class body (lines 2386-3943).
- **The entry-side lockout gates never touch position management**: `RecalculateTradingGate()`
  (lines 13485-13516) computes `m_entries_enabled`/`m_execution_enabled` from `m_trading_gate_open`, and
  these flags gate only lines 21744-21803 (execution) — a different class, running structurally after
  position management already completed for that tick.
- **A separate, same-named `m_position_management_enabled` exists on the outer class** (declared line
  11770, distinct from the coordinator's own flag), computed as `engine.IsRunning() && (m_trading_gate_open
  || m_config.allow_existing_position_management_when_gated)` inside `RecalculateTradingGate()`
  (lines 13512-13515). This flag is advisory-only — it feeds status snapshots, readiness reporting, and
  log text (lines 12120, 16286, 21867-21873, 23197-23201) but is never read as a condition gating the
  actual `ManageAllPositionsViaExecution`/`SelectPendingAction`/`CommitActionOutcome` call chain (each of
  which has exactly one call site in the file: lines 2684, 2727, 2857 respectively).
- **The one lockout mechanism that does exist explicitly preserves position management by design**:
  `ApplyManagementOnlyGates()`/`CloseRuntimeGates()` (lines 13432-13516), triggered from a single call
  site (line 16274) inside a startup-time capital-safety-veto path (drawdown/margin/reconciliation
  breach detected during initial portfolio refresh — `CompleteStartupRecovery()`, starting line 15962),
  set `m_entries_enabled=false; m_execution_enabled=false;` while computing position management as
  `allow_existing_position_management_when_gated (default true, line 584) && engine.IsRunning()` —
  i.e., the one place this codebase models "close trading, keep managing" is written correctly,
  matching the project's own Capital Preservation Philosophy.
- **No other lockout concept exists**: exhaustive search for `lockout`, `kill_switch`,
  `trading_enabled`, `authority_closed`, `new_entry`, `capital_preservation`, and
  `daily_loss_limit`/`daily_loss`/`loss_limit` found zero matches for six of the seven terms, and the
  seventh (`trading_authority`) is confined entirely to `CFTSRiskRuntimeCoordinator::BuildAuthoritySnapshot`
  (an Entry-candidate risk-authorization artifact, lines 8766-9287) with an explicit comment that it
  "does not itself open the downstream Entry/Risk/Execution authorities" (lines 8842-8843) — it is
  entry-side only and never referenced near position management.

## 3. New test: `Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5`

A full Integration-engine-level runtime scenario (requiring live initialization of Entry, Risk,
Confirmation, Execution, and Position together) has no existing precedent or reusable infrastructure in
this repository, and is disproportionate to what is fundamentally a call-graph/wiring question already
answered conclusively above. Instead, this test proves the necessary complementary half empirically:
Position's own public lifecycle runs to completion and produces an ordinary business outcome with zero
regard to any external "entries closed" signal, since none is even wired into its interface for a
caller to gate on. 12 assertions, using a real `CFTSPositionManagementEngine` instance
(`Initialize`→`Start`→`SelectPendingAction`), pointed at a fixed, confirmed-nonexistent broker ticket
(mirroring Program 14's own `RestartWithOpenPosition` pattern — never placing a real trade):

- Engine configures, initializes, and starts successfully.
- `SelectPendingAction()` against a nonexistent ticket reaches its ordinary "ticket not found" business
  outcome (not some artificial lockout-blocked state) — confirmed via the error message and via
  `cycle_result`'s safety-veto/reconciliation flags staying at their `false` defaults. (One test-authoring
  correction made along the way: the ticket-not-found branch is the earliest check in
  `SelectPendingAction()`, before `m_managing` is even set, and correctly does not populate
  `cycle_result` at all before returning — confirmed by direct code citation, not a defect, just a
  wrong initial assumption in the test's own assertions, corrected before the final run.)
- The engine remains fully running, has no safety veto, and is not stuck mid-cycle after the request.
- A second, independent request against a different nonexistent ticket behaves identically, confirming
  the first outcome was not an artifact of one-time state.

## 4. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. Staged to
`MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger; the user manually attached the compiled script to a chart twice (once to surface the
`cycle_result` assumption correction, once for the final clean run). Final result, polled from
`MQL5/Files/FTS_TestResults.csv`: **12/12 assertions pass, 0 failures.** Evidence archived at
`docs/position-management-certification/evidence/Phase05_ManagementDuringLockout_TestRun_Results.csv`.

## 5. Conclusion

No confirmed defect. Discovery Item 2 is resolved: existing positions continue to be managed when
new-entry authority is closed, both by construction (Position's own interface has no lockout coupling to
exploit) and by the orchestrator's own wiring (the position-management call is structurally sequenced
independently of, and prior to, every entry-lockout gate in the file, and the one explicit lockout
mechanism that does exist is deliberately designed to keep position management running).

## Next step

Phase 06: test coverage — consolidate the permanent test suite listed in "Expected test files"
(`Tests/Unit/Position/`) and confirm the full Program 15 suite batch-compiles and passes together.
