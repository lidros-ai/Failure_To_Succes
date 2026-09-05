# REM-P13-001 Remediation Report

**Status: RESOLVED (2026-07-24).**

## Scope

Fixes REM-P13-001 (`ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type-shadowing between
`Risk/FTS_RiskManagementEngine.mqh` and `Domain/FTS_Domain.mqh`), discovered as a confirmed,
compile-blocking defect while building Program 13 Phase 02's position-sizing test. Approved for
immediate remediation by the user given its severity (see
`docs/risk-management-certification/remediation-register.md` for the full discovery narrative).

## 1. Why this file's own type, not Domain's, was renamed

Both `Risk/FTS_RiskManagementEngine.mqh` and `Domain/FTS_Domain.mqh` define a type named
`ENUM_FTS_RISK_DECISION` and a struct named `SFTSRiskDecision`, with incompatible shapes:

- **Domain's** (`Domain/FTS_Domain.mqh:94,691`): `FTS_RISK_NOT_EVALUATED/APPROVED/REJECTED` (3
  values, no VETOED); a correspondingly minimal struct.
- **Risk engine's own** (`Risk/FTS_RiskManagementEngine.mqh`, pre-fix lines 66, 1184):
  `FTS_RISK_DECISION_NONE/APPROVED/REJECTED/VETOED`; a 30+ field struct carrying the full decision
  (position size, margin result, loss-limit result, rejections array, request-binding fields, etc.).

Before choosing which side to rename, both types' actual external consumers were identified by grep
across the whole codebase:

- **Domain's version** is consumed by `Integration/FTS_SystemIntegrationEngine.mqh`,
  `Execution/FTS_TradeExecutionEngine.mqh` (indirectly, via files that also directly reference the
  Risk engine's type — see below), and `Core/FTS_VisualizationRenderContext.mqh` (comment-only
  reference, no live code dependency).
- **The Risk engine's own version** is consumed, by field access (`candidate_id`, `symbol`,
  `timeframe`, `entry_direction`, `decision_id`, `position_size`, `risk_budget`, `valid`, `rejected`,
  `vetoed`, `consumed`, `summary`, etc. — all fields that only exist on the Risk engine's rich struct,
  never on Domain's), by: `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh` (2 sites),
  `Execution/FTS_TradeExecutionEngine.mqh` (4 sites), and `Integration/FTS_SystemIntegrationEngine.mqh`
  (3 sites, plus its own inclusion of both Adapter and Execution).

Renaming Domain's version would have risked touching files with an established, independent purpose
for the simpler canonical type. Renaming the Risk engine's own version is the smaller, fully
self-contained change: it is used only inside `Risk/FTS_RiskManagementEngine.mqh` itself and by the
three specific downstream files identified above (all of which needed a mechanical name update
regardless of which side was renamed, since they consume the Risk engine's own richer struct by its
field names).

## 2. The fix

Exact-word-boundary rename, applied to four files:

- `ENUM_FTS_RISK_DECISION` → `ENUM_FTS_RISK_ENGINE_DECISION`
- `SFTSRiskDecision` → `SFTSRiskEngineDecision`

| File | Occurrences renamed |
|---|---|
| `Risk/FTS_RiskManagementEngine.mqh` | 47 (43 `SFTSRiskDecision` + 4 `ENUM_FTS_RISK_DECISION`) |
| `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh` | 2 |
| `Execution/FTS_TradeExecutionEngine.mqh` | 4 |
| `Integration/FTS_SystemIntegrationEngine.mqh` | 3 |

No enum member names needed changing — the Risk engine's own members (`FTS_RISK_DECISION_APPROVED`,
etc.) already carried a distinct prefix from Domain's (`FTS_RISK_APPROVED`, etc.); only the two
*type* names collided. `Domain/FTS_Domain.mqh` and its own consumers were not touched.

## 3. Compile verification

Every touched file, plus the test that discovered the defect, recompiled individually via the
MetaEditor CLI harness (`Tests/Framework/Invoke-FTSCompileTest.ps1`):

| Target | Result |
|---|---|
| `Risk/FTS_RiskManagementEngine.mqh` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` | PASS — 0 errors, 0 warnings (was 102 errors before the fix) |
| `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh` | PASS — 0 errors, 0 warnings |
| `Execution/FTS_TradeExecutionEngine.mqh` | PASS — 0 errors, 0 warnings |
| `Integration/FTS_SystemIntegrationEngine.mqh` | PASS — 0 errors, 0 warnings |

The last row directly resolves Program 9 Phase 16's previously-unattributed "102-error root-EA
cross-check finding": `Integration/FTS_SystemIntegrationEngine.mqh` is this project's closest
equivalent to a full root EA (it includes every certified and in-progress program's engine, Entry and
Risk among them), and it now compiles clean. Full before/after error text preserved at
`docs/risk-management-certification/evidence/REM-P13-001_CompileEvidence_BeforeAfter.md`.

## 4. Regression test evidence

`Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5` — the position-sizing hand-verification
test whose construction discovered this defect — was run for real via `terminal64.exe` after the fix
(EURUSD and USDJPY, both directions, live broker constraints, live `OrderCalcProfit` calls): **56/56
assertions pass**. Full output archived at
`docs/risk-management-certification/evidence/Phase02_PositionSizing_TestRun_Results.csv`. See
`Phase02-PositionSizing-Report.md` for what this test itself verifies about `CFTSRiskPositionSizer`.

## 5. What this remediation does NOT do

- Does not modify `Domain/FTS_Domain.mqh` or any of its existing consumers.
- Does not modify any behavior — every change is a type-name substitution; no logic, control flow, or
  field semantics changed in any of the four touched files.
- Does not certify `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`, `Execution/FTS_TradeExecutionEngine.mqh`,
  or `Integration/FTS_SystemIntegrationEngine.mqh` — those belong to other, not-yet-started programs
  (12/14/15 and the eventual root-EA integration). This fix only confirms they now compile; their own
  correctness is out of scope for Program 13.

---

## Artifacts produced

- This report.
- `docs/risk-management-certification/remediation-register.md` (REM-P13-001 entry).
- `docs/risk-management-certification/evidence/REM-P13-001_CompileEvidence_BeforeAfter.md`.
- `docs/risk-management-certification/evidence/Phase02_PositionSizing_TestRun_Results.csv`.
- Modified: `Risk/FTS_RiskManagementEngine.mqh`, `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`,
  `Execution/FTS_TradeExecutionEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`.

## Next step

REM-P13-001 is resolved. Program 13 Phase 02 (position-sizing audit) continues with its own
hand-verification findings — see `Phase02-PositionSizing-Report.md`.
