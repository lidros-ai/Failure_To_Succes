# Program 23, Phase 02 — Live-Authority Isolation Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. Zero live-trading authority confirmed by
grep-verified code-path audit.**

## Objective

Per `PGM-23-offline-optimization.md` Phase 02: verify, by tracing every call site, that nothing in
`Optimization/FTS_OptimizationEngine.mqh` can reach a live trading decision, gate, or parameter.
Acceptance criterion: zero call sites from any live-pipeline program (5–21) into this file's mutation
methods. Certification requirement: code-path audit, grep-verified.

## 1. Method — static, evidentiary audit (no runtime test required by this phase's own certification
requirement)

Three independent lines of evidence, each repository-wide and grep-verified:

### (a) The file itself contains zero broker-call and zero live-market-data functions

Repository grep of `Optimization/FTS_OptimizationEngine.mqh` (all 17,758 lines) for every broker-mutating
function used elsewhere in this codebase (`OrderSend`, `OrderModify`, `OrderClose`, `PositionClose`,
`PositionModify`, `CTrade`, `OrderCheck`) and every live market-data read (`SymbolInfoDouble`,
`AccountInfoDouble`, `iClose`/`iOpen`/`iHigh`/`iLow`, `CopyRates`, `CopyClose`, `SymbolInfoInteger`):
**zero matches for either category, anywhere in the file.** The engine has no mechanism to place, modify,
or close a trade, and no mechanism to even read current market or account state — every numeric input it
operates on arrives exclusively through caller-supplied structs (`SFTSOptimizationEvaluationPackage`,
`SFTSOptimizationParameterDefinition`/`Value`).

### (b) Exactly one file in the entire repository references this engine at all

```
grep -rl "FTSOptimization\|CFTSOptimization\|SFTSOptimization\|ENUM_FTS_OPTIMIZATION" --include="*.mqh" --include="*.mq5" .
```

returns exactly one match outside the engine file itself: `Integration/FTS_SystemIntegrationEngine.mqh`
— the project's root-EA-equivalent orchestrator (already RUNTIME_CERTIFIED, Program 20). No file among
Programs 5–21 (the live decision/execution pipeline — Market Data, Timeframe, Indicator, MarketStructure,
Liquidity, FairValueGap, Displacement/OrderBlock, MarketContext, Confirmation, Entry, Risk, Execution,
Position, TradeLifecycle, Integration-adjacent coordinators, Portfolio, Recovery) contains any reference
to any Optimization symbol, direct or indirect.

### (c) The sole reference is confirmed inert by direct read

The three call sites inside `Integration/FTS_SystemIntegrationEngine.mqh`:

```
58: #include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>
59: #include <Failure_To_Success/Optimization/FTS_OptimizationEngine.mqh>
60: #include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>
...
11609:    // Offline-only engine.
11610:    CFTSOptimizationEngine         m_optimization_engine;
...
13636:    m_readiness[16].engine_name="OptimizationEngine";
...
13643:    FTS_INTEGRATION_HEALTH_NOT_REQUIRED;
13644-13645: m_readiness[16].message="Optional Optimization Engine is not required for FTS v1.0 runtime.";
```

The member is declared (with the codebase's own author comment "Offline-only engine" directly above it),
and listed in a startup-readiness table with `NOT_REQUIRED` status and an explicit "not required for FTS
v1.0 runtime" message. **No method is ever called on `m_optimization_engine` anywhere in the file** —
confirmed by the fact that the full-file `Optimization` grep above returns only these exact declaration/
readiness-table lines, none of which is a method invocation (`.Configure(`, `.Initialize(`, `.Start(`,
`.Generate*(`, `.Evaluate*(`, `.Rank*(`, `.BuildRecommendation(`, or any other of the engine's 55 public
methods). The engine is instantiated as a dormant member and never driven.

## 2. Defense-in-depth: four independent structural layers additionally block live application

Beyond the complete absence of any live call path, direct read (Phase 01) found the engine's own data
contracts are independently, redundantly incapable of authorizing live use even if some future caller
attempted to drive them:

1. `SFTSOptimizationConfig::Validate()` hard-rejects `allow_live_parameter_application==true` and
   `require_external_approval==false`.
2. `SFTSOptimizationParameterDefinition::Validate()` hard-rejects `live_application_allowed==true`.
3. `CFTSOptimizationConstraintValidator::ValidateCandidate()` independently vetoes any parameter
   definition with `live_application_allowed==true` as a `CAPITAL_SAFETY_VETO`-severity finding.
4. `CFTSOptimizationRankingEngine::BuildRecommendation()` **hardcodes**
   `recommendation.live_application_permitted = false` and `recommendation.approval_required = true` —
   literal, unconditional assignments with no code path capable of setting them otherwise — independently
   re-enforced by `SFTSOptimizationRecommendation::Validate()`.

Even in a hypothetical future where some engine were wired to call this one, the recommendation it could
ever produce is structurally incapable of claiming live-application permission or bypassing external
approval.

## 3. No confirmed defect

Nothing found rises to the level of a defect. This is, if anything, an unusually clean isolation story:
not merely "nothing currently calls it," but "nothing calls it, and even a hypothetical caller could not
extract live authority from it."

## Certification requirement status

"Code-path audit, grep-verified" — met, per Sections 1–2 above.

## Next step

Phase 03: deterministic-evaluation audit — build and run a real regression-comparison test proving that
running the same candidate evaluation twice (with `deterministic_mode=true`, the certified default)
produces byte-identical results, using the PRNG/fingerprint/scoring mechanisms already confirmed
deterministic by direct read in Phase 01.
