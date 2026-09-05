# Program 13, Phase 07 — Certification Report

**All 7 phases of Program 13 are COMPLETE. Program 13 is COMPILE_CERTIFIED. Program 13's overall/
RUNTIME_CERTIFIED status remains BLOCKED, pending REM-P13-002 resolution — explicitly deferred by
user decision, not a gap in this certification's own diligence.**

## 1. Final compile verification

Every file touched or produced across Program 13's six prior phases was recompiled fresh for this
certification, via the MetaEditor CLI harness (`Tests/Framework/Invoke-FTSCompileTest.ps1`):

| Target | Result |
|---|---|
| `Risk/FTS_RiskManagementEngine.mqh` (standalone engine) | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05.mq5` | PASS — 0 errors, 0 warnings |
| `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh` (REM-P13-001 downstream) | PASS — 0 errors, 0 warnings |
| `Execution/FTS_TradeExecutionEngine.mqh` (REM-P13-001 downstream) | PASS — 0 errors, 0 warnings |
| `Integration/FTS_SystemIntegrationEngine.mqh` (REM-P13-001 downstream, root-EA-equivalent) | PASS — 0 errors, 0 warnings |

**8/8 targets compile clean.** The three downstream files are included because REM-P13-001's fix
(Phase 02) modified them; re-verifying their compile state here confirms the fix has held stable
across every phase since.

## 2. One more harness bug found and fixed during this phase

Re-running the full suite for this certification's own official record surfaced that
`Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` — written in Phase 02, *before* the
startup-script/server-connection race was first diagnosed in Phase 03 — still lacked the bounded
`TERMINAL_CONNECTED` wait that Phases 03 and 04's test files already carry. It failed 0/8 on the
first Phase 07 run with the identical signature already root-caused in Phase 03
(`tick_value_loss=0.000000`, "Calculated one-lot monetary Risk is invalid"). Backfilled the same fix
used in the other two files; the test then passed 56/56 on the immediate rerun. This is the same
class of pre-existing test-harness timing issue documented in Phases 03 and 04, not a new defect and
not a change to `Risk/FTS_RiskManagementEngine.mqh` itself — recorded here in the interest of the
same transparency this engagement has applied to every harness issue since Phase 16 of Program 9.

## 3. Final consolidated test-suite run

All 4 permanent test files, freshly recompiled, run sequentially through fresh `terminal64.exe`
launches for this certification's own official record:

| File | Result |
|---|---|
| `FTS_Test_Risk_PositionSizing_Phase02.mq5` | PASS — 56/56 |
| `FTS_Test_Risk_ExposureLossLimit_Phase03.mq5` | PASS — 31/31 |
| `FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5` | PASS — 23/23 |
| `FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05.mq5` | PASS — 17/17 |
| **Total** | **127/127, 0 failures** |

Archived at `docs/risk-management-certification/evidence/Phase07_FinalCertification_TestRun_Results.csv`.

## 4. Phase-by-phase summary

| Phase | Title | Result |
|---|---|---|
| 01 | Full engine read and inventory | COMPLETE — 100% line coverage (14,133/14,133), 31 classes/structs inventoried, 7 discovery items |
| 02 | Position-sizing audit | COMPLETE — 56/56 real assertions; discovered and resolved REM-P13-001 |
| 03 | Exposure/loss-limit audit | COMPLETE — 31/31 real assertions (10 limits); opened REM-P13-002 |
| 04 | Prohibited-pattern audit | COMPLETE — 23/23 real assertions; martingale/escalation unconditionally impossible, grid confirmed config-dependent |
| 05 | Duplicate-approval/stale-plan audit | COMPLETE — 17/17 real assertions |
| 06 | Test coverage | COMPLETE — full suite consolidated, 127/127 real assertions |
| 07 | Certification | COMPLETE (this report) — 8/8 compile targets clean, 127/127 real assertions |

## 5. Defect register status

- **REM-P13-001** (`ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type-shadowing vs. `Domain/FTS_Domain.mqh`,
  compile-blocking) — **RESOLVED** (Phase 02). Re-verified clean this phase across all 4 affected
  files, including the root-EA-equivalent `Integration/FTS_SystemIntegrationEngine.mqh`.
- **REM-P13-002** (`maximum_drawdown_percent` only reflects daily, not all-time, peak-to-trough
  movement — `CFTSRiskAccountStateProvider` resets its tracked peak on every trading-day rollover and
  every engine restart) — **OPEN**. Confirmed by direct code trace (Phase 03); remediation explicitly
  deferred by user decision to a dedicated semantic-remediation phase that determines the intended
  drawdown model before any fix is designed. This is the sole reason Program 13's overall/
  RUNTIME_CERTIFIED status is not being granted in this report, mirroring the precedent Program 9
  Phase 16 set for REM-001/REM-002 before their own resolution.

No other open confirmed defect exists anywhere in Program 13's remediation register.

## 6. Certification verdict

**Program 13 is COMPILE_CERTIFIED**: the engine and its full permanent test suite compile with 0
errors, 0 warnings, and all 127 permanent regression assertions pass on real execution.

**Program 13's overall/RUNTIME_CERTIFIED status remains BLOCKED**, pending REM-P13-002. This is not
an audit gap — REM-P13-002 was found, root-caused, and its remediation deliberately deferred by
explicit user decision (2026-07-24) to a dedicated future phase that will determine the intended
drawdown semantics (daily vs. all-time) before any code changes are designed. Once REM-P13-002 is
resolved, this program should be re-certified following the same pattern Program 9 used for its own
REM-001/REM-002 resolution (a targeted recertification of whichever phase's acceptance criterion
REM-P13-002 bears on — Phase 03's exposure/loss-limit audit — not a full re-run of every phase).

## 7. Honest limitations carried forward

- No end-to-end coordinator-level scenario test exists for `CFTSRiskManagementEngine::Evaluate()`,
  because Program 12 (Entry) — the only real source of the immutable `SFTSRiskEvaluationRequest` that
  entry point requires — remains NOT_STARTED (Phase 06).
- `ValidateAuthoritativeRiskRequest()`'s re-submission/expiry guards were confirmed correct by direct
  code trace only, not independent execution, for the same reason (Phase 05).
- `FindPersistentBlockIndex()`-equivalent coordinator-only paths in this engine (e.g., the full
  `Evaluate()` pipeline's live wiring of all 11 sub-validators together) remain confirmed infeasible
  to exercise end-to-end without Program 12 — every phase's tests necessarily isolated individual
  validator classes with hand-built fixtures instead, matching the "engine-isolated fixture" pattern
  established since Order Block Phase 02.

---

## Artifacts produced

- This report.
- `evidence/Phase07_FinalCertification_TestRun_Results.csv`.
- Modified: `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` (backfilled the
  `TERMINAL_CONNECTED` wait fix; test logic itself unchanged).

## Next step

Program 13 (Risk Management Certification) is COMPILE_CERTIFIED with all 7 phases complete. Per the
standing methodology, no further Program 13 phase work proceeds without explicit approval. REM-P13-002
remains open and blocks overall/RUNTIME_CERTIFIED status until a dedicated semantic-remediation phase
resolves it.
