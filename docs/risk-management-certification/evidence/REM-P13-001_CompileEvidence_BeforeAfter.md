# REM-P13-001 — Compile Evidence (Before / After)

## Before (defect reproduced)

Real MetaEditor CLI compile of `Tests/Unit/Risk/FTS_Test_Risk_PositionSizing_Phase02.mq5`
(which only requires `#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>`):

```
FTS_COMPILE_TEST target=...FTS_Test_Risk_PositionSizing_Phase02.mq5 result=FAIL errors=99 warnings=10 elapsed_ms=4784
```

(MetaEditor's own summary line reported "Result: 102 errors, 10 warnings" — the harness's
regex-based error count of 99 undercounts multi-line-associated errors slightly; the authoritative
count is MetaEditor's own "Result:" line, 102 errors.)

First two errors (root cause):

```
Risk\FTS_RiskManagementEngine.mqh(66,6) : error 282: idenfitier 'ENUM_FTS_RISK_DECISION' already used
Risk\FTS_RiskManagementEngine.mqh(1184,8) : error 282: idenfitier 'SFTSRiskDecision' already used
```

Followed by ~100 cascading errors of the form `undeclared identifier 'valid'`, `'decision_id'`,
`'candidate_id'`, `'symbol'`, `'timeframe'`, `'entry_direction'`, `'rejection_count'`,
`'hard_veto_count'`, `'rejections'`, etc. — every subsequent access to a `SFTSRiskEngineDecision`-shaped
field inside `Risk/FTS_RiskManagementEngine.mqh` failed because the compiler retained the FIRST
definition of `SFTSRiskDecision` (Domain's minimal 3-value-enum version, pulled in transitively via
`Entry/FTS_EntryEngine.mqh` → `OrderBlock/FTS_OrderBlockEngine.mqh` → `Domain/FTS_DisplacementMeasurement.mqh`
→ `Domain/FTS_Domain.mqh`) and rejected the Risk engine's own second, richer definition.

This exact 102-error signature matches the "unrelated 102-error root-EA cross-check finding" that
Program 9 Phase 16 observed and explicitly attributed to Program 13 without root-causing it
(see `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Program 9 row, Phase 16 entry). Compiling
`Integration/FTS_SystemIntegrationEngine.mqh` (the closest thing this project has to a "root EA" —
it includes every program's engine, including both `Entry` and `Risk`) independently reproduced the
same root cause, confirming the identity.

## Root-cause chain (confirmed by direct grep + read)

```
Risk/FTS_RiskManagementEngine.mqh
 #include Entry/FTS_EntryEngine.mqh                          (line 16)
   #include OrderBlock/FTS_OrderBlockEngine.mqh               (line 20)
     #include Domain/FTS_DisplacementMeasurement.mqh          (line 21)
       #include Domain/FTS_Domain.mqh
         enum ENUM_FTS_RISK_DECISION { FTS_RISK_NOT_EVALUATED, FTS_RISK_APPROVED, FTS_RISK_REJECTED };  (line 94)
         struct SFTSRiskDecision { ... };                                                                (line 691)
 -- back in Risk/FTS_RiskManagementEngine.mqh --
 enum ENUM_FTS_RISK_DECISION { FTS_RISK_DECISION_NONE, ...APPROVED, ...REJECTED, ...VETOED };  (line 66)  <- COLLISION
 struct SFTSRiskDecision { ... 30+ fields ... };                                                (line 1184) <- COLLISION
```

## Fix applied

Renamed the Risk engine's own local type names (not Domain's canonical ones, which have their own
external consumers — see remediation report body for the selection rationale):

- `ENUM_FTS_RISK_DECISION` → `ENUM_FTS_RISK_ENGINE_DECISION`
- `SFTSRiskDecision` → `SFTSRiskEngineDecision`

Applied via exact-word-boundary rename across the 4 files that reference the Risk engine's own
(as opposed to Domain's) version of this type:
`Risk/FTS_RiskManagementEngine.mqh` (47 occurrences), `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`
(2), `Execution/FTS_TradeExecutionEngine.mqh` (4), `Integration/FTS_SystemIntegrationEngine.mqh` (3).
`Domain/FTS_Domain.mqh` itself, and its own direct consumers, were left untouched.

## After (fix verified)

All four touched files, plus the original failing test file, recompiled individually:

```
FTS_COMPILE_TEST target=...Risk\FTS_RiskManagementEngine.mqh                    result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=...Tests\Unit\Risk\FTS_Test_Risk_PositionSizing_Phase02.mq5 result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=...Core\FTS_RiskDecisionApprovedPlanAdapter.mqh         result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=...Execution\FTS_TradeExecutionEngine.mqh              result=PASS errors=0 warnings=0
FTS_COMPILE_TEST target=...Integration\FTS_SystemIntegrationEngine.mqh         result=PASS errors=0 warnings=0
```

The last line is the direct resolution of Program 9 Phase 16's previously-unattributed 102-error
root-EA finding: the file that reproduces that finding now compiles clean.
