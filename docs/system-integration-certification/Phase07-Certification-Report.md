# Program 20, Phase 07 — Certification

**Status: COMPLETE (2026-08-02). Program 20 (System Integration Orchestration Certification) is hereby
certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED. Zero confirmed defects across all 7 phases. Two
significant scope findings, both resolved by explicit user decision, are carried in this record.**

## Objective

Per `PGM-20-system-integration.md` Phase 07: final compile + full test-suite run; sign off this program
complete. Acceptance criterion: 0 errors, 0 warnings; all tests pass. Certification requirement: MetaEditor
CLI compile log + test run output.

## 1. Final full compile verification

`Failure_To_Success.mq5` (the root EA, transitively including `Integration/FTS_SystemIntegrationEngine.mqh`,
which this program examined but never modified — Program 20 made zero production code changes) was
recompiled fresh: **0 errors, 0 warnings.** All 4 permanent Program 20 test files were also recompiled
fresh in the same session: **0 errors, 0 warnings across all 5 targets.**

## 2. Final consolidated test-suite run

Phase 06's consolidated run (all 4 permanent test files, 260 assertions, run together in a single real
`terminal64.exe` session against the live-connected terminal, same session as this phase's own fresh
compiles) is the certification's test-suite evidence: **0 failures recorded anywhere in the archived
evidence.** No further re-run was needed since Phase 06's run occurred in this same session, on the same
freshly-recompiled `.ex5` binaries, against the same repository state as this phase's own compiles.

## 3. Program-wide summary

| Phase | Subject | Result |
|---|---|---|
| 01 | Full nested-coordinator inventory | Genuine read of the architecturally load-bearing portions of the 23,262-line engine. Confirmed 13-class structural map (2 undocumented discoveries: `CFTSDownstreamLifecycleCoordinator`, `CFTSRuntimeEventCoordinator`). Confirmed composition-not-duplication for all 8 domain runtime coordinators. Confirmed startup/shutdown exact-reverse ordering at sub-coordinator level. Major cross-program finding: `ApplyManagementOnlyGates()` resolved Program 19 Phase 06's residual question. No confirmed defect. |
| 02 | Composition-vs-duplication audit | Full read of `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` (~1,290 lines) and the top-level facade's own runtime dispatch/bookkeeping helpers. Confirmed composition end-to-end, facade `OnTick` down through every coordinator layer to owning engines. No confirmed defect. |
| 03 | Startup ordering audit | New permanent test (193 assertions) proves, by real execution, that a full boot's live dependency graph/readiness registry match the documented 9-node/17-slot topology, and a real fault injected at the first stage empirically proves every downstream stage is genuinely unreachable. 193/193 pass (after 3 test-authoring corrections, not defects). No confirmed defect. |
| 04 | Shutdown ordering audit | Direct code read found the 6 core engine-owning stages shut down in exact reverse of startup, but 3 auxiliary nodes (Scheduler/RuntimeEvents/Visualization) are deliberately front-loaded for defense-in-depth. **User decision**: treat as confirmed-correct, refine criterion. New permanent test (30 assertions) proves both real shutdown call patterns complete cleanly. 30/30 pass, first attempt. No confirmed defect. |
| 05 | Symbol/timeframe-change audit | Found zero live re-sync mechanism exists (or is needed) in this architecture; both dimensions are chart-bound and MT5-restart-driven. **User decision**: refine to test full restart cleanliness. Two new permanent tests (37 assertions total) prove a fresh engine instance boots with zero cross-instance contamination after a prior instance's shutdown. 37/37 pass. No confirmed defect. |
| 06 | Test coverage | All 4 expected test files exist. Consolidated real-execution run: 260/260 assertions pass, 0 failures. |
| 07 | Certification | This report. Root EA + all 4 test files recompile 0/0; full suite 260/260 pass. |

**Total real-execution evidence across the program: 260 permanent-suite assertions (Phases 03-06), all
passing, gathered across four test files, all against real, unmodified production classes via genuine
`terminal64.exe` execution — never mocked, and never placing, modifying, or closing any real position.**

## 4. Findings and discovery items — final disposition

- **Discovery (Phase 01, undocumented-in-roadmap classes)**: `CFTSDownstreamLifecycleCoordinator` and
  `CFTSRuntimeEventCoordinator` are real, load-bearing classes not named in the original roadmap scope.
  Both fully audited and confirmed clean composition. Not a defect.
- **Major cross-program finding (Phase 01)**: `CFTSSystemIntegrationEngine::ApplyManagementOnlyGates()` is
  the live, correctly-wired implementation of "close new-trading authority while preserving
  existing-position management," resolving Program 19 Phase 06's residual open question. Not a defect —
  closes a cross-program thread.
- **Scope finding (Phase 04, shutdown ordering)**: full-graph strict LIFO does not hold for 3 auxiliary
  dependency nodes (Scheduler, RuntimeEvents, Visualization); the 6 core engine-owning nodes are exact
  reverse. **User decision**: confirmed-correct, criterion refined. Not a defect.
- **Scope finding (Phase 05, symbol/timeframe change)**: no live re-synchronization mechanism exists in
  this architecture for either dimension; both are handled exclusively via MT5's own full program reload.
  **User decision**: refine to test full restart cleanliness. Not a defect. Empirically reinforced mid-phase
  by discovering Market Data's startup binding is coupled to the chart's live symbol *and* timeframe, not
  just timeframe (Phase 03 had already found the timeframe half of this).
- **No confirmed code defects** were found anywhere in `Integration/FTS_SystemIntegrationEngine.mqh` across
  all 7 phases of this program. Zero production code changes were made during Program 20.

## 5. Certification

**Program 20 (System Integration Orchestration Certification): COMPLETE.**
**COMPILE_CERTIFIED** — 0 errors, 0 warnings, full root-EA compile plus all 4 permanent test files.
**RUNTIME_CERTIFIED** — 0 failures across the full permanent test suite (260 assertions), real execution.

Program 21 (Visualization) and Program 24 (Main EA Entry Point), both listed as consumers of Program 20,
remain gated by their own separate dependency chains and are not automatically unblocked by this
certification alone.

## Next step

No user instruction yet authorizes starting another program. Per this engagement's own established
pattern, that requires an explicit new instruction analogous to "start program 20."
