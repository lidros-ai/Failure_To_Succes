# Program 19, Phase 08 — Certification

**Status: COMPLETE (2026-08-02). Program 19 (Recovery & Restart Reconciliation Certification) is hereby
certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED. One confirmed defect (REM-P19-001) was found,
remediated, verified, and closed in the same session. One significant architectural finding (Discovery
Item R1: Recovery's own gate authority never itself opens per-domain trading gates, plus the further
finding that the entire gate-commit/handoff chain is not live-wired in the current system) is carried
forward as a residual item for Program 20.**

## Objective

Per `PGM-19-recovery.md` Phase 08: final compile + full test-suite run; sign off this program complete.
Acceptance criterion: 0 errors, 0 warnings; all tests pass. Certification requirement: MetaEditor CLI
compile log + test run output.

## 1. Final full compile verification

`Failure_To_Success.mq5` (the root EA, transitively including `Recovery/FTS_RecoveryEngine.mqh` and all six
Core recovery coordinators this program examined or modified) was recompiled fresh: **0 errors, 0
warnings.** This confirms the entire repository — including the REM-P19-001 fix — compiles cleanly as a
whole.

## 2. Final consolidated test-suite run

Phase 07's consolidated run (five permanent test files, 147 assertions, run together in a single real
`terminal64.exe` session against a live-connected terminal) is the certification's test-suite evidence:
**0 failures recorded anywhere in the archived evidence.** No further re-run was needed since Phase 07's
run occurred in this same session, on the same freshly-recompiled `.ex5` binaries, against the same
repository state as this phase's own root-EA compile.

## 3. Program-wide summary

| Phase | Subject | Result |
|---|---|---|
| 01 | Full engine read and inventory | 31,684 lines read across all 7 files. 10 classes in the main engine confirmed in a strict layered pipeline; a second, independent trade-plan-persistence reconciliation subsystem confirmed across the 6 Core coordinators. Confirmed structural invariant: Recovery can never mutate the broker or increase exposure. Discovery Items R1 (architectural clarification), R2 (dead code, cosmetic), R3 (scope note) recorded. |
| 02 | Broker-state discovery audit | 31/31 real assertions pass, including a real, read-only query against the live connected terminal. No confirmed defect. |
| 03 | Clean-restart reconciliation audit | 32/32 real assertions pass. No confirmed defect. |
| 04 | Partial-commit restart audit | 23/23 real assertions pass. No confirmed defect. |
| 05 | Orphan-restart audit | 29/29 real assertions pass (post-remediation). **CONFIRMED DEFECT (REM-P19-001)**, found by real execution, remediated same session. |
| 06 | Safety-decision audit | 32/32 real assertions pass. Per user decision, cited Program 17's own certification for the fine-grained new-trading-vs-position-management split; additionally confirmed by real execution that Recovery's own root gate-commit coordinator correctly opens only from clean evidence and permanently refuses an unresolvable mismatch. No confirmed defect. |
| 07 | Test coverage | Full 5-file, 147-assertion suite recompiled and re-run consolidated. 0 failures. |
| 08 | Certification | This report. Root EA compiles 0/0; full suite 0 failures. |

**Total real-execution evidence across the program: 147 permanent-suite assertions (Phases 02-06, including
the REM-P19-001 regression coverage folded into Phase 05's own test), all passing, gathered across five
test files, all against real, unmodified (save for the one deliberate REM-P19-001 fix) production classes
via genuine `terminal64.exe` execution — never mocked, and never placing, modifying, or closing any real
position.**

## 4. Defects and discovery items — final disposition

- **REM-P19-001 (confirmed defect, RESOLVED)**: `FTSValidateRecoveryHealth()`'s over-strict invariant broke
  the `fail_on_unknown_fts_position=false`/`fail_on_missing_fts_position=false` opt-outs, forcing a hard
  engine FAILED state instead of the intended non-blocking WARNING outcome. Relaxed to the weaker,
  still-meaningful invariant that already held by design. See
  `docs/recovery-certification/remediation-register.md`.
- **Discovery Item R1 (architectural clarification)**: Recovery's own gate authority
  (`CFTSRecoveryGateCommitCoordinator`) never itself opens/closes any per-domain trading gate — it emits
  only two coarse aggregate signals. The fine-grained new-trading-vs-position-management split is realized
  by sibling per-domain gate-commit coordinators, certified under Program 17.
- **Discovery Item R2 (minor, dead code)**: two harmless empty no-op `for` loops in
  `CFTSRecoveryMissingPositionCoordinator::Evaluate()`. Not remediated (cosmetic only).
- **Discovery Item R3 (scope note)**: the Core coordinator family's broker-position input is caller-supplied,
  not self-queried; the real broker query for that path lives outside Program 19's own file scope.
- **Phase 06 residual finding (for Program 20)**: neither Program 17's certified gate-commit-coordinator
  family nor Program 19's own root coordinator (`CFTSRecoveryGateCommitCoordinator`) has a live caller in
  `Integration/FTS_SystemIntegrationEngine.mqh` today. That file instead polls
  `CFTSRecoveryEngine.CapitalSafetyVeto()`/`.ReconciliationRequired()` directly and computes its own,
  simpler per-domain gate booleans. The live realization of "close new-trading authority while preserving
  existing-position management" should be examined directly in `Integration/FTS_SystemIntegrationEngine.mqh`
  when Program 20 (System Integration Orchestration) begins — it is not certified by either Program 17 or
  Program 19's own file-scoped audits.

## 5. Certification

**Program 19 (Recovery & Restart Reconciliation Certification): COMPLETE.**
**COMPILE_CERTIFIED** — 0 errors, 0 warnings, full root-EA compile.
**RUNTIME_CERTIFIED** — 0 failures across the full permanent test suite (147 assertions), real execution.

Program 20 (System Integration Orchestration) and Program 22 (Analytics), both listed as consumers of
Program 19, remain gated by their own separate dependency chains and are not automatically unblocked by
this certification alone. Program 20 in particular should treat the Phase 06 residual finding above as a
required input to its own scope, not an already-settled question.

## Next step

No user instruction yet authorizes starting another program. Per this engagement's own established
pattern, that requires an explicit new instruction analogous to "start program 19."
