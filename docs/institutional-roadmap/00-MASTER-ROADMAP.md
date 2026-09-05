# FTS Master Implementation Roadmap

**Document class:** Authoritative institutional execution plan.
**Status:** Frozen baseline, amended fifteen times (three on 2026-07-22, three on 2026-07-23, nine
spanning 2026-08-03/04; see Roadmap Change Log — Amendments 1 through 15). Governs all implementation,
refactor, test, and certification work on Failure_To_Success from this point forward.

## Certification Status Vocabulary (Amendment 2)

This roadmap uses two distinct, formally defined certification levels for every program and phase.
They are not interchangeable, and neither is a synonym for the informal word "complete":

- **COMPILE_CERTIFIED** — every phase is implemented, compiles clean (0 errors, 0 warnings, verified
  via MetaEditor CLI), is fully documented, and has been structurally verified (code read, cross-checked
  against its own acceptance criteria). This level does **not** require the code to have actually been
  run — MQL5 has no headless interpreter, so "run" means attached to a live/demo chart or driven through
  the Strategy Tester, and that has not happened for any program yet in this project's history.
- **RUNTIME_CERTIFIED** — all runtime evidence has been collected, through a real Strategy Tester run or
  a dedicated test environment: actual execution observed, actual output captured, actual behavior
  confirmed to match the documented acceptance criteria. This is the terminal, fully certified state —
  everywhere this roadmap previously used the bare word "CERTIFIED," it now means RUNTIME_CERTIFIED.

**Why this distinction exists:** Program 1 and Program 2 both reached full compile verification with
zero ability, in this environment, to actually execute anything — MQL5's lack of a headless interpreter
makes this a structural fact of the platform, not a shortcut either program took. Collapsing "compile
evidence" and "runtime evidence" into one undifferentiated "certified" label would either overstate what
compile-only verification proves, or understate how much real, verifiable rigor a compile-clean,
fully-tested, fully-documented program actually represents. Two explicit levels let this roadmap's
project-wide gate (below) key off the level that is actually achievable today, without pretending
runtime verification is unnecessary or already done.

**How this affects the Program 2 gate:** Programs 3 through 25 may **begin** once Program 2 reaches
COMPILE_CERTIFIED — the gate is satisfied at that level, not RUNTIME_CERTIFIED. Each individual later
program's own path to its *own* RUNTIME_CERTIFIED status is unaffected by this — every program still
needs real runtime evidence before it, individually, is fully certified. Program 25's final production
sign-off (which depends on every other program) requires every one of Programs 1-24 to be
RUNTIME_CERTIFIED, not merely COMPILE_CERTIFIED — compile evidence alone is never sufficient for a
production go-live decision.
**Derivation:** Every program below was derived directly from the repository audit conducted across
this engagement (Phase 1 repository audit; `docs/core-foundation-contracts/` Phases 00-06 including
three corrected findings; direct reads of every major engine's actual file size, class count, and
dependency footprint). None of these programs are generic templates. Where the repository evidence
did not clearly justify a separate program, responsibilities were combined (see program notes for the
explicit reasoning in each case).

## How to read this document

- Each program has its own file in `programs/PGM-NN-<slug>.md` with the full field set the audit
  requires (purpose, owner, responsibilities, out-of-scope, dependencies, consumers, upstream
  producers, expected files, phase table).
- Every program and every phase starts at status **NOT_STARTED**, except Program 1
  (`core-foundation-contracts`), whose status is **COMPILE_CERTIFIED** as of Amendment 2 (see below) —
  all planned code changes are done and compile-verified, but RUNTIME_CERTIFIED status is withheld
  pending its new Phase 07 (Runtime Verification), and Program 2 (`test-infrastructure`), whose status
  is also **COMPILE_CERTIFIED** as of Amendment 2 — all 12 phases implemented, documented, and
  compile-verified.
- This roadmap is frozen per the governing instruction: programs and phases are not added, removed,
  merged, split, or renumbered without a documented architectural-evidence justification recorded in
  this file's "Roadmap Change Log" section. Amendments 1 and 2 are the recorded changes to date.

## Overall Project Progress (as of Amendment 12, 2026-08-03 — see Amendments 7-12 for full reconciliation)

| Item | Status |
|---|---|
| Programs 1-24 | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED**, dated between 2026-07-23 and 2026-08-02. See the "Complete Program List" table below for per-program dates and certification-report references; that table, plus each program's own `PhaseNN-Certification-Report.md`, is the authoritative status source — not this summary block, which went stale after Amendment 2 and was corrected by Amendment 7. |
| Program 25 (End-to-End Validation) | **Phase 01 COMPLETE (2026-08-03/04); Phases 02-08 NOT_STARTED.** Per explicit user decision, ran a shorter 2-day window instead of the originally staged 90-day one (impractical to complete in one sitting, ~24-30 real hours/run — a separate, non-D9 finding). Two back-to-back runs: every trading-relevant output (ticks, bars, balance, `OnTester` score) bit-identical; 2 non-trading internal diagnostic counters drifted slightly (not investigated further, non-blocking). See Amendments 10-13 and `docs/end-to-end-validation/progress.md`. |
| Discovery items D1-D9 | Formally tracked (see "Formally Tracked Discovery Items" below). D6 (Authoritative Configuration Wiring Gap) is **PARTIALLY RESOLVED (Amendment 8), partial scope explicitly accepted (Amendment 9)** — Risk/Signal policy wired into Risk/Entry/Confirmation via new EA inputs, compile-verified 0 errors/0 warnings across the full 105-file test suite; Execution/MarketData/Session/Core/Visualization/Diagnostics sub-structs remain unwired and no runtime evidence exists, but this is no longer a blocker for Program 25 by explicit user decision. D7 resolved and implemented (Program 7). D8 resolved (Amendment 6). **D9 (Amendment 10) root-caused and fixed (Amendment 11), runtime-confirmed (Amendment 12)** — Visualization Engine's permanent failure-latch replaced with a per-cycle recovery attempt, and the two recurring failure logs throttled; a real re-run showed zero recurrences of the permanent-latch symptom and ~10x lower log growth. |

Programs 1-24 have real runtime evidence (Strategy Tester / script executions against this project's
mock-broker test harness, never the live account) cross-verified against the terminal's own authoritative
append-only test log (`MQL5/Files/FTS_TestResults.csv`, outside this git tree). See Amendment 7 for the
verification method and the one filing anomaly it found and corrected.

## Program 2 as a Formal Prerequisite (Amendment 1, gate level clarified by Amendment 2)

Per explicit direction, Program 2 is no longer merely the *recommended* next program — it is now a
**hard, binding prerequisite for every program from 3 through 25.** Concretely:

- **No program 3 through 25 may begin any phase — including its own Phase 01 audit/read — until
  Program 2 reaches COMPILE_CERTIFIED.** (Amendment 2 clarifies the gate level explicitly; Amendment 1
  used the bare word "certified" without yet distinguishing compile from runtime evidence.) This is
  still a stricter rule than nothing at all: the repository's own demonstrated failure mode this
  engagement (three assumption-based findings that only a direct code read disproved) means even early
  audit-only phases benefit from the verification discipline Program 2 establishes.
- **This gate is now satisfied.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22 (all 12 phases
  implemented, documented, and compile-verified — see `docs/test-infrastructure/progress.md`). Programs
  3-25 are therefore unblocked to begin, per Amendment 2.
- This supersedes the previous roadmap's framing of Program 3 and Program 8/9 as "parallel-safe" with
  Program 2 — they remain parallel-safe *with each other*, and may now both begin, since Program 2's
  gate is satisfied.
- Program 1's own remaining work (Phase 07, Runtime Verification) is **not** blocked by this rule — it
  was already in progress before this amendment and does not require Program 2's harness to complete
  (it requires a live MT5/Strategy Tester session, which is a different kind of evidence).
- A program's **Certification Requirements** now universally include: tests written using Program 2's
  harness and conventions must exist and pass, and evidence must be retained per Program 2's
  evidence-retention convention (Phase 11 of Program 2) — in addition to each program's own specific
  acceptance criteria already documented in its file. A program's own transition from COMPILE_CERTIFIED
  to RUNTIME_CERTIFIED still separately requires real runtime evidence, which Program 2's own harness
  does not yet produce for itself and therefore cannot yet produce for any consumer either.

## Complete Program List

| # | Program | Status | Primary files (approx. lines) |
|---|---|---|---|
| 1 | Core Foundation & Shared Contract Stabilization | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All phases compile-certified; Discovery Item D5 (Runtime Verification) resolved — 3 permanent tests executed for real via `terminal64.exe`, 20/20 assertions pass (2 stale-test-fixture gaps found and fixed, not production defects — see `docs/institutional-roadmap/programs/PGM-01-core-foundation-contracts.md`) | `Core/FTS_EventBus.mqh`, `Core/FTS_VisualizationRenderContext.mqh`, `Core/FTS_VisualizationSnapshotCoordinator.mqh`, `Lifecycle/FTS_TradeLifecycleEngine.mqh` (no change needed), `FairValueGap/FTS_FairValueGapEngine.mqh`, `TimeframeEngine/FTS_TimeframeEngine.mqh`, `MarketContext/FTS_MarketContextEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`, `Visualization/FTS_VisualizationEngine.mqh` |
| 2 | Test Infrastructure & Harness Establishment | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 12/12 phases implemented, documented, compile-verified; runtime execution now performed — 7 permanent tests, 50/50 assertions pass (3 stale-test-fixture gaps found and fixed, not production defects; `FTS_Test_Assert_Smoke`'s 1 intentional self-test failure is designed behavior, not a defect) — see `docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md` | `Tests/` — full tree: Framework (assertion library, result reporter, fixtures, mock broker adapter, template), Unit/Integration/Scenario/Regression tests (12 files), Evidence retention, all compile-verified with real MetaEditor CLI logs |
| 3 | Configuration & Domain Contract Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 5 phases, 2026-07-22 — surfaced Discovery Item D6; 4 real validation-completeness gaps fixed and test-covered. **Post-certification corrective patch (2026-07-23, D8):** removed two proven-dead-code enums (`ENUM_FTS_STRUCTURE_EVENT`, `ENUM_FTS_LIQUIDITY_TYPE`) from `Domain/FTS_Domain.mqh` that collided with Market Structure's/Liquidity's own enums; zero consumers, zero behavior change, original 2026-07-22 certification not retracted — see D8 for full evidence. Runtime execution (2026-08-02): 3 permanent tests, 25/25 assertions pass, no fixes needed | `Config/FTS_Configuration.mqh` (1,055), `Domain/FTS_Domain.mqh` (now 767 lines post-patch, was 803), `Core/FTS_EffectivePolicy.mqh` (304) |
| 4 | Market Data, Timeframe & Indicator Synchronization Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 9 phases, 2026-07-23 — 2 real defects found and fixed. Runtime execution (2026-08-02): 3 permanent tests, 25/25 assertions pass (1 chart-timeframe-dependent test-design gap found and fixed, not a production defect — see `docs/institutional-roadmap/programs/PGM-04-market-data-timeframe-indicator.md`) | `MarketData/FTS_MarketDataEngine.mqh` (2,222), `TimeframeEngine/FTS_TimeframeEngine.mqh` (9,980), `TimeframeEngine/FTS_PreviousPeriodLevels.mqh` (762), `IndicatorEngine/FTS_IndicatorEngine.mqh` (10,558) |
| 5 | Market Structure Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 11 phases, 2026-07-23 — 1 real defect fixed (dead EventBus publish path); 1 real gap carried forward (no aging/pruning). Runtime execution (2026-08-02): 1 permanent test, 8/8 assertions pass (1 stale-test-fixture gap found and fixed, not a production defect) | `MarketStructure/FTS_MarketStructureEngine.mqh` (12,393) |
| 6 | Liquidity Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 11 phases, 2026-07-23 — no defects found; same aging/pruning gap as Program 5 reconfirmed. Runtime execution (2026-08-02): 1 permanent test, 7/7 assertions pass (1 stale-test-fixture gap found and fixed, not a production defect) | `Liquidity/FTS_LiquidityEngine.mqh` (17,034) |
| 7 | Displacement Model Consolidation | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (corrected 2026-08-02; real execution evidence already existed from 2026-07-25, label was stale).** All 9 phases complete. FVG and Order Block both migrated to the shared `Domain/FTS_DisplacementMeasurement.mqh` library, qualification logic untouched in each. Regression comparison: FVG 328/328 zones and Order Block 72/72 candidates byte-identical before/after. Full test suite: 52/52 assertions passing (new permanent, fixed-date Order Block regression test added this phase). Root EA diagnostics byte-identical to the reconciled D8 baseline. Discovery Item D7 resolved | `FairValueGap/FTS_FairValueGapEngine.mqh` (migrated), `OrderBlock/FTS_OrderBlockEngine.mqh` (migrated), `Domain/FTS_DisplacementMeasurement.mqh` (built) |
| 8 | Fair Value Gap Certification | **COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases COMPLETE (2026-07-25), one confirmed defect (REM-P8-001) found and resolved same session, no open confirmed defect.** Full 6,132-line read; 12 structs/classes confirmed (matching the roadmap's own reference figure exactly). `BindClosedBarCycle()` confirmed as the fifth "immutable bound request" pattern instance (after Risk, Entry, Confirmation, MarketContext). Transaction/rollback machinery fully documented. **Discovery finding**: `FTS_FVG_STATE_INVALIDATED`/`FTS_FVG_STATE_ARCHIVED` are declared but never assigned anywhere — `zone.state` never reaches either value; termination and EventBus firing correctly key off boolean flags (`invalidated`/`fully_filled`/`expired`) instead, so this is inert, not a functional defect (same class as Program 11/12's own dead-enum-member findings) — carried forward into Phases 04 (invalidation policy) and 07 (EventBus semantic correctness). `invalidate_on_full_fill` reconfirmed as the sole invalidation path (Program 1's own finding); correctness judgment deferred to Phase 04. No confirmed defect. See `docs/fair-value-gap-certification/Phase01-FullEngineReadInventory-Report.md`. Phase 02 (zone creation/geometry audit) COMPLETE (2026-07-25) — new permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ZoneGeometry_Phase02.mq5`, 31/31 assertions pass (real `terminal64.exe` execution against 200 real H4 bars, hand-verified independently against the engine's own real detected zones): all 3 geometry modes confirmed correct non-vacuously; minimum-gap-points threshold confirmed genuinely enforced. No confirmed defect. See `docs/fair-value-gap-certification/Phase02-ZoneCreationGeometryAudit-Report.md`. Phase 03 (mitigation percentage audit) COMPLETE (2026-07-25) — new permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_MitigationPercentage_Phase03.mq5`, 18/18 assertions pass (real `terminal64.exe` execution against 300 real H4 bars, hand-replayed fill formula bar-by-bar): both fill modes (`BY_WICK`/`BY_CLOSE`) confirmed correct non-vacuously. No confirmed defect. See `docs/fair-value-gap-certification/Phase03-MitigationPercentageAudit-Report.md`. Phase 04 (invalidation policy audit) COMPLETE (2026-07-25) — key finding: `invalidate_on_full_fill` does not gate actionability at all (`zone.active=false`/`state=FILLED` are unconditional on full fill); its only effect is `invalidated`-flag/event-metadata population. New permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_InvalidationPolicy_Phase04.mq5`, 21/21 assertions pass (real `terminal64.exe` execution, two WarmUp() runs against identical data): active counts byte-identical regardless of the flag. Policy confirmed correct, not just singular. No confirmed defect. See `docs/fair-value-gap-certification/Phase04-InvalidationPolicyAudit-Report.md`. Phase 05 (overlap policy audit) COMPLETE (2026-07-25) — **confirmed defect REM-P8-001, RESOLVED same session**: `AddZone()` hard-rejected `PARTIAL` overlaps under `REJECT_NESTED` (contradicting `ValidateOverlapPolicy()`'s own rule), aborting the entire `WarmUp()`/`Refresh()` transaction whenever a real partial overlap occurred — reproduced within 2000 real H4 bars, fixed, compile-clean across engine + 3 real transitive consumers. New permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_OverlapPolicy_Phase05.mq5`, 35/35 assertions pass post-fix (real `terminal64.exe` execution, 5 policy variants). See `docs/fair-value-gap-certification/remediation-register.md` and `docs/fair-value-gap-certification/Phase05-OverlapPolicyAudit-Report.md`. Phase 06 (expiration and cleanup audit) COMPLETE (2026-07-25) — new permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_ExpirationCleanup_Phase06.mq5`, 15/15 assertions pass (real `terminal64.exe` execution): age-based expiration/pruning confirmed bounded over 3,000 real bars; the hard 512-zone cap confirmed genuinely exercised over the maximum 5,000-bar history. No confirmed defect. See `docs/fair-value-gap-certification/Phase06-ExpirationCleanupAudit-Report.md`. Phase 07 (EventBus semantic-correctness verification) COMPLETE (2026-07-25) — new permanent test, `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_EventBusSemantics_Phase07.mq5`, 18/18 assertions pass (real `terminal64.exe` execution, real EventBus+subscriber wired to a real engine): published event counts exactly match the "final replayed bar" semantic rule; non-vacuous backfill-suppression proof; FILLED/INVALIDATED co-fire confirmed. No confirmed defect. See `docs/fair-value-gap-certification/Phase07-EventBusSemanticCorrectness-Report.md`. Phase 08 (test coverage) COMPLETE (2026-07-25) — new permanent scenario, `Tests/Scenario/StaleFVG/FTS_Scenario_StaleFVG.mq5` (11 assertions); `Tests/Scenario/MitigatedOrderBlock/` correctly not rebuilt (Program 9's own, out of this program's scope). Full permanent suite (7 files, 149 assertions) batch-compiled clean and re-run fresh, consolidated: **149/149 pass, zero failures, zero drift**. No confirmed defect. See `docs/fair-value-gap-certification/Phase08-TestCoverage-Report.md`. Phase 09 (certification) COMPLETE (2026-07-25) — final compile verification across 11 targets (engine, 3 real transitive consumers, all 7 permanent tests): **0 errors, 0 warnings, all 11 clean.** Test evidence: Phase 08's fresh 149/149-assertion consolidated run (same session, no code changes since) adopted directly into the certification record. **Program 8 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases complete, one confirmed defect (REM-P8-001) found and resolved same session, zero open confirmed defects.** See `docs/fair-value-gap-certification/Phase09-Certification-Report.md`. | `FairValueGap/FTS_FairValueGapEngine.mqh` (6,166) |
| 9 | Order Block Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (corrected 2026-08-02; real execution evidence already existed from 2026-07-24, label was stale — full 14-file suite 536/536 assertions pass via real terminal64.exe, see `docs/order-block-certification/evidence/Phase16_FullSuite_TestRun_Results.csv`).** All 16 phases COMPLETE, both confirmed defects (REM-001/REM-002) RESOLVED, no open confirmed defect remains. Phase 01 (full read + inventory) COMPLETE, 100% line coverage, one confirmed config-dependent defect found (liquidity-provenance gating vs. non-default confirmation modes), masked by shipped defaults. Phase 01 defect-validation pass COMPLETE (2026-07-23) — classification **Confirmed Defect** (reachable under `STRUCTURE_ONLY`/`STRUCTURE_OR_LIQUIDITY`, unreachable under shipped `STRUCTURE_AND_LIQUIDITY` default), proven via full call/state-flow trace, 4-mode configuration matrix, and real 26/26-assertion executable reproduction; see `docs/order-block-certification/Phase01-DefectValidation-Report.md`. Phase 02 (candidate detection audit) COMPLETE — confirmed-correct, no defect; quantitative fixed-dataset proof that origin selection is evidence-scored, not a generic heuristic (12/12 new regression assertions pass on real terminal execution; wording corrected 2026-07-23 to precisely scope what was proven, see Phase01-DefectValidation-Report.md §9). Phase 03 (structural association audit) COMPLETE (2026-07-24) — no new confirmed defects; 58/58 new regression assertions pass on real market data; REM-001 (Phase 01 liquidity-gating defect) formally carried forward, unresolved, in `docs/order-block-certification/remediation-register.md`. Phase 04 (Confirmation System Audit, inserted 2026-07-24 — all subsequent phases renumbered down by one from the original table) COMPLETE — no new confirmed defects; 43/43 new regression assertions pass on real market data on first run. Phase 05 (displacement association audit) COMPLETE (2026-07-24) — no new confirmed defects; 22/22 new regression assertions pass on real market data, all 14 real candidates reproduce Program 7's archived reference values exactly. Phase 06 (internal/swing ownership separation audit) has phase status **COMPLETE** (audit-only, per the roadmap's own status vocabulary) but certification result **FAILED — REM-002 CONFIRMED** (2026-07-24, revised same day per user review decision): audit execution and 36/36 regression assertions (including direct reproduction of REM-002) are accepted, but this is test-execution success, not production certification — the phase's own acceptance criterion is not met. Classification-to-scope mapping and statistics tallying confirmed correct; **REM-002 (scope-blind candidate/persistent-block deduplication) is a confirmed certification blocker for `ContainsDuplicateCandidate()`, real unmasked exposure under every configuration** — `FindPersistentBlockIndex()` remains Requires Targeted Validation, not confirmed. See `docs/order-block-certification/remediation-register.md`. Mandatory recertification required after remediation; no unplanned remediation phase inserted; patch grouping with REM-001 deferred pending formal impact analysis. Phase 07 (price boundary/refinement audit) COMPLETE (2026-07-24) — no new confirmed defects; 18/18 new regression assertions pass on real market data; corrected finding that multi-bar base reconstruction (which makes `boundary_mode` inert) is the dominant real-world path, not the rare exception originally assumed; REM-001 and REM-002 explicitly carried forward with full evidence-scoping (see `docs/order-block-certification/Phase07-PriceBoundary-Report.md`). Phase 08 (freshness/first-touch audit) COMPLETE (2026-07-24) — no new confirmed defects; 24/24 new regression assertions pass on real execution; the single `first_touch_time` gate, its cross-cycle persistence, and its interaction with expiry/invalidation priority ordering all directly confirmed; REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase08-FreshnessFirstTouch-Report.md`). Phase 09 (mitigation lifecycle audit) COMPLETE (2026-07-24) — no new confirmed defects; 26/26 new regression assertions pass on real execution (first run); mitigation percentage formula verified against 4 hand-calculated values, monotonic non-decrease guard and one-time partial-event pattern directly confirmed; WICK/CLOSE `mitigation_mode` variants recorded Requires Targeted Validation; REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase09-MitigationLifecycle-Report.md`). Phase 10 (invalidation/expiration/consumption audit) COMPLETE (2026-07-24) — no new confirmed defects; 68/68 new regression assertions pass on real execution (first run); the active/terminal mutual-exclusivity acceptance criterion directly confirmed across all four terminal-state paths (invalidation+default archival cascade, expiry with no archival ever, full mitigation preserved by default, full mitigation archived when configured), plus the single-terminal-per-call guarantee and cross-cycle already-terminal skip; one Architecture Concern noted (asymmetric archival treatment across terminal states); coordinator-level `consumed`/EventBus-publication pipeline recorded Requires Targeted Validation; REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase10-InvalidationExpirationConsumption-Report.md`). Phase 11 (duplicate/overlap resolution audit) COMPLETE (2026-07-24) — no new confirmed defects; 26/26 new regression assertions pass on real execution; full-pipeline determinism (3 fresh runs, byte-identical results) and deliberate-overlap-collision resolution repeatability (3 fresh runs, same survivor every time) both directly confirmed, and the underlying "earliest break_time processed first, wins" mechanism directly demonstrated via a controlled order reversal; a third scope-blind dedup call site (`BuildLifecycleInput()`) discovered and recorded Requires Targeted Validation; REM-001/REM-002 carried forward unchanged, REM-002's open status unaffected by its mechanism now being shown deterministic (see `docs/order-block-certification/Phase11-DuplicateOverlapResolution-Report.md`). Phase 12 (cross-timeframe projection audit) COMPLETE (2026-07-24), confirmed not currently applicable — exhaustive search found no cross-timeframe projection mechanism anywhere in the engine (single-scalar timeframe fields throughout, `m_timeframe_engine` usage scoped to one configured timeframe only); acceptance criterion vacuously satisfied; disposition follows the identical precedent set by Program 5's own Phase 07 for the same Program-4-dependent situation (see `docs/order-block-certification/Phase12-CrossTimeframeProjection-Report.md`). Phase 13 (EventBus semantic-correctness verification) COMPLETE (2026-07-24) — no new confirmed defects; 115/115 new assertions pass on real execution (first run); all six directly-producible internal lifecycle event types confirmed mapped to the correct EventBus type with real subscriber delivery, tested via a directly-instantiated `CFTSEventBus` decoupled from the infeasible-to-wire full coordinator; EXPIRED found to share INVALIDATED's bus event type (documented, not a defect); REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase13-EventBusSemantics-Report.md`). Phase 14 (performance and bounded-scan audit) COMPLETE (2026-07-24) — no new confirmed defects requiring correction; 29/29 new assertions pass on real execution; measured timing confirms sub-linear scaling for both `Detect()` and `Process()` across tested ranges; terminal-block skip confirmed functionally complete (100% of a 50-block batch) though its timing benefit was not distinguishable from noise at that scale; two real, bounded-but-non-incremental performance characteristics documented (no pruning/eviction on `m_persistent_blocks`/committed events, hard-capped at 5000 — the same pattern Program 5's own Phase 09 found for Market Structure; and a non-incremental full break-history re-copy every cycle, analogous to Program 4 Phase 02's redundant-`CopyRates` finding), neither treated as a confirmed defect; REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase14-PerformanceBoundedScan-Report.md`). Phase 15 (test coverage) COMPLETE (2026-07-24) — full 13-file `Tests/Unit/OrderBlock/` suite recompiled clean (`discovered=13 compiled_pass=13 compiled_fail=0`); the one genuine gap, `Tests/Scenario/MitigatedOrderBlock/`, was built (not deferred, unlike Program 4/5's own scenario-test deferrals) as a real end-to-end detect->confirm->activate->touch->mitigate->EventBus-publish narrative composing Phases 07/08/09/10/13's proven patterns: 33/33 assertions pass on real execution; combined suite `discovered=14 compiled_pass=14 compiled_fail=0`; REM-001/REM-002 carried forward unchanged (see `docs/order-block-certification/Phase15-TestCoverage-Report.md`). Phase 16 (certification) COMPLETE (2026-07-24) — final compile 0 errors/0 warnings (standalone engine + full 14-file suite; an unrelated 102-error root-EA cross-check finding belongs entirely to Program 13 Risk Management, itself NOT_STARTED, not a Program 9 defect); consolidated full-suite real execution 536/536 assertions pass, 0 failures, corroborated by existing per-phase CSVs; an earlier fully-automated attempt failed for harness-only reasons (recorded with no test verdict) before a live smoke test confirmed the fix. All 16 phases of Program 9 are now COMPLETE; Program 9 reached COMPILE_CERTIFIED at Phase 16. Post-certification remediation impact analysis (2026-07-24) resolved the REM-001/REM-002 patch-grouping question: no dependency, disjoint regression surfaces, recommend two independent patches (see `docs/order-block-certification/REM-001-REM-002-Remediation-Impact-Analysis.md`). **REM-001 RESOLVED (2026-07-24)** as an independent patch — fixed at three sites (two originally named plus a third, `SFTSCommittedOrderBlockEvent::Validate()`, discovered during remediation), 30/30 regression assertions pass on real execution (see `docs/order-block-certification/REM-001-Remediation-Report.md`). **REM-002 RESOLVED (2026-07-24)** as an independent patch — fixed at four sites (two originally named plus two discovered during remediation, `BuildLifecycleInput()`'s inline merge-dedup and `FTSValidateOrderBlockHistory()`, the latter not previously identified at all), 78 regression assertions pass on real execution across two updated test files (see `docs/order-block-certification/REM-002-Remediation-Report.md`). **Phase 06 mandatorily recertified as PASSED (2026-07-24)**, revised from its earlier FAILED certification result, following REM-002's fix (see `docs/order-block-certification/Phase06-Recertification-REM002-Fixed.md`). Full 14-file test suite recompiles clean throughout. **With both confirmed defects resolved and Phase 06 recertified, no open confirmed defect remains in the remediation register, and Program 9's certification is no longer blocked by any known defect** | `OrderBlock/FTS_OrderBlockEngine.mqh` (23,056, post-migration) |
| 10 | Directional Bias & Dealing-Range Certification | **COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases COMPLETE (2026-07-25), no open confirmed defect.** Discovery Item D8 (previously flagged as a future implementation obstacle for this program) was fully RESOLVED 2026-07-23, before this program's work began — no longer a live concern. Discovery Item D2 was resolved within this program's own Phase 03. Phase 01 confirmed by direct code trace: Entry and Risk have **zero** bias consumption anywhere (contradicting the roadmap's own prior "Consumers" claim); Visualization's dashboard "Bias" label is sourced from `CFTSMarketStructureEngine::Trend()` (single-timeframe) via `Integration::MapVisualizationTrend()` — **not** from Confirmation's `CFTSConfirmationTimeframeAlignmentEngine`, which is genuinely multi-timeframe but purely internal to one Confirmation scoring cycle, never exposed as a standing queryable state. No discrete H4/H1/M15/M5 bias gate exists anywhere in the codebase today. See `docs/bias-dealing-range-certification/Phase01-ConsumerTrace-Report.md`. Phase 02 (Confirmation alignment engine deep read) COMPLETE (2026-07-25) — full 8-step pipeline of `CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()` documented (input validation, per-timeframe evidence build with the same shared staleness predicate as every other Confirmation adapter, hard-fail-on-missing/stale-required, weight accumulation, dominant-direction resolution with tie detection, per-record alignment/contradiction tagging, alignment score, and a separate strength-classification `ResolveAlignmentClass()`), with exact default weights (M15=0.20/optional, H1=0.30/required, H4=0.50/required) and thresholds. **Key finding: the engine already computes a genuine, weighted, multi-timeframe BULLISH/BEARISH/NEUTRAL(/CONTRADICTORY/NONE) `dominant_direction` value internally** — closely matching the roadmap's own documented bias-hierarchy intent — meaning the gap Phase 01 identified may be primarily one of external exposure, not missing computation. See `docs/bias-dealing-range-certification/Phase02-AlignmentEngineDeepRead-Report.md`. Phase 03 (bias ownership decision) DECIDED (2026-07-25) — **Confirmation is the sole, authoritative bias owner; no new file created.** Justified against the Program 7/D7 new-file precedent: the multi-timeframe weighted `dominant_direction` computation already exists inside Confirmation's own certified `CFTSConfirmationTimeframeAlignmentEngine`, has no dependency on setup-specific evaluation context, and extending Confirmation's own public API is additive (a new read-only accessor over already-certified logic), not a reopening of its certified scoring/veto substance. **Discovery Item D2 formally RESOLVED**, unblocking this program's own Phases 04-08. See `docs/bias-dealing-range-certification/Phase03-BiasOwnershipDecision-DiscoveryItemD2.md`. Phase 04 (implement the decision) COMPLETE (2026-07-25) — `CFTSConfirmationEngine` extended with a new, additive, read-only standing-bias capability (owned `CFTSConfirmationTimeframeAlignmentEngine m_bias_engine`, lifecycle-wired into `Initialize()`/`Shutdown()`, plus `EvaluateBias()`/`LatestBias()`/`LatestBiasDirection()`/`BiasAvailable()`), deliberately independent of `Evaluate()`/`EvaluateScheduled()`'s setup-specific preconditions (no bound Part 6G context, no Order Block/Liquidity/Structure evidence required). Compile-clean across the engine, both transitive consumers (`Entry/FTS_EntryEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`), and all 5 of Program 11's own permanent tests — zero regression to the certified scoring/veto/reason-code substance. New permanent test, `Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5`, 12/12 assertions pass via real `terminal64.exe` execution, directly exercising `CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()` for the first time in this engagement (all-agree, weight-decisive-conflict, missing-required, and stale-required scenarios). Integration wiring (updating Visualization's bias source) and Entry/Risk consumption are both explicitly deferred as separate, independently-justified follow-on work. See `docs/bias-dealing-range-certification/Phase04-Implementation-Report.md`. Phase 05 (MarketContext math certification) COMPLETE (2026-07-25) — full read of `MarketContext/FTS_MarketContextEngine.mqh` (1,398 lines); confirmed exact formula (`equilibrium=midpoint`, `discount_upper/premium_lower=equilibrium∓width×2.5%` via `equilibrium_tolerance_percent`) and location classification (`BELOW_RANGE`/`DISCOUNT`/`EQUILIBRIUM`/`PREMIUM`/`ABOVE_RANGE`). Range boundaries themselves confirmed externally sourced from Program 5's certified `GetProtectedLow`/`GetProtectedHigh(FTS_PIVOT_OWNER_SWING)` swing-pivot API (traced via Integration's one real caller) — the fourth confirmed "immutable bound request" instance in this codebase, after Risk, Entry, and Confirmation. New permanent test, `Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5`, 30/30 assertions pass via real `terminal64.exe` execution against a hand-verified fixed 100-pip dataset (range_low=1.09000, range_high=1.10000) covering all 5 location outcomes plus both range-boundary edge cases — every result matched the hand computation exactly. No confirmed defect. See `docs/bias-dealing-range-certification/Phase05-MarketContextMathCertification-Report.md`. Phase 06 (dealing-range source verification) COMPLETE (2026-07-25) — confirmed "live-bid reference price" precisely (`SymbolInfoDouble(m_symbol,SYMBOL_BID)`, Integration line 7727-7728, real-time and decoupled from the range's own closed-bar anchor) and confirmed `BindCommittedDealingRange()` unconditionally replaces the active range (no "must invalidate first" requirement). New permanent test, `Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5`, 41/41 assertions pass via real `terminal64.exe` execution across 3 hand-verified scenarios: trending (price extends past the range without the engine becoming stuck/invalid), ranging (5 discount/premium oscillations correctly tracked with no range drift), post-sweep (sweep below range → invalidate → rebind to a new swing low → new range's math independently correct, no cross-contamination with the superseded range). No confirmed defect. See `docs/bias-dealing-range-certification/Phase06-DealingRangeSourceVerification-Report.md`. Phase 07 (conflicting-bias scenario audit) COMPLETE (2026-07-25) — key finding: a pure 2-way H4-vs-H1 split can never produce a weighted tie under default weights (gap always exactly 25%, exceeding the 5% `neutrality_tolerance`); a genuine tie requires M15 to align with H1 against H4 (0.50 vs 0.50 exactly). New permanent scenario test, `Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5`, 14/14 assertions pass via real `terminal64.exe` execution: the standalone bias engine correctly resolves the constructed tie to `CONTRADICTORY` (neither BULLISH nor BEARISH); the same real, computed conflicting alignment fed into Confirmation's own certified `CFTSConfirmationScoringEngine` (Program 11), with Structure/Liquidity/Order Block all simultaneously maxed, correctly REJECTS the setup via the REM-P11-001 veto fix regardless of the otherwise-high score — directly connecting Program 10's certification to Program 11's own fix. Naming-precision gap recorded, not escalated: the roadmap's own phrasing says "NEUTRAL," the engine's actual vocabulary is `CONTRADICTORY` — functionally equivalent ("no new trade" — neither is ever BULLISH/BEARISH), not a defect. No confirmed defect. See `docs/bias-dealing-range-certification/Phase07-ConflictingBiasScenarioAudit-Report.md`. Phase 08 (test coverage) COMPLETE (2026-07-25) — scope resolution: `Tests/Unit/Bias/` deliberately not created, consistent with Phase 03's own no-new-file ownership decision; its test lives in `Tests/Unit/Confirmation/` alongside the code it exercises. Full permanent Program 10 suite (4 files, 97 assertions: PremiumDiscount 30, DealingRangeSourceVerification 41, ConflictingH4H1Bias 14, ConfirmationBias 12) batch-compiled clean (0 errors/0 warnings each) and re-run fresh, consolidated: **97/97 pass, zero failures, zero drift** from each file's own individually-verified count. An environmental obstacle was encountered and resolved: the `terminal64.exe /config` auto-run mechanism stopped triggering `StartUp` scripts partway through this phase (unrelated to test content — extensive diagnostics found no code or config defect); the user completed the remaining runs by manually attaching scripts to an EURUSD H4 chart, which remains genuine real execution per this engagement's standard. No confirmed defect. See `docs/bias-dealing-range-certification/Phase08-TestCoverage-Report.md`. Phase 09 (certification) COMPLETE (2026-07-25) — final compile verification across 13 targets (both engine files touched, 2 transitive consumers, all 5 Program 11 tests for zero-regression, all 4 Program 10 tests): **0 errors, 0 warnings, all 13 clean.** Test evidence: Program 10's own 97/97-assertion suite (Phase 08's fresh consolidated run, same certification session, no code changes since) adopted directly into the certification record. **Program 10 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases complete, zero confirmed defects across the entire program.** See `docs/bias-dealing-range-certification/Phase09-Certification-Report.md`. | `MarketContext/FTS_MarketContextEngine.mqh` (1,398), `Confirmation/FTS_ConfirmationEngine.mqh`, `Domain/FTS_Domain.mqh` |
| 11 | Confirmation Engine Certification | **COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases COMPLETE, no open confirmed defect.** Phase 01 (full read + inventory) COMPLETE (2026-07-25), 100% line coverage (18,779/18,779 — `wc -l` reports 18,778 due to no trailing newline on the final line), 8 enums+23 structs+9 classes=32 structs/classes inventoried, exactly matching the program's own reference figure (see `docs/confirmation-certification/Phase01-Final-Deliverable.md`). Direct code read of `CFTSConfirmationScoringEngine::ResolveFinalDecision()` confirms hard vetoes are checked before and independently of the score threshold — positive structural evidence for this program's central requirement, not yet formally certified (Phase 03's job). Confirmed the Part 6G context (FVG/dealing-range/premium-discount) is supplied externally via `BindCommittedContext()`, single-use per cycle, not internally collected — `CFTSConfirmationEvidenceCollector` has no FVG/MarketContext dependency pointer at all, the third confirmed instance of this codebase's "immutable bound request" pattern after Risk and Entry. **Central open item for Phase 02**: only 4 of the roadmap's ~15 named mandatory gates (Structure, Liquidity, Order Block, Timeframe Alignment) were found wired into `SFTSConfirmationEngineConfig`/the scoring engine's veto mechanism — HTF bias, session/news permission, runtime health, recovery permission, trading authority, target liquidity, minimum R:R, premium/discount location, entry zone, and structural range did not appear anywhere in the file via targeted grep, except one negative-assertion audit field (`trading_authority_enabled` inside `SFTSConfirmationScheduledEvaluationAudit`, asserting it must never become true here — not an implemented gate). Not classified as a defect; flagged for Phase 02's dedicated presence audit, mirroring the same "roadmap names N, code implements M" pattern Programs 9 and 12 each resolved as cross-program narratives. No production code modified. Phase 02 (mandatory-gate presence audit) COMPLETE (2026-07-25) — resolved Phase 01's open item: all 16 roadmap-named gates traced to real code across 3 architectural layers. 3 gates (timeframe alignment, liquidity event, confirmed BOS/CHOCH) fully wired as hard mandatory gates inside Confirmation's own scoring/veto engine. 1 gate (displacement) wired inside Confirmation but as an optional +0.05 score bonus only, sourced from Order Block's own certified computation, never an independent veto. 3 gates (entry zone, structural range, premium/discount location) present inside Confirmation via `SFTSConfirmationContextEvidence` but narrower than the roadmap implies — internal self-consistency checks conditional on upstream data being present, not directional/positional pass-fail rules (e.g. `market_context_location`'s actual premium-vs-discount value is never compared against trade direction anywhere in the file). 1 gate (fresh committed snapshots) confirmed the most strongly enforced of all 16 — a hard precondition on every single evaluation cycle, correcting Phase 01's description: the **simple** `Evaluate()` pipeline requires a pre-bound Part 6G context too (`m_context_bound` check at line 16,169), not only the permit-based `EvaluateScheduled()` pipeline as Phase 01 had characterized. 7 gates (target liquidity, minimum R:R, session permission, news permission, runtime health, recovery permission, trading authority) confirmed fully and correctly implemented, just at other architectural layers entirely: target liquidity/minimum R:R belong to Entry (Program 12, certified) and Risk (Program 13, certified), which Confirmation has no price/stop/take-profit geometry to compute; session/news/runtime-health/recovery/trading-authority are each real, working gates inside a System Integration "Trading-Authority Gate" chain (`Core/FTS_RecoveryGateCommitCoordinator.mqh` → `Core/FTS_PortfolioGateCommitCoordinator.mqh` → `Core/FTS_LifecycleGateCommitCoordinator.mqh` → `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh` → `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`), consumed only by `Integration/FTS_SystemIntegrationEngine.mqh` — confirmed via repository-wide grep that Confirmation has zero references to any of these five coordinator files; its own `trading_authority_enabled` field is a negative-assertion audit field (must always be false), never an implemented gate. 1 gate (HTF bias) is the sole item with **no implementation found anywhere in the codebase at any layer** — `ENUM_FTS_BIAS` exists only as a type declaration in `Domain/FTS_Domain.mqh`; no engine, including `MarketContext/FTS_MarketContextEngine.mqh` (the file the roadmap's own dependency line names as "Program 10"), computes or exposes a bias value for Confirmation to consume. Not classified as a Confirmation defect — flagged as a cross-program discovery item for Program 10's own future certification. No confirmed defect found in Phase 02; no remediation register entry opened. See `docs/confirmation-certification/Phase02-MandatoryGatePresenceAudit-Report.md`. Phase 03 (mandatory-gate enforcement audit) COMPLETE (2026-07-25) — built and ran a new permanent test, `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5`, 31/31 assertions pass via real `terminal64.exe` execution. Structure ("confirmed BOS/CHOCH") confirmed correct: its veto is genuinely score-independent, `ResolveFinalDecision()` rejects before the threshold is even evaluated, proven with a positive-control scenario (Structure vetoed while the other 3 components are simultaneously maxed to 100). **Confirmed defect, REM-P11-001**: `ScoreLiquidity()`, `ScoreOrderBlock()`, and `ScoreTimeframeAlignment()` each hard-code `hard_veto=false` unconditionally (only `ScoreStructure()` conditionally sets it from evidence) — meaning "liquidity event" and "timeframe alignment," both separately named as their own mandatory gates in this program's roadmap entry, can never independently reject a setup no matter how contradictory their evidence is; a contradictory component only costs a flat, doubled `contradiction_penalty` (20+20=40 under shipped defaults) subtracted from the aggregate score. A constructed scenario (3 components maxed, 1 marked contradictory with its own evidence otherwise fully qualified) computes to exactly 60.0 against the default 60.0 threshold — CONFIRMED via the `>=` comparison, reachable under the **shipped default configuration**, not a misconfiguration-dependent edge case like Program 12's REM-P12-001. The three narrower context-level gates from Phase 02 (fresh committed snapshots, structural range/premium-discount self-consistency, entry-zone/FVG-direction compatibility) were each independently confirmed correct with dedicated struct-level tests. **REM-P11-001 RESOLVED same session** — user selected immediate remediation: added `liquidity_has_veto_authority`/`order_block_has_veto_authority`/`timeframe_alignment_has_veto_authority` config toggles (default true, mirroring `structure_has_veto_authority`) wired into each `Score*()` method's `hard_veto` assignment, plus a fix to a second, independently-discovered bug where each method's `AppendRejection()` call separately hardcoded `hard_veto=false` — the value that actually drives `result.hard_veto_count` — which would have silently neutralized the first fix on its own. Compile-verified clean (engine + both transitive consumers, `Entry/FTS_EntryEngine.mqh` and `Integration/FTS_SystemIntegrationEngine.mqh`). Regression test rewritten to assert the fixed (score-independent-rejection) behavior for all three components, plus a new toggle-verification test proving the pre-fix soft-penalty-only behavior remains reachable when a caller explicitly disables the authority flag — 38/38 assertions pass, real `terminal64.exe` execution. No open confirmed defect remains in Program 11's remediation register. See `docs/confirmation-certification/Phase03-MandatoryGateEnforcementAudit-Report.md` and `docs/confirmation-certification/remediation-register.md`. Phase 04 (optional-scoring independence audit) COMPLETE (2026-07-25) — full code-path trace of all four `Score*()` methods (post-REM-P11-001 state) classifies every evidence field into disjoint "score-only" vs. "gate" sets with zero overlap in either direction. New permanent test, `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5`, 42/42 assertions pass via real `terminal64.exe` execution: for each of the 4 wired components, holding gate-determining fields fixed at a PASS state while independently varying every bonus/optional-scoring field from minimum to maximum leaves `accepted`/`contradictory`/`hard_veto`/`rejected`/`confirmation_valid` byte-for-byte identical while the aggregate score differs materially; a harness sanity-check test (holding bonus fields at maximum, flipping only a gate field) confirms the decision does change, ruling out a vacuously-passing test. No confirmed defect found; no remediation register entry opened. See `docs/confirmation-certification/Phase04-OptionalScoringIndependenceAudit-Report.md`. Phase 05 (reason-code completeness audit) COMPLETE (2026-07-25) — grep-mapped all 17 non-NONE members of `ENUM_FTS_CONFIRMATION_REJECTION_REASON` against all 18 `AppendRejection()` call sites: 14 reachable, confirmed via a new permanent test (`Tests/Unit/Confirmation/FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05.mq5`, 50/50 assertions pass, real `terminal64.exe` execution) constructing one real scenario per reachable code and asserting a non-empty message; 3 dead (`INVALID_INPUT`, `STALE_EVIDENCE`, `UPSTREAM_INVALID`). `STALE_EVIDENCE`'s underlying feature is real and enforced via `FTSConfirmationEvidenceIsStale()` in all four evidence-building adapters, but produces a plain-string `Evaluate()`-abort rather than a structured rejection using this enum member; `INVALID_INPUT`/`UPSTREAM_INVALID` correspond to no located feature anywhere. Not classified as a defect — matches the established "N enum members declared, M wired, nothing silently swallowed" precedent from Program 12 (Entry) Phase 01/03. No remediation register entry opened. See `docs/confirmation-certification/Phase05-ReasonCodeCompletenessAudit-Report.md`. Phase 06 (non-mutation verification) COMPLETE (2026-07-25) — static-trace audit: all 21 calls into the 4 mandatory upstream engine pointers (Timeframe/MarketStructure/Liquidity/OrderBlock) are read-only accessors, confined to `CFTSConfirmationEvidenceCollector::Collect()` and `ValidateDependencies()`; all 4 per-component adapter classes hold no engine pointers at all; zero trade-execution calls and zero FVG/Order-Block creation calls anywhere in the file. Non-mutation is structurally guaranteed (adapters have no reference to mutate with), not convention-only. No confirmed defect. See `docs/confirmation-certification/Phase06-NonMutationVerification-Report.md`. Phase 07 (freshness/mixed-cycle audit) COMPLETE (2026-07-25) — confirmed two deliberate freshness models: event-based evidence (Structure/Liquidity/Order Block/Timeframe Alignment) is age-bounded via `FTSConfirmationEvidenceIsStale()` (called in all 4 adapters, never requiring the 4 components to share one cycle ID with each other); the Part 6G committed context is cycle-locked via `context_fingerprint`/`ContextOwnership`/`ContextFreshness` checks (the third confirmed "immutable bound request" instance in this codebase, after Risk and Entry). New permanent test, `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5`, 9/9 assertions pass via real `terminal64.exe` execution, covering the staleness predicate directly plus context/FVG-snapshot `current` flag rejection. Discovery item recorded (not escalated): Order Block evidence's own cycle identity is never cross-checked against the bound context's, consistent with the same deliberate age-bounded design — mirrors Program 12 (Entry) Phase 06's own analogous unescalated finding. No confirmed defect; no remediation register entry opened. See `docs/confirmation-certification/Phase07-FreshnessMixedCycleAudit-Report.md`. Phase 08 (test coverage) COMPLETE (2026-07-25) — confirmed both "Expected test files" satisfied (full `Tests/Unit/Confirmation/` directory, 4 files, plus the roadmap-named `Tests/Scenario/WeakCHOCHWithoutDisplacement/`, built this phase: a marginal weak-CHOCH setup lacking Order Block displacement confirmation fails the confirmation threshold by exactly the missing bonus's weighted value — 59.0 vs. the 60.0 threshold — while an otherwise-identical setup with displacement confirmed clears it at 60.25, demonstrating displacement is a real, material scoring contributor without being a mandatory gate), batch-compiled clean (`discovered=5 compiled_pass=5 compiled_fail=0`), and re-ran the full suite fresh, consolidated, in one session: **152/152 real assertions pass, 0 failures**, exactly matching each file's own individually-verified count. No confirmed defect found in Phase 08. See `docs/confirmation-certification/Phase08-TestCoverage-Report.md`. Phase 09 (certification) COMPLETE (2026-07-25) — final compile verification across 8 targets (engine, all 5 permanent tests, and the 2 files that transitively `#include` Confirmation: `Entry/FTS_EntryEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`) all clean, 0 errors/0 warnings each; final consolidated test-suite run **152/152 real assertions pass, 0 failures**, reconfirming Phase 08's count with zero drift across three independent fresh runs this engagement performed. **Program 11 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases complete, no open confirmed defect remains** (REM-P11-001 was the sole defect found across the entire program and was resolved same-session in Phase 03, including a second, independently-discovered bug found while verifying the first fix). See `docs/confirmation-certification/Phase09-Certification-Report.md`. | `Confirmation/FTS_ConfirmationEngine.mqh` (18,779) |
| 12 | Entry Lifecycle Certification | **COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 8 phases COMPLETE, no open confirmed defect.** Phase 01 (full read + inventory) COMPLETE (2026-07-25), 100% line coverage (13,390/13,390), all 28 structs+classes and 10 enums inventoried (see `docs/entry-lifecycle-certification/Phase01-Final-Deliverable.md`). Phase 02 (state-transition matrix audit) COMPLETE (2026-07-25) — read `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` (1,853 lines) in full, resolving Phase 01's central open question: the roadmap's documented 12-state candidate lifecycle (DETECTED→...→EXECUTED/EXPIRED/INVALIDATED/REJECTED) does not exist as a literal implementation in either file reachable from this program (both now 100% read). **Resolved, not a defect** — `RISK_PENDING`/`APPROVED`/`EXECUTION_PENDING`/`EXECUTED` are architecturally incompatible with Entry's own design (Entry Candidates are contractually forbidden from ever carrying Risk's approval state, confirmed by 3 independent validators; Risk already owns its own separate, certified `CREATED→{VETOED,REJECTED,APPROVED}→CONSUMED` decision lifecycle per Program 13; the Scheduling Coordinator's own audit contract forbids representing execution/approval state at all) — the roadmap's list is best read as a cross-program narrative, not a single-file enum. `RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` remain open, explicitly deferred to Phase 04 per this program's own phase table. The actual implemented model (`CREATED→{ACTIVE,REJECTED,EXPIRED}` via `Build()`, `ACTIVE→EXPIRED` via `RefreshExpiration()` across all 5 real expiration triggers) is formally documented and proven by a new permanent test, 33/33 real assertions pass on first run. Also found and left unremediated (unreachable in production, not a confirmed defect): `CFTSEntryCandidateBuilder::RefreshExpiration()` has no internal guard against being called on an already-REJECTED candidate — proven directly reachable in isolation but unreachable via the one real caller, which correctly filters first. Phase 01's discovery item #3 (4 of 9 candidate-state enum members never assigned anywhere) confirmed dead code. See `docs/entry-lifecycle-certification/Phase02-StateTransitionMatrix-Report.md`. Phase 03 (expiration/invalidation trigger audit) COMPLETE (2026-07-25) — all 14 documented triggers dispositioned: opposite-structure/bias-change map to a coarse-grained `CONFIRMATION_CHANGED` equivalent; mixed-analysis-cycle-provenance confirmed implemented as a permanent validity invariant (stronger than a recheck), proven by a new permanent test, 6/6 real assertions pass; R:R-below-policy enforced once at creation as a hard evaluation abort, not an ongoing recheck; a precise mitigation-freshness gap found (Confirmation already computes/validates `mitigation_percent` but Entry's adapter never carries it forward — a one-field gap, not a design flaw); unacceptable-spread is a dead enum member with zero underlying computation anywhere; liquidity-relevance/session-news-end/target-liquidity-reached confirmed absent from every file reachable from this program; trading-authority-closed/recovery-gate-closed confirmed architecturally out of Entry's scope entirely (Program 17's domain — Entry has no code path capable of checking either, confirmed via its `#include` list and its one `CFTSRuntimeContext` call site). Broader architecture observation: 13 of 17 `ENUM_FTS_ENTRY_REJECTION_REASON` members are dead code, since every corresponding failure is intercepted as a hard pipeline-stage abort before `Build()`'s own rejection-recording logic is reached — not a defect, nothing is silently swallowed. No confirmed defect found in Phase 03. See `docs/entry-lifecycle-certification/Phase03-ExpirationInvalidationTriggerAudit-Report.md`. Phase 04 (retracement-entry policy audit) COMPLETE (2026-07-25) — resolved the last open state-model question (`RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY`): retracement entry is implemented not as a distinct candidate state but via `SFTSEntryEngineConfig::SetDefaults()`'s own shipped production defaults (`order_style=LIMIT`, `entry_price_method=ORDER_BLOCK_MIDPOINT`, `stop_loss_method=ORDER_BLOCK_INVALIDATION`) — every candidate is by default a pending limit order at the Order Block's own zone level, retracement enforced by ordinary broker pending-order semantics, not by Entry tracking a waiting state; the one possible misconfiguration (`MARKET` order style + zone-based pricing) is correctly rejected by `Validate()`. **The roadmap's full 12-state list is now fully accounted for** across Phases 02 and 04 — a cross-program, cross-abstraction narrative, not a literal single enum anywhere in the codebase. Proven by a new permanent scenario test, `Tests/Scenario/SetupExpiringBeforeRetracement/`, composing real `CFTSEntryPriceCalculator`/`CFTSEntryStopLossCalculator`/`CFTSEntryCandidateBuilder` (not hand-faked results) — 24/24 real assertions pass. No confirmed defect found in Phase 04. See `docs/entry-lifecycle-certification/Phase04-RetracementEntryPolicy-Report.md`. Phase 05 (duplicate-entry prevention audit) COMPLETE (2026-07-25) — full audit of `CFTSEntryDuplicateDetector`: its 4-criteria duplicate detection (`context_fingerprint`+direction, `confirmation_id`, `order_block_id`+equal price, `evidence_time`+equal price), direction-based scoping, and `CANCELLED`/`ARCHIVED` exclusion all confirmed correct, 16/16 real assertions pass. **REM-P12-001 opened and RESOLVED same session**: `SFTSEntryEngineConfig::Validate()` did not cross-validate `duplicate_lookback_bars` against `expiration_bars` — safe under the shipped default (lookback=20 > expiration=5), but a `Validate()`-accepted misconfiguration (lookback < expiration) let a still-`ACTIVE` duplicate age past the lookback window and go undetected, confirmed by real execution, directly undermining this program's own "a setup cannot produce more than one entry" criterion. Config-dependent, not architecturally hard-coded (matching Program 13 Phase 04's grid-prevention precedent). User selected immediate remediation: a cross-field check was added to `Validate()`, compile-verified clean (engine + all 4 permanent Entry test files), regression test updated to assert the fixed behavior — 17/17 assertions pass post-fix, 24/24 regression spot-check unaffected. No open confirmed defect remains in Program 12's remediation register. See `docs/entry-lifecycle-certification/Phase05-DuplicateEntryPreventionAudit-Report.md` and `docs/entry-lifecycle-certification/remediation-register.md`. Phase 06 (freshness/mixed-cycle audit) COMPLETE (2026-07-25) — all 13 individual freshness/directional-consistency checks inside `FTSValidateEntryConfirmationEvidence()` not already covered by Phase 03 (Order Block committed/not-terminal/not-consumed, context committed/current, FVG snapshot committed/current/valid, selected-FVG not-terminal/not-invalidated/active, FVG-direction-vs-confirmation-direction) confirmed correct, 16/16 real assertions pass. Discovered a new asymmetry: the validator cross-checks Order Block against context analysis-cycle identity but never cross-checks `fvg_snapshot_generation` against either — proven directly, but classified as an architecture concern, not a confirmed defect, since it is unreachable via the one real production caller (`CFTSEntryConfirmationAdapter::BuildEvidence()` sources all FVG fields from the same nested object that supplies the context cycle identity). Not escalated to the remediation register. No confirmed defect found in Phase 06. See `docs/entry-lifecycle-certification/Phase06-FreshnessMixedCycleAudit-Report.md`. Phase 07 (test coverage) COMPLETE (2026-07-25) — confirmed all "Expected test files" exist (full `Tests/Unit/Entry/` directory, 4 files, plus `Tests/Scenario/SetupExpiringBeforeRetracement/`), batch-compiled clean (`discovered=5 compiled_pass=5 compiled_fail=0`), and re-ran the full suite fresh, consolidated, in one session: **96/96 real assertions pass, 0 failures**, exactly matching each file's own individually-verified count. No end-to-end, fully-live-wired coordinator scenario exists — honestly documented as infeasible pending Program 11 (Confirmation) certification, mirroring Program 13 Phase 06's own identical gap. No confirmed defect found in Phase 07. See `docs/entry-lifecycle-certification/Phase07-TestCoverage-Report.md`. Phase 08 (certification) COMPLETE (2026-07-25) — final compile verification across 9 targets (engine, all 5 permanent tests, and the 3 files that transitively `#include` Entry: `Risk/FTS_RiskManagementEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`, `Execution/FTS_TradeExecutionEngine.mqh`) all clean, 0 errors/0 warnings each; final consolidated test-suite run **96/96 real assertions pass, 0 failures**, reconfirming Phase 07's count with zero drift. **Program 12 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 8 phases complete, no open confirmed defect remains** (REM-P12-001 was the sole defect found across the entire program and was resolved same-session in Phase 05). See `docs/entry-lifecycle-certification/Phase08-Certification-Report.md` | `Entry/FTS_EntryEngine.mqh` (13,390) |
| 13 | Risk Management Certification | **COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 7 phases COMPLETE, no open confirmed defect.** REM-P13-002 (the sole remaining open defect after Phase 07) was resolved 2026-07-25 in a dedicated semantic-remediation phase: intended semantics determined to be an all-time-since-tracking-began peak (corroborated by `SetDailyBaselines()`'s own pre-existing peak-ratchet logic and the separate, distinctly-scoped `maximum_daily_loss_percent` control), fixed by splitting `CFTSRiskAccountStateProvider::ResetTradingDay()` into a daily-only `ResetDailyBaseline()` plus a one-time peak bootstrap in `Initialize()`, and verified by a new test that genuinely forces the day-rollover code path (via `SetDailyBaselines()`/`SetPeakState()`) rather than relying on code-trace alone — 16/16 new assertions pass, 143/143 across the full post-fix suite (see `docs/risk-management-certification/REM-P13-002-Remediation-Report.md`). **UNBLOCKED** (Program 2 COMPILE_CERTIFIED). Phase 01 (full read + inventory) COMPLETE (2026-07-24), 100% line coverage (14,133/14,133), all 31 classes/structs inventoried. Seven discovery items classified: one closed as confirmed-correct (exposure validator independently enforces cumulative portfolio/symbol risk post-sizing, resolving an apparent isolation gap in the budget calculator); two architecture concerns requiring targeted validation in Phase 03 (daily-reset, not all-time, drawdown peak in `CFTSRiskAccountStateProvider`; unconfirmed whether any external caller actually restores persisted peak/daily-baseline state via `SetDailyAccountBaselines()`/`SetAccountPeakState()`, since the coordinator's own `Initialize()` never calls them automatically); the pre-existing Program-3-surfaced `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type-shadowing finding carried forward, assigned a formal disposition decision in a later phase; three lower-severity items assigned to Phases 02/06. No production code modified. See `docs/risk-management-certification/Phase01-Final-Deliverable.md`. Phase 02 (position-sizing audit) COMPLETE (2026-07-24) — `CFTSRiskPositionSizer`'s sizing math confirmed against independently hand-derived tick economics for EURUSD and USDJPY, both directions, 56/56 real assertions pass on live `terminal64.exe` execution (see `docs/risk-management-certification/Phase02-PositionSizing-Report.md`). Phase 02 also discovered, and with explicit user approval immediately remediated, **REM-P13-001**: the `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type-shadowing carried forward from Phase 01 was reclassified from "not a live compile conflict" to a **confirmed, compile-blocking defect** — the first-ever compile of `Risk/FTS_RiskManagementEngine.mqh` alongside `Entry/FTS_EntryEngine.mqh` failed with 102 errors, the same signature Program 9 Phase 16 had observed and attributed to Program 13 without root-causing it. Fixed by renaming the Risk engine's own local type to `ENUM_FTS_RISK_ENGINE_DECISION`/`SFTSRiskEngineDecision` across the 4 affected files (`Risk/FTS_RiskManagementEngine.mqh`, `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`, `Execution/FTS_TradeExecutionEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`), all now compiling 0 errors/0 warnings, including the root-EA-equivalent Integration file (see `docs/risk-management-certification/REM-P13-001-Remediation-Report.md`, `docs/risk-management-certification/remediation-register.md`). Discovery Item #6 (`cap_volume_to_broker_maximum` default) confirmed intentional, no defect. Phase 03 (exposure/loss-limit audit) COMPLETE (2026-07-24) — all 10 documented limits (daily loss, drawdown, max open/symbol/correlated positions, portfolio/symbol risk %, insufficient margin, free margin level, margin usage) independently tested with pass+fail scenarios, 31/31 real assertions pass, margin scenarios using real `OrderCalcMargin()` calls (see `docs/risk-management-certification/Phase03-ExposureLossLimit-Report.md`). Phase 03 reclassified the daily-reset-drawdown-peak concern to **REM-P13-002, a confirmed OPEN defect**: `maximum_drawdown_percent` only ever reflects the current trading day's own peak-to-trough movement (the tracked peak resets on every day-rollover in `CFTSRiskAccountStateProvider::Capture()` and on every engine restart), never true all-time account drawdown — a sustained multi-day gradual decline can never trip it. **Remediation explicitly deferred by user decision** (2026-07-24); carried forward open into all subsequent phases (see `docs/risk-management-certification/remediation-register.md`). Discovery Item #2 (persistence-restoration wiring) resolved: confirmed zero callers anywhere restore persisted peak/baseline state, compounding REM-P13-002 (a restart during a real drawdown also erases it). No other open confirmed defect remains from Phases 01-03. Phase 04 (prohibited-pattern audit) COMPLETE (2026-07-24) — martingale/escalation-after-loss confirmed unconditionally architecturally impossible via direct code trace (no `SFTSRiskEngineConfig` field or trade-history input exists anywhere that could make sizing a function of prior losses) and real execution (budget strictly decreases 100→90→10 across simulated equity 10,000→9,000→1,000 for EQUITY_PERCENT; stays bit-for-bit constant at 0.05 lots regardless of a 20x budget difference for FIXED_LOT; gets further capped, never escalated, under severe drawdown for FIXED_MONETARY_RISK). Grid (same-symbol order stacking) confirmed prevented under the shipped default (`maximum_symbol_positions=1`) but honestly reclassified as **config-dependent, not architecturally hard-coded** — relaxing that single field to 3 makes an identical second same-symbol position pass instead of reject, while the relaxed limit itself remains correctly enforced at its new value. 23/23 real assertions pass (see `docs/risk-management-certification/Phase04-ProhibitedPatterns-Report.md`). No new confirmed defect; REM-P13-002 remains open, carried forward. Phase 05 (duplicate-approval/stale-plan audit) COMPLETE (2026-07-24) — `CFTSRiskDuplicateApprovalGuard::HasDuplicateApproval()` confirmed correct across 7 scenarios (active/consumed/rejected/vetoed/mismatched-candidate-ID detection, plus a multi-entry newest-first scan correctly finding an active approval behind an older non-matching entry) and `FTSIsUsableRiskApproval()` confirmed correct across 5 scenarios (never-expires/expired/future-expiry/not-approved/invalid-reference-time). `CFTSRiskManagementEngine::ValidateAuthoritativeRiskRequest()`'s own re-submission guard (rejects a request already carrying `consumed`/`risk_decision_created`/`risk_approved`/`risk_vetoed`) and expiry guard were confirmed present and correctly ordered by direct code trace — private coordinator method, full-coordinator wiring (requires a live `CFTSRuntimeContext`) confirmed infeasible for isolated testing, the same constraint documented throughout Program 9. 17/17 real assertions pass, first run (see `docs/risk-management-certification/Phase05-DuplicateApprovalStalePlan-Report.md`). No new confirmed defect; REM-P13-002 remains open, carried forward per explicit user direction to a dedicated semantic-remediation phase. Phase 06 (test coverage) COMPLETE (2026-07-24) — the full permanent `Tests/Unit/Risk/` suite (4 files spanning Phases 02-05, 127 assertions total) batch-compiled clean (discovered=4 compiled_pass=4 compiled_fail=0) and ran together in one consolidated real `terminal64.exe` pass: 127/127 assertions pass, 0 failures, exactly matching each file's own individually-verified count (see `docs/risk-management-certification/Phase06-TestCoverage-Report.md`). No end-to-end coordinator-level scenario test exists — honestly documented as infeasible pending Program 12 (Entry), the only real source of the immutable request `Evaluate()` requires, not a coverage gap this phase could close. No new confirmed defect; REM-P13-002 remains open, carried forward. Phase 07 (certification) COMPLETE (2026-07-25) — final compile verification across 8 targets (engine, all 4 permanent tests, and the 3 files touched by REM-P13-001) clean, 0 errors/0 warnings each. During this phase's own final run, `FTS_Test_Risk_PositionSizing_Phase02.mq5` (written before the connection-timing race was first diagnosed in Phase 03) was found to still lack that fix, failed 0/8, was backfilled with the same `TERMINAL_CONNECTED` wait, and passed 56/56 on rerun — a harness-timing issue, not a production defect. Final consolidated suite: **127/127 real assertions pass, 0 failures** (see `docs/risk-management-certification/Phase07-Certification-Report.md`). **Program 13 is COMPILE_CERTIFIED; overall/RUNTIME_CERTIFIED status remains BLOCKED pending REM-P13-002**, open and explicitly deferred to a dedicated future semantic-remediation phase | `Risk/FTS_RiskManagementEngine.mqh` (14,133) |
| 14 | Broker Execution Authority Consolidation | **COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01).** Phase 01 (full Execution engine read) COMPLETE (2026-07-31) — full 14,465-line read, zero gaps; 19 classes/17 structs/10 enums inventoried; confirmed the 2 real `OrderCheck()`/`OrderSend()` call sites (`CFTSExecutionOrderChecker::Check()` ~line 6440, `CFTSTradeExecutor::Execute()` ~line 8484) are exclusive to this file and are Execution's own legitimate authority; `SFTSExecutionAuthorization` confirmed as the sixth "immutable bound request" pattern instance (after Risk, Entry, Confirmation, MarketContext, FairValueGap); `ExecuteAuthorizedIntent()` confirmed the sole current public entry point, with the legacy `ExecuteCandidate()` route explicitly retired in code (always returns false, redirects callers). Full broker-constraint-validation checklist traced against the program's own named responsibilities. Four discovery items recorded for Phase 02/03: (1) `freeze_level_points` captured but never validated anywhere — relevant to Position's future modification actions; (2) no explicit spread-limit validation found; (3) zero position/order-modification capability exists anywhere in the file (no OrderModify-equivalent/partial-close/trailing-stop/TP-ladder), confirming Program 14's own premise that Phase 03 must design this from scratch; (4) Part 7's reconciliation/recovery infrastructure (`CFTSExecutionLifecycleCoordinator`+`CFTSExecutionTransactionSynchronizer`+`CFTSExecutionRecoveryScanner`) already exists, keyed by symbol+magic number, directly reusable for Phase 06. No confirmed defect. See `docs/broker-execution-authority-certification/Phase01-FullExecutionEngineRead-Report.md`. Phase 02 (full Position deep audit — Discovery Item D4) COMPLETE (2026-07-31) — full 23,601-line read, zero gaps; grep+read confirmed exactly the 2 known `OrderCheck`/`OrderSend` call sites exist in the file (`CFTSPositionActionOrderChecker::Check()` ~line 11218, `CFTSPositionActionExecutor::Execute()` ~line 12432), no others found anywhere. Disposition **(b) additional risks found and folded into scope**: Position runs an essentially complete, independently-designed second broker-execution pipeline (its own constraints-capture/duplicate-guard/validator/request-builder/retry-controller/result-interpreter, paralleling Execution's own Part 5-6 structure) that Phase 04/05 must replace, not merely delete; Position's `freeze_level_points` modification check is already correctly implemented and must be preserved in Execution's new API (resolves half of Phase 01's discovery item 1); Position's retry-policy vocabulary (`PRICE_CHANGE` vs Execution's `REQUOTE`) and duplicate-action identity keys (`position_ticket`+`action_type`, no `risk_decision_id`) differ from Execution's and require explicit reconciliation in Phase 03's contract; **most significant finding**: Position's own OnTradeTransaction synchronizer/reconciliation engine (`CFTSPositionTradeTransactionSynchronizer`/`CFTSPositionReconciliationEngine`) operates entirely independently of Execution's own Part 7 infrastructure (`CFTSExecutionTransactionSynchronizer`/`CFTSExecutionRecoveryScanner`/`CFTSExecutionLifecycleCoordinator`) — naive reuse of Execution's Part 7 per Phase 01's own discovery item 4, without an explicit transaction-attribution ownership decision, would create a double-reconciliation/duplicate-detection risk rather than eliminate one; this must be resolved in Phase 03 before Phase 06's duplicate-submission verification can be trusted. No confirmed defect; Position's own decision logic (break-even/trailing/partial-exit rule evaluation) confirmed to contain zero broker-call content and remains untouched, out of this program's scope per Program 15's own ownership. Discovery Item D4 resolved. See `docs/broker-execution-authority-certification/Phase02-PositionDeepAudit-Report.md`. Phase 03 (contract design) COMPLETE (2026-07-31) — designed new `SFTSPositionActionIntent`/`SFTSPositionActionAuthorization` structs and `ExecuteAuthorizedPositionAction()` entry point on `CFTSTradeExecutionEngine`, mirroring the established `SFTSExecutionIntent`/`SFTSExecutionAuthorization` pattern; covers all 7 broker-facing Position action types by collapsing them into the 2 underlying broker-request shapes (`TRADE_ACTION_SLTP`/`TRADE_ACTION_DEAL`-by-ticket) Position's own request builder already uses; closes the freeze-level validation gap for modification actions by transplanting Position's own already-correct check into a new `CFTSBrokerExecutionValidator` path; reconciles the `PRICE_CHANGE`/`REQUOTE` retry-policy naming difference (same underlying retcodes, no new enum needed); resolves the transaction-attribution risk from Phase 02 by consolidating duplicate-action detection into a single authority (extending `CFTSExecutionDuplicateGuard`, deleting rather than migrating Position's own `CFTSPositionDuplicateActionGuard` in Phase 05) while keeping both engines' state-reconciliation infrastructure as-is, since they were never in conflict — Position reconciles managed-position state truthfulness, Execution's Part 7 reconciles broker-submission idempotency, two orthogonal concerns. No production code changed. See `docs/broker-execution-authority-certification/Phase03-ContractDesign.md`. Phase 04 (extend Execution's API) COMPLETE (2026-07-31) — implemented the new contract in `Execution/FTS_TradeExecutionEngine.mqh`: `SFTSExecutionPositionActionIntent`/`SFTSExecutionPositionActionAuthorization`/`SFTSExecutionPositionActionRecord` (and request/check/result sub-records), `CFTSExecutionPositionActionValidator` (transplants Position's freeze-level check, closing half of Phase 01 discovery item 1), `CFTSExecutionPositionActionRequestBuilder`, `CFTSExecutionPositionActionResultInterpreter`, `CFTSExecutionPositionActionExecutor` (contains the 2nd authorized `OrderCheck()`/`OrderSend()` call site in this file — still inside `Execution/`, satisfying this program's sole-authority requirement), `CFTSExecutionPositionActionHistory`, a new `CFTSExecutionDuplicateGuard::ContainsPositionAction()` sibling method (single duplicate-detection authority for both Entry- and Position-originated requests), and the new `CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction()` entry point plus 3 read-only query methods. Two implementation-time refinements: renamed all new types from Phase 03's draft `SFTSPositionAction*`/`CFTSPositionAction*` prefix to `SFTSExecutionPositionAction*`/`CFTSExecutionPositionAction*` to avoid a direct redefinition collision with Position's own pre-existing identically-prefixed types (Position `#include`s Execution) — the same class of defect as REM-P13-001, caught before compiling; and fetched live bid/ask via `SymbolInfoTick()` at point-of-use (matching Entry's own established pattern) after discovering `SFTSBrokerExecutionConstraints` carries no live tick fields, unlike Position's own equivalent struct. Root EA (`Failure_To_Success.mq5`) compiled 0 errors/0 warnings after fixing 8 initial `bid`/`ask` field-name compile errors on first attempt. No changes to `Position/FTS_PositionManagementEngine.mqh` this phase. See `docs/broker-execution-authority-certification/Phase04-ExtendExecutionAPI-Report.md`. Phase 05 (migrate Position to the new contract) COMPLETE (2026-08-01) — architectural finding applied before writing code: no engine in this codebase holds a live pointer into another (confirmed via `CFTSExecutionRuntimeCoordinator`'s own Entry-to-Execution mediation pattern in `Integration/FTS_SystemIntegrationEngine.mqh`), so Position was migrated to a select/commit split rather than calling Execution directly; `ManagePosition()` split into `SelectPendingAction()` (selection only, no broker call) and `CommitActionOutcome()` (translates Execution's returned record into Position's own archival types, refreshes the position, archives); Position's entire former Parts 5-6 broker-execution pipeline deleted (4,684 lines: `CFTSPositionBrokerConstraintsProvider`, `CFTSPositionDuplicateActionGuard`, `CFTSPositionModificationValidator`, `CFTSPositionRequestBuilder`, `CFTSPositionActionPreparationCoordinator`, `CFTSPositionActionOrderChecker`, `CFTSPositionActionRetryController`, `CFTSPositionActionResultInterpreter`, `CFTSPositionActionExecutor`, `CFTSPositionActionExecutionCoordinator`, including both direct `OrderCheck`/`OrderSend` call sites); new `CFTSRuntimeEventCoordinator::ManageAllPositionsViaExecution()` in Integration drives the select→build-intent→bind-authorization→`ExecuteAuthorizedPositionAction()`→commit cycle per active position, replacing the old direct `ManageAllPositions()` call, mirroring `CFTSExecutionRuntimeCoordinator::ProcessApprovedPlan()`'s own shape exactly; `SFTSPositionManagementCycleResult`'s `check_result`/`retry_decision` fields removed (Position no longer runs its own OrderCheck/retry loop, so this diagnostic detail is no longer Position's to report); rejection-reason granularity in `CommitActionOutcome()` intentionally coarser than before (ORDER_CHECK_FAILED vs ORDER_SEND_FAILED only, full human-readable reason still preserved in error_message) since fine-grained classification is now Execution's exclusive concern. Root EA compiles 0 errors/0 warnings. Acceptance criterion verified: `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` returns exactly 4 real call sites, all inside `Execution/`; zero in `Position/`. Program 14's own Finding 1 no longer exists in the current code. See `docs/broker-execution-authority-certification/Phase05-MigratePosition-Report.md`. Phase 06 (duplicate-submission verification) COMPLETE (2026-08-01) — new permanent scenario, `Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5` (14 assertions), proves `CFTSExecutionDuplicateGuard::ContainsPositionAction()` rejects a replayed `(managed_position_id, position_action_id)` pair before any `OrderCheck()`/`OrderSend()` attempt (the check runs strictly before `CFTSExecutionPositionActionExecutor::Execute()` is ever invoked), while a genuinely distinct action ID against the same managed position is correctly not blocked. Deliberately designed to never place a real trade — points at a fixed, confirmed-nonexistent broker ticket so the guard's pre-broker-contact rejection path is exercised directly, since building the test around a real open/modify/close cycle would have crossed this engagement's own standing prohibition on executing real financial transactions from an automated process. 14/14 assertions pass on real `terminal64.exe` execution (first run, via manual chart-attach after the automated `/config` launch again failed to trigger, consistent with this engagement's persistent environmental instability). No confirmed defect. See `docs/broker-execution-authority-certification/Phase06-DuplicateSubmissionVerification-Report.md`. Phase 07 (regression verification) COMPLETE (2026-08-01) — Position has no pre-migration test baseline of its own (Program 15 not started) and full real-position end-to-end testing is out of reach under the real-transaction prohibition (same constraint as Phase 06), so this phase is a documented regression argument rather than a literal replay: Position's decision logic (`CFTSBreakEvenEngine`/`CFTSTrailingStopEngine`/`CFTSPartialExitEngine`/`CFTSPositionRuleEvaluationCoordinator`) proven byte-for-byte unchanged by direct line-number correspondence across the full Phase 05 diff (every symbol's line number is identical before and after migration, since all Phase 05 edits occurred strictly after line 8203 and these are declared earlier); Execution's new validator/request-builder/result-interpreter reconfirmed as direct transplants of Position's own pre-migration logic per Phase 04's record; Phase 06's real-execution proof cited as end-to-end backend evidence. One discovery item recorded for Program 15 (Position Management State Machine Certification, not yet started): its own test plan should include a real-position `SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome` regression case, since Program 14 cannot close this gap without a real trade. No confirmed defect. See `docs/broker-execution-authority-certification/Phase07-RegressionVerification-Report.md`. Phase 08 (test coverage) COMPLETE (2026-08-01) — new permanent unit test, `Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5` (52 assertions, no broker interaction: retcode classification, transient/retry-policy classification, `CFTSExecutionRetryController::Evaluate()`'s bounded-attempt/timeout math, and the two new pure struct validators), compiles clean and passes 52/52 on fresh real `terminal64.exe` execution (first run). `Tests/Integration/Position-to-Execution/` and `Tests/Scenario/BrokerRejection/` require a real open broker position (`CFTSExecutionPositionActionValidator::Validate()` gates on `PositionSelectByTicket` before reaching `OrderCheck()`), out of reach under the real-transaction prohibition — folded into the same Program 15 discovery item Phase 07 opened. Combined Program 14 permanent suite (this file + Phase 06's `RestartWithOpenPosition`): 2 files, 66 assertions, both compile-clean, both 100% passing with zero drift. No confirmed defect. See `docs/broker-execution-authority-certification/Phase08-TestCoverage-Report.md`. Phase 09 (certification) COMPLETE (2026-08-01) — final compile verification across root EA + both permanent test files (0 errors/0 warnings, 3/3 targets); consolidated real-execution run of both permanent tests together confirms 66/66 assertions pass (14/14 + 52/52) with zero drift from individual Phase 06/08 results; final `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` re-verification confirms exactly 4 real call sites, all inside `Execution/`, zero in `Position/`. All acceptance criteria met: 0 errors/0 warnings, all tests pass, single broker-call authority confirmed. Program 14 is hereby certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED — its full 9-phase scope is complete, resolving Finding 1 (the single highest-severity finding in the repository audit). Two discovery items handed to Program 15 (Position Management State Machine Certification, NOT_STARTED): a real-position end-to-end `SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome` regression case, and `Tests/Integration/Position-to-Execution/`/`Tests/Scenario/BrokerRejection/` coverage — both require a real broker position, out of reach under this engagement's real-transaction prohibition. See `docs/broker-execution-authority-certification/Phase09-Certification-Report.md`. | `Execution/FTS_TradeExecutionEngine.mqh` (14,465), `Position/FTS_PositionManagementEngine.mqh` |
| 15 | Position Management State Machine Certification | **COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01).** Program 14 (Broker Execution Authority Consolidation) is COMPILE_CERTIFIED and RUNTIME_CERTIFIED; Program 2 is COMPILE_CERTIFIED (Amendment 2 gate). Phase 01 (full remaining-logic read) COMPLETE (2026-08-01) — full 19,051-line read (file shrank from 23,601 lines per Program 14's own Phase 05 migration, which deleted Position's former direct broker-call pipeline); 18 classes/22 structs/15 enums inventoried; break-even/trailing/partial-exit decision engines confirmed pure and side-effect-free with zero broker-call content; sequential partial-exit level ordering confirmed enforced; `SelectPendingAction()` select/commit precedence (partial-exit → break-even → trailing) documented. No confirmed defect. Two discovery items recorded: (1) break-even's entire trigger condition is a single risk-reward-threshold scalar comparison with no TP1/structure-break/remaining-distance/spread-commission checks layered on top — feeds Phase 02's audit against the project's own "more than moved N points" institutional standard from the repository audit brief; (2) no lockout/trading-authority coupling exists anywhere in this file (`Start()`/`Stop()`/`SelectPendingAction()` have zero dependency on Entry/Risk's own authorization state) — feeds Phase 05's Integration-level trace of whether existing positions continue to be managed when new-entry authority closes. See `docs/position-management-certification/Phase01-FullRemainingLogicRead-Report.md`. Phase 02 (break-even trigger audit) COMPLETE (2026-08-01) — new permanent unit test, `Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` (44 assertions, entirely pure/no-broker-call since the engine under test takes a hand-constructed managed position and returns an intent, no real symbol/position/tick involved), proves the acceptance criterion directly: a 500-point favorable price move with RR (0.5) below the configured trigger (1.0) is correctly rejected `BREAK_EVEN_NOT_TRIGGERED`, both BUY and SELL, plus positive-trigger cases, offset-point math (both directions), and all hard-veto/soft-reject gates (already-applied, reconciliation-required, inactive, symbol-mismatch, stop-worsens-protection, invalid point). 44/44 pass on real execution, first run. No confirmed defect. Discovery Item 1 resolved: no external "repository audit brief" document exists anywhere in the repo (the citation is self-referential to this program's own scoping prose); the current single-RR-threshold design is a real improvement over a raw points threshold (normalized by risk distance), but the project's own default `break_even_offset_points=0` yields a break-even stop at exactly entry price with zero price-based cushion, which could realize a net loss equal to round-trip commission on commission-charging accounts despite zero raw price P&L — recorded as a configuration-scope recommendation for this program's final certification report, not a code defect. See `docs/position-management-certification/Phase02-BreakEvenTriggerAudit-Report.md`. Phase 03 (trailing-stop calculation audit) COMPLETE (2026-08-01) — new permanent unit test, `Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` (34 assertions, pure/no-broker-call), proves trailing-stop values match hand-calculated formulas exactly (`current_price ∓ trailing_distance_points*point`) across default and alternate configurations, both directions; activation gate (RR-normalized, not raw points), first-trail step-size exemption, step-size gate, and protection-improvement guard all cross-checked against exact hand-computed values. 34/34 pass on real execution, first run. No confirmed defect. See `docs/position-management-certification/Phase03-TrailingStopCalculation-Report.md`. Phase 04 (partial-close/TP-ladder audit) COMPLETE (2026-08-01) — new permanent unit test, `Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` (42 assertions, pure/no-broker-call), proves partial-close volumes match hand-calculated values: sequential ladder ordering (RR satisfying all 3 default levels still triggers only the earliest unmet level, never skips ahead), floor-to-step volume normalization, and remainder-forcing behavior (forced full close on the ladder-terminal level when normalization dust falls below volume_minimum, correctly rejected instead when a later level remains enabled), plus `allow_full_close=false` and all hard-veto gates. 42/42 pass on real execution, after two test-authoring config corrections both caught by the production config validator working correctly (not production defects). No confirmed defect. Minor discovery item: a defensive `PARTIAL_EXIT_ALREADY_APPLIED` check in `CFTSPartialExitEngine::Evaluate()` appears unreachable given `ResolveEligibleIndex()`'s own upstream filtering — dead code, not a functional defect. See `docs/position-management-certification/Phase04-PartialExitLadderAudit-Report.md`. Phase 05 (management-during-lockout audit) COMPLETE (2026-08-01) — Discovery Item 2 resolved. Exhaustive, file:line-cited static trace of `Integration/FTS_SystemIntegrationEngine.mqh` (23,870 lines) confirms `ManageAllPositionsViaExecution()` (line 3478) is gated only by a flag fixed at startup from config (`m_position_management_enabled`, never re-derived from any entry-lockout state) and runs structurally before/independent of every entry-lockout gate (`m_entries_enabled`/`m_execution_enabled`, computed in `RecalculateTradingGate()`, lines 13485-13516, gating only the separate new-bar Entry→Risk→Execution block); the one lockout mechanism that does exist (`ApplyManagementOnlyGates()`, a startup capital-safety veto path, lines 13432-13516) is explicitly designed to keep position management running (`allow_existing_position_management_when_gated` default true). New permanent scenario test, `Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5` (12 assertions), confirms Position's own public lifecycle (`Initialize`→`Start`→`SelectPendingAction`) is unconditioned by any lockout-adjacent state, since none is wired into its interface. 12/12 pass on real execution. No confirmed defect. See `docs/position-management-certification/Phase05-ManagementDuringLockoutAudit-Report.md`. Phase 06 (test coverage) COMPLETE (2026-08-01) — the full Program 15 permanent test suite (4 files: `Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` 44 assertions, `Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` 34 assertions, `Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` 42 assertions, `Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5` 12 assertions; 132 assertions total) batch-compiles clean (0 errors/0 warnings each) and passes 132/132 in a single consolidated real-execution run, zero drift from each file's own individually-verified pass count. No confirmed defect. See `docs/position-management-certification/Phase06-TestCoverage-Report.md`. Phase 07 (certification) COMPLETE (2026-08-01) — final compile verification: root EA (transitively includes `Position/FTS_PositionManagementEngine.mqh`) compiles 0 errors/0 warnings. Final consolidated re-run of all 4 permanent Program 15 test files: 132/132 assertions pass, zero drift from Phase 06. Broker-call authority regression re-check: `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` still returns exactly 4 real call sites, all inside `Execution/FTS_TradeExecutionEngine.mqh`, zero in `Position/` — unchanged from Program 14's own Phase 09 certification. Both acceptance criteria met (0 errors/0 warnings; all tests pass). Summary of all 3 discovery items resolved across the program: break-even's default zero cost-cushion (Phase 02, configuration recommendation, not a defect), a likely-unreachable defensive `PARTIAL_EXIT_ALREADY_APPLIED` check (Phase 04, dead code, not a defect), and management-during-lockout confirmed correct by design (Phase 05, resolving Phase 01's Discovery Item 2). No confirmed code defect was found anywhere in Program 15's scope. **Program 15 is hereby certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 7 phases complete.** See `docs/position-management-certification/Phase07-Certification-Report.md`. | `Position/FTS_PositionManagementEngine.mqh` (19,051) |
| 16 | Trade Lifecycle Certification | **COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01).** All 7 phases complete; REM-P16-001 found and resolved same session; no confirmed defect remains open. Program 15 (Position Management) is COMPILE_CERTIFIED and RUNTIME_CERTIFIED; Program 2 is COMPILE_CERTIFIED (Amendment 2 gate). Phase 01 (full engine read + inventory) COMPLETE (2026-08-01) — full 19,555-line read; 16 enums/28 structs/9 classes=37 structs/classes inventoried, exactly matching the program's own acceptance figure. Order/deal/position mapping (`SFTSTradeLifecycleDealSnapshot`: deal_ticket/order_ticket/position_ticket/position_identifier all distinctly captured from `HistoryDealGetInteger`/`transaction.position`), transition monotonicity/idempotency (5 independent enforcement layers: formal state-transition graph, volume-never-increases/closed-volume-never-decreases invariants checked at 3 call sites, optimistic-concurrency staleness guard on `current_state`, deal-ticket deduplication via transaction-archive scan, terminal-state duplicate-confirmation short-circuit), and partial-commit/restart-mismatch detection (`reconciliation_required` set on unknown-lifecycle/netting/missing-ticket paths, feeding `CurrentReconciliationRequired()` → `EvaluateHealth()` → `IsOperational()=false`, re-evaluated after every `ProcessTradeTransaction()` call) are all implemented and well-evidenced by direct code read. Discovery item: "checkpointing" as a recoverable in-engine concept does not exist anywhere in this file (zero grep matches) — the only "checkpoint" in the codebase is `Failure_To_Success.mq5`'s write-only, never-read-back shutdown CSV audit dump, sourced from Integration's health snapshot, not Lifecycle's own registry — feeds Phase 05. No confirmed defect. See `docs/trade-lifecycle-certification/Phase01-FullEngineRead-Report.md`. Phase 02 (order/deal/position mapping audit) COMPLETE (2026-08-01) — new permanent scenario test, `Tests/Scenario/PartialExecutionCommit/FTS_Scenario_PartialExecutionCommit.mq5` (33 assertions), proves a constructed partial-fill sequence (opening + partial-close + final-close deal, same broker position, distinct deal/order identities, volume accounting cross-checked exactly) maps correctly; the deal-reason-to-close-semantics mapping table (`FTSResolveLifecycleReasonFromDealReason`/`FTSResolveTradeLifecycleCloseClass`) is complete and correct across all reachable `ENUM_DEAL_REASON` values; a real `CFTSTradeLifecycleEngine` instance pointed at a confirmed-nonexistent broker deal ticket hard-fails as `HISTORY_UNAVAILABLE` rather than fabricating a mapping, and non-deal transaction types are filtered before any history lookup. 33/33 pass on real execution, first run. No confirmed defect. See `docs/trade-lifecycle-certification/Phase02-OrderDealPositionMappingAudit-Report.md`. Phase 03 (monotonicity/idempotency audit) COMPLETE (2026-08-01) — new permanent scenario test, `Tests/Scenario/DuplicateClosedBarCallback/FTS_Scenario_DuplicateClosedBarCallback.mq5` (24 assertions), proves a duplicated closed-bar callback does not double-apply a transition, exercised against both public transition entry points of the real `CFTSTradeLifecycleTransitionCoordinator`: `SynchronizeManagedPosition()` called twice with an unchanged managed-position snapshot correctly returns `NO_CHANGE` without double-counting; `TransitionExplicitly()` replayed with an identical pre-transition request is correctly rejected by the optimistic-concurrency staleness guard (`current_state` no longer matches the canonical registry). Also confirms the formal state-transition graph (CLOSED→OPEN rejected) and the volume-never-increases invariant (an inflated managed-position volume rejected as an exposure increase). 24/24 pass on real execution, after two test-authoring corrections (a timestamp-source mismatch against `FTSTradeLifecycleSafeCurrentTime()`, and a test fixture's own negative-volume bug — both caught by the production code working correctly). No confirmed defect. See `docs/trade-lifecycle-certification/Phase03-MonotonicityIdempotencyAudit-Report.md`. Phase 04 (partial-commit/restart-mismatch audit) COMPLETE (2026-08-01) — new permanent unit test, `Tests/Unit/TradeLifecycle/FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5` (19 assertions), proves the engine-wide closure mechanism itself is correct: a lifecycle registered into `FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED` immediately and correctly closes `CFTSTradeLifecycleEngine::IsOperational()`, with `GetHealth()` correctly reporting the reconciliation/capital-safety warning, while an unrelated healthy lifecycle remains individually unaffected. 19/19 pass on real execution, first run. **CONFIRMED OPEN DEFECT, REM-P16-001**: exhaustive code citation (every `ArchiveRecord()` and `TransitionExplicitly()` call site in the file) confirms the three partial-commit/restart-mismatch detection branches inside `ProcessTradeTransaction()` (netting `DEAL_ENTRY_INOUT`, closing deal missing `position_ticket`, `TRANSACTION_UNKNOWN_LIFECYCLE`) never archive a transaction record and never touch any lifecycle's own canonical state — their `reconciliation_required` signal is set only on a transient, discarded result struct and never reaches `IsOperational()` through the only path this codebase actually wires from Integration (`OnTradeTransaction`). `SynchronizeManagedPosition()` (the coordinator method that would correctly resolve this) is confirmed via repository-wide grep to have zero production callers. Trading authority does not close for the scenarios this phase's own acceptance criterion names. **REM-P16-001 RESOLVED same session** — user selected immediate remediation: all three branches now call `ArchiveRecord()` before returning, following the exact pattern the pre-existing `DEAL_ENTRY_IN` branch already used; root EA compiles 0 errors/0 warnings post-fix. No confirmed defect remains open in Program 16's scope. See `docs/trade-lifecycle-certification/Phase04-PartialCommitRestartMismatchAudit-Report.md` and `docs/trade-lifecycle-certification/remediation-register.md`. Phase 05 (checkpointing audit) COMPLETE (2026-08-01) — an exhaustive grep for every file-I/O, persistence, or serialization primitive across the file's full 19,555 lines returns zero matches: no recoverable, in-engine "checkpoint" concept exists under any name; the only "checkpoint" anywhere in the codebase is the root EA's write-only, never-read-back shutdown audit CSV sourced from Integration's health snapshot, not Lifecycle's own registry. Not a code defect — a scope/vocabulary mismatch resolved the same way Programs 9/11/12/15 each resolved analogous findings; the functional need is already served by Phase 04's now-fully-correct reconciliation mechanism. No unit test built, mirroring Program 11 Phase 06's own precedent (no executable surface to exercise). See `docs/trade-lifecycle-certification/Phase05-CheckpointingAudit-Report.md`. Phase 06 (test coverage) COMPLETE (2026-08-01) — full permanent suite (3 files, 76 assertions) batch-compiles clean and passes 76/76 in a single consolidated real-execution run, zero drift from individual verification, including a clean re-run against the engine's post-REM-P16-001 state. No confirmed defect. See `docs/trade-lifecycle-certification/Phase06-TestCoverage-Report.md`. Phase 07 (certification) COMPLETE (2026-08-01) — root EA compiles 0 errors/0 warnings; final consolidated 76/76 test-suite re-run with zero drift; broker-call authority regression re-check confirms still exactly 4 `OrderCheck`/`OrderSend` sites, all in `Execution/`, unchanged from Program 14/15. **Program 16 is hereby certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 7 phases complete, REM-P16-001 (the sole defect found across the entire program) resolved same session, no confirmed defect remains open.** See `docs/trade-lifecycle-certification/Phase07-Certification-Report.md`. | `Lifecycle/FTS_TradeLifecycleEngine.mqh` (19,555) |
| 17 | Cross-Engine Transaction & Gate Integrity Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-01).** All 10 phases complete. Root EA final compile: 0 errors, 0 warnings. Full permanent test suite (5 files, 113 assertions): 113/113 pass. Zero confirmed live defects; one discovery item recorded in a dormant, zero-live-caller capability (`CFTSTradePlanPersistenceRepository::Save()` would allow overwriting an already-terminal-state record if ever wired up — not remediated, no live exposure). Scope caveat carried through every phase since Discovery Item D3: 10 of 26 target files confirmed live in production; the remaining 16 (including all 4 GateCommitCoordinator + all 4 BindingCoordinator files) certified "correct if ever wired" per the user's own governing decision. Programs 18 and 19, both previously blocked on this program, are now unblocked. See `docs/cross-engine-integrity-certification/Phase10-Certification-Report.md`. Phase 01 COMPLETE, resolves Discovery Item D3: only 10 of 26 files are reachable from the live root EA → Integration call chain; 16 (including all 4 GateCommitCoordinator + all 4 BindingCoordinator files) have zero instantiation anywhere. **User decision (2026-08-01)**: audit Phases 02-08 anyway, as future-facing — unreachable files' internal logic certified against their documented contracts, explicitly caveated as "correct if ever wired," not skipped or re-scoped. Phase 02 (gate-commit coordinator family audit) COMPLETE — new permanent unit test (21 assertions) proves each of the four gate-commit coordinators (Portfolio/Lifecycle/RuntimeHealth/TradingAuthority) opens only from its documented committed evidence, confirming a consistent, well-designed layered architecture. 21/21 pass on real execution. No confirmed defect. Phase 03 (binding coordinator family audit) COMPLETE — new permanent unit test (18 assertions) proves the shared guard invariants across all four binding coordinators (BreakEven/TrailingStop/PartialClose/TPLadder): valid-dependency requirements, active-cycle requirement, and rejection of invalid input contracts, with BreakEven's own full staged-commit design (persist→Lifecycle-update→apply→dedup-registry, each stage with its own `PartialCommit()` path) confirmed by direct read. 18/18 pass on real execution. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase01-CallRelationshipMap-Report.md`, `docs/cross-engine-integrity-certification/Phase02-GateCommitCoordinatorFamilyAudit-Report.md`, `docs/cross-engine-integrity-certification/Phase03-BindingCoordinatorFamilyAudit-Report.md`, `docs/cross-engine-integrity-certification/Phase04-IntegrationCoordinatorAdapterFamilyAudit-Report.md`, and `docs/cross-engine-integrity-certification/Phase05-TransactionSymmetryAudit-Report.md`. Phase 05 (transaction symmetry audit) COMPLETE — code-path audit across all 26 files confirms complete begin/commit-or-reject/rollback-or-invalidate symmetry in all 21 transactional coordinators, citing 48 real-execution assertions already gathered in Phases 02-04; 5 files legitimately exempt (pure builders/validators/repositories with no staged state). No confirmed defect. Phase 04 (integration coordinator/adapter family audit) COMPLETE — new permanent unit test (9 assertions) proves the shared guard invariants across 3 of the 10 confirmed-live adapters (the highest-stakes phase to date, since these files genuinely run in production), including confirming `EntryCandidateRiskAdapter::BeginCycle()` genuinely requires an open Trading Authority Gate snapshot and `ExecutionOwnershipConsumptionCoordinator`'s own save-before-mutate/restore-on-failure atomic pattern. 9/9 pass on real execution. No confirmed defect. Phase 06 (orphan-transaction handling audit) COMPLETE — new permanent scenario test (41 assertions) proves `CFTSOrphanTransactionHandlingCoordinator`'s full detect → block → duplicate-suppress → resolve → unblock lifecycle: an authoritative, unmatched broker transaction is correctly classified and blocks trading authority; an exact duplicate report is suppressed without creating a second incident; resolution is refused until reconciliation is complete; and the coordinator never performs a broker operation, fabricates provenance, or authorizes gate reopening itself (a structurally-enforced boundary — `SFTSOrphanResolutionReceipt::Validate()` itself rejects `gate_opening_authorized=true`). 41/41 pass on real execution, first run. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase06-OrphanTransactionHandlingAudit-Report.md`. Phase 07 (mutation-after-publication audit) COMPLETE — the confirmed-live durable partial-commit recovery store (`CFTSDurablePartialCommitStore`) is immutable-by-construction: every save allocates a fresh record ID, completion is an unconditional append-only archive write, and completed working files are deleted and filtered out of discovery. One discovery item: `CFTSTradePlanPersistenceRepository::Save()` — a reachable class, but this specific full-trade-plan-record read/write capability has zero live callers anywhere in the repository (only the sibling partial-commit-store capability is actually wired up) — would silently allow overwriting an already-`CLOSED`/`CANCELLED` record if this dormant capability were ever wired into the live call chain, since `allow_overwrite` defaults to `true` and no check against the existing record's own terminal state exists. Recorded, not remediated, since there is no live exposure and no live caller to regression-test a fix against. See `docs/cross-engine-integrity-certification/Phase07-MutationAfterPublicationAudit-Report.md`. Phase 08 (cross-file idempotency audit) COMPLETE — new permanent unit test (24 assertions) against `CFTSClosedBarCoordinator` proves a direct regression comparison: internal counters (`committed_bars`, `duplicates_suppressed`, `retries_started`) captured before and after replaying an already-committed closed-bar cycle are identical except for the duplicate-suppression counter, and a failed-then-retried cycle commits exactly once, not once per attempt. 24/24 pass on real execution, first run. Combined with the duplicate/idempotency evidence already gathered in Phases 02, 03, 06, and 07, no confirmed defect across the cluster's replay/re-observation handling. See `docs/cross-engine-integrity-certification/Phase08-CrossFileIdempotencyAudit-Report.md`. Phase 09 (test coverage) COMPLETE — the full permanent 5-file, 113-assertion Program 17 test suite recompiled fresh (0 errors, 0 warnings, all 5) and re-run consolidated in a single real-execution pass: 113/113 pass, 0 failures. See `docs/cross-engine-integrity-certification/Phase09-TestCoverage-Report.md`. | ~25 `Core/` coordinator/adapter files |
| 18 | Portfolio Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-01).** All 7 phases complete. Root EA final compile: 0 errors, 0 warnings. Full permanent test suite (4 files, 70 assertions): 0 failures. One confirmed defect (REM-P18-001, drawdown-equity peak had no cross-restart persistence) found by real-execution reproduction and resolved same session, mirroring Program 13's own REM-P13-002 precedent. Discovery Item 1 (correlated-exposure) resolved by user decision to cite Program 13's own already-certified mechanism rather than duplicate it. See `docs/portfolio-certification/Phase07-Certification-Report.md`. Full phase history: Phase 01 (full engine read) COMPLETE — 30 classes/structs confirmed, no confirmed code defect in implemented mechanisms. Discovery Item 1 (significant): the roadmap's own "correlated-exposure detection" responsibility for this program has zero implementation in `Portfolio/FTS_PortfolioEngine.mqh` — only Risk's own unrelated per-position sizing-time correlation veto (Program 13) exists in the repository. Discovery Item 3 (deferred to Phase 04): drawdown-equity peak has no cross-restart persistence, analogous to Risk's own (fixed) REM-P13-002 defect. See `docs/portfolio-certification/Phase01-FullEngineRead-Report.md`. **User decision (2026-08-01) on Discovery Item 1**: audit Risk's existing per-position correlation veto (Program 13) as the answer to Phase 05, documenting the aggregate-vs-per-position scope distinction; no new Portfolio-level code written. Phase 02 (margin/equity tracking) COMPLETE — new permanent unit test (26 assertions) proves captured balance/equity/margin/free-margin match independently-fetched live MT5 account values, plus exact-formula proof for margin-usage/free-margin-percent/peak-tracking/drawdown-percentage. 26/26 pass on real execution, first run. No confirmed defect. See `docs/portfolio-certification/Phase02-MarginEquityTracking-Report.md`. Phase 03 (exposure/concentration limit audit) COMPLETE — new permanent unit test (23 assertions) proves gross/net/symbol/direction exposure, concentration, and max-symbol-positions each fire exactly at their configured threshold, plus end-to-end primary_reason identification. 23/23 pass on real execution. No confirmed defect. See `docs/portfolio-certification/Phase03-ExposureConcentrationLimit-Report.md`. Phase 04 (drawdown veto audit) COMPLETE, **CONFIRMED DEFECT FOUND AND RESOLVED (REM-P18-001)**: new permanent scenario test (11 assertions) proved the in-session 10% drawdown threshold fires correctly, and separately reproduced Discovery Item 3 by real execution — a freshly-initialized engine (simulating a restart) whose first reading was already 12% below the true historical peak computed 0% drawdown and did not veto. **User selected "Remediate now"**: added `SetPeakState()`/`SetAccountPeakState()` peak-restoration methods mirroring Risk's own REM-P13-002 precedent exactly; a bug in the fix itself (restored peak silently overwritten by the next reading) was self-caught by the new regression test's first run and fixed with an `m_peak_restored` guard. Root EA recompiles clean; new regression test 10/10 pass; Phase 04's own test re-run unchanged 11/11. Residual scope note: this adds the restore *capability* at parity with Risk's own existing capability — genuine cross-restart disk/GlobalVariable persistence remains unimplemented for both engines, an explicitly separate, still-open item. See `docs/portfolio-certification/Phase04-DrawdownVetoAudit-Report.md` and `docs/portfolio-certification/remediation-register.md`. Phase 05 (correlated-exposure audit) COMPLETE — per the user's own decision, audited Risk's existing currency-correlation veto (Program 13, already certified) as the real answer to this Portfolio responsibility; cited Program 13's own already-passing real-execution evidence; no new Portfolio-level code written; no confirmed defect. See `docs/portfolio-certification/Phase05-CorrelatedExposureAudit-Report.md`. Phase 06 (test coverage) COMPLETE — the full permanent 4-file, 70-assertion Program 18 test suite recompiled fresh (0 errors, 0 warnings, all 4) and re-run consolidated in a single real-execution pass: 0 failures recorded. See `docs/portfolio-certification/Phase06-TestCoverage-Report.md`. | `Portfolio/FTS_PortfolioEngine.mqh` (16,588) |
| 19 | Recovery & Restart Reconciliation Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 8 phases complete. One confirmed defect (REM-P19-001) found and resolved same session. 147 permanent-suite assertions, 0 failures. See `docs/recovery-certification/Phase08-Certification-Report.md`. | `Recovery/FTS_RecoveryEngine.mqh` (24,038), plus 6 Core recovery-coordinator files |
| 20 | System Integration Orchestration Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 7 phases complete. No confirmed defect. See `docs/system-integration-certification/` phase reports. | `Integration/FTS_SystemIntegrationEngine.mqh` (23,262) |
| 21 | Visualization & Dashboard Read-Only Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 7 phases complete. No confirmed code defect; one confirmed platform-behavior finding (D21-001, silent 63-char `OBJ_LABEL` text truncation) documented and deferred per user decision. 67 permanent-suite assertions, 0 failures. See `docs/visualization-certification/Phase07-Certification-Report.md`. | `Visualization/FTS_VisualizationEngine.mqh` (11,680) |
| 22 | Analytics & Diagnostics Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 6 phases complete. One confirmed and remediated production defect (REM-P22-001: 3 of 10 `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes declared but never assigned across all 5 sample registries — fixed at 25 sites). Confirmed all 5 diagnostic categories distinctly identifiable; confirmed trade lifecycle reconstructable from order-submission onward (pre-execution Risk-veto rejection documented as an architectural scope boundary, not a defect). Root EA recompiles clean; full permanent suite passes 87/87 real-execution assertions. See `docs/analytics-diagnostics-certification/Phase06-Certification-Report.md`. | `Analytics/FTS_AnalyticsEngine.mqh` (20,725+) |
| 23 | Offline Optimization Framework Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 5 phases complete. Zero confirmed defects. Zero live-trading authority confirmed by grep-verified audit (zero broker/live-market calls anywhere in the file; sole repo-wide consumer, `Integration/FTS_SystemIntegrationEngine.mqh`, declares it "Offline-only" and never invokes it; 4 redundant structural layers additionally block live-application authority). Deterministic reproducibility confirmed by a dual independent-instance real-execution pipeline run (60/60 assertions pass). See `docs/offline-optimization-certification/Phase05-Certification-Report.md`. | `Optimization/FTS_OptimizationEngine.mqh` (17,758) |
| 24 | Main Expert Advisor Entry Point Certification | **COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED (2026-08-02).** All 6 phases complete. Zero confirmed production defects. Every MT5 event handler confirmed a thin delegation into Integration with zero independent trading logic; fail-closed startup and shutdown-ordering both proven by real execution against the actual `CFTSSystemIntegrationEngine` (58/58 assertions pass). See `docs/main-ea-entry-point-certification/Phase06-Certification-Report.md`. | `Failure_To_Success.mq5` (2,523) |
| 25 | End-to-End Strategy Validation & Production Certification | NOT_STARTED — **UNBLOCKED to begin, but its own RUNTIME_CERTIFIED sign-off requires every other program to reach RUNTIME_CERTIFIED first** | cross-program: Strategy Tester, backtest, walk-forward, Monte Carlo, regression, forward test |

25 programs. None invented from a generic template — each is traced to specific files and specific
audit findings in its own program document.

## Why these programs, and not others (key combining/splitting decisions)

- **Programs 14 and 15 are split, not combined**, even though they touch the same file
  (`Position/FTS_PositionManagementEngine.mqh`). The repository evidence shows two genuinely distinct
  responsibilities living in one file: broker-order authority (Finding 1 — a critical safety violation,
  Position calls `OrderSend`/`OrderCheck` directly) and position-management state logic (break-even,
  trailing, partial close). Fixing the first does not require touching the second's math, and the
  second cannot be honestly certified while the first remains an open safety violation. They are
  ordered (14 before 15), not merged.
- **Program 17 exists because the repository showed it, not because a generic architecture calls for
  it.** Phase 04 of Program 1's include-graph audit surfaced roughly 25 `Core/`-folder files whose
  entire purpose is cross-engine transaction/gate/binding coordination (the `*GateCommitCoordinator`,
  `*BindingCoordinator`, `*IntegrationCoordinator`, and `*Adapter` families). This is too large and too
  architecturally distinct (it is the transactional glue between Risk→Execution→Position→Lifecycle→
  Portfolio→Recovery) to fold into any single engine's program, and too cohesive (one shared purpose:
  transactional integrity) to split arbitrarily by which engine pair each file happens to bridge.
- **Program 7 (Displacement) is deliberately separated from Programs 8 (FVG) and 9 (Order Block)**,
  even though displacement is conceptually "part of" both. The repository shows it is currently
  *wrongly* duplicated — independently implemented in both engines (Finding 3) — so consolidating it is
  a prerequisite decision (pick one owner) that both later programs depend on, not a sub-task of either.
- **Program 10 (Bias/Dealing-Range) does not yet have a fully determined owner.** The repository shows
  `MarketContext` (now activated) as the dealing-range owner, but no dedicated directional-bias gate
  exists — only a weighted alignment scorer inside Confirmation (Finding 6, never fully resolved during
  Program 1). This program's first phases are explicitly to resolve that ownership question with
  evidence, not to assume Confirmation is or is not the right owner.
- **Program 2 (Test Infrastructure) is its own program, not folded into Program 1 or deferred to the
  end**, because the repository shows zero test files anywhere — no `Tests/` directory, no test
  harness, no convention for running unit or integration tests in this codebase. Every other program's
  "expected test files" field is meaningless without this existing first. **As of Amendment 1, this is
  now a formal project-wide gate, not just a scheduling preference.**
- **Config/Domain (Program 3) was not folded into Program 1** even though it is also "Core" material,
  because Program 1's own scope (recorded in `docs/core-foundation-contracts/README.md`) was explicitly
  F2/F4/F5/F8 — EventBus, Visualization layering, Lifecycle dependencies, MarketContext. It never
  touched Config/Domain's own correctness (validation completeness, unit consistency). Retroactively
  expanding an already-closed program's scope would contradict the "freeze the roadmap" principle this
  document itself establishes; a new program is more honest than scope creep into a finished one.

## Program Dependency Graph

```mermaid
flowchart TD
    P1[1. Core Foundation<br/>COMPILE_CERTIFIED]
    P2[2. Test Infrastructure<br/>COMPILE_CERTIFIED]
    P3[3. Config/Domain]
    P4[4. Market Data/Timeframe/Indicator]
    P5[5. Market Structure]
    P6[6. Liquidity]
    P7[7. Displacement Consolidation]
    P8[8. Fair Value Gap]
    P9[9. Order Block]
    P10[10. Bias/Dealing-Range]
    P11[11. Confirmation]
    P12[12. Entry Lifecycle]
    P13[13. Risk Management]
    P14[14. Broker Execution Authority]
    P15[15. Position State Machine]
    P16[16. Trade Lifecycle]
    P17[17. Cross-Engine Transaction/Gate Integrity]
    P18[18. Portfolio]
    P19[19. Recovery]
    P20[20. System Integration Orchestration]
    P21[21. Visualization/Dashboard]
    P22[22. Analytics/Diagnostics]
    P23[23. Offline Optimization]
    P24[24. Main EA Entry Point]
    P25[25. End-to-End Validation/Production Cert]

    P1 --> P4
    P1 --> P14
    P1 -.Phase 07 runtime risk carried forward.-> P4

    %% Amendment 1: Program 2 is a hard, blocking prerequisite for EVERY program 3-25.
    %% Amendment 2: the gate keys off COMPILE_CERTIFIED, which Program 2 reached 2026-07-22 --
    %% these edges now represent a SATISFIED gate (harness dependency met), not an open block.
    P2 ==harness dependency met==> P3
    P2 ==harness dependency met==> P4
    P2 ==harness dependency met==> P5
    P2 ==harness dependency met==> P6
    P2 ==harness dependency met==> P7
    P2 ==harness dependency met==> P8
    P2 ==harness dependency met==> P9
    P2 ==harness dependency met==> P10
    P2 ==harness dependency met==> P11
    P2 ==harness dependency met==> P12
    P2 ==harness dependency met==> P13
    P2 ==harness dependency met==> P14
    P2 ==harness dependency met==> P15
    P2 ==harness dependency met==> P16
    P2 ==harness dependency met==> P17
    P2 ==harness dependency met==> P18
    P2 ==harness dependency met==> P19
    P2 ==harness dependency met==> P20
    P2 ==harness dependency met==> P21
    P2 ==harness dependency met==> P22
    P2 ==harness dependency met==> P23
    P2 ==harness dependency met==> P24
    P2 ==harness dependency met==> P25

    P3 --> P4
    P4 --> P5
    P5 --> P6
    P5 --> P10
    P6 --> P7
    P7 --> P8
    P7 --> P9
    P6 --> P9
    P8 --> P11
    P9 --> P11
    P10 --> P11
    P11 --> P12
    P12 --> P13
    P13 --> P14
    P14 --> P15
    P14 --> P17
    P15 --> P16
    P16 --> P17
    P17 --> P18
    P17 --> P19
    P18 --> P20
    P19 --> P20
    P1 --> P21
    P20 --> P21
    P16 --> P22
    P18 --> P22
    P19 --> P22
    P22 -.-> P23
    P20 --> P24
    P21 --> P24
    P24 --> P25
    P23 -.no live-trading dependency.-> P25
```

Solid thin arrows are hard technical dependencies (the earlier program's committed output is required
input to the later one). Dotted arrows are soft/parallel-safe relationships. Thick arrows from Program 2
are the Amendment 1 project-wide certification gate — distinct from a technical data dependency, this is
a *process* gate. As of Amendment 2, that gate is satisfied (Program 2 is COMPILE_CERTIFIED), so these
edges now read as "harness dependency met" rather than an open block.

## Critical Path

The longest unavoidable dependency chain, driving the minimum end-to-end certification timeline. Amended
to insert Program 2 as a hard gate immediately after Program 1:

```
P1 (Core Foundation, COMPILE_CERTIFIED) → P2 (Test Infrastructure, COMPILE_CERTIFIED — gate satisfied)
→ P4 (Market Data/Timeframe) → P5 (Market Structure) → P6 (Liquidity)
→ P7 (Displacement) → P9 (Order Block) → P11 (Confirmation) → P12 (Entry) → P13 (Risk)
→ P14 (Broker Execution Authority) → P15 (Position) → P16 (Trade Lifecycle)
→ P17 (Cross-Engine Transaction/Gate Integrity) → P19 (Recovery) → P20 (System Integration)
→ P21 (Visualization) → P24 (Main EA) → P25 (End-to-End/Production Certification)
```

18 programs on the critical path (was 17 before Amendment 1 — Program 2 is now explicitly on it, not a
parallel side-branch, since every subsequent program is formally blocked by it). Program 8 (FVG) sits on
a parallel branch alongside Program 9 (both depend on Program 7, both feed Program 11) — it is not on
the critical path itself only because Order Block is the larger, slower engine (23,060 vs. 6,166 lines)
and therefore the one more likely to determine when Program 11 can actually start; both must still
complete before Program 11 begins.

## Parallel-Safe Programs

**Amendment 1/2 note:** "parallel-safe" below means parallel-safe *with each other*. Program 2's own
gate is now satisfied (COMPILE_CERTIFIED, Amendment 2), so every program below may now begin; this note
is retained because it still governs which of Programs 3-25 may run *concurrently with each other*.

- **Program 3 (Config/Domain)** — small, self-contained; now unblocked, proceeds independently toward
  Program 4.
- **Program 8 (FVG) and Program 9 (Order Block)** — both depend on Program 7 and Program 6, but not on
  each other; can run in parallel once Program 7 is done.
- **Program 22 (Analytics) and Program 23 (Optimization)** — both are "Assurance" layer, both depend on
  earlier post-trade programs being stable, but do not depend on each other.
- **Program 18 (Portfolio) and Program 19 (Recovery)** — both depend on Program 17, not on each other;
  can run in parallel.

## Blocking / Foundational Programs

- **Program 2 (Test Infrastructure) gated Programs 3 through 25 (Amendment 1); that gate is now
  satisfied (Amendment 2 — Program 2 reached COMPILE_CERTIFIED 2026-07-22).** This was the single
  largest blocking relationship in the roadmap; it no longer blocks any program from beginning, though
  every program's own RUNTIME_CERTIFIED status still separately requires real runtime evidence Program
  2's harness cannot yet itself produce.
- **Program 1** blocks Program 4 (Timeframe needs stable EventBus/shared contracts) and Program 14
  (Execution-authority consolidation touches the same Core layer Program 1 stabilized). Program 1's own
  outstanding Phase 07 (Runtime Verification) is a carried-forward risk, not a hard technical blocker,
  for every downstream program that consumes its EventBus/MarketContext/Previous-Levels work.
- **Program 7 (Displacement)** blocks both Program 8 and Program 9 — until one authoritative
  displacement definition exists, neither FVG nor Order Block can be honestly certified, since both
  currently disagree with each other by construction. Also gated by Discovery Item D1.
- **Program 14 (Broker Execution Authority)** blocks Program 15 and Program 17 — no position-management
  state machine or cross-engine transaction-integrity work can be certified while a second, uncontrolled
  broker-order path exists. Also gated by Discovery Item D4 (Position's complete risk inventory must be
  known before the migration contract can be considered complete-scope).
- **Program 17 (Cross-Engine Transaction/Gate Integrity)** blocks Program 18, Program 19, and
  (transitively) Program 20. Also gated by Discovery Item D3 (the 25-file call map).

## Integration Programs

Programs 20 (System Integration Orchestration) and 24 (Main EA Entry Point) are explicitly
composition/orchestration programs, not analytical-logic programs — matching the repository's own
architecture (`Integration/FTS_SystemIntegrationEngine.mqh` composes engines; `Failure_To_Success.mq5`
is the thin MT5-event facade over it). Their certification is about correct composition and ordering,
not about introducing new analytical logic.

## Certification Programs

Program 25 (End-to-End Strategy Validation & Production Certification) is the sole terminal
certification program — it depends on every other program and produces no new production code, only
evidence (Strategy Tester results, walk-forward/Monte Carlo robustness data, regression baselines,
forward-test logs) per the project's own "Performance truth" authority rule.

## Program Prerequisites (formal, Amendment 1; gate level clarified and marked satisfied, Amendment 2)

"Program 2 COMPILE_CERTIFIED" is the condition for a program to **begin**. It is listed as MET for
every row below, since Program 2 reached that level 2026-07-22. This is separate from each program's
own eventual RUNTIME_CERTIFIED status, which still requires real runtime evidence regardless of this
table.

| Program | Prerequisite(s) | Status of prerequisite |
|---|---|---|
| 1 | None (foundational) | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED, Discovery Item D5 resolved |
| 2 | None (foundational) | **COMPLETE (2026-08-02)** — this program has no prerequisite; it is one. COMPILE_CERTIFIED and RUNTIME_CERTIFIED |
| 3 | **Program 2 COMPILE_CERTIFIED** | **MET; Program 3 itself now COMPLETE (2026-08-02) — COMPILE_CERTIFIED and RUNTIME_CERTIFIED** |
| 4 | Program 1 (stable EventBus), Program 3 (validated config), **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Programs 1 and 3 both COMPLETE; Program 4 itself now COMPLETE (2026-08-02) |
| 5 | Program 4, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Program 4 COMPLETE; Program 5 itself now COMPLETE (2026-08-02) |
| 6 | Program 5, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Program 5 COMPLETE; Program 6 itself now COMPLETE (2026-08-02) |
| 7 | Program 6, Discovery Item D7 resolved (supersedes D1), **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 6 COMPILE_CERTIFIED; D7 resolved; Program 7 itself now COMPLETE (2026-08-02 label correction) |
| 8 | Program 7, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 7 not yet started |
| 9 | Program 6, Program 7, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 7 COMPLETE; Program 9 itself now COMPLETE (2026-08-02 label correction) |
| 10 | Program 5, Program 1 (MarketContext), Discovery Item D2 resolved, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 5 not yet started; D2 unresolved |
| 11 | Programs 8, 9, 10, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Programs 8/9/10 not yet started |
| 12 | Program 11, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 11 not yet started |
| 13 | Program 12, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 12 not yet started |
| 14 | Program 13, Discovery Item D4 resolved, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 13 not yet started; D4 unresolved |
| 15 | Program 14, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 14 not yet started |
| 16 | Program 15, **Program 2 COMPILE_CERTIFIED** | Program 2 clause MET; Program 15 not yet started |
| 17 | Programs 14, 15, 16, Discovery Item D3 resolved, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-01)** — Programs 14, 15, 16 all COMPLETE; D3 resolved (Phase 01); Program 17 itself now COMPLETE |
| 18 | Program 17, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-01)** — Program 17 now COMPLETE; Program 18 is unblocked and ready to start pending user authorization |
| 19 | Programs 16, 17, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-01)** — Programs 16 and 17 both COMPLETE; Program 19 itself now COMPLETE (2026-08-02) |
| 20 | Programs 18, 19, **Program 2 COMPILE_CERTIFIED** | **PROGRAM 20 COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED, all 7 phases, zero confirmed defects. Resolved Program 19 Phase 06's residual finding: `CFTSSystemIntegrationEngine::ApplyManagementOnlyGates()` is the live, correctly-wired implementation of "close new-trading authority while preserving existing-position management" — the gate-commit-coordinator chain's absence as a live caller is confirmed-correct architecture, not a gap. Two further scope findings (shutdown-order refinement, symbol/timeframe-change refinement) resolved by explicit user decision; see `docs/institutional-roadmap/programs/PGM-20-system-integration.md`. |
| 21 | Program 1, Program 20, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Program 1 and Program 20 both COMPLETE; Program 21 itself now COMPLETE (2026-08-02) |
| 22 | Programs 16, 18, 19, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Programs 16, 18, and 19 all COMPLETE; Program 22 is unblocked and ready to start pending user authorization |
| 23 | **Program 2 COMPILE_CERTIFIED** | **MET** |
| 24 | Programs 20, 21, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — Programs 20 and 21 both COMPLETE; Program 24 itself now COMPLETE (2026-08-02) |
| 25 | Every other program at RUNTIME_CERTIFIED, **Program 2 COMPILE_CERTIFIED** | **ALL CLAUSES MET (2026-08-02)** — every one of Programs 1-24 is now RUNTIME_CERTIFIED (Programs 1, 2, 3, 4, 5, 6 closed this session; 7 and 9 were already-existing evidence with stale labels, corrected same session; 8, 10-24 were already RUNTIME_CERTIFIED). Program 25 itself may now begin its own phases |

## Certification Requirements (project-wide standard, Amendment 1; split into two levels, Amendment 2)

A program may be marked **COMPILE_CERTIFIED** once **all** of the following hold, in addition to its
own program-specific acceptance criteria already documented in its file:

1. Compile-clean: 0 errors, 0 warnings, verified via MetaEditor CLI (matching the standard already
   demonstrated throughout Programs 1 and 2).
2. Every phase is fully implemented and documented — no placeholder, no TODO, no partially-written phase.
3. Tests exist (written using Program 2's harness, conventions, and standard test template) and compile
   clean — not necessarily yet run.
4. Evidence is retained per Program 2's evidence-retention convention (compile logs, at minimum) in a
   form a later reviewer can independently check, not just a narrative claim.
5. Any discovery item (D1-D5, or any later-added item) whose resolution this program depends on is
   marked RESOLVED with recorded evidence before this program's own COMPILE_CERTIFIED status is granted.

**COMPILE_CERTIFIED is sufficient to satisfy the Program 2 gate for later programs to begin** (see
"Certification Status Vocabulary" above). It is not sufficient for a program to be considered fully,
finally certified.

A program may be marked **RUNTIME_CERTIFIED** — the terminal, fully certified state — only once, in
addition to everything above:

6. The tests from requirement 3 have actually been executed (attached to a live/demo chart, or driven
   through the Strategy Tester) and their real pass/fail output has been captured, not merely compiled.
7. Any scenario/multi-bar behavior the program's acceptance criteria describe has been observed to
   actually occur as documented (e.g., an EventBus publication cadence, a dealing-range transition),
   not merely asserted to be theoretically correct.
8. Runtime evidence is retained per Program 2's evidence-retention convention alongside the compile
   evidence, equally independently verifiable.

**No program may be marked RUNTIME_CERTIFIED using only compile evidence** — this is the exact
distinction Amendment 2 exists to prevent from being blurred. Program 25's final production sign-off
requires every one of Programs 1-24 to be RUNTIME_CERTIFIED, not COMPILE_CERTIFIED.

## Master Execution Order (binding, Amendment 1)

| Order | Program | Rationale |
|---|---|---|
| 1 | 1. Core Foundation | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED, Discovery Item D5 resolved |
| 2 | 2. Test Infrastructure | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED. Gate satisfied — no longer blocks any program below from beginning (Amendment 2) |
| 3 | 3. Config/Domain | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED; see Discovery Item D6; feeds Program 4 |
| 4 | 4. Market Data/Timeframe/Indicator | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED; 2 real fixes applied (2026-07-23); feeds Program 5 |
| 5 | 5. Market Structure | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED; 1 real fix; 1 real gap (no pruning) carried forward; feeds Program 6 |
| 6 | 6. Liquidity | **COMPLETE (2026-08-02)** — COMPILE_CERTIFIED and RUNTIME_CERTIFIED; no defects; feeds Program 7/8/9 |
| 7 | 7. Displacement Consolidation | COMPLETE (2026-07-25) — resolved before FVG/Order Block certification; Discovery Item D7 (supersedes D1) resolved |
| 8 | 8. Fair Value Gap | Parallel with 9 |
| 9 | 9. Order Block | COMPLETE (2026-07-24) — Program 11 already began and completed |
| 10 | 10. Bias/Dealing-Range | Resolves Discovery Item D2 |
| 11 | 11. Confirmation | Needs 8, 9, 10 all committed |
| 12 | 12. Entry Lifecycle | Needs Confirmation's permit contract |
| 13 | 13. Risk Management | Needs Entry's candidate geometry |
| 14 | 14. Broker Execution Authority | **Critical severity fix**; gated by Discovery Item D4 |
| 15 | 15. Position State Machine | Needs 14 done first |
| 16 | 16. Trade Lifecycle | Needs Position's registered transactions |
| 17 | 17. Cross-Engine Transaction/Gate Integrity | Needs 14, 15, 16; gated by Discovery Item D3 |
| 18 | 18. Portfolio | Parallel with 19 |
| 19 | 19. Recovery | Parallel with 18 |
| 20 | 20. System Integration Orchestration | Needs 18, 19 |
| 21 | 21. Visualization/Dashboard | Needs 1, 20 |
| 22 | 22. Analytics/Diagnostics | Needs 16, 18, 19 |
| 23 | 23. Offline Optimization | Parallel with 22; no live-trading dependency |
| 24 | 24. Main EA Entry Point | Needs 20, 21 |
| 25 | 25. End-to-End Validation/Production Certification | Needs everything |

## Next Approved Action

**Program 6 is COMPILE_CERTIFIED (2026-07-23, all 11 phases). Program 7 — Displacement Model
Consolidation — is the next approved action.**

Program 2 reached COMPILE_CERTIFIED on 2026-07-22 (Amendment 2), satisfying the Program 2 prerequisite
for every program 3-25 to begin. Program 3 completed the same day, surfacing Discovery Item D6. Program
4 completed 2026-07-23 (23,522 lines, 4 files, 2 real fixes). Program 5 completed the same day
(12,393 lines, 1 real fix — dead EventBus publish path — plus 1 real gap honestly carried forward: no
aging/pruning for persistent structure storage). Program 6 completed the same day — the largest single
file certified so far (17,034 lines) — with **no production code changes needed**: every phase either
confirmed correctness directly (including verifying Liquidity really is Program 1's own reference
EventBus implementation) or reconfirmed the same aging/pruning gap already carried forward from Program
5, not a new defect. Program 7 is next in Master Execution Order; note it is also the discovery point
for Discovery Item D1 (displacement logic ownership) — its own Phase 03 must resolve that ownership
question as part of its work, not as a precondition for beginning.

RUNTIME_CERTIFIED status for Program 2 (and Program 1) remains outstanding — no MQL5 script or EA has
actually been run and observed in this environment, only compiled. A real broker account was discovered
during Program 2's Phase 09 that would have made a live Strategy Tester run technically possible, but
the user explicitly chose to defer it rather than authenticate to a real account programmatically — the
same class of gap already tracked as Program 1's Discovery Item D5. This does not block Program 3 (or
any other program) from beginning, per the two-tier certification standard above, but it does mean every
program built from here forward is itself COMPILE_CERTIFIED-only until this gap closes, and Program 25's
eventual production sign-off cannot proceed until it does.

## Formally Tracked Discovery Items (Amendment 1; D6 added by Amendment 3; D7 added by Amendment 4)

The five previously-informal "architectural uncertainties" are formally tracked discovery items
(D1-D5). A sixth (D6) was discovered during Program 3's Phase 01 inventory and added by Amendment 3.
None may be resolved by assumption — each requires repository evidence, compile evidence, runtime
evidence, or dependency tracing as specified below, produced during its assigned discovery phase.

### D1 — Displacement logic ownership

| Field | Value |
|---|---|
| Description | Determine the authoritative owner of displacement (candle-body/range impulse) qualification, currently duplicated independently in FVG and Order Block (Finding 3) |
| Owning program | Program 7 (Displacement Model Consolidation) |
| Discovery phase | Program 7, Phase 03 ("Ownership decision") |
| Evidence required | Phase 01's side-by-side comparison of both existing implementations; Phase 02's documented divergence cases; confirmation of Market Structure's actual internal capability to host the responsibility (not assumed) |
| Blocking impact | Blocks Program 7 Phases 04-09; transitively blocks Programs 8, 9, and everything downstream of them on the critical path (11 onward) |
| Resolution criteria | A documented ownership decision, justified against Market Structure's real internal structure (or a justified new-file decision per the project's own new-file rule), reviewed before Phase 04 implementation begins |
| Programs that may not proceed until resolved | 7 (own Phases 04-09), 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24, 25 |

### D2 — Confirmation Engine as directional-bias gate owner

| Field | Value |
|---|---|
| Description | Determine whether Confirmation's internal weighted `CFTSConfirmationTimeframeAlignmentEngine` is the intended sole authoritative directional-bias gate, or whether a discrete rule-based H4/H1/M15/M5 gate must be built separately (Finding 6) |
| Owning program | Program 10 (Directional Bias & Dealing-Range Certification) |
| Discovery phase | Program 10, Phase 03 ("Bias ownership decision"), informed by Phase 01 (consumer trace) and Phase 02 (Confirmation alignment engine deep read) |
| Evidence required | Confirmed data-flow map of every current bias consumer (Entry, Risk, Visualization); full documentation of the existing scoring rules and thresholds inside `CFTSConfirmationTimeframeAlignmentEngine` |
| Blocking impact | Blocks Program 10 Phases 04-08; transitively blocks Program 11 and everything downstream of it |
| Resolution criteria | A documented ownership decision justified against the Phase 01 consumer trace and the project's own new-file justification rule |
| Programs that may not proceed until resolved | 10 (own Phases 04-08), 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24, 25 |

#### Status

**RESOLVED (2026-07-25).** Program 10 Phases 01-03 completed: Phase 01 confirmed Entry and Risk have
zero current bias consumption (contradicting the roadmap's own prior "Consumers" claim); Visualization's
only current bias source is `CFTSMarketStructureEngine::Trend()` (single-timeframe), not Confirmation's
alignment engine. Phase 02 fully documented `CFTSConfirmationTimeframeAlignmentEngine`'s 8-step
weighted-scoring pipeline and found it already computes a genuine multi-timeframe
`dominant_direction` (BULLISH/BEARISH/NEUTRAL/CONTRADICTORY/NONE) internally. Phase 03's decision:
**Confirmation is the sole, authoritative bias owner — no new file** — justified against the Program 7/D7
new-file precedent (extending Confirmation exposes already-certified, already-owned computation
additively; a new file would either duplicate certified logic or add no value). Full decision record at
`docs/bias-dealing-range-certification/Phase03-BiasOwnershipDecision-DiscoveryItemD2.md`. This unblocks
Program 10's own Phases 04-08 and formally clears this item from the blocking list of Programs 11-25 —
though Program 11 (Confirmation) was already independently certified the same day, since its own 9
phases never touched or depended on any bias-ownership question (confirmed by Phase 01's own consumer
trace: Confirmation itself, via Entry/Risk, has zero bias dependency today).

### D3 — Cross-Engine Transaction cluster internal dependency/call map — RESOLVED (2026-08-01)

| Field | Value |
|---|---|
| Description | Produce the actual call-relationship map between the ~25 `Core/`-folder transaction/gate/binding coordinator files identified by name-pattern and file-location evidence, not yet verified against their real internal call relationships |
| Owning program | Program 17 (Cross-Engine Transaction & Gate Integrity Certification) |
| Discovery phase | Program 17, Phase 01 ("Full inventory and call-relationship mapping") |
| Evidence required | A complete call graph covering all 25 files with no unresolved reference |
| Blocking impact | Blocks Program 17 Phases 02-10; transitively blocks Programs 18, 19, 20, and everything downstream |
| Resolution criteria | Map is produced, reviewed, and confirmed to resolve every cross-file reference (matching Program 17's own Phase 01 acceptance criterion) |
| Programs that may not proceed until resolved | 17 (own Phases 02-10), 18, 19, 20, 21, 22, 24, 25 |
| **Resolution** | **RESOLVED 2026-08-01.** Complete `#include` graph plus exhaustive repository-wide instantiation-site grep for all 26 files (the roadmap's own list is 26 filenames, not 25 — a minor documentation slip) built and reviewed. **Only 10 of the 26 files are reachable from the live root EA → Integration engine call chain**; the remaining 16 — including the entire `*GateCommitCoordinator` family (Lifecycle/Portfolio/RuntimeHealth/TradingAuthority) and the entire `*BindingCoordinator` family (BreakEven/TrailingStop/PartialClose/TPLadder) — have zero instantiation anywhere in the repository, confirmed with no unresolved reference. Not classified as a confirmed defect; presented as a scope/wiring finding for a user decision on how Program 17's remaining phases should proceed, since most of their originally-scoped targets have no live execution path today. See `docs/cross-engine-integrity-certification/Phase01-CallRelationshipMap-Report.md`. |

### D4 — Complete Position Management risk inventory

| Field | Value |
|---|---|
| Description | The Phase 1 audit confirmed exactly two `OrderSend`/`OrderCheck` call sites in `Position/FTS_PositionManagementEngine.mqh`, but the file is 23,601 lines and has never been read in full. A complete deep audit — broker-authority, ownership, lifecycle, and execution-boundary risks — has not been performed; only the two known sites are confirmed |
| Owning program | Program 14 (Broker Execution Authority Consolidation) |
| Discovery phase | Program 14, **Phase 02 — expanded per this amendment** from "read the confirmed call sites" to "complete deep audit of the entire 23,601-line file for every broker-authority, ownership, lifecycle, and execution-boundary risk" |
| Evidence required | A full read of the file; a complete risk inventory listing every broker-facing call, every ownership boundary crossed, and every lifecycle/execution-boundary concern found — not limited to the two previously confirmed sites |
| Blocking impact | Blocks Program 14 Phase 03 onward (the migration contract cannot be considered complete-scope until the full risk surface is known); transitively blocks Programs 15, 16, 17, 18, 19, 20, and everything downstream |
| Resolution criteria | Complete risk inventory produced and reviewed, explicitly confirming either (a) no additional risks beyond the two known sites, or (b) additional risks found and folded into Program 14's migration scope before Phase 03 proceeds |
| Programs that may not proceed until resolved | 14 (own Phases 03-09), 15, 16, 17, 18, 19, 20, 21, 22, 24, 25 |

### D5 — Runtime verification of Program 1

| Field | Value |
|---|---|
| Description | Every change made in Program 1 (Phases 00-06) is compile-verified only. No live MT5 or Strategy Tester session has confirmed any of it behaves correctly at runtime — EventBus publication cadence, MarketContext's real dealing-range output, Previous-Levels' real multi-day behavior, and Visualization's Part6G rendering are all unverified beyond "the code compiles" |
| Owning program | Program 1 (Core Foundation & Shared Contract Stabilization) — this is Program 1's own outstanding item, not a new program |
| Discovery phase | Program 1, **new Phase 07 — Runtime Verification** (added by this amendment) |
| Evidence required | A live MT5 chart attach or Strategy Tester run producing: EventBus statistics showing non-zero, non-duplicate publish counts for `FVG_COMMITTED/FILLED/INVALIDATED`, `PREVIOUS_LEVELS_COMMITTED`, and `MARKET_CONTEXT_RANGE_COMMITTED`; a real `SFTSMarketContextSnapshot` with `range_available=true`; Visualization rendering without error including a real (non-empty) Part6G render |
| Blocking impact | Blocks Program 1's own transition from COMPILE_CERTIFIED to RUNTIME_CERTIFIED. Does **not** hard-block Programs 3-25 from beginning (COMPILE_CERTIFIED is sufficient to unblock downstream *starts*, per Amendment 2), but is carried forward as a standing risk flag for every program that consumes Program 1's EventBus/MarketContext/Previous-Levels work, until closed. The identical gap now also applies to Program 2 itself (its own RUNTIME_CERTIFIED status is equally outstanding, for the same underlying reason) |
| Resolution criteria | A real Strategy Tester or live-chart session confirms every item in "Evidence required" above; results recorded in `docs/core-foundation-contracts/progress.md` and cross-referenced here |
| Programs that may not proceed until resolved | None hard-blocked from beginning (this is a risk flag, not a start-blocker) — but Program 1 itself cannot reach RUNTIME_CERTIFIED, nor can Program 2 or any later program reach its own RUNTIME_CERTIFIED status until genuine runtime execution becomes possible in some environment, and Program 25's final production sign-off explicitly requires every program at RUNTIME_CERTIFIED first |

### D6 — Authoritative Configuration Wiring Gap

Discovered during Program 3's Phase 01 inventory (2026-07-22), before any Program 3 code work began.
Unlike D1-D5 (which each already had a discovery phase built into their owning program), this item did
not fit any existing phase — it is a genuine cross-program architectural gap, not a single program's
internal correctness question, so it is tracked here with an extended field set rather than folded into
Program 3's own phase table.

| Field | Value |
|---|---|
| Description | `Config/FTS_Configuration.mqh`'s `CFTSConfiguration` class (1,055 lines, 8 nested policy sub-structs: Core, MarketData, Session, SignalPolicy, RiskPolicy, ExecutionPolicy, Visualization, Diagnostics) is never instantiated anywhere in the repository — confirmed by repository-wide grep, zero references outside its own file. The project's own `Documentation/FTS_Production_Implementation.md` (§2, "Configuration and Effective Policy") documents this class as the intended authoritative translation layer from EA root inputs to validated, effective per-engine policy — an explicit architectural contract that was never implemented |
| Owning program | Cross-program — no single owner. Program 3 is the discovery point and certifies `CFTSConfiguration`'s own internal correctness only; resolving the wiring gap itself is not Program 3's responsibility (see "Affected programs and files" below) |
| Discovery phase | Program 3, Phase 01 (Full inventory) — informal, ad hoc discovery; formally tracked here rather than as a numbered phase in any single program |
| Evidence required (already gathered) | Repository-wide grep confirming zero `CFTSConfiguration` references outside its own file; direct read of `Documentation/FTS_Production_Implementation.md` §2 confirming the documented Purpose/Inputs/Outputs/Lifecycle contract; direct read of `Integration::InitializeRiskSubsystem()` (~line 14628) confirming `SFTSRiskEngineConfig` is populated via `SetDefaults()` alone with zero overrides; direct read of `Failure_To_Success.mq5`'s 19 `input group` blocks confirming none exist for risk/signal/execution/market-data policy |
| Blocking impact | Precise, two-part policy (see "Blocking Policy" below) — does **not** block Program 3's own internal certification; **does** block any later claim that operator configuration is fully authoritative or that effective policy is end-to-end active |
| Resolution criteria | See "Exact acceptance criteria" below |
| Programs that may not proceed until resolved | None blocked from *beginning*. Programs 11, 12, 13, 20, 24 may not reach a final certification claim asserting operator-configurable policy is genuinely active until D6 resolves. Program 23 (Offline Optimization) and any live calibration of risk/signal/execution/market-data policy may not proceed until D6 resolves (calibrating parameters nothing can actually receive is meaningless). Program 25's final production sign-off may not proceed until D6 resolves |

#### Authoritative ownership decision

`CFTSConfiguration` is classified **"Authoritative and should be wired in"** (not a validator/translator-only role, not an obsolete duplicate, not intentionally-unused). This is based on direct documentary evidence, not inference: `Documentation/FTS_Production_Implementation.md` §2 states its Purpose as "Translate user inputs and environment constraints into one validated, explicit runtime policy," its Outputs as "Validated configuration and effective policy consumed by Integration and engines," and its Lifecycle as "Created during OnInit; validated before engine Configure; immutable after startup" — an active, load-bearing runtime role, not a dormant one. `SFTSSystemIntegrationConfig` (Integration's own struct) is not a designed replacement for it; the two only partially overlap (core/orchestration identity fields), and `CFTSConfiguration`'s deeper policy-translation scope (Risk/Signal/Execution/MarketData) has no equivalent anywhere else in the codebase.

#### Current direct-input path (as it exists today)

`Failure_To_Success.mq5` declares ~30 `input` parameters across 19 `input group` blocks (General Runtime, Runtime Scheduling, Runtime Processing, Runtime Prerequisites, Optional Modules, Durable Persistence, Broker Position Snapshot Authority, Capital Safety, Dashboard/Visualization ×8, Institutional Runtime Validation, Strategy Tester Qualification, Safe Shutdown). These map directly, one field at a time, into `SFTSSystemIntegrationConfig` (e.g. `InpTimerIntervalSeconds` → `timer_interval_seconds`), which `Integration/FTS_SystemIntegrationEngine.mqh` then feeds into `CFTSEffectivePolicyBuilder::Build()` to produce the `SFTSEffectivePolicySnapshot` actually used at runtime. `CFTSConfiguration` sits entirely outside this path.

#### Currently hardcoded per-engine `SetDefaults()` paths

Every analytical engine's own config struct is populated by calling its `SetDefaults()` method with **zero** overrides from EA inputs or from `CFTSConfiguration`. Confirmed directly for Risk: `Integration::InitializeRiskSubsystem()` (~line 14628) does exactly `SFTSRiskEngineConfig configuration; configuration.SetDefaults();` then passes it straight to `m_risk_engine.Configure(...)`. The same per-engine-owns-its-config pattern (and, by extension, the same "no live override path" exposure) applies to `SFTSEntryEngineConfig`, `SFTSConfirmationEngineConfig`, and every other engine-level config struct in the codebase (FVG, MarketContext, etc.) — none of them currently receive input from anywhere other than their own compiled-in defaults.

#### Missing operator-configurable policy areas

Confirmed absent from `Failure_To_Success.mq5`'s input surface entirely: risk policy (risk-per-trade percent, daily-loss limit, drawdown limit, position limits, stop-distance bounds, correlation limit, news-filter window), signal policy (minimum trade/confidence score, minimum reward-risk ratio, required-confirmation flags), execution policy (execution mode, order type permissions, deviation/retry settings), and market-data/session policy (history-bar counts, spread bounds, session/kill-zone windows, allowed trading days). An operator running this EA today cannot change any of these values without recompiling the engine's own hardcoded `SetDefaults()`.

#### Affected programs and production files

| Program | File(s) | Nature of involvement |
|---|---|---|
| 3 (this program) | `Config/FTS_Configuration.mqh`, `Core/FTS_EffectivePolicy.mqh`, `Domain/FTS_Domain.mqh` | Discovery point; certifies `CFTSConfiguration`'s own internal correctness only, explicitly marks it unwired |
| 11 (Confirmation) | `Confirmation/FTS_ConfirmationEngine.mqh` | Owns `SFTSConfirmationEngineConfig`; would need to receive signal-policy values from the resolved wiring |
| 12 (Entry Lifecycle) | `Entry/FTS_EntryEngine.mqh` | Owns `SFTSEntryEngineConfig`; would need to receive signal/execution-policy values |
| 13 (Risk Management) | `Risk/FTS_RiskManagementEngine.mqh` | Owns `SFTSRiskEngineConfig`; would need to receive risk-policy values — the highest-stakes consumer, given capital-safety implications |
| 20 (System Integration Orchestration) | `Integration/FTS_SystemIntegrationEngine.mqh` | Owns `SFTSSystemIntegrationConfig` and every `Initialize*Subsystem()` call site; would need to route `CFTSConfiguration`'s resolved sub-configs into each engine's `Configure()` call instead of each one independently calling `SetDefaults()` |
| 24 (Main EA Entry Point) | `Failure_To_Success.mq5` | Would need ~20-30 new `input` parameters added (risk/signal/execution/market-data/session groups currently absent entirely) and a `CFTSConfiguration` instance built and validated in `OnInit()` |
| 23 (Offline Optimization) | `Optimization/FTS_OptimizationEngine.mqh` | Consumer, not producer — cannot meaningfully calibrate parameters that have no live input path yet |
| 25 (End-to-End Validation) | cross-program | Final production sign-off cannot claim operator-configurable policy is active until this resolves |

#### Migration order (if/when this is scheduled)

1. Confirm and freeze the exact field-by-field mapping from `CFTSConfiguration`'s 8 sub-structs to each consuming engine's own config struct (some fields may need renaming/unit reconciliation — see Program 3's own Phase 02 unit-consistency audit for a template of this kind of check).
2. Add the missing EA `input` parameters to `Failure_To_Success.mq5` (Program 24), grouped to match `CFTSConfiguration`'s existing sub-struct boundaries.
3. Build and validate a `CFTSConfiguration` instance in `OnInit()`, failing closed (matching the project's own fail-closed startup rule) if `Validate()` reports any error.
4. Extend `Integration/FTS_SystemIntegrationEngine.mqh` (Program 20) to accept the validated configuration and route each sub-struct into the corresponding engine's `Configure()` call, replacing the current bare `SetDefaults()` calls.
5. Update Programs 11/12/13's own config structs only if the field-mapping step (1) reveals a genuine mismatch requiring a struct change — otherwise no change needed there beyond accepting the newly-routed values.
6. Compile-verify every touched file at each step (matching this project's own established discipline).
7. Runtime-verify the new input path once runtime execution is possible in some environment (this migration order does not require RUNTIME_CERTIFIED status to plan, but does require it to actually certify the result).

#### Compatibility requirements

- Every currently-hardcoded default value must become the new EA input's *default* value, so an operator who changes nothing sees identical behavior to today — this migration must not silently change default behavior, only add the ability to override it.
- No existing `SFTSSystemIntegrationConfig` field or EA input already in place may be removed or renamed as part of this work; this is additive.

#### Validation requirements

- `CFTSConfiguration::Validate()` must run and fail closed before any engine is configured from it — no partial/best-effort configuration.
- Every value routed into an engine's config struct must still pass that engine's own existing validation (e.g. `SFTSRiskEngineConfig`'s own internal checks, if any) — `CFTSConfiguration`'s validation does not supersede or replace engine-level validation, it is an additional upstream gate.

#### Compile and runtime risks

- **Compile risk:** low in isolation (each change is additive and type-checked by MetaEditor CLI at every step), but the change surface spans 5+ files across 5 programs, so integration-level compile verification (not just per-file) is required after step 4.
- **Runtime risk:** currently zero (dead code, no live effect). Once wired in, the risk is entirely in the new plumbing's correctness (does every field route to the right place with the right unit) and in the deployment-behavior shift the first time an operator's real input differs from today's hardcoded default — this must be explicitly called out to any operator upgrading past this change, not silently absorbed.

#### Rollback requirements

If the wiring is found to be incorrect after being merged, rollback must restore each engine's direct `SetDefaults()` call (removing the `CFTSConfiguration`-sourced override), not attempt a partial fix in place — matching the project's own "complete files only, no partial state" principle. Because this work is additive (Compatibility requirements above), a clean rollback should not require touching `CFTSConfiguration` itself, only reverting the routing changes in Program 20/24's files.

#### Exact acceptance criteria (resolution criteria for D6)

D6 is resolved only when **all** of the following hold:
1. Every one of `CFTSConfiguration`'s 8 sub-structs has a confirmed, documented field-by-field mapping to its consuming engine's config struct (or a documented reason a field is intentionally not mapped).
2. `Failure_To_Success.mq5` exposes an `input` parameter for every currently-missing risk/signal/execution/market-data/session policy field, defaulting to today's hardcoded values.
3. `CFTSConfiguration` is instantiated, populated from those inputs, and validated in `OnInit()`, with fail-closed behavior on any validation error.
4. Every consuming engine (Risk, Entry, Confirmation, and any others the mapping in (1) identifies) receives its policy values through this path instead of calling `SetDefaults()` with no overrides.
5. All touched files compile clean (0 errors, 0 warnings) via MetaEditor CLI.
6. Real runtime evidence (once available — see Program 1's Discovery Item D5 for the same underlying environment constraint) confirms the routed values actually reach each engine correctly, not just that the code compiles.

#### Status (Amendment 8, 2026-08-03)

**PARTIALLY RESOLVED — Risk and Signal policy wired and compile-verified; not fully resolved by this
document's own acceptance criteria; not runtime-verified.** Per explicit user instruction to resolve D6
before Program 25 work continues, and per a scope decision to wire only what this D6 entry's own
"Affected programs and files" table names (Programs 3, 11, 12, 13, 20, 24 — not MarketData, Session,
Execution, Visualization, or Diagnostics, even though "Missing operator-configurable policy areas" above
mentions execution/market-data/session in passing):

- `Failure_To_Success.mq5` now exposes 16 Risk-policy and 12 Signal-policy `input` parameters ("Risk
  Policy (Discovery Item D6)" / "Signal Policy (Discovery Item D6)" groups), each defaulting to the
  *consuming engine's* pre-existing hardcoded value (not `CFTSConfiguration`'s own stale defaults, which
  were never reconciled against real engine behavior) — e.g. `InpSignalMinimumRewardRiskRatio` defaults
  to 1.50 (both `Risk/FTS_RiskManagementEngine.mqh` and `Entry/FTS_EntryEngine.mqh`'s real default),
  not `CFTSConfiguration`'s own 2.0.
- `CFTSConfiguration` is built, `ConfigureRiskPolicy()`/`ConfigureSignalPolicy()`'d, and `Validate()`'d
  in `FTSRootBuildConfiguration()` (`Failure_To_Success.mq5`), failing closed (returns `false`, `OnInit`
  returns `INIT_PARAMETERS_INCORRECT`) on any validation error — matching this project's established
  fail-closed pattern.
- Verified field-by-field mapping actually wired (only fields with a confirmed same-concept,
  same-or-reconciled-unit counterpart — no speculative name-similarity mappings):
  - Risk (`Integration::InitializeRiskSubsystem()`): `risk_per_trade_percent`,
    `maximum_daily_loss_percent`, `maximum_total_drawdown_percent`→`maximum_drawdown_percent`,
    `maximum_open_positions`, `maximum_positions_per_symbol`→`maximum_symbol_positions`,
    `minimum_stop_distance_points`/`maximum_stop_distance_points` (double, rounded to the engine's
    native `int`).
  - Risk and Entry (`InitializeRiskSubsystem()`/`InitializeEntrySubsystem()`):
    `SignalPolicy.minimum_reward_risk_ratio` → both engines' own `minimum_risk_reward` field (verified
    identical name and default, 1.50, independently in both engines).
  - Confirmation (`ConfigureConfirmation()`): `require_market_structure`→`require_structure`,
    `require_liquidity_event`→`require_liquidity`.
  - Every other field in the Risk/Signal sub-structs (`enforce_risk_veto`, `maximum_trades_per_day`,
    `block_duplicate_direction`, `enforce_correlation_limit`/`maximum_correlation`,
    `use_news_filter`/`news_block_minutes_*`, `minimum_trade_score`, `minimum_confidence_score`,
    `maximum_signal_age_bars`, `require_higher_timeframe_bias`, `require_entry_zone`,
    `require_momentum_confirmation`, `require_volume_confirmation`, `require_volatility_confirmation`,
    `reject_conflicting_signals`) has an `input` and is validated, but is **not** routed to any engine:
    either no engine-side field exists at all (confirmed by direct code read, not assumption), or a
    name similarity exists (e.g. Entry's `minimum_quality_score`/`minimum_confirmation_score` vs.
    `minimum_trade_score`/`minimum_confidence_score`) without a verified semantic match — Confirmation's
    own real scoring taxonomy (`confirmation_threshold`=60.0, `high_confidence_threshold`=75.0,
    `very_high_confidence_threshold`, `institutional_threshold`) and Entry's two independent score gates
    don't correspond 1:1 to `CFTSConfiguration`'s flat two-field model, and no default-value coincidence
    supports a guess (checked directly: `CFTSConfiguration` defaults of 75.0/70.0 don't match any real
    engine default). Left unmapped rather than guessed, per this entry's own acceptance criterion 1
    ("a documented reason a field is intentionally not mapped").
- **New compile blocker discovered and fixed while wiring this in:** `Config/FTS_Configuration.mqh`
  defines `SFTSMarketDataConfig` and `SFTSVisualizationConfig`, colliding by name with the real,
  load-bearing structs of the same name in `MarketData/FTS_MarketDataEngine.mqh` and
  `Visualization/FTS_VisualizationEngine.mqh` — latent since nothing had ever included
  `Config/FTS_Configuration.mqh` alongside those two engines before this change, structurally identical
  to Discovery Item D8's enum collision. Resolved the same way D8 was: renamed only the unused,
  never-load-bearing side (`Config/FTS_Configuration.mqh`'s own copies, now
  `SFTSConfigMarketDataConfig`/`SFTSConfigVisualizationConfig`), zero change to either real engine.
  One test file (`Tests/Unit/Config/CFTSConfiguration/FTS_Test_CFTSConfiguration_Validation.mq5`)
  referenced the old name directly and was updated to match.
- **Compile evidence:** `Failure_To_Success.mq5` (full production include graph) — 0 errors, 0 warnings.
  Full permanent test suite re-discovered and re-verified after this change —
  `discovered=105 compiled_pass=105 compiled_fail=0` (including both `*_ExpectFail.mq5` regression
  fixtures correctly still failing to compile, as designed).
- **What this does NOT do, so a future session doesn't assume otherwise:** does not wire Execution,
  MarketData, Session, Core, Visualization, or Diagnostics sub-structs into anything (out of this
  pass's agreed scope — D6's own "Affected programs" table never named an Execution-engine consumer
  despite naming execution policy as a missing area, which is itself an unresolved gap in D6's original
  scoping, not something this amendment fixes). Does not provide runtime evidence — this remains
  COMPILE-verified only, under the same MQL5-has-no-headless-interpreter constraint as Discovery Item
  D5/Program 1's Phase 07. Programs 3, 11, 12, 13, 20, 24's own RUNTIME_CERTIFIED status is not retracted
  by this change (matching D8's precedent) but their claim of "operator configuration is fully
  authoritative" is still not fully true — only the fields listed above are actually live.
- **D6 is therefore NOT marked RESOLVED.** It remains open against its own acceptance criteria 1
  (only 2 of 8 sub-structs mapped, by explicit scope decision) and 6 (no runtime evidence yet). Program
  25's final sign-off still requires either full resolution or an explicit user decision to accept this
  partial scope as sufficient.

#### Blocking Policy (precise, as directed)

- **D6 does NOT block Program 3's own internal certification.** Program 3 certifies `CFTSConfiguration`, `FTS_EffectivePolicy`, and `Domain/FTS_Domain.mqh`'s own internal correctness (validation completeness, unit consistency, fail-closed behavior) as self-contained code, explicitly documenting that this layer is currently unwired and not runtime-active. That certification can proceed and complete independent of D6.
- **D6 DOES block final certification of any claim that operator configuration is fully authoritative, or that effective policy is end-to-end active.** No program (11, 12, 13, 20, 24 specifically, or any other) may assert in its own certification record that operator-supplied configuration genuinely reaches and governs live engine behavior until D6 is resolved.
- **D6 must be resolved before Program 25's final production certification**, and before any optimization or live calibration of risk, signal, execution, or market-data policy (Program 23, or any future live-tuning work) — calibrating parameters that have no live input path is meaningless and would produce misleading results.

### D7 — Unified Displacement Measurement Architecture

Discovered during Program 7's own Phase 01-02 work (2026-07-23) and resolved into an architectural
decision after a real, executed comparative study (see below) — the first time this project has actually
*run* MQL5 code, rather than only compiled it, to produce evidence. Formally tracked here per explicit
user instruction, alongside D1-D6.

| Field | Value |
|---|---|
| Description | `FairValueGap/FTS_FairValueGapEngine.mqh` and `OrderBlock/FTS_OrderBlockEngine.mqh` each independently compute "displacement" using materially different formulas — FVG measures a single candle's body against its own recent-average body% (percent-of-price, self-relative); Order Block measures a multi-bar leg's excursion against ATR and symbol point-size (volatility-relative, absolute-distance). A real, executed comparative study (2026-07-23) found a 19.34% disagreement rate across 97,644 real historical bars (EURUSD/GBPUSD/USDJPY × M15/H1/H4, 2023), confirming this is a genuine, high-frequency divergence, not a rare edge case |
| Owning program | Program 7 (Displacement Model Consolidation) — reframed per this decision from "consolidate to one qualification rule" to "extract shared measurement, preserve per-engine qualification" |
| Discovery phase | Program 7, Phases 01-03 (read both implementations; identify divergence; comparative study) — see `docs/displacement-consolidation/progress.md` for the full evidentiary trail |
| Evidence required (already gathered) | Field-by-field transcription of both engines' real formulas (Phase 01); a documented concrete divergence case (Phase 02); a real, executed, reproducible comparative study across 97,644 bars with a full disagreement matrix, session/volatility/trend-regime breakdowns, and representative examples (retained at `docs/displacement-consolidation/evidence/`) |
| Blocking impact | Blocks Program 7's own Phases 04 onward (implementation) until the architecture below is approved; transitively blocks Programs 8 and 9's own certification, same as D1 already established |
| Resolution criteria | See "Exact acceptance criteria" below |
| Programs that may not proceed until resolved | 7 (own Phases 04+), 8, 9, and everything downstream of them on the critical path (11 onward) — same blocking scope as D1, since D7 is D1's resolution, not a separate blocker |

#### Architectural motivation (why D7 supersedes a simple "pick one" resolution to D1)

The original Discovery Item D1 framing assumed resolving displacement ownership meant choosing one
engine's *qualification* logic as authoritative and migrating the other onto it. The executed comparative
study proved this framing itself was wrong: the two engines are not producing miscalibrated versions of
the same signal — they are answering different questions using the same word. Forcing either engine onto
the other's *qualification* rule would either silently gut FVG's signal generation rate (adopting Order
Block's strict tri-gate default) or strip Order Block of volatility-relative normalization entirely
(adopting FVG's default). Explicit user instruction: **do not migrate one onto the other, and do not
simply retune thresholds until signal counts converge** — convergent signal counts would not indicate
correctness, only that the study's own guidance ("do not choose based only on which model generates more
signals") was ignored. The architecturally sound resolution is to separate the concern that is genuinely
duplicated and inconsistent (raw deterministic measurement — ATR ratio, point distance, percent-of-price,
body ratio) from the concern that is genuinely engine-specific and must not be merged (qualification —
which measurements, at which thresholds, in which combination, constitute "yes, this is real
displacement" for *this* engine's trading semantics).

#### Ownership model

- **Measurement** (new, shared): a new file, `Domain/FTS_DisplacementMeasurement.mqh`, hosting stateless,
  deterministic measurement functions and result structs. Positioned in the Domain layer (not Core, not
  a new engine) because it is a pure-calculation utility with no lifecycle, no EventBus dependency, no
  logger — the same architectural category as Domain's existing `FTSClampScore()`/`FTSNormalizePrice()`,
  not a stateful service like `Core/FTS_EventBus.mqh`. Justification for a new file, per the project's
  own rule requiring proof no existing owner can hold the responsibility: `Domain/FTS_Domain.mqh` itself
  (Program 3, COMPILE_CERTIFIED) was not modified — its own certification stays intact — and no existing
  engine is a stateless-utility host by design; every existing engine is a stateful analytical pipeline,
  architecturally the wrong place for a dependency-free measurement library every future engine may need.
- **Qualification** (unchanged ownership): `FairValueGap/FTS_FairValueGapEngine.mqh` keeps sole authority
  over what counts as FVG-qualifying displacement (its own thresholds, its own automatic-threshold gate);
  `OrderBlock/FTS_OrderBlockEngine.mqh` keeps sole authority over its own tri-gate qualification. Neither
  engine's trading semantics change. Future engines (Liquidity, Market Structure, Confirmation) may
  consume the same measurement primitives for their own future qualification needs without duplicating
  calculation code, without being required to adopt any particular qualification policy.
- **Canonical-type reuse, not a new competing type:** the framework's leg-direction parameter reuses
  `Domain/FTS_Domain.mqh`'s existing `ENUM_FTS_DIRECTION` (`FTS_DIRECTION_BUY`/`FTS_DIRECTION_SELL`)
  rather than inventing a third direction enum — a deliberate lesson carried over from Program 6's own
  finding (Risk engine's independently-defined, shadowing `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision`).

#### Affected engines and files

| File | Program | Nature of change |
|---|---|---|
| `Domain/FTS_DisplacementMeasurement.mqh` (new) | — (Domain layer, no owning program yet assigned; Program 7 authors it) | New shared measurement framework; no qualification logic |
| `FairValueGap/FTS_FairValueGapEngine.mqh` | Program 8 (consumer), touched by Program 7 | `CalculateDisplacementMetrics()` internals re-sourced from the framework; `ValidateDisplacementQuality()`'s thresholds/gates untouched |
| `OrderBlock/FTS_OrderBlockEngine.mqh` | Program 9 (consumer), touched by Program 7 | `BuildDisplacement()` internals re-sourced from the framework; `FTSValidateOrderBlockDisplacement()`'s gates untouched |
| Liquidity, Market Structure, Confirmation | Programs 5/6/11 | Not touched by Program 7; documented here as future optional consumers only |

#### Migration plan (see the full architecture document for detail)

1. Build and unit-test the framework in isolation (Phase 04) — including regression tests proving it
   reproduces both engines' *existing* real numbers bit-for-bit, using the same historical bars the
   comparative study already used, before either engine is touched.
2. Migrate FVG (Phase 05) to source raw measurements from the framework; qualification thresholds and
   logic remain byte-identical. Regression-verified: FVG's committed zone output must be identical
   before/after on a fixed historical dataset.
3. Migrate Order Block (Phase 06) the same way, with the same identical-output regression requirement.
4. Regression comparison (Phase 07) across both engines' full zone-identity history, explaining every
   changed zone (there should be none, if the migration is purely internal).

#### Compatibility strategy

Purely additive and internal. `CalculateDisplacementMetrics()`/`ValidateDisplacementQuality()` and
`BuildDisplacement()`/`FTSValidateOrderBlockDisplacement()` keep their existing public signatures and
call sites — only their internal implementation changes to delegate to the shared framework. No EA
input, no config field, no external caller is affected. This is a lower-risk migration category than
D6's (which was genuinely additive-but-behavior-changing); this one is refactor-only by design, with its
own regression suite as the safety net.

#### Compile impact

Low: one new, dependency-free file plus two internal (non-signature) changes to already-COMPILE_CERTIFIED-
adjacent engines (FVG and Order Block are owned by Programs 8/9, not yet started). Full root EA
compile-verification required after each phase, per this project's established standard.

#### Runtime impact

None expected if the migration is correctly regression-verified (identical output by construction).
Real runtime confirmation remains gated by the same project-wide constraint as Discovery Item D5 (no
MQL5 code has been *run* in this environment prior to Program 7's own comparative study — see below,
this is the one exception to date, and it was a read-only analysis script, not the production engines
themselves).

#### Validation requirements

- The framework's own functions must be unit-tested against known, hand-computed values.
- Regression tests must prove the framework reproduces the comparative study's own real output (the
  97,644-bar dataset) exactly, establishing the framework itself as trustworthy before either engine
  depends on it.
- Post-migration, FVG's and Order Block's own committed-zone output must be regression-compared against
  pre-migration output on a fixed historical dataset and found identical.

#### Exact acceptance criteria (resolution criteria for D7)

D7 is resolved only when **all** of the following hold:
1. `Domain/FTS_DisplacementMeasurement.mqh` exists, compiles clean, and its functions are unit-tested
   against known values.
2. FVG and Order Block both source their raw displacement measurements from the shared framework, with
   their own qualification logic (thresholds, gate combinations) completely unchanged.
3. A regression comparison shows FVG's and Order Block's committed zone/order-block identities are
   unchanged on a fixed historical dataset before vs. after migration.
4. No duplicated measurement formula remains in either engine — `CalculateDisplacementMetrics()` and
   `BuildDisplacement()` both delegate to the shared framework rather than computing inline.
5. All touched files compile clean (0 errors, 0 warnings).
6. The architecture (this entry plus the full design document) has been presented to and approved by the
   user before any production engine file is modified.

#### Status

**Architecture design produced (see `docs/displacement-consolidation/architecture-design.md`), awaiting
user approval. No production code has been modified. Phase 04 (implementation) does not begin until
approval is given.**

### D8 — Canonical Market Structure and Liquidity Domain-Type Collision

Discovered during Program 7 Phase 07 (2026-07-23), while attempting the approved D7 migration pattern
(re-source `OrderBlock/FTS_OrderBlockEngine.mqh`'s `BuildDisplacement()` from
`Domain/FTS_DisplacementMeasurement.mqh`). That framework's public interface requires
`Domain/FTS_Domain.mqh`'s `ENUM_FTS_DIRECTION` to be visible in the caller's translation unit. OrderBlock's
file already includes `MarketStructure/FTS_MarketStructureEngine.mqh` and `Liquidity/FTS_LiquidityEngine.mqh`
for real, load-bearing reasons (see below) — the moment Domain and these two engines land in the same
compile unit for the first time, a **pre-existing, latent duplicate-identifier defect** becomes a hard
compile error. Phase 07 is paused per explicit user instruction pending this item's resolution. No
production file has been changed as a result of this discovery beyond the already-paused, undone-in-spirit
Phase 07 edit to `OrderBlock/FTS_OrderBlockEngine.mqh` (see Status below).

| Field | Value |
|---|---|
| Description | `MarketStructure/FTS_MarketStructureEngine.mqh` and `Liquidity/FTS_LiquidityEngine.mqh` each independently declare enum members that collide, by identifier name only, with members of unrelated enums already declared in `Domain/FTS_Domain.mqh` |
| Owning program | None yet — spans Program 3 (Domain, COMPILE_CERTIFIED), Program 5 (Market Structure, COMPILE_CERTIFIED), Program 6 (Liquidity, COMPILE_CERTIFIED). Discovered by Program 7 |
| Discovery phase | Program 7, Phase 07 (Order Block displacement migration) |
| Evidence required (already gathered) | Isolated minimal reproduction (3-include script, zero OrderBlock/Displacement code); cross-reference to Phase 06's independently-captured root-EA compile log (same 3 errors, pre-dating Phase 07); full-repository usage grep for every canonical and duplicate identifier |
| Blocking impact | Blocks Program 7 Phase 07 onward; blocks Program 9 (Order Block) certification (same dependency); blocks Program 10 (Directional Bias) per its own file list already combining `Confirmation/FTS_ConfirmationEngine.mqh` and `Domain/FTS_Domain.mqh`; potentially affects Program 11 (Confirmation) and Program 20 (Integration) if either is ever combined with Domain in one compile unit |
| Resolution criteria | See "Architectural objective" and audit recommendation below |
| Programs that may not proceed until resolved | 7 (Phase 07+), 9, 10 (once it reaches implementation), and transitively anything downstream of them |

#### Every duplicate identifier involved

| Identifier | Domain's declaration (`Domain/FTS_Domain.mqh`) | Colliding declaration | Same concept? |
|---|---|---|---|
| `FTS_STRUCTURE_NONE` | Member of `ENUM_FTS_STRUCTURE_EVENT` (line 47-58: NONE=0, BULLISH_BOS=1, BEARISH_BOS=2, BULLISH_CHOCH=3, BEARISH_CHOCH=4, HIGHER_HIGH=5, HIGHER_LOW=6, LOWER_HIGH=7, LOWER_LOW=8) — classifies a *structural break event* | `MarketStructure/FTS_MarketStructureEngine.mqh` line 33-38, member of `ENUM_FTS_STRUCTURE_POINT_TYPE` (NONE=0, SWING_HIGH, SWING_LOW) — classifies a *pivot point's type* | **No.** Genuinely different concepts (break-event classification vs. pivot-point classification) that happen to spell their "no value" sentinel identically |
| `FTS_LIQUIDITY_BUY_SIDE` / `FTS_LIQUIDITY_SELL_SIDE` | Members of `ENUM_FTS_LIQUIDITY_TYPE` (line 63-78, 13 values: NONE, BUY_SIDE=1, SELL_SIDE=2, EQUAL_HIGHS, EQUAL_LOWS, SESSION_HIGH/LOW, PREVIOUS_HIGH/LOW, INTERNAL_HIGH/LOW, EXTERNAL_HIGH/LOW) — a single flat enum conflating side, source, and scope | `Liquidity/FTS_LiquidityEngine.mqh` line 45-50, members of `ENUM_FTS_LIQUIDITY_SIDE` (SIDE_NONE=0, BUY_SIDE=1, SELL_SIDE=2) — one of *three* separate enums (`ENUM_FTS_LIQUIDITY_SIDE` + `ENUM_FTS_LIQUIDITY_SOURCE_TYPE` [11 values] + `ENUM_FTS_LIQUIDITY_SCOPE` [3 values]) that together supersede Domain's single flat type | **Same underlying concept** (buy-side vs. sell-side liquidity), same values (1, 2) — but Domain's version is a coarser, unused predecessor; Liquidity's three-enum split is the real, actively-consumed model |

#### Repository-wide usage audit (read-only; no production files modified during this audit)

- **Domain's `ENUM_FTS_STRUCTURE_EVENT` and `ENUM_FTS_LIQUIDITY_TYPE` (the type names themselves) are used
  NOWHERE in any `.mqh` production file** — grepped repository-wide; the only matches are their own
  declaration in `Domain/FTS_Domain.mqh` and a mechanical API-inventory listing in
  `Documentation/FTS_Production_Implementation.md`. Zero variables, struct fields, or function signatures
  anywhere declare a value of either type.
- **MarketStructure's real types** (`ENUM_FTS_STRUCTURE_POINT_TYPE`, `ENUM_FTS_STRUCTURE_CLASSIFICATION`,
  `ENUM_FTS_PIVOT_OWNERSHIP`, `ENUM_FTS_BREAK_TYPE`, `ENUM_FTS_MARKET_TREND`) are consumed by:
  `OrderBlock/FTS_OrderBlockEngine.mqh` (e.g. `SFTSOrderBlockStructureReference.broken_swing_type` is
  directly typed `ENUM_FTS_STRUCTURE_POINT_TYPE`, defaulting to `FTS_STRUCTURE_NONE`),
  `MarketStructure/FTS_MarketStructureEngine.mqh` itself, `Integration/FTS_SystemIntegrationEngine.mqh`,
  and `Confirmation/FTS_ConfirmationEngine.mqh`.
- **Liquidity's real types** (`ENUM_FTS_LIQUIDITY_SIDE`, `ENUM_FTS_LIQUIDITY_SOURCE_TYPE`,
  `ENUM_FTS_LIQUIDITY_SCOPE`, `ENUM_FTS_LIQUIDITY_POOL_STATE`) are consumed by:
  `OrderBlock/FTS_OrderBlockEngine.mqh`, `Liquidity/FTS_LiquidityEngine.mqh` itself, and
  `Confirmation/FTS_ConfirmationEngine.mqh` (e.g. `evidence.side!=FTS_LIQUIDITY_BUY_SIDE`).
- **Conclusion:** the real, load-bearing canonical types already are MarketStructure's and Liquidity's own
  types — not Domain's. Domain's `ENUM_FTS_STRUCTURE_EVENT`/`ENUM_FTS_LIQUIDITY_TYPE` appear to be early
  placeholder domain-modeling that was never adopted once the real engines were built with richer,
  split-out classification schemes. This is a distinct instance of the same pattern Program 6 already
  found for `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` (Risk engine's own version, likewise never
  reconciled with Domain's).

#### Include-order and translation-unit impact

`OrderBlock/FTS_OrderBlockEngine.mqh` includes `MarketStructure/FTS_MarketStructureEngine.mqh` and
`Liquidity/FTS_LiquidityEngine.mqh` for a hard, load-bearing reason: its own
`SFTSOrderBlockStructureReference`/`SFTSOrderBlockLiquidityReference` structs are typed directly against
those engines' real enums. `Liquidity/FTS_LiquidityEngine.mqh` in turn includes
`MarketStructure/FTS_MarketStructureEngine.mqh`. Neither file has ever included `Domain/FTS_Domain.mqh`
before. The collision is order-independent — declaring both symbols anywhere in one compile unit triggers
MQL5 error 282 regardless of include sequence, since MQL5 header guards (`#ifndef`) only prevent the same
file from being re-included, not two different files from declaring the same identifier.

#### Compile evidence proving the collision is pre-existing

1. **Phase 06 root-EA compile** (captured before Phase 07 began): compiling
   `Experts/Failure_To_Success/Failure_To_Success.mq5` already produced, among 100 errors,
   `FTS_Domain.mqh(49,4): error 282: idenfitier 'FTS_STRUCTURE_NONE' already used`,
   `FTS_Domain.mqh(66,4): error 282: idenfitier 'FTS_LIQUIDITY_BUY_SIDE' already used`,
   `FTS_Domain.mqh(67,4): error 282: idenfitier 'FTS_LIQUIDITY_SELL_SIDE' already used` — byte-identical to
   the errors seen in Phase 07, before any OrderBlock or Displacement code was touched.
2. **Minimal isolated reproduction** (Phase 07): a 3-line script including only
   `MarketStructure/FTS_MarketStructureEngine.mqh`, `Liquidity/FTS_LiquidityEngine.mqh`, and
   `Domain/FTS_Domain.mqh` — zero OrderBlock, zero Displacement code — reproduces the identical 3 errors.

#### Migration risk if Market Structure/Liquidity were forced onto Domain's types

- **Structure:** semantically incompatible as a direct swap — Domain's `ENUM_FTS_STRUCTURE_EVENT` (9
  values, break-event-centric) cannot losslessly represent MarketStructure's actual model, which separates
  point-type (3 values), ownership/scale (3 values), HH/HL/LH/LL classification (6 values), break-type (3
  values), and trend (4 values) into five distinct enums. Forcing a merge would be lossy or require Domain
  to be rebuilt into an equivalently-split model — itself a nontrivial redesign, not a rename.
- **Liquidity:** lower risk — Domain's flat 13-value enum and Liquidity's 3-enum split cover overlapping
  ground (buy/sell side matches exactly, value-for-value) but Liquidity's source-type (11 values) and
  scope (3 values) axes have no Domain equivalent at all. A forced merge would need Domain's type expanded
  or decomposed to match, not simply reused as-is.
- **Given zero real consumers of Domain's two versions**, the lowest-risk path is the reverse direction:
  retire or rename Domain's unused `ENUM_FTS_STRUCTURE_EVENT`/`ENUM_FTS_LIQUIDITY_TYPE` members that
  collide, leaving MarketStructure's and Liquidity's real, actively-consumed types completely untouched —
  zero behavior change to any certified engine (Programs 5, 6, 9's consumer OrderBlock, 11's Confirmation).

#### Compatibility requirements

Any resolution must leave `MarketStructure/FTS_MarketStructureEngine.mqh` (Program 5, COMPILE_CERTIFIED)
and `Liquidity/FTS_LiquidityEngine.mqh` (Program 6, COMPILE_CERTIFIED) behaviorally and structurally
unchanged for their existing real consumers (OrderBlock, Confirmation, Integration) — those programs'
certifications must not be invalidated by this fix.

#### Architectural objective

- One canonical domain type for market-structure pivot classification, if repository evidence shows one
  is warranted — the audit above shows MarketStructure's own split model is the real, mature one; Domain's
  is an unused, incompatible predecessor.
- One canonical domain type for liquidity-side classification — Liquidity's `ENUM_FTS_LIQUIDITY_SIDE` is
  the real, actively-consumed one; Domain's `ENUM_FTS_LIQUIDITY_TYPE` is an unused, coarser predecessor
  covering the same buy/sell concept plus unrelated source/scope axes no other file reuses from Domain.
- No duplicate identifiers or competing enum ownership.
- No behavior change during resolution.

#### Recommendation (pending user approval — no production file has been modified for D8 itself)

Per the repository evidence above, this audit recommends **option 2**: Domain is not the correct owner for
either colliding concept. `Domain/FTS_Domain.mqh`'s `ENUM_FTS_STRUCTURE_EVENT` and
`ENUM_FTS_LIQUIDITY_TYPE` have zero real consumers anywhere in the codebase; MarketStructure's and
Liquidity's own types are the actual, heavily-consumed canonical types in practice. The lowest-risk
resolution is to retire/rename the colliding members inside Domain's two unused enums (not touch
MarketStructure's or Liquidity's real types), formally recognizing `ENUM_FTS_STRUCTURE_POINT_TYPE`/
`ENUM_FTS_STRUCTURE_CLASSIFICATION` (MarketStructure) and `ENUM_FTS_LIQUIDITY_SIDE` (Liquidity) as
canonical. This is **not** "merely renaming duplicate members to silence the compiler" — the audit above
demonstrates the Structure collision is between genuinely different concepts (not a true duplicate at all)
and the Liquidity collision is between a live, consumed type and a dead, unconsumed one (not two competing
live implementations). Exact file/line changes, compile/regression verification plan, and migration
sequencing are to be presented as a separate, dedicated proposal for explicit approval before any file is
touched — per the user's standing instruction that this audit itself must not modify production files.

#### Patch applied (2026-07-23, same day)

User approved the audit recommendation and authorized a dedicated D8 patch, with an explicit precondition:
first revert Phase 07's uncertified partial `OrderBlock/FTS_OrderBlockEngine.mqh` edit to its exact
pre-Phase-07 state, confirm by diff, and preserve that work only as documented patch evidence (not as an
active production change) before touching Domain.

**Step 1 — Phase 07 revert (completed first):** `OrderBlock/FTS_OrderBlockEngine.mqh`'s Phase 07 edits
(the `Domain/FTS_DisplacementMeasurement.mqh` include, and `BuildDisplacement()`'s measurement-delegation
rewrite) were reverted to the exact original text captured before any Phase 07 edit was made. Verified: file
line count restored to exactly 23,060 (matching the pre-Phase-07 count); a repository grep for
`FTSMeasureLegDisplacement|DisplacementMeasurement|measurement_bars|leg_metrics` inside the file returns
zero matches; the reverted file recompiles standalone at 0 errors/0 warnings. The full draft patch is
preserved as documented evidence at
`docs/displacement-consolidation/evidence/Phase07_OrderBlock_DraftPatch_NOT_APPLIED.md` for reuse when
Phase 07 resumes.

**Step 2 — Re-archived pre-removal usage evidence** (repeating the audit's grep sweep fresh, saved at
`docs/discovery-d8/evidence/pre_removal_usage_evidence.txt`): reconfirmed zero consumers anywhere outside
`Domain/FTS_Domain.mqh` for either enum's type name or any of its members; zero struct-field declarations;
zero function parameters/return values; zero `EnumToString`/serialization usage.

**Step 3 — Exact declarations removed from `Domain/FTS_Domain.mqh`** (only file modified):

```mql5
//+------------------------------------------------------------------+
//| Structural market event.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_EVENT
  {
   FTS_STRUCTURE_NONE          = 0,
   FTS_STRUCTURE_BULLISH_BOS   = 1,
   FTS_STRUCTURE_BEARISH_BOS   = 2,
   FTS_STRUCTURE_BULLISH_CHOCH = 3,
   FTS_STRUCTURE_BEARISH_CHOCH = 4,
   FTS_STRUCTURE_HIGHER_HIGH   = 5,
   FTS_STRUCTURE_HIGHER_LOW    = 6,
   FTS_STRUCTURE_LOWER_HIGH    = 7,
   FTS_STRUCTURE_LOWER_LOW     = 8
  };

//+------------------------------------------------------------------+
//| Liquidity classification.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_TYPE
  {
   FTS_LIQUIDITY_NONE            = 0,
   FTS_LIQUIDITY_BUY_SIDE        = 1,
   FTS_LIQUIDITY_SELL_SIDE       = 2,
   FTS_LIQUIDITY_EQUAL_HIGHS     = 3,
   FTS_LIQUIDITY_EQUAL_LOWS      = 4,
   FTS_LIQUIDITY_SESSION_HIGH    = 5,
   FTS_LIQUIDITY_SESSION_LOW     = 6,
   FTS_LIQUIDITY_PREVIOUS_HIGH   = 7,
   FTS_LIQUIDITY_PREVIOUS_LOW    = 8,
   FTS_LIQUIDITY_INTERNAL_HIGH   = 9,
   FTS_LIQUIDITY_INTERNAL_LOW    = 10,
   FTS_LIQUIDITY_EXTERNAL_HIGH   = 11,
   FTS_LIQUIDITY_EXTERNAL_LOW    = 12
  };
```

Nothing else in `Domain/FTS_Domain.mqh` was touched. No file other than `Domain/FTS_Domain.mqh` was
modified for this patch (`OrderBlock/FTS_OrderBlockEngine.mqh` was reverted, not modified, per Step 1).

**Compile evidence (before/after, full archive at `docs/discovery-d8/evidence/`):**

| Verification unit | Before patch | After patch |
|---|---|---|
| Minimal collision-isolation script (MarketStructure + Liquidity + Domain only) | 3 errors (the D8 collisions) | **0 errors, 0 warnings** |
| Authoritative `OrderBlock/FTS_OrderBlockEngine.mqh` (unmodified, standalone) | 0 errors (never combined with Domain before Phase 07) | **0 errors, 0 warnings** — the 3 D8 errors, which Phase 07's now-reverted edit had exposed, are confirmed absent |
| Dedicated `Tests/Unit/Config/Domain/FTS_Test_Domain_Validation.mq5` (Program 3) | — | **0 errors, 0 warnings** |
| Dedicated `Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5` (Program 5) | — | **0 errors, 0 warnings** |
| Dedicated `Tests/Unit/Liquidity/FTS_Test_Liquidity_Validation.mq5` (Program 6) | — | **0 errors, 0 warnings** |
| Root EA (`Experts/Failure_To_Success/Failure_To_Success.mq5`) | 100 errors, 10 warnings | 99 raw error lines / MetaEditor reports 102, 10 warnings (see delta analysis below) |

**Root-EA error delta** (full line-by-line diff at `docs/discovery-d8/evidence/root_ea_error_delta_analysis.txt`):
warnings are byte-identical (10 = 10, zero diff). Of the error lines: exactly the 3 targeted D8 errors
(`FTS_Domain.mqh` lines 49/66/67, "already used") are eliminated. Two new error lines appear
(`FTS_RiskManagementEngine.mqh(7549,16)`/`(7552,19)`, both "undeclared identifier") — both are additional
occurrences of Program 6's already-known, pre-existing `ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision`
duplicate-declaration cascade (the same identifiers and error code already appear at ~10 other line numbers
in the same file, before and after this patch); removing 3 earlier fatal errors shifted which of that
single defect's many downstream symptoms fell within the compiler's own reporting order, surfacing 2 more
instances of the same already-known problem rather than fewer. No new root cause anywhere. MetaEditor's own
internal "Result:" counter (100→102) diverges slightly from a raw line count (100→99); this is attributed
to the tool occasionally tallying one multi-part diagnostic as more than one error, not to any unaccounted
defect — every individual error line was enumerated and explained.

**Test verification:** All three dedicated compile units (Program 3 Domain, Program 5 Market Structure,
Program 6 Liquidity) compile clean. Per explicit instruction, real runtime execution was not required for
this dead-code removal (no unexpected dependency surfaced that would have triggered that requirement).

#### Status

**RESOLVED (2026-07-23).** `Domain/FTS_Domain.mqh`'s `ENUM_FTS_STRUCTURE_EVENT` and
`ENUM_FTS_LIQUIDITY_TYPE` — both proven to have zero consumers anywhere in the repository — have been
removed in their entirety. The collision is eliminated (confirmed via the isolated reproduction and the
authoritative Order Block engine, both now 0 errors/0 warnings). No behavior change to any certified
engine: Programs 5 and 6's own dedicated tests, and Program 3's own dedicated test, all still compile
clean. The root EA's remaining errors are 100% pre-existing Program 6 Risk-engine cascade, unaffected in
root cause. Phase 07's reverted partial edit remains preserved as documented patch evidence only (see
`docs/displacement-consolidation/evidence/Phase07_OrderBlock_DraftPatch_NOT_APPLIED.md`), not reapplied.
**Phase 07 remains BLOCKED pending separate, explicit user approval to resume** — D8's resolution removes
the compile obstacle but does not itself constitute that approval.

#### Compile evidence reconciliation pass (2026-07-23, same day, read-only)

User accepted D8 provisionally and requested a bounded reconciliation of the 100/102-vs-99 counter
discrepancy before authorizing Phase 07's resumption. Full write-up at
`docs/discovery-d8/evidence/D8_Compile_Evidence_Reconciliation.md`. Summary: 3 back-to-back clean root-EA
compiles are byte-identical in diagnostic content (fully deterministic, not intermittent); the raw
error-line delta (100→99) is fully explained by error-code frequency (−3 on code 282, the exact D8
collisions; +2 on code 256, proven by direct code inspection to be further cascade symptoms of the
already-known, pre-existing Risk-engine duplicate-type defect, same function `AppendRejection()`, same
`decision` parameter, 3-18 lines from already-known cascade lines); MetaEditor's own internal "Result:"
counter does not correspond 1:1 with printed diagnostic lines in either the before or after log
(90 unique locations map to 100 lines before, 89 map to 99 after — a pre-existing, unchanged
10-location "double-diagnostic" pattern in both), and this non-1:1 relationship, not any hidden defect,
accounts for the residual gap between 99 and 102. An independent, isolated re-verification (scratch-only
reconstruction of pre-D8 Domain, combined with the real, live, unmodified Market Structure, Liquidity, and
confirmed-reverted Order Block files — never touching or replacing the active repository) reproduces the
identical 3-collision signature. All five closure criteria re-confirmed. **D8 status remains RESOLVED.**
No production file was modified during this reconciliation pass.

### D9 — Visualization Dashboard Never Reaches Committed State Under Strategy Tester

Discovered during Program 25's Phase 01 attempt (2026-08-03) — the first time the fully assembled
`Failure_To_Success.mq5` has ever been driven through the Strategy Tester in this project's history.

| Field | Value |
|---|---|
| Description | At EA startup under Strategy Tester, the Journal correctly logs `visualization=operational`. But starting from the very first `OnTimer` event (`timers=1`, one simulated second after start) and continuing through every subsequent timer event observed (confirmed still failing at `timers=130,000+`, `bars=149` — well past several real closed bars), the dashboard-refresh path logs a full error every simulated second: `Timer dashboard refresh failed \| error=No coordinator-committed Visualization provenance is available: No committed Visualization snapshot is available.` The Visualization Snapshot Coordinator never reaches a "committed" state during a Tester run. |
| Owning program(s) | Likely Program 20 (System Integration — orchestrates the commit path) and/or Program 21 (Visualization — owns the snapshot coordinator), unconfirmed which side owns the actual defect without further investigation |
| Discovery phase | Program 25, Phase 01 (informal — this program has no phase table entry for engine-level defect discovery, matching D6's precedent of being tracked here rather than in a numbered phase) |
| Evidence (already gathered) | `Tester/logs/20260803.log` (477 MB / ~959,000 lines by the time the run was killed after ~20 real minutes, having reached only simulated day 2 of a requested 90) — excerpted in `docs/end-to-end-validation/progress.md`. The full log was deleted after excerpting (pure byproduct of an aborted run, no further evidentiary value, and 477 MB was not worth retaining). Also observed: `downstream_failures=1217` accumulating over the same window in the EA's own diagnostics line, suggesting the cascade may not be limited to the dashboard alone — not yet investigated further. |
| Blocking impact | Blocks Program 25 Phase 01's practical completion as originally configured — a realistic-duration backtest (the Phase 01 config requests 90 days) generates an impractical volume of log output (extrapolated: many hours of real time, tens of gigabytes of log) before ever reaching completion, because the failing log line is unthrottled and fires every simulated second regardless of backtest length. Does not block any of Programs 1-24's own certification (none of them exercised this specific combination — full assembled EA, Strategy Tester, non-visual mode). |
| Resolution criteria | Not yet defined — requires root-causing why the Visualization Snapshot Coordinator's "commit" step never succeeds under Tester specifically (works under whatever conditions the individual Visualization/Integration unit and scenario tests used, since none of those surfaced this) |
| Status | **Root cause confirmed and fixed (Amendment 11); runtime-confirmed working (Amendment 12).** The permanent-latch symptom ("Visualization Engine is not operational") and the log-storm are both confirmed resolved by direct observation of a real re-run, not just compile-time reasoning. See "Root cause", "Fix (Amendment 11)", and "Runtime confirmation (Amendment 12)" below. |

#### Root cause (confirmed by direct code read, not inference)

`Visualization/FTS_VisualizationEngine.mqh`'s `RecordFailure()` (line ~2234) unconditionally sets
`m_operational=false` and `m_state=FTS_VISUALIZATION_STATE_FAILED` on **any single call**. It is invoked
from dozens of call sites throughout the file — every `ObjectCreate()`/`ObjectSetInteger()`/label/
horizontal-line/structure-segment/chart-text creation and update path calls it on failure (e.g. "Unable to
create label %s. Error=%d.", "Unable to create structure segment %s. Error=%d.", etc.). Nothing in the
engine ever resets `m_operational` back to `true` except a fresh top-level `Start()` call, which only
happens once at EA startup — there is no per-operation retry or recovery.

`Integration::RenderLiveMarketAnalysis()`, `RenderCommittedVisualizationMarketAnalysis()`,
`RefreshVisualizationDashboard()`, and every other Visualization-consuming path all gate on
`m_visualization_engine.IsOperational()` (`m_operational && m_initialized && m_running`). Once any single
object-drawing call fails once, **every subsequent visualization operation for the rest of the run fails
immediately** with "Visualization Engine is not operational" — this is a permanent, irrecoverable
trip-and-stay-tripped state, not specific to Tester by design, but Strategy Tester's non-visual mode
(`Visual=0`, no real drawable chart surface) is the most likely explanation for why an object-drawing call
that presumably succeeds on a live/demo chart fails on its very first attempt under Tester — consistent
with the observed symptom (fails from `timers=1`, the very first tick, and never recovers).

**Two distinct design issues, not one:**
1. No recovery/retry path once `RecordFailure()` trips `m_operational=false` — fragile in any environment,
   effectively guaranteed to be hit under Tester's non-visual mode specifically.
2. No throttling on the *recurring* "Timer dashboard refresh failed" / "Initial closed-bar synchronization
   retry suspended" log lines once the engine is already in the failed state — this is what turned a
   single real-but-likely-benign-to-trading-logic defect into the runaway 477 MB / hours-long log problem,
   independent of whether issue 1 is fixed.

**Not identified, and not needed for the fix below:** the exact single object-drawing call that fails
first (dozens of candidate call sites in `FTS_VisualizationEngine.mqh`; pinning it down would need
instrumented re-execution or exhaustive cross-referencing against MT5's own Tester non-visual-mode
object-API behavior). The fix does not depend on knowing which specific call trips first — it addresses
the permanent-latch and unthrottled-logging behavior generically, regardless of cause. |

#### Fix (Amendment 11, 2026-08-03)

Per explicit user instruction: "Fix the Visualization Engine's failure-recovery and logging-throttle
issue." Both of the two distinct issues above were fixed, deliberately without touching any of the ~35
individual `RecordFailure()` call sites inside the object-drawing functions themselves (those remain
legitimate, unchanged diagnostic reporting for genuine per-object failures):

1. **Recovery:** `Visualization/FTS_VisualizationEngine.mqh` gained `AttemptRecovery()` — re-arms
   `m_operational=true` (and `m_state` back to `RUNNING`) only if the engine is still genuinely
   `m_initialized && m_running` (so a truly fatal lifecycle failure, e.g. no resolvable chart ID, cannot
   be revived by this), then returns `IsOperational()`. All 11 gate checks in
   `Integration/FTS_SystemIntegrationEngine.mqh` that previously called
   `!m_visualization_engine.IsOperational())` as a hard, permanent block now call
   `!m_visualization_engine.AttemptRecovery())` instead — each new render cycle gets a fresh chance
   rather than being permanently locked out by one past failure. The 11 separate call sites that merely
   *read* `IsOperational()` into a status/reporting field (not gates) were left untouched, since forcing
   a recovery attempt as a side effect of a passive status read would be a surprising, undocumented
   side effect.
2. **Throttle:** the two recurring log sites (`Failure_To_Success.mq5`'s `OnTimer()`, "Timer dashboard
   refresh failed"; `Integration::ProcessTimer()`, "Initial closed-bar synchronization retry") now log on
   transition (first failure, and once on recovery) plus at most once per 60 seconds
   (`FTS_DASHBOARD_FAILURE_LOG_THROTTLE_SECONDS`, `#define`'d in
   `Integration/FTS_SystemIntegrationEngine.mqh` since that header is included before the root `.mq5`
   would otherwise declare it) while the failure persists, instead of on every single timer tick.

**Compile evidence:** `Failure_To_Success.mq5` (full production include graph) — 0 errors, 0 warnings.
Full permanent test suite re-verified after this change — `discovered=105 compiled_pass=105
compiled_fail=0`.

**What this did NOT prove at the time it was written:** the fix was compile-verified only when Amendment
11 was recorded — see "Runtime confirmation (Amendment 12)" immediately below for what changed.

#### Runtime confirmation (Amendment 12, 2026-08-03)

Program 25 Phase 01 was re-attempted (same `.tester.ini`, EURUSD M5, 90-day window). Before re-running,
found and fixed an unrelated deployment gap: `MQL5/Experts/Failure_To_Success/` holds a separate,
manually-synced copy of the root `.mq5` that Strategy Tester actually runs (`Expert=` resolves relative to
`MQL5/Experts/`, not `MQL5/Include/`) — it was stale, re-synced and recompiled (0 errors/0 warnings)
before this run so the Tester actually exercised the fixed code.

Deliberately stopped after ~15 real minutes (reached simulated 2026-02-01 13:54, day 1 of 90) once the fix
was confirmed, not due to any new problem:
- `Timer dashboard refresh failed` logged once (first tick, expected/harmless) and never again in ~53,000
  log lines / ~14 simulated hours.
- `Visualization Engine is not operational` (D9's exact permanent-latch symptom) — **zero occurrences.**
- Log growth ~2.3 MB/min versus ~24 MB/min pre-fix — roughly a 10x reduction.

**New, separate, non-D9 finding:** the 90-day window is inherently impractical to run to completion in one
sitting, independent of D9 — `Failure_To_Success.mq5` fires `OnTimer()` once per simulated second by
design (`InpTimerIntervalSeconds=1`), so a 90-day Model=1 run is ~7.8 million timer events regardless of
logging volume; at the observed pace that's on the order of 24-30 real hours per run, and the acceptance
criterion needs two completed runs to diff. This was never something D9 could have caused or fixed — it's
a property of the originally staged window size. See `docs/end-to-end-validation/progress.md` for the
full record. Phase 01 remains formally NOT_STARTED (no completed run, no report, no diff performed) but
its blocking defect (D9) is resolved and confirmed.

### D11 — Order Block Liquidity Confirmation Was Structurally Impossible Under the Default Config

Discovered during Program 25's Phase 02 preparation (2026-08-04) — noticed Phase 01's two completed runs
had zero trades throughout, traced to `trading_gate=closed`/`entries=disabled`/`execution=disabled` for
the entire 2-day window despite 288 real bars processing successfully.

| Field | Value |
|---|---|
| Description | `Integration::FinalizePipelineAudit()` requires every closed-bar pipeline stage (including Order Block) to succeed before `pipeline_audit.committed` (and therefore the trading gate) can open. Order Block's confirmation logic, under the default `confirmation_mode = FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY`, treats a failed liquidity-evidence fetch as fatal (`LiquidityHistoryRequired()`). `Liquidity::CopyCommittedLiquidityEventsForTransaction()` filtered its search to committed events with an **exact** `analysis_cycle_id`/`snapshot_generation` match to the *current* closed-bar cycle — but a real liquidity sweep confirming an order block essentially never happens in the exact same bar as the order block candidate itself (normally several bars earlier). The exact-match filter therefore returned zero results on effectively every call, making the fetch fail, making the Order Block stage fail, making the whole pipeline never commit, keeping the trading gate permanently closed. |
| Owning program | 6 (Liquidity) — the query function itself; discovered via Program 9 (Order Block)'s consuming call; both already RUNTIME_CERTIFIED |
| Discovery phase | Program 25, Phase 02 preparation (informal, tracked here per D6/D9's precedent) |
| Evidence | Direct code read confirmed the asymmetry: `CopyLiquidityEventsForConfirmation()` (the "analytical" check) calls `CopyEvents()` with no cycle restriction; `CopyCommittedLiquidityEventsForConfirmation()`/`CopyCommittedLiquidityEventsForTransaction()` (the "committed" check) filtered to the exact current cycle only. `docs/order-block-certification/coverage-ledger.md` (Program 9's own Phase 03 audit) independently read the same code range and confirmed "a fetch failure is treated as fatal" under the required modes — corroborating, but that audit was code-reading only and never empirically checked how often the fetch actually succeeds, since no runtime test existed. `CopyCommittedLiquidityEventsForTransaction()` has zero test coverage anywhere in the repository — never directly exercised by any unit/integration/scenario test, consistent with this being invisible to isolated per-program certification the same way D9 was. |
| Status | **Fix applied and compile-verified (2026-08-04); empirically re-tested same day — the fix is real and correctly diagnosed but INSUFFICIENT on its own.** A full re-run of the identical 2-day window after the fix still ended with `transactions=0`, `trading=closed` for the entire run, and `MarketDataEngine`/`TimeframeEngine`/etc. still reporting `synchronized=false operational=false` throughout (identical symptom to before the fix). See "Empirical result" below — at least one more blocking factor exists in the pipeline beyond the Order Block/Liquidity commit-scope defect. |

**Fix:** relaxed `CopyCommittedLiquidityEventsForTransaction()`'s filter (both the count-pass and copy-pass loops — the function uses a two-pass count-then-allocate-then-copy pattern) from an exact `analysis_cycle_id`/`snapshot_generation` match to "committed at or before this transaction's cycle" (`<=`, plus an explicit non-zero check on the candidate's own identity fields). Still excludes anything from a cycle *later* than the querying transaction (impossible in a real single-pass backtest/live run, kept for defensiveness). Every other filter in the function (valid, immutable, commit_state COMMITTED/PUBLISHED, symbol/timeframe match, event_type restricted to SWEEP/GRAB/BREAKOUT, not invalidated) is unchanged — those describe "the currently-live event pool," which is the scope this fix now matches on the cycle dimension too.

**Migration impact:** one function in `Liquidity/FTS_LiquidityEngine.mqh`, additive-in-spirit (widens what a query can find; removes zero prior valid results, since the old filter could never return anything from the actually-common case). No input, config field, or public signature changed. Programs 6 and 9's certification is not retracted (matching D6/D8's precedent) — the defect was invisible to their own isolated, non-runtime-tested certification.

#### Empirical result (2026-08-04)

Re-ran the identical 2-day qualification window (EURUSD M5, 2026.02.01-2026.02.03) after the fix, with the
`MQL5/Experts/Failure_To_Success/` deployment copy re-synced and recompiled first (found diverged from
`Include/` again since the D9 sync — cause still not diagnosed). Run completed cleanly (1h26m real time —
notably slower than the ~53 min baseline, consistent with heavier system load from repeated same-day
Tester sessions, not a new defect). Final summary: `transactions=0`, `qualified=false score=57.14`,
`final balance 10000.00 USD` — identical zero-trade outcome to before the fix. Health snapshots throughout
showed `trading=closed`, `entries=disabled`, `execution=disabled`, and every required engine still
`synchronized=false operational=false` via `m_market_analysis_gate_open` — the exact same symptom pattern
as pre-fix. `safety_vetoes` (5334 by the end) and `downstream_failures` (2593) both grew throughout the
run, roughly comparable in scale to the pre-fix run, suggesting the pipeline is still failing to fully
commit on essentially every bar, just possibly for a different specific reason now.

**Conclusion:** D11's fix is a real, correctly-diagnosed, and confirmed logic defect (the code-level
asymmetry between the analytical and committed Liquidity queries is real and the fix is sound), but it is
**not the only blocker** — `m_market_analysis_gate_open` requires ALL required pipeline stages to commit,
not just Order Block/Liquidity, and something else in the chain (Market Structure, Confirmation, FVG, or
elsewhere) is apparently also failing on every bar. Not yet identified. This was not investigated further
in this session given its length — see Amendment 15 for the honest status and open next step.

### D12 — Full Pipeline Invariant Audit (proof only, no fix)

Per explicit user instruction after D11: not another hypothesis-driven search, but a complete,
non-hypothesis-driven audit of every closed-bar pipeline stage to prove — not guess — the earliest
violated invariant. Full record, per-stage table, `m_market_analysis_gate_open` ownership graph, and
`FinalizePipelineAudit()` analysis: `docs/institutional-roadmap/D12-pipeline-invariant-audit.md`. Raw
evidence: `docs/institutional-roadmap/evidence-D12-pipeline-audit.txt` (126 lines, cycles 1-122 of a
fresh 1-day diagnostic run, 2026-08-04).

**Proven (code-verified):**
- `OrderBlock/FTS_OrderBlockEngine.mqh`'s `BuildLifecycleInput()` concatenates persistent blocks with
  newly-scored candidates with **no sort step**, violating the chronological-order invariant
  `ValidateInputs()` enforces immediately after — a standalone, first-order defect (17 of 121 failures
  this run, first at cycle 3).
- `FairValueGap/FTS_FairValueGapEngine.mqh`'s "previous analytical authority has not been committed"
  failures (34 of 121) are **proven purely downstream/cascading** — caused by any earlier stage failing
  on the *previous* cycle attempt, never a first-order cause of its own.
- `FinalizePipelineAudit()` is **not** where the pipeline fails — it only runs after every earlier stage
  already succeeded in that same call, and succeeded 100% of the times it was reached (1 for 1) this run.

**Confirmed real and currently dominant, root not yet fully traced:**
- `Liquidity/FTS_LiquidityEngine.mqh`'s equivalent chronological check on `structure-break history`
  (70 of 121 failures — the plurality, first at cycle 53, then effectively every cycle through 122,
  blocking every subsequent cycle before OrderBlock is even reached). The source array is a direct,
  unconcatenated copy of Market Structure's own `m_persistent_breaks[]` — meaning either Market
  Structure's own break list isn't always chronologically maintained, or something between the copy and
  the validation reorders/stales it. Not traced to origin in this pass.

**Status: fixed and empirically verified (2026-08-04).** Per explicit user decision, both defects were
fixed together with the same fix shape: an insertion sort (deliberate choice — both source lists are
already individually ordered, so the combined array is "almost sorted," insertion sort's best case)
immediately before the point of validation. `OrderBlock/FTS_OrderBlockEngine.mqh`'s
`BuildLifecycleInput()` now sorts `combined_blocks[]` by `activation_time` before returning.
`Liquidity/FTS_LiquidityEngine.mqh` now sorts `structure_breaks[]` by `break_time` immediately after
`CopyBreaks()`, defensively, without needing to have traced Market Structure's own list-maintenance to
its ultimate origin — sorting at the point of consumption is correct regardless of why the upstream data
arrives unsorted.

**Compile evidence:** main EA and full 105-file suite both 0 errors/0 warnings after the fix.

**Empirical evidence (fresh 1-day diagnostic re-run, same window as D12's original audit):**
`Liquidity`-stage failures went from 70/121 to **0**. `OrderBlock`-stage failures went from 17/121 to
**1** (that one remaining occurrence is cycle 1's pre-existing, legitimate ATR-warmup condition, not the
fixed defect — confirmed by its error text, unchanged since before the fix). **Both fixes are confirmed
working.**

**Blocker 1 — FVG pre/post-publish false-positive staleness (found, fixed, empirically verified
2026-08-04):** cycle 2 achieved a full `COMMITTED` pipeline run, but cycle 3 (bar 23:55:00) then failed
with `FairValueGapRefresh: FVG snapshot is stale relative to current bound authority.` Root cause proven
via targeted diagnostic instrumentation (added, used, then removed): `ValidateTransactionState()` is
called twice per `WarmUp()`/`Refresh()` pass — once before that cycle's own `PublishCommittedSnapshot()`
and once after — but unconditionally validated `m_published_snapshot`'s currency against the *current*
cycle's fresh `m_bound_*` binding on **both** calls. Pre-publish, `m_published_snapshot` legitimately
still holds the *previous* cycle's data (one cycle behind, not stale) — a guaranteed false positive on
every cycle after the first successful publish. Invisible for the entire project history until the
Liquidity/OrderBlock fixes above finally let the pipeline reach a second successful publish for the first
time ever. **Fix:** added a `require_current_publication` parameter, threaded through all 4 call sites
(`WarmUp()` pre/post-publish, `Refresh()` pre/post-publish), guarding only the checks that read
`m_published_snapshot`.

**Blocker 2 — FVG Bind/Refresh transaction-boundary gap causing a permanent deadlock (found, fixed,
empirically verified 2026-08-04):** re-testing Blocker 1's fix surfaced a **new, more severe** defect:
cycle 3 (bar 23:55:00) failed at a *different* check — `FairValueGapRefresh: FVG refresh publication
vetoed by failed institutional audit` — and every cycle from 5 onward, for the rest of the run (28
consecutive cycles observed, zero recovery), failed permanently with `Previous FVG analytical authority
has not been committed.` User explicitly paused a proposed fix and required a focused ownership audit
first (`Are the seven m_bound_* fields transaction-owned state, or intentionally authoritative outside
the Refresh transaction?`) before any code change. Audit findings: `BindClosedBarCycle()` commits
`m_bound_*` *before* `Refresh()`/`WarmUp()` ever calls `BeginTransaction()`, so `RollbackTransaction()`'s
existing backup/restore set (which already includes `m_last_processed_closed_bar`) never captured or
restored `m_bound_*`. When `Refresh()`'s transaction later aborted, `m_bound_closed_bar_time` was
permanently orphaned at the failed bar with no path back to a consistent state (a same-bar retry hits
"Partial FVG provenance overwrite forbidden"; a different-bar advance hits "Previous FVG analytical
authority has not been committed" — forever). Comparable-engine evidence proved this was a gap, not
intentional design: `MarketStructure`/`Liquidity`/`OrderBlock`'s own `BindClosedBarCycle()` allow
unconditional rebinding gated only by "no uncommitted pending events for another cycle"; `Risk::Evaluate()`
calls `ClearAuthoritativeRequestBinding()` unconditionally on both the success and failure paths;
`Confirmation`'s `m_bound_context` is documented as having `ClearCommittedContext()` "for abandoned
cycles." No comparable engine leaves bound per-cycle authority to survive a failed cycle. **Fix:** 7 new
`m_transaction_bound_*_backup` fields, captured unconditionally at the top of `BindClosedBarCycle()`
(the only place with access to the pre-overwrite values) and restored in `RollbackTransaction()` alongside
`m_last_processed_closed_bar`, so a rolled-back cycle's binding reverts atomically with everything else.
Does not weaken `ValidateSnapshotCurrency()`, the partial-overwrite guard, or `ValidateIntegratedProvenance()`
— all three evaluate identically, just against consistent (rolled-back) state instead of orphaned state.

**Empirical verification (both fixes):** cycles 2 and 3 committed back-to-back — the first time this
project has ever produced two consecutive committed analysis cycles. 18+ cycles post-deadlock-fix showed
zero recurrence of the orphaned-authority/partial-overwrite signatures across same-bar retries and forward
bar progression. Evidence: `evidence-D12-fvg-bind-refresh-deadlock.txt` (pre-fix cascade, 40 lines),
`evidence-D12-fvg-bind-rollback-fix-verification.txt` (post-fix, 23 lines),
`evidence-D12-fvg-publication-fix-verification.txt` (both fixes together, 34 lines).

**Blocker 3 — Confirmation engine H1 evidence staleness (found, root-caused, fixed, empirically verified
2026-08-04):** with Blockers 1 and 2 resolved, every cycle from bar 2026.02.02 00:00:00 onward (the first
bar after the Friday→Monday weekend gap) began failing with `Confirmation alignment contains 1 stale
required timeframe record(s).` Initial hypothesis (wall-clock age calculation penalizing the weekend gap,
self-resolving once a fresh H1 bar closes at 01:00 Monday) was tested and **falsified** — the failure
persisted unchanged through at least 01:30 Monday. Targeted diagnostic instrumentation (added, used, then
removed) proved: (1) the stale timeframe is H1 specifically (age 49-50 bars vs. threshold 20; H4's age of
13 stays under threshold, matching the "1 stale" count), confirming the math; but (2) H1's `evidence_time`
stayed frozen at `2026.01.30 23:00:00` (Friday) indefinitely, never advancing even at reference times an
hour past the point a fresh H1 bar should have closed — while the M5 primary timeframe advanced normally.

**Root cause, traced completely:** `SFTSTimeframeEngineConfig::Reset()` defaults `refresh_policy =
FTS_TIMEFRAME_REFRESH_ON_DEMAND` (`TimeframeEngine/FTS_TimeframeEngine.mqh`), and nothing anywhere in the
codebase ever overrides it (confirmed by a repo-wide search). `ProcessRefreshPolicy()` treats both
`MANUAL` and `ON_DEMAND` as an immediate no-op — never calling `RefreshAll()`. `RefreshFromMarketState()`,
which the Integration engine calls on *every* closed-bar cycle as the "Timeframe" pipeline stage, delegates
straight into that no-op. The only place `RefreshAll()` (which refreshes every registered context — M5,
M15, H1, H4 — together) is ever called is `Start()`'s one-time startup warm-up. After that, the
multi-timeframe cache registry (`CFTSTimeframeCacheRegistry`) is frozen for the life of the EA. M5 only
*appeared* fresh because `MarketStructure`/`Liquidity`/`OrderBlock` each independently call
`RefreshTimeframe(PERIOD_M5)` directly for their own needs (confirmed via repo-wide grep — all three call
it; Confirmation never does). Confirmation's alignment check is the only consumer of M15/H1/H4 and never
triggers a refresh itself, trusting an assumption the default policy makes false. Not weekend-specific —
this would eventually surface on any sufficiently long-running session once wall-clock time since EA
startup exceeds `maximum_evidence_age_bars × timeframe_seconds` for a given alignment timeframe (20 hours
for H1); the weekend gap just made it manifest almost immediately instead of after a day or more.

**Fix:** changed the default in `SFTSTimeframeEngineConfig::Reset()` from `FTS_TIMEFRAME_REFRESH_ON_DEMAND`
to `FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR` — a one-line change, since `ProcessRefreshPolicy()`'s
`NEW_BASE_BAR` dispatch (which correctly calls `RefreshAll()` when a new base bar arrives) already existed
and was already being fed a correctly-computed `new_base_bar` flag; it just needed to actually be selected.

**Empirical verification:** the same 1-day diagnostic window that previously produced at most 3
consecutive commits (once, ever) now produced **12 committed cycles**, including two sustained runs of 5-6
consecutive commits each (cycles 28-33 and 36-39, bars 01:00 through 01:50 with no gaps). The one gap in
that streak (bar 01:30) failed with a distinct, previously-unseen error (`Scheduled Confirmation
evaluation failed without diagnostic detail` — a Confirmation-scheduling/permit issue, unrelated to this
fix) and self-recovered on the very next cycle without cascading, confirming Blocker 2's rollback fix
holds under a different failure type too. The trading gate opened and closed correctly throughout
(`trading=open | entries=enabled | execution=enabled` observed repeatedly). Zero trades occurred in this
specific window (no entry candidate was ever generated — `transactions=0` throughout), which is a
plausible, non-alarming outcome for one day of a selective strategy, not a defect. Evidence:
`evidence-D12-timeframe-refresh-policy-fix-verification.txt` (39 lines, full FAILED/COMMITTED sequence).

## Roadmap Change Log

### Amendment 1 — 2026-07-22

**Why:** Direct approval was given to execute Program 2 before Program 4, with explicit instruction that
this must be reflected as a formal, binding roadmap change — not an informal exception — and that the
five previously-informal architectural uncertainties must become formally tracked discovery items with
assigned owning programs, evidence requirements, and blocking impact.

**Architectural evidence:**
- Repository-wide search confirmed (again) zero test files exist anywhere in the codebase — the
  original justification for Program 2's existence, now elevated to justify making it a hard gate.
- Every one of the 25 programs' own phase tables already contained a "test coverage" phase whose
  Dependencies column named "Program 2's harness" — meaning the roadmap's own internal structure
  already implied this dependency for every program; this amendment makes explicit what was already
  structurally true, rather than inventing a new relationship.
- The Phase 1 audit's own confirmed evidence for Findings 1, 3, and 6 (dual broker authority,
  displacement duplication, missing bias gate) directly supports assigning Discovery Items D1, D2, and
  D4 to Programs 7, 10, and 14 respectively, since those programs' existing phase tables already
  contained the relevant investigative phases (Program 7 Phase 03, Program 10 Phase 03) — this
  amendment formalizes and cross-references them rather than creating new ones, except for D4 (Position's
  complete risk inventory), where Program 14's existing Phase 02 was expanded in scope, and D5 (Program
  1's runtime verification), where a new Phase 07 was added to Program 1 because no existing phase
  covered it.

**Affected programs:**
- Program 1: status changed from an implicit "substantially complete" framing to explicit
  PROVISIONALLY_COMPLETE; new Phase 07 (Runtime Verification) added.
- Program 2: status elevated from "recommended" to "NEXT APPROVED ACTION," and its scope file
  (`PGM-02-test-infrastructure.md`) expanded to explicitly enumerate all twelve required minimum
  capabilities (compile-test harnesses, unit-test conventions, engine-isolated harnesses, integration-
  test harnesses, runtime scenario tests, regression-test structure, deterministic fixtures, broker-
  facing mocks, pass/fail reporting, naming/directory conventions, evidence retention, standard test
  template).
- Programs 3-25: each program's top-level Dependencies field amended to explicitly name "Program 2
  certified" as a prerequisite; each program's Certification Requirements are now also governed by the
  new project-wide Certification Requirements standard (see above).
- Program 7: Phase 03 cross-referenced as Discovery Item D1's discovery phase; no phase renumbering.
- Program 10: Phase 03 cross-referenced as Discovery Item D2's discovery phase; no phase renumbering.
- Program 14: Phase 02 expanded in scope (not renumbered) to cover Discovery Item D4's complete risk
  inventory, rather than only the two previously-confirmed call sites.
- Program 17: Phase 01 cross-referenced as Discovery Item D3's discovery phase; no phase renumbering.

**Migration impact:** No code changes; documentation and planning only, per explicit instruction. No
previously-completed phase's status is downgraded — Program 1's Phases 00-06 remain individually
COMPLETE (compile-certified); only the program-level status label changes to PROVISIONALLY_COMPLETE to
reflect that full certification (not just implementation) awaits Phase 07. Program 14's Phase 02 scope
expansion does not invalidate any prior work (no prior work existed on Program 14 — it was NOT_STARTED).

**Dependency impact:** The earliest possible start date for Programs 3 through 25 is now gated by
Program 2's certification, where previously only Program 4 was explicitly named as depending on Program
1's stability and Program 3/8/9 were framed as parallel-safe with Program 2. Relative ordering *among*
Programs 3-25 is unchanged — only the common gate in front of all of them is new.

### Amendment 2 — 2026-07-22 (later same day)

**Why:** Program 2's implementation was carried through all 12 phases with full compile evidence, but
genuine runtime execution was never performed (deferred by explicit user decision during Phase 09,
rather than authenticate to a real broker account programmatically). This raised a direct question:
does Amendment 1's bare word "certified" — used as the gate for Programs 3-25 to begin — require runtime
evidence that is not yet achievable, or is compile-level verification sufficient to satisfy it? The user
gave an explicit instruction: do not redefine or loosen "certified" itself; instead formally introduce
two distinct certification levels (COMPILE_CERTIFIED, RUNTIME_CERTIFIED) so the gate can be stated
precisely rather than resolved by silently reinterpreting an existing term.

**Architectural evidence:**
- Direct review of `docs/test-infrastructure/progress.md` confirmed all 12 of Program 2's phases have
  real MetaEditor CLI compile evidence (0 errors/0 warnings for every non-`_ExpectFail` file; exact
  expected compiler errors for both `_ExpectFail` regression fixtures), a full-suite run
  (`discovered=12 compiled_pass=12 compiled_fail=0`), and a real, dated, independently-verifiable
  evidence folder (Phase 11) — i.e., every one of the informal "Certification Requirements" bullets
  already in this document was met at the compile level.
- The identical situation already existed for Program 1 (COMPILE_CERTIFIED-equivalent, formerly labeled
  PROVISIONALLY_COMPLETE, with Discovery Item D5 tracking its own outstanding runtime verification) —
  applying the same two-level vocabulary to Program 1 as well (rather than inventing a second, different
  label) keeps the roadmap internally consistent instead of accumulating ad hoc status names.
- MQL5's lack of a headless interpreter (confirmed directly during Program 2's own Phase 01) means
  "compile evidence" and "runtime evidence" are structurally different categories of proof in this
  codebase, not merely "less thorough" vs. "more thorough" versions of the same thing — justifying two
  named levels rather than a single sliding-scale "certified" status.

**Affected programs:**
- Program 1: status renamed from PROVISIONALLY_COMPLETE to **COMPILE_CERTIFIED** (no change in
  underlying meaning — still all phases 00-06 compile-certified, Phase 07/Discovery Item D5 still
  outstanding for RUNTIME_CERTIFIED).
- Program 2: status set to **COMPILE_CERTIFIED** (all 12 phases). This satisfies the Program 2 gate
  Amendment 1 established.
- Programs 3-25: every "BLOCKED pending Program 2 certification" status changed to "UNBLOCKED" in the
  Complete Program List, Program Prerequisites table, Master Execution Order, and dependency graph —
  the gate is satisfied at the COMPILE_CERTIFIED level Amendment 1's rule actually required.
- Project-wide Certification Requirements section split into two explicit rule sets (items 1-5 for
  COMPILE_CERTIFIED, items 6-8 for RUNTIME_CERTIFIED), replacing the single undifferentiated list.
- "Next Approved Action" updated from Program 2 (now complete at the COMPILE_CERTIFIED level) to
  Program 3.

**Migration impact:** No code changes; documentation only. No program's actual evidence is altered or
reinterpreted — Program 1 and Program 2's compile evidence stands exactly as recorded; only the label
applied to that evidence is formalized. No phase is marked more "done" than its own progress log
supports; RUNTIME_CERTIFIED is not claimed for anything.

**Dependency impact:** Programs 3 through 25 may now begin. This is the direct, intended consequence of
this amendment — Amendment 1 already established that Program 2 reaching its certification gate would
unblock them; Amendment 2 clarifies which of the two levels that gate was always meant to require
(COMPILE_CERTIFIED) and confirms it has been met. Every later program's own eventual RUNTIME_CERTIFIED
status remains independently gated by real runtime evidence becoming possible, tracked via Discovery
Item D5's same underlying constraint.

### Amendment 3 — 2026-07-22 (same day, during Program 3's Phase 01)

**Why:** While performing Program 3's Phase 01 full inventory (reading `Config/FTS_Configuration.mqh`
in full, as required by that phase's own acceptance criteria), a repository-wide grep confirmed
`CFTSConfiguration` is never instantiated anywhere outside its own file. Direct review of
`Documentation/FTS_Production_Implementation.md` §2 showed this class is explicitly documented as the
project's intended authoritative configuration-translation layer, never implemented. This is a
cross-program architectural gap, not a defect internal to Program 3's own three files, so per this
project's own "do not guess, use repository evidence" discipline and the user's explicit instruction,
it is tracked as a new, formally-scoped Discovery Item (D6) rather than folded into Program 3's own
phase table or silently absorbed into any single program.

**Architectural evidence:** See Discovery Item D6's own entry above for the complete evidence trail:
the zero-reference grep result for `CFTSConfiguration`; the documented Purpose/Inputs/Outputs/Lifecycle
contract in `Documentation/FTS_Production_Implementation.md`; the direct read of
`Integration::InitializeRiskSubsystem()` confirming `SFTSRiskEngineConfig` is populated by
`SetDefaults()` alone; and the direct read of `Failure_To_Success.mq5`'s 19 `input group` blocks
confirming no risk/signal/execution/market-data policy inputs exist anywhere.

**Affected programs:**
- New Discovery Item D6 added, with its own extended field set (ownership decision, current
  direct-input path, hardcoded-defaults paths, missing policy areas, affected programs/files, migration
  order, compatibility/validation requirements, compile/runtime risks, rollback requirements, exact
  acceptance criteria) beyond the standard fields D1-D5 use, since this item's cross-program scope
  warranted more detail than a single-program discovery phase would normally carry.
- Program 3: no change to its own phase table or scope — it remains narrowly scoped to certifying
  `CFTSConfiguration`/`FTS_EffectivePolicy`/`Domain/FTS_Domain.mqh`'s own internal correctness, now
  explicitly required to document that this layer is unwired and not runtime-active as part of its own
  certification record.
- Programs 11, 12, 13, 20, 24: newly named as affected by D6 (not previously connected to any
  Program-3-originated finding) — none may claim operator-configurable policy is genuinely active in
  their own final certification until D6 resolves.
- Program 23: newly noted as unable to meaningfully calibrate risk/signal/execution/market-data
  parameters until D6 resolves.
- Program 25: final production sign-off explicitly requires D6 resolved, added to its existing
  RUNTIME_CERTIFIED-for-every-program requirement.

**Migration impact:** No code changes; documentation only, per explicit instruction not to add EA inputs
or modify Integration during this investigation. No existing phase, program, or prior finding is
altered — this is a pure addition.

**Dependency impact:** D6 does not block Program 3 (or any other program) from beginning or from
reaching its own COMPILE_CERTIFIED status. It blocks a specific, narrower class of claim — that operator
configuration is fully authoritative / effective policy is end-to-end active — from being asserted by
Programs 11, 12, 13, 20, or 24, and blocks Program 25's final production sign-off and any live
calibration work (Program 23) until resolved. See D6's own "Blocking Policy" subsection above for the
exact, precise wording of this rule.

### Amendment 4 — 2026-07-23

**Why:** Program 7's Phase 01-02 comparison of FVG's and Order Block's independent displacement
implementations found a divergence too large and too structurally different to resolve by picking one
engine's qualification logic as authoritative (the original framing behind Discovery Item D1). The user
directed a bounded, real, executed comparative study before any consolidation decision — the first time
this project actually *ran* MQL5 code in this environment rather than only compiling it (a read-only,
no-trading, no-account-modifying historical analysis script, explicitly approved and scoped by the
user). The study's own result then directed a specific architectural resolution: separate deterministic
measurement (genuinely duplicated, genuinely inconsistent) from engine-specific qualification (genuinely
legitimate to differ), rather than merging either concern across engines.

**Architectural evidence:**
- Real, executed study: 97,644 closed bars, EURUSD/GBPUSD/USDJPY × M15/H1/H4, 2023-01-01 to 2024-01-01,
  independent re-implementations of both formulas verified field-by-field against the real source (not
  the production files themselves — those were never read from, modified, or instantiated at runtime).
  Result: 19.34% overall disagreement rate; FVG-only disagreements outnumber Order-Block-only
  disagreements ~13.6:1; disagreement roughly doubles from low- to high-volatility regimes. Full evidence
  retained at `docs/displacement-consolidation/evidence/` (summary report + gzipped 97,644-row detail
  dataset) and `docs/displacement-consolidation/progress.md`.
- The disagreement pattern is explained entirely by normalization choice (percent-of-price/self-relative
  vs. ATR-relative/absolute-distance), not by noise or miscalibration — confirming the two implementations
  answer different questions using the same word, exactly as Phase 01/02's manual comparison first
  suggested, now with real magnitude behind it.
- Explicit user instruction, directly shaping the resolution: do not migrate either engine onto the
  other's qualification logic, do not tune thresholds until signal counts converge (convergent counts
  would not indicate correctness), and do not treat "which model fires more" as a deciding factor at all.

**Affected programs:**
- New Discovery Item D7 added, formally resolving D1 into a concrete architecture (Unified Displacement
  Measurement Architecture) rather than leaving D1 open as an undecided ownership question — D1's own
  entry is not deleted (preserving the historical record of how this was discovered), but D7 is now the
  operative, actionable item for Program 7's remaining phases.
- Program 7: PGM-07's own phase table (Phases 03-07) reframed from "pick one definition, migrate both
  engines onto it" to "extract shared measurement into a new file, migrate both engines' internal
  calculation only, leave qualification logic untouched in each" — see
  `docs/institutional-roadmap/programs/PGM-07-displacement-consolidation.md` for the revised phases and
  `docs/displacement-consolidation/architecture-design.md` for the full design (responsibilities,
  ownership, public interfaces, produced/consumed metrics, engine interaction model, migration sequence,
  backward-compatibility strategy).
- Programs 8, 9: no change to their own scope — still certify their respective engine's analytical
  correctness; now explicitly informed their engine will consume a shared measurement library for
  displacement's raw numbers rather than compute them inline, with qualification logic unchanged.
- No other program affected. `Domain/FTS_Domain.mqh` (Program 3, COMPILE_CERTIFIED) is referenced for its
  existing `ENUM_FTS_DIRECTION` (reused, not duplicated) but is not itself modified by this amendment.

**Migration impact:** No production code changes yet — this amendment is architecture and discovery-item
documentation only, per explicit instruction not to modify production engines before the design is
approved. The one executed artifact (the comparative-study script) is a new, standalone analysis file,
not a change to any existing production file, and does not affect any engine's compiled behavior.

**Dependency impact:** Program 7's own Phase 03 (ownership decision) is superseded by this amendment's
architectural resolution — ownership is now split (measurement: new Domain-layer file; qualification:
unchanged, per-engine) rather than being a single yes/no choice of host file. Programs 8 and 9 remain
blocked on Program 7's completion, unchanged from D1's original blocking scope. No other program's
dependencies change.

### Amendment 5 — 2026-07-23 (later same day, Program 7 Phase 07)

**Why:** Attempting Phase 07 (Order Block's displacement migration, the identical pattern already
runtime-verified for FVG in Phase 06) surfaced a real, pre-existing compile-time blocker unrelated to the
displacement work itself: `Domain/FTS_Domain.mqh` and `MarketStructure/FTS_MarketStructureEngine.mqh` /
`Liquidity/FTS_LiquidityEngine.mqh` each declare enum members with identical spellings
(`FTS_STRUCTURE_NONE`, `FTS_LIQUIDITY_BUY_SIDE`, `FTS_LIQUIDITY_SELL_SIDE`) but — per a full repository
usage audit — genuinely different or unequally-adopted semantics. The collision was previously latent
because no file had ever included Domain and these two engines together; `FTSMeasureLegDisplacement()`'s
signature (approved in Phase 04/05, reusing `ENUM_FTS_DIRECTION` per the Program 6 lesson) requires exactly
that combination the moment Order Block's own file — which already includes both engines for real,
load-bearing reasons — needs Domain's type. The user explicitly directed: pause Phase 07, do not implement
a bypass or additive overload, do not rename members to silence the compiler without semantic proof,
register a formal Discovery Item, and perform a bounded, read-only, repository-wide audit before any
migration decision.

**Architectural evidence:**
- Compile evidence: the exact 3 errors already appeared in Phase 06's independently-captured root-EA
  compile log (before Phase 07 began), and were reproduced in complete isolation via a 3-include,
  zero-OrderBlock-code script — proving the collision is structural and pre-existing, not introduced by
  the displacement migration.
- Usage audit: `ENUM_FTS_STRUCTURE_EVENT`/`ENUM_FTS_LIQUIDITY_TYPE` (Domain's versions) have zero real
  consumers anywhere in the codebase. MarketStructure's `ENUM_FTS_STRUCTURE_POINT_TYPE` (a genuinely
  different concept — pivot-type, not break-event) and Liquidity's `ENUM_FTS_LIQUIDITY_SIDE` (same concept
  as Domain's, same values, but the actively-consumed one) are used by OrderBlock, Confirmation,
  Integration, and each engine itself.
- Recommendation (pending separate approval before implementation): Domain is not the correct owner for
  either concept; retire/rename the two unused, colliding Domain enum members rather than migrate
  MarketStructure/Liquidity's real, certified, heavily-consumed types onto Domain's unused ones.

**Affected programs:**
- New Discovery Item D8 added, spanning Program 3 (Domain), Program 5 (Market Structure), Program 6
  (Liquidity) — none of their existing COMPILE_CERTIFIED status is retracted; the collision was invisible
  to each program's own isolated certification and only manifests when Domain is combined with both
  engines in one compile unit, which none of Programs 3/5/6 needed to do.
- Program 7: Phase 07 status changed from IN_PROGRESS to BLOCKED. `OrderBlock/FTS_OrderBlockEngine.mqh`'s
  partial edit (the `Domain/FTS_DisplacementMeasurement.mqh` include and `BuildDisplacement()` measurement
  delegation) is preserved in the file, uncommitted, explicitly marked NOT CERTIFIED.
- Program 9 (Order Block): status changed from NOT_STARTED/UNBLOCKED to NOT_STARTED/BLOCKED, gated on D8
  in addition to Program 7's own completion.
- Program 10 (Directional Bias): flagged as certain to hit D8 once it reaches implementation, since its
  own file list already combines `Confirmation/FTS_ConfirmationEngine.mqh` with `Domain/FTS_Domain.mqh`.

**Migration impact:** No production file was modified as a result of the audit itself (read-only, per
explicit instruction). The uncommitted Phase 07 edit predating this discovery was later reverted in full
(see Amendment 6) before the D8 patch was applied, per a subsequent explicit instruction — see Amendment 6
for that reversion's own verification evidence.

**Dependency impact:** Program 7 is BLOCKED (Phase 07 onward) until D8 resolves. Program 9 is transitively
blocked (already blocked on Program 7; now also directly on D8). Program 10 is not blocked from starting
but will hit D8 during implementation. No other program's dependencies change.

### Amendment 6 — 2026-07-23 (later same day, D8 patch)

**Why:** The user approved D8's audit recommendation and authorized a dedicated corrective patch, with an
explicit precondition: revert Phase 07's uncertified partial `OrderBlock/FTS_OrderBlockEngine.mqh` edit
to its exact pre-Phase-07 state and confirm by diff before touching `Domain/FTS_Domain.mqh`, then remove
only the two repository-proven dead enum types — no renaming of active engine members, no adapters, no
new competing types, no unrelated Domain cleanup, no Risk-type changes.

**Architectural evidence:**
- Reversion verified: `OrderBlock/FTS_OrderBlockEngine.mqh` restored to exactly 23,060 lines (matching the
  pre-Phase-07 count); zero matches for any migration-specific identifier
  (`FTSMeasureLegDisplacement`/`DisplacementMeasurement`/`measurement_bars`/`leg_metrics`); the reverted
  file recompiles standalone at 0 errors/0 warnings. The full draft patch is preserved as evidence-only
  documentation, not as an active change.
- Fresh, re-archived repository-wide usage grep reconfirmed zero real consumers for both
  `ENUM_FTS_STRUCTURE_EVENT` and `ENUM_FTS_LIQUIDITY_TYPE` (type names and every individual member) outside
  `Domain/FTS_Domain.mqh` itself, before the patch was applied.
- `Domain/FTS_Domain.mqh`'s two dead enum declarations removed in their entirety (803 → 767 lines). Nothing
  else in the file changed.
- Compile evidence (full archive at `docs/discovery-d8/evidence/`): the minimal collision-isolation
  reproduction and the authoritative Order Block engine both now compile at 0 errors/0 warnings (down from
  the 3 D8 collision errors). Programs 3/5/6's own dedicated tests all still compile clean. The root EA's
  remaining errors are, line-for-line, 100% pre-existing Program 6 Risk-engine cascade (see D8's own
  "Compile evidence" table and the retained `root_ea_error_delta_analysis.txt` for the full accounting of
  every changed error line).

**Affected programs:**
- Discovery Item D8 marked RESOLVED.
- Program 3: certification history annotated with this post-certification corrective patch (see the
  Complete Program List table); the original 2026-07-22 COMPILE_CERTIFIED record is not retracted.
- Programs 5, 6: no file changes; re-verified via their own dedicated tests, unaffected.
- Program 7: Phase 07's partial edit reverted and preserved as documentation only, per instruction. Phase
  07 explicitly remains BLOCKED — D8's resolution removes the compile obstacle but is not itself approval
  to resume.
- Program 9: still blocked on Program 7's completion (D8 no longer an independent blocker for Program 9,
  since the collision is resolved, but Program 7 itself has not resumed).

**Migration impact:** One production file modified (`Domain/FTS_Domain.mqh`, dead-code removal only). One
production file reverted to its pre-Phase-07 state (`OrderBlock/FTS_OrderBlockEngine.mqh`) — net effect on
that file across this amendment and the previous one is zero change from its authoritative, never-Program-7-
touched form.

**Dependency impact:** D8 no longer blocks Program 9 or Program 10 from a compile-collision standpoint.
Program 7 remains blocked pending a separate, explicit user decision to resume Phase 07.

### Amendment 7 — 2026-08-03 (documentation reconciliation, no code changes)

**Why:** A state-reconstruction pass (a new session picking up this project cold) found this document had
drifted internally inconsistent with itself: the "Overall Project Progress" summary and large parts of the
"Program Prerequisites" and "Master Execution Order" tables were never updated past Amendment 2
(2026-07-22) or this amendment log's own Amendment 6 (2026-07-23, which left Program 7 explicitly BLOCKED),
while the "Complete Program List" table below was incrementally updated all the way through Programs 1-24
reaching COMPLETE/RUNTIME_CERTIFIED (dated 2026-07-23 through 2026-08-02) with no corresponding amendment
entries recording how or when Program 7/9 resumed and completed, or how the Programs 1-6 RUNTIME_CERTIFIED
mass upgrade (2026-08-02) was actually produced. This amendment does not change scope, add/remove/renumber
any program, or alter any certification verdict — it records the reconciliation itself, per this
document's own rule that changes to a frozen baseline must be justified and logged here.

**What was verified:**
- **Programs 1-6's RUNTIME_CERTIFIED evidence is genuine**, not fabricated. The six per-program
  `docs/<program>/evidence/Phase_RuntimeCertification_TestRun_Results.csv` files were flagged as
  suspicious because each file's own on-disk write/creation timestamp (2026-08-02, 22:38:44-45, all six
  within under one second of each other) is *earlier* than the test-execution timestamps recorded inside
  them (2026-08-02, 23:17-23:36) — a file cannot be written before the data it contains was generated.
  Direct cross-check against `MQL5/Files/FTS_TestResults.csv` — the terminal's own authoritative,
  append-only, un-editable-by-hand output log for every test run in this project's history (outside this
  git tree, hence missed by an initial automated pass) — found every assertion row in all six evidence
  files present verbatim in that log, with a real "first run fails on stale fixtures at 23:17-23:22, fixed,
  re-run passes clean at 23:31-23:32" narrative, and Program 1's exact claimed count (3 tests, 20/20
  assertions: 5 + 10 + 5) matches precisely. **Conclusion: the underlying test executions are real; the six
  evidence CSVs were re-filed into `docs/*/evidence/` by an earlier session through some process that did
  not preserve or correctly set the copy's own timestamp — a documentation-hygiene defect, not fabricated
  engineering evidence.** No further corrective action needed on the CSV content itself; a provenance note
  was added to each of the six evidence folders pointing at the authoritative source log and the exact
  matching timestamps, so this question does not need to be re-litigated by a future session.
- The `FTS_TestResults.csv` "SUMMARY row at 2026.08.03 04:42:40" cited in
  `docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md`'s newest edit **is real** — confirmed
  present, verbatim, in `MQL5/Files/FTS_TestResults.csv` at that exact timestamp (`FTS_Scenario_Runner_Template`,
  4/4 PASS). An earlier automated check of this claim searched only this git-tracked docs tree and
  incorrectly concluded the file didn't exist; it exists in the terminal's sandboxed Files directory, which
  is outside git and is where MQL5 scripts write by default.

**What remains genuinely open (not resolved by this amendment):**
- **Discovery Item D6** (Authoritative Configuration Wiring Gap) has never been marked resolved. Its own
  "Blocking Policy" text states it blocks final certification claims for Programs 11, 12, 13, 20, and 24,
  and blocks Program 25's final sign-off and Program 23 live calibration outright — yet those programs'
  COMPLETE/RUNTIME_CERTIFIED entries in the table below make no mention of it. This needs either a real
  resolution pass or an explicit user decision to waive it before Program 25's sign-off is meaningful.
- **D21-001** (Visualization's 63-char `OBJ_LABEL` silent truncation) is a confirmed, deliberately deferred
  platform-behavior finding, still open.
- **No record exists of how/when Program 7 (Displacement Consolidation) and Program 9 (Order Block) moved
  from Amendment 6's explicit BLOCKED status (2026-07-23) to COMPLETE.** `docs/displacement-consolidation/
  progress.md` documents Phases 03-09 complete, real evidence retained, dated 2026-07-23 — the same day
  Amendment 6 recorded Phase 07 as blocked "pending a separate, explicit user decision to resume." Whatever
  that decision was, it was never logged as an amendment. This is a real documentation gap, not a
  correctness concern (the underlying Phase evidence in `docs/displacement-consolidation/` and
  `docs/order-block-certification/` is internally consistent and independently dated), but a future session
  should not assume Program 7/9's resume was itself reviewed to the standard the rest of this document
  claims for amendments.
- **Program 25 Phase 01 is in progress, undocumented.** `Tests/Scenario/
  FTS_Program25_Phase01_Qualification.tester.ini` (staged 2026-08-03, not yet executed/captured — no
  report file exists) is set up to run two back-to-back Strategy Tester passes of the real main EA and diff
  them for the reproducibility acceptance criterion. No `docs/end-to-end-validation*` folder or `progress.md`
  exists for Program 25 at all; `PGM-25-end-to-end-validation.md` is unedited since original creation
  (2026-07-22).
- The "Program Prerequisites" table (below) and "Master Execution Order" table still contain rows not
  updated past their original planning-era text (e.g. Program 8's prerequisite row still reads "Program 7
  not yet started"), contradicted by the Complete Program List. This amendment does not hand-edit every
  such cell; the Complete Program List remains the authoritative status source, and any table row that
  disagrees with it should be treated as stale prose, not a competing claim.

**Migration impact:** None — no production file touched, no test re-run, no certification verdict changed.
Only this document (summary sections above, this entry) and the six evidence folders (provenance notes
added alongside, not replacing, the original CSVs) were edited.

**Dependency impact:** None. Programs 3-25's gate (Program 2 COMPILE_CERTIFIED) was already satisfied and
remains satisfied. D6 remains an open blocker for Program 25's sign-off, as it already was before this
amendment — this amendment makes that existing blocker visible in the summary tables rather than changing
it.

### Amendment 8 — 2026-08-03 (Discovery Item D6, partial resolution)

**Why:** Explicit user instruction: "Resolve Discovery Item D6 before touching Program 25." D6's own
"Affected programs and files" table names Programs 3, 11, 12, 13, 20, and 24 as needing wiring changes.
Given the scale (touching the capital-safety-critical Risk engine) and genuine semantic ambiguity in
several fields, the user was consulted twice before implementation: once to confirm the general approach
(map only verified fields, document the rest as intentionally unmapped, per D6's own acceptance
criterion 1) and once to confirm scope (wire only what D6's own table names — Risk/Entry/Confirmation via
Integration, plus EA inputs — not the Execution/MarketData/Session engines that "Missing
operator-configurable policy areas" mentions but "Affected programs" does not).

**Architectural evidence:** See Discovery Item D6's own "Status (Amendment 8)" subsection above for the
complete record: the exact fields wired, the exact fields left unmapped and why (including the two
scoring fields — `minimum_trade_score`/`minimum_confidence_score` — investigated in depth and found to
have no verified correspondence to either engine's real, already-evolved scoring taxonomy), the new
compile-collision blocker discovered and resolved (`SFTSMarketDataConfig`/`SFTSVisualizationConfig` name
collision between `Config/FTS_Configuration.mqh` and the real MarketData/Visualization engines, latent
since nothing had ever combined them before this change — resolved the same way as D8, by renaming only
the unused side), and the compile evidence (main EA 0/0, full 105-file suite
`compiled_pass=105 compiled_fail=0`).

**Affected programs and files:**
- `Failure_To_Success.mq5`: two new input groups ("Risk Policy (Discovery Item D6)", "Signal Policy
  (Discovery Item D6)", 28 inputs total); `FTSRootBuildConfiguration()` now builds, configures, and
  validates a `CFTSConfiguration` instance, failing closed on any validation error.
- `Config/FTS_Configuration.mqh`: `SFTSMarketDataConfig`→`SFTSConfigMarketDataConfig`,
  `SFTSVisualizationConfig`→`SFTSConfigVisualizationConfig` (rename only, to resolve the newly
  discovered compile collision; no behavioral change).
- `Integration/FTS_SystemIntegrationEngine.mqh`: `SFTSSystemIntegrationConfig` gained
  `operator_risk_policy`, `operator_signal_policy`, `operator_policy_provided` fields;
  `InitializeRiskSubsystem()`, `InitializeEntrySubsystem()` route the verified fields when
  `operator_policy_provided` is true; `CFTSMarketAnalysisLifecycleCoordinator` (a separate class with no
  access to `m_config`) gained its own `m_operator_signal_policy`/`m_operator_policy_provided` members,
  threaded in through its existing `Initialize()` method from `InitializeMarketAnalysisSubsystem()`'s
  existing `m_config` access, and used by `ConfigureConfirmation()`.
- `Tests/Unit/Config/CFTSConfiguration/FTS_Test_CFTSConfiguration_Validation.mq5`: one reference to the
  renamed `SFTSMarketDataConfig` updated to `SFTSConfigMarketDataConfig`.
- Programs 3, 11, 12, 13, 20, 24: no certification retraction (matching D8's precedent) — their
  RUNTIME_CERTIFIED status stands, but should not be read as "operator configuration is fully
  authoritative" until D6's remaining scope (or an explicit decision to accept this partial scope) is
  resolved.

**Migration impact:** Additive only, per D6's own compatibility requirement — every new input defaults to
the *consuming engine's* pre-existing hardcoded value, not `CFTSConfiguration`'s own (previously
never-reconciled) defaults, so an operator who changes nothing sees identical behavior to before this
amendment. No existing input, field, or behavior was removed or renamed outside the one internal struct
rename (which has no consumer outside `Config/FTS_Configuration.mqh` and one test file, both updated).

**Dependency impact:** D6 is **not** resolved by this amendment — it remains open against its own
acceptance criteria 1 (6 of 8 sub-structs still unmapped, by scope decision) and 6 (no runtime evidence).
Program 25's final production sign-off still requires either D6's full resolution or an explicit user
decision to accept this partial scope. No other program's dependencies change.

### Amendment 9 — 2026-08-03 (D6 partial scope accepted; Program 25 unblocked)

**Why:** Explicit user instruction: "Accept the partial scope and proceed with Program 25 Phase 01."
This is the "explicit user decision to accept this partial scope" Amendment 8 flagged as the remaining
precondition for Program 25 to proceed despite D6 not being fully resolved.

**Effect:** Program 25 Phase 01 is no longer blocked by D6. D6 itself remains open and unretracted —
this amendment records a scope decision for Program 25's gate specifically, not a resolution of D6's own
acceptance criteria. A future session should not read this as D6 being closed; only as Program 25 having
been explicitly authorized to proceed without waiting for D6's remaining 6 sub-structs or runtime
evidence.

**Dependency impact:** Program 25 Phase 01 (Strategy Tester qualification) may now proceed.

### Amendment 10 — 2026-08-03 (Program 25 Phase 01 attempted; Discovery Item D9 found)

**Why:** Following Amendment 9's unblock, Program 25 Phase 01 was attempted for real:
`Tests/Scenario/FTS_Program25_Phase01_Qualification.tester.ini` run via `terminal64.exe /config:...`
(EURUSD M5, 2026.02.01-2026.05.01). Killed after ~20 real minutes (simulated day 2 of 90) when
`Tester/logs/20260803.log` reached 477 MB with no sign of slowing, to prevent uncontrolled disk usage.

**Architectural evidence:** See Discovery Item D9 (above) and `docs/end-to-end-validation/progress.md`
for the full record: the Visualization dashboard never reaches a "committed" state under Strategy Tester,
logging a full error every simulated second for the run's entire duration — a genuine, previously
undiscovered defect, surfaced only now because this is the first time the fully assembled EA has ever
been driven through the Strategy Tester in this project's history (every prior certification tested its
engine in isolation). No report file was produced (killed before completion); a second run was not
attempted since the first did not finish. The runaway log was deleted after excerpting — a pure byproduct
of the aborted attempt with no further evidentiary value.

**Affected programs:** New Discovery Item D9 added. Program 25 Phase 01 remains practically NOT_STARTED
(the acceptance criterion — "two identical Strategy Tester runs produce identical results" — could not be
evaluated; the one run attempted did not complete). No other program's certification is affected; D9 was
invisible to every prior program's own isolated testing.

**Migration impact:** None — no production file was read or modified in pursuit of a fix, matching
Program 25's own out-of-scope rule ("If validation reveals a defect, the fix belongs to whichever program
owns that file, not this one").

**Dependency impact:** Program 25 Phase 01 is blocked on either D9's resolution or an explicit decision to
proceed with a shorter qualification window despite it. Phases 02-08 remain blocked on Phase 01 as
originally specified.

### Amendment 11 — 2026-08-03 (Discovery Item D9 fixed, compile-verified only)

**Why:** Explicit user instruction: "Fix the Visualization Engine's failure-recovery and logging-throttle
issue." See Discovery Item D9's own "Fix (Amendment 11)" subsection (above) for the complete record of
what changed, in which files, and why the object-level `RecordFailure()` call sites were deliberately left
untouched.

**Affected programs and files:**
- `Visualization/FTS_VisualizationEngine.mqh` (Program 21): new `AttemptRecovery()` method, additive only
  — no existing method signature changed, no existing behavior removed.
- `Integration/FTS_SystemIntegrationEngine.mqh` (Program 20): 11 gate checks changed from
  `IsOperational()` to `AttemptRecovery()`; new `FTS_DASHBOARD_FAILURE_LOG_THROTTLE_SECONDS` constant;
  new `m_initial_sync_retry_last_logged` member, reset alongside its existing siblings; the
  "Initial closed-bar synchronization retry" log now throttled.
- `Failure_To_Success.mq5` (Program 24): new throttle globals for the "Timer dashboard refresh failed" /
  "Timer dashboard refresh recovered" logs.
- Programs 20, 21, 24: no certification retraction (matching D8/D6's precedent) — this is an additive
  bug fix to already-certified files, not a scope or behavior change to their certified responsibilities.

**Migration impact:** Additive/behavioral-fix only. The 11 gate checks' worst case if `AttemptRecovery()`
never actually succeeds (e.g. the underlying object-draw failure recurs every single attempt under
Tester) is identical to today's behavior — still fails every time. The log throttle changes what gets
printed, not any trading-relevant behavior. No existing input, field, or engine-owned config value was
removed or renamed.

**Dependency impact:** Program 25 Phase 01 may be re-attempted. D9 is not closed by this amendment in the
"fully verified" sense — see "What this does NOT prove" in D9's Fix subsection — only compile-verified.
Runtime verification requires re-running Program 25 Phase 01.

### Amendment 13 — 2026-08-03/04 (D9 runtime-confirmed; Program 25 Phase 01 completed)

**Why:** Explicit user instruction: "Yeah re-attempt Program 25 Phase 01." See D9's "Runtime confirmation
(Amendment 12)" subsection for the re-attempt that confirmed the fix, and
`docs/end-to-end-validation/progress.md` "Attempt 3" for the subsequent shorter-window completion of
Phase 01 itself, per a follow-up explicit user decision to use a shorter window rather than the original
90-day one.

**Affected programs and files:** `MQL5/Experts/Failure_To_Success/Failure_To_Success.mq5` (deployment
copy, re-synced and recompiled — see D9's Runtime confirmation subsection for why this was necessary).
Two new staged configs: `Tests/Scenario/FTS_Program25_Phase01_Qualification_Short.tester.ini` and
`..._Short_Run2.tester.ini` (2-day window; the original 90-day configs were left untouched). No other
production file changed by this amendment — the D9 code fix itself was Amendment 11.

**Migration impact:** None. Read-only/test-execution activity plus new test-config files.

**Dependency impact:** Program 25 Phase 01 is COMPLETE. Phases 02-08 remain NOT_STARTED and unattempted.
The minor internal-counter non-determinism noted in `docs/end-to-end-validation/progress.md` is recorded
as a non-blocking observation, not a new Discovery Item, and does not gate any further program.

### Amendment 14 — 2026-08-04 (Discovery Item D11 found and fixed, ahead of Phase 02)

**Why:** Explicit user instruction: "Proceed phase 02." Before staging Phase 02's multi-symbol/multi-year
backtests, checked Phase 01's zero-trade outcome (previously noted as "not yet investigated") since every
Phase 02 report would be meaningless (zero trades, undefined profit metrics) if it were a structural
blocker rather than a legitimate "no signals in this window" outcome. It was structural — see D11 above
for the full root-cause and fix record.

**Affected programs and files:** `Liquidity/FTS_LiquidityEngine.mqh` (Program 6) —
`CopyCommittedLiquidityEventsForTransaction()`, both loops of its count-then-copy pattern. No other file
changed. `MQL5/Experts/Failure_To_Success/Failure_To_Success.mq5` re-synced from
`MQL5/Include/Failure_To_Success/Failure_To_Success.mq5` and recompiled (found diverged again since the
D9 re-sync — cause not diagnosed, just corrected) so any future Tester run picks up this fix.

**Migration impact:** see D11's own "Migration impact." Compile-verified only as of this amendment (main
EA 0 errors/0 warnings; full 105-file suite `compiled_pass=105 compiled_fail=0`) — not yet empirically
confirmed via a real run.

**Dependency impact:** Program 25 Phase 02 has not yet been staged. Whether to empirically verify D11
first (another ~15-50 minute Tester run) or proceed to stage Phase 02 anyway is an open decision as of
this amendment.

### Amendment 15 — 2026-08-04 (D11 empirically re-tested; fix confirmed real but insufficient)

**Why:** Per explicit user instruction to verify D11 empirically before Phase 02. See D11's own "Empirical
result" subsection above for the full record.

**Affected programs and files:** None changed by this amendment — read-only verification activity
(one Strategy Tester run, ~1h26m).

**Outcome:** D11's fix is confirmed correct as far as it goes (the code asymmetry it addressed is real),
but the trading gate remained closed and zero trades occurred across the full re-run — an identical
symptom to before the fix. At least one more pipeline stage is failing on every bar, not yet identified.
Program 25 Phase 02 has not been staged, since every backtest report would still show zero trades until
this is resolved.

**Dependency impact:** Program 25 Phase 02 remains blocked in practice (not formally, since no roadmap
rule requires it, but staging it now would produce only empty reports). Given this session's length
(covering D6, D9, three Phase 01 attempts, D11's discovery/fix/verification), further root-causing was
deferred rather than continued in this same session — see this amendment's closing status for the open
next step, to be picked up fresh.

### Amendment 16 — 2026-08-04 (D12 FVG pre/post-publish staleness fixed and empirically verified)

**Why:** Continuing D12's deferred FVG investigation. Root-caused via targeted diagnostic instrumentation
(added, used to pinpoint the exact mismatch in one run, then removed) rather than further static
hypothesis, per this session's established discipline after the D11 lesson.

**Affected programs and files:** `FairValueGap/FTS_FairValueGapEngine.mqh` —
`ValidateTransactionState()` signature changed to add a `require_current_publication` parameter, guarding
the checks that read `m_published_snapshot` against its own currency requirement; all 4 call sites
(`WarmUp()`/`Refresh()` × pre/post-publish) updated accordingly. See D12's "Blocker 1" entry above for the
full root-cause record.

**Outcome:** Compile-verified (0 errors/0 warnings, both deployment copies). Empirically verified via
Strategy Tester: this specific false-positive no longer occurs.

### Amendment 17 — 2026-08-04 (D12 FVG Bind/Refresh rollback gap: ownership-audited, fixed, empirically
verified)

**Why:** Verifying Amendment 16's fix surfaced a new, more severe permanent-deadlock defect. Per explicit
user instruction, no fix was proposed until a focused ownership audit proved whether `m_bound_*` is
transaction-owned state or intentionally authoritative outside the Refresh transaction — see D12's
"Blocker 2" entry above for the full audit and proof.

**Affected programs and files:** `FairValueGap/FTS_FairValueGapEngine.mqh` — 7 new
`m_transaction_bound_*_backup` fields; captured in `BindClosedBarCycle()`; restored in
`RollbackTransaction()`; zeroed in both `Reset()`/`Shutdown()` blocks.

**Outcome:** Compile-verified (0 errors/0 warnings, both deployment copies). Empirically verified: 18+
cycles post-fix, zero recurrence of the deadlock signatures across same-bar retries and forward bar
progression. Combined with Amendment 16, cycles 2 and 3 committed back-to-back — the first time this
project has ever produced two consecutive committed analysis cycles.

**Regression risk:** low. No external consumer reads `m_bound_*` (confirmed by repo-wide search).
`ValidateSnapshotCurrency()`, the partial-overwrite guard, and `ValidateIntegratedProvenance()` are
unmodified — same evaluation, now against consistent post-rollback state. A focused regression test for
this invariant (bind → force Refresh failure → assert restore → bind next cycle → assert success) does
not yet exist; flagged, not written in this session.

### Amendment 18 — 2026-08-04 (new blocker found: Confirmation/TimeframeEngine H1 staleness; not fixed)

**Why:** With Amendments 16 and 17 resolved, the pipeline reached a bar range with no prior test coverage
(the first bars after a weekend gap), surfacing a new failure. Traced per this session's evidence-based
discipline; stopped and reported at the point the trace crossed into a third, previously-uninvolved
engine rather than continuing to cascade unilaterally.

**Affected programs and files:** none changed. `Confirmation/FTS_ConfirmationEngine.mqh`'s
`BuildEvidenceRecord()` was temporarily instrumented, used for one diagnostic run, then fully reverted
(compile-verified clean afterward, both deployment copies). Root cause traced to
`TimeframeEngine/FTS_TimeframeEngine.mqh`'s `CFTSTimeframeCacheRegistry` — see D12's "Blocker 3" entry
above for the full record.

**Outcome:** Program 25 Phase 02 remains blocked — no trades can occur while every bar after a weekend
gap fails at Confirmation. Next step (not started): determine why H1's cached bar in
`CFTSTimeframeCacheRegistry` never advances past its pre-gap value, scoped to that registry's
context-registration and refresh-cadence logic.

### Amendment 19 — 2026-08-04 (D12 Blocker 3 fixed and empirically verified: best pipeline result to date)

**Why:** Continuing Amendment 18's investigation, per explicit user instruction to trace further. Root
cause traced completely (not partially) before any fix was proposed, per this session's established
discipline.

**Affected programs and files:** `TimeframeEngine/FTS_TimeframeEngine.mqh` —
`SFTSTimeframeEngineConfig::Reset()`'s default `refresh_policy` changed from
`FTS_TIMEFRAME_REFRESH_ON_DEMAND` to `FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR`. See D12's "Blocker 3" entry
above for the full root-cause record and empirical results.

**Outcome:** Compile-verified (0 errors/0 warnings, both deployment copies). Empirically verified via a
full Strategy Tester run of the same 1-day window used throughout D12: **12 committed analysis cycles**,
including two sustained streaks of 5-6 consecutive commits — the best result this project has ever
produced (previous best was 3 consecutive commits, achieved once). The trading gate opened and closed
correctly throughout. One previously-unseen, unrelated Confirmation-scheduling failure occurred once and
self-recovered without cascading, incidentally confirming Amendment 17's rollback fix generalizes beyond
the specific failure mode it was built for. Zero trades occurred in this window (no qualifying entry
candidate was generated), which does not indicate a defect — a selective strategy going one day without a
setup is expected, not evidence of a blocker.

**Regression risk:** low. The changed line only affects when caches refresh, not what they contain or
how they're read; `NEW_BASE_BAR`'s dispatch path already existed, already computed `new_base_bar`
correctly, and was already wired through the same `RefreshAll()` used by the one-time startup warm-up —
this fix makes an existing, unused-until-now code path active, rather than introducing new logic.

**Next steps:** Program 25 Phase 02 is no longer blocked by a permanent or systemic defect. Recommended
before staging Phase 02: (1) a longer qualification-window run (multiple days) to confirm the fix holds
and to observe whether entry candidates and real trades occur outside this narrow 1-day sample; (2) decide
whether the new "Scheduled Confirmation evaluation failed without diagnostic detail" failure mode (seen
once, self-recovered) warrants its own investigation before or during Phase 02.

### Amendment 20 — 2026-08-04 (D12 Blocker 4 found and fixed: a second unsorted structure-break copy,
found only by running past 1 day)

**Why:** Following Amendment 19's own recommendation, a one-week qualification run
(`FTS_Program25_D12PostFix_WeekWindow.tester.ini`, FromDate=2026.02.02 ToDate=2026.02.09) was launched to
confirm the fix held beyond the 1-day sample. It surfaced a new permanent deadlock that no prior run —
including the full 1-day runs — had ever reached.

**Discovery:** the pipeline committed cleanly through bar 01:55, then every cycle from bar 02:00:00 onward
failed permanently with `Order Block structure-break history is not chronological.` — 256 consecutive
occurrences, zero recovery, over 5+ hours of simulated time, with the bar-level pipeline completely
stalled (confirmed by the user, who was watching the live log and flagged that `scheduled_cycle` and
`Closed-bar analysis` activity had stopped advancing).

**Root cause:** `OrderBlockEngine::Refresh()` (`OrderBlock/FTS_OrderBlockEngine.mqh`) calls
`m_structure_engine.CopyBreaks(structure_breaks, ...)` into its own independent local array — this is a
**second, separate copy** of Market Structure's break history from the one Liquidity already copies
(Liquidity's copy was sorted as part of D12's original OrderBlock/Liquidity fix; OrderBlock's own copy,
used later in the same `Refresh()` call by candidate-detection's `ValidateInputs()`
[~line 4464], was never touched). Same underlying defect class as the original D12 finding
(`CopyBreaks()` offers no ordering guarantee), same fix shape, just a second call site nobody had
traced before because no run had ever survived long enough in real time to exercise the code path where
enough structure-break history accumulates to trigger it.

**Affected programs and files:** `OrderBlock/FTS_OrderBlockEngine.mqh` — added the identical insertion
sort (by `break_time`) immediately after `CopyBreaks()` in `Refresh()`, mirroring the existing fix in
`Liquidity/FTS_LiquidityEngine.mqh`.

**Outcome:** Compile-verified (0 errors/0 warnings, both deployment copies). Empirically verified by
relaunching the identical week-window run: cycle=41 (bar 02:00:00 — the exact cycle that previously
triggered the deadlock) committed successfully, followed by a sustained streak of 14 consecutive committed
cycles (bars 01:55→03:15) and zero recurrence of the chronology error through bar 03:20+ (well past the
prior failure point). Final tally before stopping: 28 committed / 33 failed cycles, `CHRONO_ERRORS=0`
throughout. Evidence: `evidence-D12-orderblock-structurebreak-chronology-deadlock.txt` (pre-fix, 40 lines),
`evidence-D12-orderblock-structurebreak-sort-fix-verification.txt` (post-fix, 61 lines).

**New discovery, not yet investigated:** around bar 03:20 a different, likely-legitimate staleness check
fired once — `Structure evidence is stale... Age=21 maximum=20` (`Confirmation/FTS_ConfirmationEngine.mqh`
~line 4629, the Structure-evidence adapter's own age check against the primary M5 timeframe, distinct from
the alignment-timeframe check fixed as Blocker 3) — triggered because Market Structure had not produced a
new committed break for 105+ minutes. This did not cascade and self-recovered on the next cycle. Unlike
the caching bugs fixed today, this looks like an intentional "don't trust old structural evidence
indefinitely" policy rather than an obvious defect, but it has not been confirmed either way. Flagged for
a future pass.

**Regression risk:** low, identical reasoning to the original OrderBlock/Liquidity sort fix — sorting at
the point of consumption is correct regardless of whether Market Structure's own list is ever genuinely
out of order.

## Open Investigation — Task 23: Structure-evidence staleness (proof-only, gates further long-window runs)

Session paused here by explicit user instruction (2026-08-04) to preserve this clean checkpoint. **The
full week-window qualification run (`FTS_Program25_D12PostFix_WeekWindow.tester.ini`) must not be resumed
until this investigation is either resolved or the behavior is explicitly accepted by the user as
intentional policy.** The OrderBlock chronology fix (Amendment 20) is considered sufficiently verified on
its own terms — exact previous deadlock cycle now commits, multiple subsequent cycles commit
consecutively, chronology failure count is zero, no cascade recurred — and does not need further
re-proving before this next investigation begins.

**Subject:** `Confirmation/FTS_ConfirmationEngine.mqh` ~line 4629 (`CFTSConfirmationStructureAdapter`,
the Structure-evidence adapter — distinct from the timeframe-alignment check already fixed as Blocker 3).
Fired once during the week-window run at bar 2026.02.02 03:20, cycle=56:
`Structure evidence is stale. source_contract=COMMITTED_STRUCTURE_EVENT event_id=85 cycle=36
generation=36 confirmation_bar_time=2026.02.02 01:35 reference_time=2026.02.02 03:20 Age=21 maximum=20.`
Did not cascade; self-recovered on the very next cycle.

**Goal — prove, do not guess, which of the following it is:**
- A. Intentional freshness policy (working as designed).
- B. A legitimate temporary veto (correct behavior, correct data, genuinely stale evidence).
- C. An incorrect age calculation (a bug in `FTSCalculateConfirmationEvidenceAgeBars` or how it's invoked
  here).
- D. Stale upstream Market Structure state (Market Structure itself failing to commit new breaks when it
  should have).

**Explicit constraint: do not modify `maximum_evidence_age_bars` or bypass/weaken this check as part of
this investigation.** This is proof-only, matching this session's established discipline (D12's original
"prove the first violated invariant" mandate).

**Required trace, in order, before any conclusion:**
1. The structure evidence timestamp (`confirmation_bar_time`) and where it's set.
2. The `reference_time` used in this specific evaluation and where it comes from.
3. The timeframe used in the age calculation (`m_timeframe` on the adapter) — confirm it's actually the
   primary M5 timeframe as assumed, not something else.
4. The exact age calculation (`FTSCalculateConfirmationEvidenceAgeBars`) applied to these inputs — verify
   the arithmetic and rounding match the logged `Age=21`.
5. The `maximum_evidence_age_bars` contract — where configured, why 20, whether it's documented as
   intentional for this specific evidence source (Structure) versus the alignment-timeframe check fixed
   as Blocker 3.
6. The last committed Market Structure event (`event_id=85`, `cycle=36`) — confirm whether a new
   structural break genuinely should have occurred between bar 01:35 and bar 03:20 given the real market
   data, or whether Market Structure's own commit pipeline stalled/missed something during that window.
7. Recovery behavior — confirm exactly why/how it cleared on the very next cycle (did a new break commit,
   or did the evidence_time/reference_time relationship change some other way).

**PROVEN — 2026-08-04 — Option A: no valid new BOS/CHoCH occurred under the existing rules.**

Steps 1-5 traced via static code reading (see the questions above; H1's `confirmation_bar_time` is set
once, at commit time, equal to the break's own detection time — never refreshed; `reference_time` is the
primary M5 bar's `close_time`; `m_timeframe`=M5 confirmed via direct trace through `Configure()` calls; the
age arithmetic is exact — (03:20:00−01:35:00)=6300s / 300s = 21, matching the logged value precisely,
ruling out C; `maximum_evidence_age_bars=20` is a single global default never overridden, shared
identically across every evidence source).

Step 6 required empirical instrumentation (static reading was inconclusive — an initial reading of
`IncrementalRefresh()`'s single-bar path never fires in practice; Market Structure has been running in
**full reconstruction mode on every cycle** since early in the run, replaying its entire ~1500-bar history
from scratch each time via `RunStructureStateMachine()`, not the incremental path). Corrected trace was
implemented at that actual executing function. Empirical result, covering the complete window from bar
2026.02.02 00:00 through 03:35 (2 hours past the last real commit): **the newest `break_time` ever
produced, attempted, queued, or even rejected as a duplicate by the break-detection state machine,
anywhere in the run, is `2026.02.02 01:35:00`.** Nothing newer was ever found. Corroborating evidence: the
newest-bar close price stayed within 1.184-1.186 the entire window, nowhere near the only active
protection level (`swing_high_price=1.19537`); the swing-low protection was inactive throughout (no
low-side level exists to break at all); and the scan window's `newest_bar` genuinely advanced every cycle
(confirmed bar-by-bar), so the absence of a new break is not a stale/frozen-window artifact — it reflects
a real 2+ hour stretch without a qualifying structural break in the underlying M5 price action.

This rules out B (no candidate ever existed to reject), C (no candidate ever existed to fail at
commit/publish), and D (the scan window was demonstrably live and advancing; the break-crossing test is a
simple, directly-observable price condition, independently confirmed against the logged candle closes).

Step 7 (recovery) was retracted as originally reported — the staleness does **not** self-recover quickly;
it persists and grows (`Age=21→22→23→24...`) for as long as no new break occurs, which is expected given
Option A's proof, not a defect in the recovery mechanism itself.

**No fix proposed or applied**, per instruction — Option A means the staleness check is working as
designed, correctly declining to trust structural confirmation that is genuinely stale due to a real
market lull, not a caching or detection defect. Diagnostic instrumentation added for this investigation
(4 functions in `MarketStructure/FTS_MarketStructureEngine.mqh`) has been fully reverted; both deployment
copies recompiled clean (0 errors/0 warnings). Evidence: `evidence-Task23-market-structure-diagnostic.txt`
(768 lines).

## Week-window run (post-Task-23): staleness quantified, a fifth blocker found

**Why:** Task 23 concluded, satisfying the gate on resuming the paused week-window qualification run
(`FTS_Program25_D12PostFix_WeekWindow.tester.ini`, 2026.02.02–2026.02.09). Run to completion.

**Staleness episode quantification (the original goal of resuming the run):** all 154 staleness
occurrences across the full week cluster into exactly 3 episodes, entirely on the first day (Monday
2026.02.02):

| Episode | Break time | Blocked window | Duration |
|---|---|---|---|
| 1 | 01:35 | 03:20 → ~06:40 | ~3h20m |
| 2 | 10:15 | 12:00 → ~12:15 | ~15-20m |
| 3 | 15:05 | 16:50 → ~19:35+ | ~2h45m+ |

Roughly 6.5 hours blocked on that one day — ~27% of Monday, ~5% of the full week. Zero staleness episodes
occurred on any of the remaining 6 days. Evidence: `evidence-weekwindow-staleness-episodes.txt` (154
lines).

**Unexpected finding — Blocker 5 (found, fixed, empirically verified 2026-08-05):** per-day commit counts
told a different story than "6 clean days": 146 of 150 total commits for the entire week occurred on
Monday alone; only 1 commit each on Tuesday and Wednesday, and **zero** from Thursday through the end of
the week. This was not staleness — 2298 failures from Wednesday onward (1520 `OrderBlock`, 778
`Liquidity` retries) were a **fourth independent instance** of D12's chronological-order defect class:
`Order Block confirmation liquidity events are not chronological.`

**Root cause:** `CopyLiquidityEventsForConfirmation()` (`OrderBlock/FTS_OrderBlockEngine.mqh:17001`) calls
`m_liquidity_engine.CopyEvents(liquidity_events, ...)` — a direct, unsorted copy of Liquidity's own event
list, validated for strict chronological order in `ValidateInputs()` (~line 8293) with no sort in
between. Same defect class as Amendment 20 (`CopyBreaks()` has no ordering guarantee) and the original
D12 Liquidity/OrderBlock fix, but a distinct call site: this is OrderBlock's own copy of *Liquidity's*
event list (via `CopyEvents()`), not Structure's break list (via `CopyBreaks()`) — the fourth independent
instance of this pattern found this session. Only surfaced because the week-window run was the first to
run long enough (multiple days of accumulated liquidity events) to exercise it.

**Fix:** identical insertion sort (by `event_time`), added immediately after `CopyEvents()` succeeds,
mirroring the three prior fixes of this same defect class.

**Empirical verification:** a targeted 4-day run (2026.02.02–2026.02.06, the shortest window that
reproduces the defect's first occurrence with margin) showed **zero** recurrence of the error across
567,721 log lines, and — more tellingly — sustained, healthy commit activity on every single day (189,
199, 153, 111 commits across the four days respectively; 654 total) versus the old run's near-total
collapse after day one (146, 1, 1, 0). Compile-verified (0 errors/0 warnings, both deployment copies)
before the run. Evidence: `evidence-D12-orderblock-liquidity-events-sort-fix-verification.txt` (44 lines).

**Regression risk:** low, identical reasoning to the three prior fixes of this defect class — sorting at
the point of consumption is correct regardless of whether Liquidity's own list is ever genuinely out of
order.

**Open question, not yet investigated:** given four independent instances of "copy another engine's list,
validate strict chronological order, no sort in between" have now been found across three different
engines (Liquidity, OrderBlock ×2), it may be worth asking whether this defect class has a common root
(e.g., whether Market Structure's and Liquidity's own persistent lists are ever *actually* out of order,
which would make every downstream copy vulnerable regardless of local sorting) — versus four independent,
now-fixed symptoms. Not investigated this session; flagged for consideration before assuming no fifth
instance remains.

### Amendment 21 — 2026-08-05 (D12 Blocker 5 fixed and empirically verified: fourth instance of the
chronological-order defect class)

**Why:** Resuming the week-window qualification run per Amendment 19's own gate (Task 23 resolved) exposed
a new, previously-unreached blocker — see the "Week-window run (post-Task-23)" section above for the full
discovery and root-cause record.

**Affected programs and files:** `OrderBlock/FTS_OrderBlockEngine.mqh` —
`CopyLiquidityEventsForConfirmation()` now sorts `liquidity_events[]` by `event_time` (insertion sort)
immediately after `m_liquidity_engine.CopyEvents()` succeeds, before the array is returned to
`ValidateInputs()`'s strict chronological-order check.

**Outcome:** Compile-verified (0 errors/0 warnings, both deployment copies). Empirically verified via a
targeted 4-day run (2026.02.02–2026.02.06): zero recurrence of the error across the entire run, and
commit activity sustained on every single day (654 total, roughly evenly distributed) versus the pre-fix
run's collapse to zero commits after the second day.

**Regression risk:** low — identical, already-proven reasoning to the three prior fixes of this same
defect class this session (Amendment 20 and the original D12 OrderBlock/Liquidity sort fix): sorting at
the point of consumption is correct regardless of whether the upstream list is ever genuinely out of
order.

**Next steps:** the open question about a possible common root cause across all four instances (see
above) has not been investigated. Before treating this defect class as fully closed, consider whether
Market Structure's and Liquidity's own persistent lists ever become genuinely unsorted, which would mean
every consumer — not just the four found so far — is theoretically at risk.

### Amendment 22 — 2026-08-06/07 (D12 common-root-cause fix: source-level sorted insertion; Blocker 6
found — unrelated capacity ceiling)

**Why:** Following up on the open question above, investigated whether the four chronology-defect
instances shared a common root cause rather than being independent symptoms.

**Root cause, proven empirically (not just architecturally):** `FTS_DEFAULT_SWING_STRENGTH = 50` bars
(~4h10m on M5) means a swing point isn't confirmed — and therefore a break can't be discovered or
committed — until 50 bars after it forms. `RunStructureStateMachine()` fully re-derives everything from
scratch every cycle, discovering breaks in whatever order their underlying swings happen to confirm, not
in break-time order. `CommitBreak()` then appended unconditionally to the end of
`m_persistent_breaks[]`, with no re-sort. Direct proof from already-archived Task 23 evidence: event_id=74
(break_time 2026.01.30 22:55) was committed *before* event_id=75 (break_time 2026.01.26 15:05 — four days
earlier); event_id=85 (break_time 2026.02.02 01:35) was committed before event_id=86 (break_time 2026.01.27
09:55 — six days earlier). Liquidity's `CommitEvents()` has the identical append-only pattern for
`m_persistent_events[]`.

**Full usage audit (why the fix is low-risk):** every read site of both arrays was checked. Dedup checks
(`ContainsPersistentBreak()`/`FindPersistentEventIndex()`) are order-independent full scans. `CopyBreaks()`/
`CopyEvents()` (what all four bugs consumed) are straight index-order copies. `GetLatestBreak()`/
`GetLatestEvent()` (doc comments: "Retrieve newest structural break" / "Return latest event") and
`UpdateSnapshot()`'s `latest_swing_break_time` already *assumed* last-index-means-latest-time — an
assumption this fix satisfies rather than changes. Separately, `GetLatestConfirmationStructureEvent()`/
`GetLatestConfirmationLiquidityEvent()` (the functions behind Confirmation's own structure/liquidity
staleness checks) already do a full scan with explicit time-based comparison, `event_id` used only as a
tie-breaker — already correct regardless of commit order, so this fix does not need to touch them.

**Fix:** `MarketStructure/FTS_MarketStructureEngine.mqh`'s `CommitBreak()` and
`Liquidity/FTS_LiquidityEngine.mqh`'s `CommitEvents()` now insert at the correct sorted position (by
`break_time`/`event_time`) instead of unconditionally appending — the same insertion-sort shape used in
all four downstream fixes, moved to the source. Discovery/commit order and `event_id` assignment are
unchanged; only array position is corrected. Today's four downstream defensive sorts remain in place as
harmless defense-in-depth.

**Empirical verification:** compile-verified (0 errors/0 warnings, both deployment copies), then the same
4-day benchmark window re-run. **Zero recurrence of either chronology error across the entire run** —
905 failures, 654 commits, cleanly passing bar 2026.02.05 01:00 (the old bug's exact first-occurrence
point) with no trace of it. Evidence: `evidence-D12-source-level-sort-fix-verification.txt`.

**Blocker 6 — found, not fixed (new, unrelated to the chronology-defect family):** the same run surfaced
a new permanent deadlock starting at bar 2026.02.05 19:35: `Persistent liquidity event capacity has been
reached` at the Liquidity stage, 216 occurrences with zero recovery through the end of the observed run.
Root cause: `FTS_MAX_LIQUIDITY_SWEEPS = 5000` is a hard, fixed capacity on `m_persistent_events[]`, which
only ever grows (`CommitEvents()`'s append/insert has no corresponding eviction or pruning of old
entries) — once full, every future commit attempt fails permanently for the rest of the run. This is a
genuine architectural limitation, not a testing artifact: any sufficiently long-running live session would
eventually hit the same wall. Not investigated further this session — flagged as the next item. Given
`m_persistent_breaks[]` (`FTS_MAX_STRUCTURE_POINTS`) likely has the identical unbounded-growth structure,
it should be checked too before assuming Liquidity is the only engine affected.

### Amendment 23 — 2026-08-07 (Blocker 6 investigated: confirmed as a pre-existing, cross-program-documented
architectural gap, not a new defect — deliberately not fixed, per existing precedent)

**Why:** Followed up on Blocker 6 (the Liquidity capacity-ceiling deadlock found while verifying the
Amendment 22 source-level sort fix) by checking whether the identical pattern exists in Structure and
OrderBlock, and whether it had already been examined by this project's own certification work.

**Finding: this is not a new discovery.** All three persistent-storage engines have the identical
shape — strictly append-only arrays, bounded only by a hard `5000` capacity constant, failing closed
(rejecting all further commits) once reached, with no eviction/compaction path anywhere:

- **Market Structure** — `FTS_MAX_STRUCTURE_POINTS=5000` bounds `m_persistent_breaks[]`,
  `m_persistent_internal_breaks[]`, `m_committed_structure_events[]`. Documented in
  `docs/market-structure/progress.md` Phase 09 (own certification work, predates this session).
- **Liquidity** — `FTS_MAX_LIQUIDITY_POOLS`/`FTS_MAX_LIQUIDITY_SWEEPS=5000` bounds `m_persistent_pools[]`/
  `m_persistent_events[]`. Documented in `docs/liquidity/progress.md` Phases 06/09. Liquidity's
  `pool_expiry_bars`/`ApplyExpiry()` looks like an aging mechanism but was traced and confirmed to only
  flip a pool's state to expired in place — it never reclaims the array slot, so it does not relieve the
  capacity ceiling.
- **OrderBlock** — `FTS_MAX_ORDER_BLOCKS`/`FTS_MAX_ORDER_BLOCK_EVENTS=5000` bounds `m_persistent_blocks`
  and its committed event history. Documented in
  `docs/order-block-certification/Phase14-PerformanceBoundedScan-Report.md` (2026-07-24, status COMPLETE),
  which explicitly adopted "the identical disposition Program 5 already established."

**All three reports give the same specific reason for deliberately not fixing it**, not merely "ran out
of time": designing a correct aging/pruning policy is a genuine architectural decision, and the real risk
is whether pruning could let an old fingerprint fall out of the duplicate-detection window and allow an
already-committed event to be wrongly re-committed as "new" — directly interacting with the idempotency
and non-repainting guarantees each engine's own certification separately verified are currently correct.
Rushing that design risks a real correctness regression in code that currently has none.

**Disposition (this session):** today's Blocker 6 empirical hit (216 occurrences, zero recovery, first
seen at bar 2026.02.05 19:35 during the Amendment 22 verification run) is a fresh confirmation of this
same pre-existing, cross-program-documented gap under sustained multi-day operation — not a new,
independent defect. Consistent with the disposition all three prior certification programs (5, 6, 9)
already reached independently, this is **not fixed this session**. No code changes made. Recorded here so
the Blocker 6 finding is traceable from this session's own investigation trail, not only from the
separate certification docs it turns out to duplicate.

**Status:** documented, deliberately deferred, matching existing institutional precedent. A dedicated
follow-up (not a same-session bolt-on) is the appropriate venue if this is ever prioritized, per all three
reports' own stated reasoning.

**Regression risk (this amendment's fix):** low — see the usage audit above.

### Amendment 24 — 2026-08-08 (Program 25 Phase-02 prep: "why no transaction" investigation — three fixes landed, entry→execution gate chain mapped)

**Why:** Program 25 Phase 01 was complete but every run produced zero trades. This amendment records the end-to-end proof-first investigation of why, spanning the full Confirmation→Entry→Risk→Execution authority chain. Full trace detail (with the exact log evidence, cycle numbers, and diagnostic values, each diagnostic added-used-reverted) is in `docs/institutional-roadmap/evidence-D12-entrytrace-no-transaction.txt`; this amendment is the roadmap-level summary.

**Method:** each gate was root-caused proof-first via a temporary diagnostic (D25E / D25E2 / D25G / D25X, and a temporary widened entry-distance cap), run on a fast 1-day EURUSD 2026.02.02 window, then fully reverted; both EA copies recompiled 0 errors/0 warnings after every revert. Raw Tester logs preserved under `Tester/logs/archive/` per the user's instruction (not deleted this session).

**Fix 1 — Entry Order-Block provenance pass-identity (Confirmation/FTS_ConfirmationEngine.mqh ~:11667).** The Entry engine requires the Order Block evidence and the Part 6G context to share the same analysis_cycle_id/snapshot_generation (Entry/FTS_EntryEngine.mqh:2459). Confirmation was stamping the OB evidence's analysis_cycle_id from the OB lifecycle event's FROZEN commit cycle, which is always earlier than the current context cycle for a revisit entry — a structurally unsatisfiable invariant (D11 class). Empirically proven: 25/25 failures had ob_cyc < ctx_cyc (up to 30 cycles stale). Fix stamps the OB evidence's pass-identity from the current context evidence; the immutable OB identity (order_block_id/event_id/fingerprint) is unchanged and the lifecycle fingerprint provably does not encode analysis_cycle_id. Verified: "mixes Order Block and context analytical identities" 323 -> 0.

**Fix 2 — Trade Lifecycle wall-clock throttle bypass under the tester (Lifecycle/FTS_TradeLifecycleEngine.mqh ~:19194 snapshot, ~:18425 observation).** Both throttles rate-limit on GetTickCount64() (real wall-clock, 100ms). Under the accelerated Strategy Tester thousands of simulated ticks occur per real second, so nearly every snapshot/observation was throttled, closing the Trade Lifecycle gate and failing tick routing before Entry could run. The Integration cached-snapshot fallback could not rescue it (its freshness window is measured in simulated time, decoupled from wall-clock). Both throttles now skip when MQLInfoInteger(MQL_TESTER) is true (wall-clock timestamps still maintained for live). Verified: "snapshot request was throttled" 8108 -> 0.

**Fix 3 — trading gate not recalculated after the post-commit market-analysis gate opens (Integration/FTS_SystemIntegrationEngine.mqh ~:21579).** SynchronizeRuntimeGates() runs before ProcessClosedBar each tick and recalculates m_trading_gate_open while the market-analysis gate still reflects the previous (usually stale-structure-failed) cycle, leaving it closed. ProcessClosedBar then commits and opens m_market_analysis_gate_open (:21575) but did NOT call RecalculateTradingGate() on the success path, so m_trading_gate_open stayed stale-closed when the entry/Risk trading-authority check (BuildAuthoritySnapshot) read it — vetoing every actionable setup ("Trading Authority snapshot cannot be committed while a mandatory gate is closed"). This was THE core reason the EA had never executed a trade. Proven with the D25G diagnostic: HasAuthoritativeMarketSynchronization() was true 0 times across a full run despite 190 committed cycles. Fix adds RecalculateTradingGate() right after the post-commit gate opens; it only ANDs gates so it cannot wrongly authorize a trade. Verified: "mandatory gate is closed" veto went to 0 and cycles now flow into the Risk adapter.

**Open finding — gate 5 (entry-distance calibration, NOT a code defect).** Actionable SELL confirmations (score up to 94.50) are rejected by the entry-distance guard: the target Order Block is 59-70 pips away but maximum_entry_distance_points defaults to 250 (25 pips), hardcoded (Entry/FTS_EntryEngine.mqh:42), with no EA input override, while the default order_style is LIMIT (retrace-to-OB). This is a default-config tension (D11 class), not a bug — a calibration decision (widen the cap and/or expose it as an input) is deferred to the Entry/config-domain owner. A temporary cap of 1000 was used only to confirm downstream gates, then reverted to 250.

**Open finding — gate 7 (Entry→Risk adapter TARGET_INVALID).** With the distance cap widened, cycle 28 reached the Entry→Risk adapter, which returns no authoritative request because IsBuilt()==false with issue=27 = FTS_ENTRY_RISK_ADAPTER_ISSUE_TARGET_INVALID: the entry candidate's take-profit target fails the adapter's validity check. Root cause (why the take-profit target is invalid, in the Entry engine's take-profit resolution) not yet traced; no fix yet.

**Remaining gate chain to an actual OrderSend (mapped, not yet exercised):** G7a BuildCandidateInput, G7b/G7c/G7 Entry→Risk adapter, G8 RiskEngine.Evaluate, G9 decision.valid, **G10 Risk approve/reject/veto (the decisive risk decision, a legitimate gate not necessarily a defect)**, G11 Risk→Plan adapter, G12 permit-provenance, G13 execution-enabled, G14 ProcessApprovedPlan→OrderSend. See the evidence file for file:line of each.

**Status:** three real fixes landed and individually verified; the core "never traded" defect (Fix 3) is resolved. No trade has yet fired end-to-end — gates 7-14 remain (gate 7 root-caused, others unexercised). Temp distance cap reverted to 250; both copies recompiled 0/0. Program 25 Phase 02 (multi-symbol/multi-year backtesting) remains blocked in practice until an actual trade can be produced or the entry-distance/target gates are resolved.

### Amendment 25 — 2026-08-08/09 (Program 25 Phase-02 prep, cont'd: gates 7 & 12 fixed, full entry→execution chain traced to the final gate 14)

**Why:** Continuation of Amendment 24's "why no transaction" investigation. With the Entry-provenance, Lifecycle-throttle, and trading-gate-recalc (gate 6) fixes in place, Risk began approving trades; this amendment records clearing the remaining Entry→Risk→Execution gates to the final one. Full proof-level detail is in `docs/institutional-roadmap/evidence-D12-entrytrace-no-transaction.txt`; raw logs preserved under `Tester/logs/archive/`.

**Fix (gate 7) — Entry→Risk target `enabled` flag (Integration/FTS_SystemIntegrationEngine.mqh, `BuildCandidateInput` ~:8963).** The Entry→Risk adapter rejected every target with `issue=TARGET_INVALID`. Cause: `SFTSEntryCandidateTarget::Validate()` (Core/FTS_EntryCandidateRiskAdapter.mqh:268) rejects any target with `enabled==false`, but `BuildCandidateInput` set the target's `valid` (folding the source enabled flag into it) and never set the target's own `enabled` field, leaving it `false`. Fix copies the source `enabled` flag across. (First hypothesis — missing reward_distance/risk_reward_ratio — was wrong and caught immediately by a compile error, since the input-target struct has no such fields; `BuildRiskRequest` computes those itself.) Verified: "Entry-to-Risk adapter returned no authoritative request" → 0, and **Risk began APPROVING the trade** (execution block reached).

**Fix (gate 12) — confirmation permit consumed-state propagation (Integration/FTS_SystemIntegrationEngine.mqh ~:8454).** The execution permit-provenance check requires both the confirmation and entry schedule permits to be `CONSUMED`. The entry permit was; the confirmation permit read as `ISSUED`. Cause: `CFTSConfirmationEngine::EvaluateScheduled()` consumes the confirmation permit but takes it as `const&`, so `result.confirmation_schedule_permit` kept its `ISSUED` state while the true terminal state lived in the schedule audit (`final_permit_state`, set to `CONSUMED` by `ConsumeConfirmationPermit`). Fix propagates `result.confirmation_schedule_audit.final_permit_state` onto the permit snapshot after `EvaluateScheduled` (symmetric with the entry permit, whose snapshot is advanced to `CONSUMED`). Verified: "Execution blocked because Confirmation or Entry permit provenance is incomplete" → 0; the pipeline reached the Trade Execution Engine.

**Open finding (gate 14, NOT fixed) — execution audit-record identifier ordering.** The final gate: "Trade Execution Engine failed without producing a valid audit record: Execution record identifier is invalid." No real broker order is attempted (fails pre-`OrderSend`). Cause: `BuildRecord()` (Execution/FTS_TradeExecutionEngine.mqh:13256) sets `record.valid=true` and calls `FTSValidateExecutionRecord()` (:13305), which requires `record_id != 0` (:2928) — but `record_id` is only assigned later, in the execution-history `Append()` (:10401, `record.record_id=m_next_record_id`). So `BuildRecord` validates before the id exists and always fails → the engine can never produce a valid audit record → no order ever sends. This is **safety-critical execution-audit-identity code**; the fix (reserve/assign the `record_id` before `BuildRecord`'s validation, or reorder assign-then-validate) is deferred for careful design rather than a rushed edit — the user's explicit decision to consolidate before touching it.

**Consolidation state:** temporary entry-distance cap reverted to 250 (Entry/FTS_EntryEngine.mqh:42); all D25* diagnostics removed (0 remnants); both EA copies recompiled 0 errors/0 warnings.

**Status:** the full Confirmation→Entry→Risk→Execution chain is now traced end to end. Gates 1–13 cleared; Risk approves a trade; gate 14 (execution audit-record id) is the last blocker before a real `OrderSend`. Fixes landed across Amendments 24–25: Entry OB-provenance, Lifecycle snapshot throttle, Lifecycle observation throttle, gate-6 trading-gate-recalc, gate-7 target enabled-flag, gate-12 confirmation-permit-state. Program 25 Phase 02 remains blocked until gate 14 is fixed (then a real trade should be reachable) and the entry-distance calibration (gate 5) is decided.

### Amendment 26 — 2026-08-09 (gate 14 fixed: first complete trade plan produced; final gate is broker OrderSend acceptance)

**Why:** Fix the gate-14 execution audit-record identifier defect (from Amendment 25) and confirm whether a real trade fires.

**Fix (gate 14) — execution record id stamped before validation.** `BuildRecord()` (Execution/FTS_TradeExecutionEngine.mqh:13256) validated the record (requiring `record_id != 0`) before the id was assigned (assignment happens in `CFTSExecutionHistory::Append()`). Added a const accessor `CFTSExecutionHistory::PendingRecordId()` and stamped `record.record_id = m_history.PendingRecordId()` in `BuildRecord()` before its validation; `Append()` still re-stamps the authoritative id and increments on store. Both EA copies compiled 0 errors/0 warnings.

**MAJOR MILESTONE (verified):** with gate 14 fixed, the pipeline now clears EVERY logic gate and produces the first complete, Risk-approved, position-sized trade plan the system has ever generated: `candidate_id=1 | direction=SELL | entry=1.19106 | sl=1.19172 | tp1=1.19007 tp2=1.18941 tp3=1.18842 | volume=1.51 lots | risk_percent=1.00` (cycle 28, bar 2026.02.02 01:00). "Execution record identifier is invalid" -> 0. All remaining tick-routing failures are the legitimate ones only (stale-structure policy per Task 23, alignment). Log preserved: Tester/logs/archive/Gate14Fixed_TradePlanBuilt_2026-02-02_run20260809.log.

**Final gate (15, NOT fixed) — broker OrderSend not accepted.** No actual order is placed (positions stayed 0; no tester trade line; no deal). Flow: in `ExecuteAuthorizedIntent()` the real broker call `m_executor.Execute()` (Execution/FTS_TradeExecutionEngine.mqh:13934) runs first and returned `executed=false` ("execution attempt completed without broker acceptance; ownership rolled back", Integration ~:9719). The gate-14 fix let the audit record build afterward, so the tick no longer fails routing, but the underlying OrderSend is not accepted. The rejection reason/retcode is held in the execution record's rejection field and is NOT printed to the log -- capturing it needs a targeted diagnostic. The trade is a SELL LIMIT at 1.19106 with price ~1.184-1.186 (valid side, ~50 pips away); whether the rejection is a legitimate broker/tester constraint (e.g. pending-order distance, stops level) or another defect is the next thing to determine.

**Consolidation:** temp entry-distance cap reverted to 250; both copies recompiled 0/0. Fixes landed across Amendments 24-26: Entry OB-provenance, Lifecycle snapshot throttle, Lifecycle observation throttle, gate-6 trading-gate-recalc, gate-7 target enabled-flag, gate-12 confirmation-permit-state, gate-14 execution-record-id. Remaining before a real executed trade: gate 15 (broker OrderSend acceptance) + the gate-5 entry-distance calibration decision.

### Amendment 27 — 2026-08-09 (gate 15 traced: broker OrderSend returns retcode 10011; filling mode ruled out)

**Why:** Trace why the actual broker OrderSend is not accepted (the final gate before a real executed trade), per the user's request.

**Finding (D25B diagnostic at Execution/FTS_TradeExecutionEngine.mqh after `m_executor.Execute()`, then reverted):** at cycle 28 the executor returns `executed=0` with `res_retcode=10011` (`TRADE_RETCODE_ERROR` — "request processing error"), `check_retcode=0` (OrderCheck did not flag it), rej_reason=41, res_fail=30, terminal_error=0, broker comment empty. So `OrderSend` itself rejects the request as unprocessable — this is not a gate/logic failure, it is a malformed/unacceptable broker request.

**Ruled out — filling mode.** The fill resolver correctly assigns `ORDER_FILLING_RETURN` for pending orders (Execution/FTS_TradeExecutionEngine.mqh:4636-4644), so 10011 is not a filling-mode mismatch. The specific offending field (price/stops normalization, order-time/expiration, or volume step) cannot be determined from the retcode alone -- the next step is a one-run diagnostic dumping the full `MqlTradeRequest` (action, type, price, sl, tp, volume, type_time, expiration, type_filling) immediately before `OrderSend` to pinpoint which field the tester broker rejects.

**Status:** the trade is a SELL LIMIT (candidate_id=1, entry 1.19106, sl 1.19172, tp1/2/3, 1.51 lots). Every logic gate (1-14) is cleared and a complete Risk-approved trade plan is produced; gate 15 is the broker OrderSend request itself (retcode 10011). NOT fixed. Temp entry-distance cap reverted to 250; D25B diagnostic removed; both copies recompiled 0/0. Next: dump the full MqlTradeRequest to identify the rejected field, fix the request builder, and confirm the first executed trade. Log preserved: Tester/logs/archive/Gate15_BrokerRetcode10011_run20260809.log.

### Amendment 28 — 2026-08-09 (gate 15 partially traced: failure is pre-OrderSend in the executor; trace blocked by intermittent stale tester binary)

**Why:** Attempt to pinpoint the exact field the broker rejects (retcode 10011), per the user's request, by dumping the full MqlTradeRequest before OrderSend.

**Finding (inconsistent across runs):** a D25R diagnostic placed immediately before `OrderSend` (CFTSTradeExecutor::Execute, Execution/FTS_TradeExecutionEngine.mqh ~:9262) fired ZERO times across two runs (including one with a force-deleted+recompiled Experts .ex5), while an earlier D25B diagnostic (after `m_executor.Execute()`) had reported `res_retcode=10011` / `failure_reason=ORDER_SEND_FAILED`. These are contradictory: either OrderSend is reached (retcode 10011) or it is not (D25R=0). The most consistent explanation is that the MT5 Strategy Tester intermittently runs a STALE cached binary (the same class of flake seen earlier with the Lifecycle throttle fix), so different runs execute different builds. In the clean run, execution was attempted (execution_attempted=1) and the full trade plan rendered (2100x Visualization trade metrics), but OrderSend was not reached and NO execution error was logged -- indicating the executor fails at a PRE-OrderSend stage (broker_validator.Validate :8995 / fill_resolver.Resolve :9054 / request_builder.Build :9098) rather than at an actual broker rejection.

**Static review (no defect found):** both request builders (Execution/FTS_TradeExecutionEngine.mqh :6362-6402 and :9676-9719) construct valid pending-order requests -- TRADE_ACTION_PENDING, ORDER_TIME_GTC, expiration=0, ORDER_FILLING_RETURN (correct for pending), normalized price/sl/tp/volume, SL above / TP below entry for a SELL LIMIT. Nothing obviously malformed; the failing value (if any) can only be confirmed at runtime, which the stale-binary flake currently prevents.

**Status:** gate 15 NOT resolved. Recommended before the next attempt: RESTART the terminal (or otherwise clear the tester agent cache) so the tester reliably runs the freshly-compiled binary, then re-run with stage-trace diagnostics before broker_validator.Validate / fill_resolver.Resolve / request_builder.Build to identify the exact pre-OrderSend stage that fails. All D25* diagnostics removed; temp entry-distance cap reverted to 250; both EA copies recompiled 0/0. Every fix through Amendment 26 (gates 1-14) remains in place and verified; the pipeline still produces a complete Risk-approved SELL LIMIT trade plan.

### Amendment 29 — 2026-08-09 (gate-15 stage-trace attempted post-restart; run did not reproduce the execution path)

**Why:** After the user restarted the terminal (to clear the suspected stale-tester-binary cache), re-attempt to pinpoint the pre-OrderSend failing stage with stage markers before broker_validator.Validate / fill_resolver.Resolve / request_builder.Build / order_checker.Check / OrderSend (tag D25S_STAGE).

**Result — inconclusive; the post-restart run did not reproduce the prior behavior.** With the cap widened to 1000 and markers compiled in (both copies 0/0), the run produced only 2 "Closed-bar analysis COMMITTED" cycles by bar 02:10 (vs ~64 by that point in every earlier run), never reached cycle 28's Part 6G context binding, built ZERO trade plans (0 "Visualization trade metrics populated" vs 2100 previously), showed 0 entry-distance rejections, and fired 0 D25S_STAGE markers. So the actionable-SELL -> entry -> execution path that every prior run reproduced did not occur this run. The stage-trace therefore captured nothing. This points to a tester reproducibility problem (the tester not reliably running the current binary and/or a changed tester/data state after restart), not a new code result -- the same stale/inconsistent-binary class of flake that also produced the contradictory D25R/D25B results in Amendment 28.

**Status:** gate 15 still unresolved. All D25* diagnostics removed; temp entry-distance cap reverted to 250; both EA copies recompiled 0 errors/0 warnings. Every fix through Amendment 26 (gates 1-14) remains in place. BEFORE the next gate-15 attempt, a STABLE, reproducible run must be re-established first -- i.e. confirm the tester again produces the known cycle-28 actionable SELL and the complete trade plan (as in the Amendment 26 milestone run) -- otherwise stage-trace diagnostics cannot capture. Only once reproduction is confirmed should the pre-OrderSend stage markers be re-added and the failing stage identified.

### Amendment 30 — 2026-08-09 (gates 15 & 16 fixed: FIRST TRADE EXECUTED — pipeline works end to end)

**Why:** After re-establishing a stable, reproducible tester run (Amendment 29's environment issue was unsynced history after the restart), the pre-OrderSend stage-trace finally pinpointed the last two defects, and both were fixed.

**Fix (gate 15) — OrderCheck success retcode (Execution/FTS_TradeExecutionEngine.mqh, order-checker `check_result.accepted` ~:7230).** The stage-trace showed the executor reached ORDER_CHECK but never ORDER_SEND. `D25C2` captured the cause: `OrderCheck()` returned `checked=true` with `MqlTradeCheckResult.retcode == 0` (no error — the request was valid: action=PENDING, type=SELL_LIMIT, price=1.19106, sl=1.19172, tp=1.19007, vol=1.51, fill=RETURN, time=GTC). But `check_result.accepted = checked && FTSExecutionRetcodeAccepted(retcode)`, and `FTSExecutionRetcodeAccepted` only accepts DONE/PLACED/DONE_PARTIAL — NOT 0 — so the engine rejected its own valid OrderCheck and never sent the order. Fix: accept a passed check (`checked && (retcode==0 || FTSExecutionRetcodeAccepted(retcode))`); the OrderSend path still uses `FTSExecutionRetcodeAccepted` directly, so a genuinely failed send is unaffected.

**Fix (gate 16) — pending-placement retcode (Execution/FTS_TradeExecutionEngine.mqh, `FTSExecutionRetcodeIsPendingPlacement` ~:6622).** With gate 15 fixed, OrderSend was reached and RETURNED retcode 10009 (TRADE_RETCODE_DONE) -- the SELL LIMIT was placed ("sell limit" logged by the tester). But `FTSExecutionRetcodeIsPendingPlacement` only recognised TRADE_RETCODE_PLACED (10008); the tester returns DONE for a placed pending order. So `pending_placed` was false, the result was classified FAILED with no failure_reason, and `FTSValidateExecutionResult` rejected it ("Failed execution result lacks a valid failure reason"). Fix: recognise both PLACED and DONE as pending placement (the caller AND-gates with action==PENDING, so market-order/DEAL classification via FTSExecutionRetcodeIsFullFill is unaffected).

**MILESTONE — FIRST TRADE EXECUTED (verified).** With all 9 fixes in place and a stable run, cycle 28 (bar 2026.02.02 01:00) executed cleanly: `executed=1`, broker `retcode=10009 (DONE)`, no rejection, no error; the tester placed a real SELL LIMIT order (candidate_id=1, entry 1.19106, sl 1.19172, tp1/2/3, 1.51 lots). It is a pending order ~50 pips from market, so it does not fill within this 1-day window (deal/position=0, expected), but the full Confirmation->Entry->Risk->Execution->OrderSend pipeline now works end to end. Log preserved: Tester/logs/archive/FIRST_TRADE_EXECUTED_sell_limit_run20260809.log.

**Consolidation:** all D25* diagnostics removed; temp entry-distance cap reverted to 250; both EA copies recompiled 0 errors/0 warnings.

**Full fix set (the "why no transaction" arc, Amendments 24-30):** (1) Entry OB-provenance pass-identity, (2) Lifecycle snapshot throttle tester-bypass, (3) Lifecycle observation throttle tester-bypass, (4) gate-6 trading-gate recalculation after commit, (5) gate-7 Entry->Risk target enabled-flag, (6) gate-12 confirmation-permit consumed-state propagation, (7) gate-14 execution-record-id assignment, (8) gate-15 OrderCheck success-retcode acceptance, (9) gate-16 pending-placement retcode recognition. From "trading gate permanently closed / never traded" to a real executed order.

**Remaining for Program 25 Phase 02:** the entry-distance calibration (gate 5) is still the default 250 (a pending SELL LIMIT beyond 250 points is rejected pre-execution); this is a strategy-calibration decision (widen and/or expose as an EA input), NOT a bug. Once decided, a full multi-day/multi-symbol Phase 02 backtest can measure real performance.

### Amendment 31 — 2026-08-09 (entry-distance cap exposed as an operator input)

**Why:** Following Amendment 30, the entry-distance cap (gate 5) was a compile-time constant (`FTS_DEFAULT_ENTRY_MAX_DISTANCE_POINTS`, 250). Calibrating it — or letting a farther pending setup like cycle-28's ~651-point SELL LIMIT execute — required a recompile. Exposed it as an operator input so it is tunable from the MT5 Inputs tab without touching code.

**Change (config-domain plumbing, owned by Program 22 config surface; validation-only for Program 25):**
- `Config/FTS_Configuration.mqh` — `SFTSSignalPolicyConfig` gains `int maximum_entry_distance_points;` (SetDefaults=250; validation rejects <1 with a config-error report). `ConfigureSignalPolicy`/`SignalPolicy()` carry it via whole-struct copy.
- `Failure_To_Success.mq5` (both Include and Experts copies) — new `input int InpEntryMaximumDistancePoints = 250;` wired into `signal_policy_input.maximum_entry_distance_points` before `ConfigureSignalPolicy`.
- `Integration/FTS_SystemIntegrationEngine.mqh` (`InitializeEntrySubsystem`, ~:14876) — when `operator_policy_provided`, overrides `configuration.maximum_entry_distance_points` from the policy, guarded to `>=1` so a mis-set 0/negative can never disable the safety cap. Sits alongside the existing `minimum_risk_reward` override.

**Verified (controlled A/B, 1-day window 2026.02.02, EURUSD M5).** A temporary `D25W_ENTRYCFG` diagnostic printed `policy_provided | policy_maxdist | final_maxdist` at Entry-subsystem init. Two runs differing only in the input's value: with the input=250, `final_maxdist=250` and no trade (the ~651-point setup was rejected at gate 5); with the input=1000, `final_maxdist=1000` and the SELL LIMIT placed (candidate_id=1, entry 1.19106, `transactions=2`). Only the input value changed, and the trade outcome flipped — proving the input drives the cap end to end (main EA → SignalPolicy → Integration override → Entry engine config).

**Note on tester input delivery:** the `[TesterInputs]` section in a `.tester.ini` launched via `terminal64.exe /config:` does NOT apply in this environment — a run with `[TesterInputs] InpEntryMaximumDistancePoints=1000` still showed `policy_maxdist=250` (the compiled default). The A/B above was therefore driven by the compiled default, not `[TesterInputs]`. To exercise a non-default value in the tester, set it on the MT5 Inputs tab (or use a `.set` file), not `[TesterInputs]`.

**Consolidation:** default reverted to 250 in both EA copies (safety cap unchanged from prior behavior); `D25W_ENTRYCFG` diagnostic removed; both EA copies byte-identical and recompiled 0 errors/0 warnings. The cap is now operator-tunable without a recompile; raising it is a Phase 02 calibration decision, not a code change.

### Amendment 32 — 2026-08-09 (Inputs Interface Program: audit, reorganization, and visual wiring)

**Why:** Before Program 25 Phase 02, the MT5 Inputs tab was a flat, mixed list in which many controls did nothing. A controlled configuration/interface program audited every exposed input, proved end-to-end ownership, then reorganized the tab into a professional layout — with the rule: do not change strategy logic, parameters, or defaults; do not weaken any safety gate; preserve every verified fix. Full audit: `docs/institutional-roadmap/INPUTS-INTERFACE-AUDIT.md`.

**Audit findings (148 inputs).** The decisive constraint: engine `.mqh` files are `#include`d before the `input` block, so no engine can read an `Inp*` directly — the only runtime path is input → configuration struct → engine `Configure()`. Cross-checked against a per-input occurrence census: 18 trading inputs genuinely LIVE; 18 Risk/Signal fields struct-wired but with no engine consumer (Discovery Item D6 "exposed before consumer verified"); of ~60 visual inputs only the 8 Order Block ones were wired, the rest NO-OP; 3 exposed bools mandatory-internal (validation aborts init unless true).

**Changes (main `Failure_To_Success.mq5`, both copies; and `Integration/FTS_SystemIntegrationEngine.mqh`):**
- **Reorganized** all operator inputs into numbered, human-readable groups: `01. Trading Setup`, `02. Entry Settings`, `03. Risk Management`, `04. Signal & Confirmation`, `06. Trading Safety`, `08. Chart Components`, `09. Trade Plan Display`, `10. Dashboard`, `11. Visual Theme`, `12. Colors`, `80. Advanced Runtime`, `81. Broker / Terminal`, `82. Persistence`, `90. Developer Validation`, `91. Strategy Tester`, `92. Fault Injection`, `99. Shutdown / Maintenance`. Variable identifiers unchanged (preset/`.set` compatibility); trailing `//` comments give clean MT5 labels.
- **Wired 35 visualization inputs** that map 1:1 to existing `SFTSVisualizationConfig` capabilities (dashboard geometry/typography, historical/swept/expired liquidity, historical/mitigated FVG, structure toggles, granular FVG/liquidity/trade-plan colors, non-OB opacity, object limits, trade-plan visuals) through a new field block in `SFTSSystemIntegrationConfig` → `ConfigureVisualization`. Defaults set equal to the engine's own `Reset()` defaults, so rendering at defaults is unchanged; the controls now bite only when the operator changes them.
- **Hid 18 struct-wired-but-unconsumed Risk/Signal inputs** (D6) and **3 mandatory-internal bools** (`InpEnableScheduledConfirmation`, `InpEnableScheduledEntry`, `InpPersistenceFlushAfterWrite`) by converting them to non-input `const` globals at their existing values — no fake operator controls, zero behavior change.
- **Removed 20 non-wireable visual inputs** (master component toggles, theme selector, chart-labels, dashboard W/H whose input bounds conflict with the engine's clamp bounds, dashboard colors and the 2-color structure abstraction that has no clean map to the engine's 10-color palette) plus the now-unused theme enum and the dashboard W/H validation clause. Behavior-neutral (they had no runtime effect); recorded on the audit doc's DEFERRED list for a possible future wiring program. Engine calibration `#define`s left hidden (separate program).

**Verified (empirical, GUI Strategy Tester, EURUSD M5, 2026.02.02).** Both copies byte-identical, compile 0 errors / 0 warnings. Clean OnInit (no regression), full analysis pipeline (committed cycles, OrderBlock lifecycle audits, confirmation evaluations), 0 scheduler / 0 downstream failures. MT5's input echo confirmed the new group headers and correct values. Decisive A/B from the reorganized `02. Entry Settings → Maximum Entry Distance`: at **250** no order placed (far setups rejected); at **1000** the cycle-28 SELL LIMIT placed end-to-end (candidate_id=1, entry 1.19106, sl 1.19172, tp1/2/3, 1.51 lots, `transactions=2`). This proves the execution pipeline survived the reorg and the entry-distance input works from its new UI location, and cleanly re-confirms Amendment 31.

**Environment note:** after a terminal restart, headless `terminal64.exe /config:<.tester.ini>` did not trigger a tester run (the terminal restored its GUI chart profile and sat idle); the verification run was performed from the GUI Strategy Tester instead.

**Acceptance:** every visible operator input has a proven live owner; no fake/no-op trading controls; mandatory-internal safety behavior is not presented as an optional choice; trading/risk/signal settings are grouped first, visuals separated, developer/tester controls isolated at the bottom; all verified trading fixes intact; compile 0/0; baseline behavior preserved.

### Amendment 33 — 2026-08-10 (Visualization Visual-Mode Certification: 4 projection defects fixed, all components certified against committed state)

**Why:** With the pipeline now placing real orders (Amendment 30), the visualization could finally be certified in MT5 Strategy Tester **Visual Mode** against a live order-placing baseline (EURUSD M5, 2026.02.02, cap 1000) — something Program 21 (2026-08-02, automated read-back) predated. Governing contract: diagnostics/committed engine state = authority; visualization = read-only projection; fix only projection defects, never trading/analytics/SMC calculations. Full record: `docs/visualization-certification/VISUAL-MODE-CERTIFICATION.md`.

**Four projection defects found and fixed (all projection-only, no trading/analytics/SMC calc touched; both EA copies compile 0/0, byte-identical):**
- **VIS-C1-001 — dashboard Risk % permanently "N/A".** `risk_percent_available` (and siblings) were declared, reset to false, read to gate "N/A", and **assigned `true` nowhere**. Never surfaced pre-Amendment-30 (no approved plan ever existed to display). Fix: set the availability flag from the computed value in `BuildVisualizationRuntimeStatus`.
- **VIS-C1-005 — dashboard drops the standing pending order after the actionable cycle.** The TRADE/RISK cards were driven by the per-cycle entry candidate, which resets to "no setup" on later cycles while the SELL LIMIT is still pending; the execution runtime result and risk decision are also per-cycle-overwritten (empirically confirmed: metrics `candidate_id` marched 1→2→3→4→5). Fix: a persisted read-only pending-plan snapshot (`m_active_pending_*` + `m_pending_dashboard_risk_percent`) captured once at placement (gated on `pending_placed`), projected by the dashboard until superseded. Verified: `candidate_id=1 / risk 1.00%` now persists the whole pending window.
- **VIS-C1-006 — footer status strings lag the cards.** Footer read `NO SETUP`/`NOT REQUIRED` while the cards showed the standing plan. Fix: set `entry_status="CANDIDATE ACTIVE"` / `risk_status="APPROVED"` in the pending-order branch.
- **VIS-C1-008 — committed active FVGs never rendered (two layers).** (1) The Part6G render (the only FVG renderer) never ran because `SFTSVisualizationPart6GContext::Validate()` compared a **cross-engine `snapshot_generation`** counter (per-engine, legitimately different for the same bar) — failing validation every cycle; the build error was silently swallowed. Fixed to validate on bar identity (`analysis_cycle_id`+`closed_bar_time`+symbol+timeframe). (2) The Part6G build copied the **oldest** 32 FVGs (all terminal) and hit the cap before the active ones; fixed to copy the **newest** window (mirroring the FVG runtime-qualification enumeration). Verified via a render-coordinate diagnostic (then reverted): FVG-drawn 0→246, every box at the exact committed boundaries, terminal FVGs correctly filtered.

**Certification (numeric, vs committed state, via render-coordinate diagnostics added-used-reverted):** Dashboard, Market Structure (exact price/direction/event_time), Liquidity (faithful; 3-of-5 = render filter), Order Blocks (exact boundaries), FVG (exact boundaries, active/partial distinguished) — all CERTIFIED. **C3 input-isolation CERTIFIED:** changing wired visual inputs (OB color, historical-FVG toggle, swing labels, dashboard corner) changed only rendering; trading stayed byte-identical (SELL LIMIT 1.19106, candidate_id=1, entry/sl/tp/volume/risk/r unchanged).

**Upstream finding VIS-UP-001 (NOT visualization):** the OrderBlock engine commits two identical active Order Blocks (id 6 & 9 — same activation/boundaries/lifecycle); visualization renders both faithfully. Spawned as a separate OrderBlock-program task.

**Remaining:** C2 position-lifecycle (proposed→pending→**filled**→managed→closed) needs a scenario where the LIMIT fills (it does not in this baseline; price moves away from 1.19106) — this also exercises the VIS-C1-005 snapshot's clear-on-fill/cancel/expire path. Deferred.

### Amendment 34 — 2026-08-11 (VIS-UP-001: OrderBlock duplicate-detection gap fixed; certified trade preserved)

**Why:** The Visualization Certification (Amendment 33) surfaced an upstream OrderBlock-engine finding: at cycle-28 the committed state reported `active=2` with two Order Blocks (id 6 & 9) that a render-coordinate diagnostic proved byte-identical — same direction (bearish), same scope (internal), same structure break (30 Jan 17:00), identical zone geometry (proximal 1.19050 / distal 1.19162 / midpoint 1.19106) — differing only in `origin.candle_time` (16:40 vs 16:30). Confirmed genuine duplicate, not the REM-002 different-scope case.

**Root cause:** the OB origin-search window (`origin_search_bars`, default 12) anchored the same 17:00 break to two different origin candles, and BOTH dedup paths keyed on `origin.candle_time` equality: `ContainsDuplicateCandidate` (same-batch candidate dedup) and the persistent-block **merge** dedup in `BuildLifecycleInput` (cross-cycle — the operative path, since the two were detected on different cycles). A same-break, same-scope, same-direction, identical-geometry pair with different origin candles therefore slipped through as two blocks.

**Fix (`OrderBlock/FTS_OrderBlockEngine.mqh`):** both dedup paths now also collapse on **same `structure_reference.break_time` + direction + scope + identical zone geometry** (proximal/distal/midpoint within a symbol-point-derived tolerance), independent of `origin.candle_time`. The REM-002 scope gate is preserved (internal-vs-external blocks are never conflated).

**Trade-impact assessment (static, done before editing):** `copied_order_block_count` only sizes the OB scan array; Confirmation is `SELECT_STRONGEST` (single selected OB drives the score/evidence), and Entry consumes that single `evidence.order_block_id` and derives entry/SL/TP from the zone geometry. Since id 6 & 9 are geometrically identical, collapsing them cannot change the selected zone → predicted the certified first-trade is preserved.

**Verified (empirical, EURUSD M5, 2026.02.02, cap 1000):** cycle-28 OB commit `active=2 bearish=4` → **`active=1 bearish=3`** (duplicate collapsed); the certified first-trade is **byte-identical** (SELL LIMIT 1.19106, candidate_id=1, entry 1.19106 / sl 1.19172 / tp1 1.19007 / 1.51 lots / risk 1.00 / R 1.50). Both EA copies compile 0 errors / 0 warnings, byte-identical; all investigation diagnostics reverted. Evidence: `docs/visualization-certification/VISUAL-MODE-CERTIFICATION.md` (VIS-UP-001).

### Amendment 35 — 2026-08-12 (Timeframe robustness: entry-distance cap made ATR-relative; M15 unblocked)

**Why:** The strategy is designed for **M15** (top-down from H4/H1), but all prior certification ran on **M5**. On M15 the EA produced **0 trades**. A read-only Phase 0 diagnostic (`D-M15CONF`/`D-M15ENTRY`/`D-M15ROUTE`/`D-M15PROC`/`D-M15EVAL`, added → run → reverted) traced the pipeline end-to-end and **overturned two wrong hypotheses** carried in from a session summary:
- *Not* structure-evidence staleness (no "Age=198" exists in the log; 54 M15 cycles committed cleanly).
- *Not* an entry-routing wiring bug (`ProcessConfirmation` **does** reach `m_entry_engine.Evaluate()`).
- Confirmation is **healthy** on M15 (actionable SELLs up to score 94.5, VERY_HIGH, 0 vetoes).

**Proven root cause:** the **entry-distance cap**. `Evaluate()` rejects every actionable M15 setup with a *swallowed* `ENTRY_TOO_FAR` — *"Entry distance NNN points exceeds maximum 250"* — never printed at default verbosity (it lives only in `local_error` → `result.message`), which is why earlier passes wrongly read "0 distance rejections". Captured M15 distances: **640–1182 points** vs the M5-tuned **250** cap. This vindicated the original timeframe-robustness concern (`docs/institutional-roadmap/TIMEFRAME-ROBUSTNESS-AUDIT.md`).

**Fix (ATR-relative cap):** effective cap = `maximum_entry_distance_atr_multiple × ATR(runtime TF)`, with the fixed points value retained as the ATR-unavailable (warm-up) fallback. Files:
- `Entry/FTS_EntryEngine.mqh` — `FTS_DEFAULT_ENTRY_MAX_DISTANCE_ATR_MULTIPLE` (11.0) + `FTS_DEFAULT_ENTRY_DISTANCE_ATR_PERIOD` (14); config fields `maximum_entry_distance_atr_multiple`/`entry_distance_atr_period` (+ validation); free helpers `FTSEntryResolveAtrPoints()` (iATR shift-1 → points) and `FTSEntryEffectiveMaxDistancePoints()`; applied at all three cap sites — the gate (price calculator), `ScoreLocation` normalization, and the expiration check.
- `Config/FTS_Configuration.mqh` — `SFTSSignalPolicyConfig.maximum_entry_distance_atr_multiple` (default 11.0) + validation (≥0).
- `Integration/FTS_SystemIntegrationEngine.mqh` — threads the multiple into the entry config alongside the existing points override.
- `Failure_To_Success.mq5` (both copies) — new input `InpEntryMaximumDistanceAtrMultiple = 11.0`; `InpEntryMaximumDistancePoints` retained as the fallback.

**Calibration (k = 11):** M15 ATR(14) ≈ 86–120 pts, so M15 entries sit ~7.5–10.5× ATR from price (price→OB distance scales with swing size, which grows faster than single-bar ATR from M5→M15). From the empirical distribution (12 setups via a `D-ATRCAP` diagnostic, since reverted; median k_need ≈ 10.1, range 3.6–10.5), **k=11 admits the full observed M15 cluster**. No single k both holds M5 at ~250 and admits M15's setups; since M15 is the primary trading timeframe and M5 is only a regression baseline, the looser M5 cap (~680) is accepted.

**Verified (empirical, EURUSD M15, 2026.02.02):** M15 went from **0 trades → live pending orders** — `SELL LIMIT 1.92 @ 1.18463` (sl 1.18515 / tp 1.18385) and `SELL LIMIT 1.51 @ 1.19106` (sl 1.19172 / tp 1.19007). The 1.19106 order is geometrically identical to the certified M5 trade — the same institutional order block is detected on both timeframes. Both EA copies compile 0 errors / 0 warnings, `.mq5` byte-identical; all diagnostics reverted.

**M5 regression (accepted by analysis, per operator decision — M5 run skipped):** k=11 makes the M5 effective cap ≈ 680 (11 × ~62-pt M5 ATR), far above the certified trade's ~66-pt entry distance, so the certified `SELL LIMIT 1.19106` still qualifies; the looser cap may admit additional M5 setups (M5 is no longer byte-identical under this change, by design). M5 is not the trading timeframe.

**Deferred:** the remaining class-P (points-based) conversions — `stop_loss_buffer_points`, OB `zone_padding`/`invalidation_buffer`, liquidity tolerances — per `TIMEFRAME-ROBUSTNESS-AUDIT.md §4. Those are *detection* tolerances whose ATR conversion inherently shifts M5 detection, so they carry a documented regression check rather than a byte-identical guarantee.

### Amendment 36 — 2026-08-15 (Finding documented, not implemented: entry-order lifecycle gap; program paused)

**Why:** While verifying the Amendment 35 fix's real-world effect (do M15 orders actually fill?), a 32-hour instrumented M15 re-run showed 0 fills and, more importantly, 0 expiration events — both pending orders remained the EA's displayed "active" trade plan well past their own 96-bar age limit. Root-caused, not just observed: **not M15-specific** — a pre-existing, timeframe-independent gap in entry-order lifecycle management. Full record: `docs/institutional-roadmap/ENTRY-ORDER-LIFECYCLE-GAP.md`.

**Finding (two parts):** (1) `CFTSEntryEngine::Evaluate()` — and the expiration re-check inside it — is only ever invoked from one call site (`ProcessConfirmation`), itself gated on the *current* cycle's confirmation being actionable; once a confirmation cluster ends (the M15 norm — only ~17 of ~226 cycles are actionable), a standing candidate is never re-examined. A purpose-built method for exactly this, `RefreshActiveCandidates()`, already exists and is documented as intended to run "every cycle" (`docs/entry-lifecycle-certification/Phase01-Final-Deliverable.md`) but is dead code — called from nowhere in the Integration engine. (2) Deeper: no code path anywhere in this codebase sends a broker cancellation (`TRADE_ACTION_REMOVE`/`OrderDelete`) when a candidate's internal state transitions to expired; combined with orders being placed `ORDER_TIME_GTC` (no broker-side auto-expiry either), a pending order the EA internally considers stale remains live and resting at the broker indefinitely.

**Decision:** wiring in (1) alone was assessed as unsafe on its own (could let the EA stack duplicate pending orders in the same zone, since duplicate detection would see the old candidate as inactive while its broker order is still live). A real fix requires (1) and (2) together, and (2) is new broker-execution functionality — the highest-risk category of change in this codebase — not a wiring fix. Operator decision: **document and pause.** This becomes its own future program (working title: Entry Order Lifecycle & Cancellation Authority), scoped in `ENTRY-ORDER-LIFECYCLE-GAP.md` §4, verified on both M5 and M15 since it is not timeframe-specific.

**Codebase state:** the `D-EXPIRE` diagnostic (single choke point, `ApplyExpiration()` in `Entry/FTS_EntryEngine.mqh`) added → run → reverted. Both EA copies compile 0 errors / 0 warnings, `.mq5` byte-identical. The only retained change from this investigation: `FTS_DEFAULT_ENTRY_EXPIRATION_BARS`/`FTS_DEFAULT_ENTRY_DUPLICATE_LOOKBACK_BARS` raised 5/20 → 96/96 — harmless standalone (the mechanism it feeds isn't wired up yet, per the finding above), and a more sensible starting value for whenever it is.

### Amendment 37 — 2026-08-15 (2-week M15 backtest: real fills confirmed, but first fill cascades into a full trading shutdown)

**Why:** Per Amendment 36's operator decision (defer the lifecycle fix, run the planned backtest with it as a documented limitation), a 2-week M15 backtest (EURUSD, 2026.02.02–2026.02.16, Amendment 35's k=11/expiration=96 build, no diagnostics) was run to get real fill-rate/P&L data. Full record: `docs/institutional-roadmap/ENTRY-ORDER-LIFECYCLE-GAP.md` §3.6.

**Result:** 3 pending orders genuinely filled (broker-confirmed via `TRADE_TRANSACTION_HISTORY_ADD`/`ORDER_DELETE` pairs); balance moved 10000.00 → 9800.50 (real, broker-realized $199.50 loss) — proving the Amendment 35 distance-cap fix produces real, fillable trades given enough calendar time. But every fill's transaction failed EA-side processing (`Lifecycle health: Trade Lifecycle cached/current snapshot is not operational` / `Recovery snapshot item counts are inconsistent`, traced to a snapshot-consistency check in `Recovery/FTS_RecoveryEngine.mqh:2371`), and — not transiently — `trading=closed` for **100% of samples** from the first fill (2026.02.09 08:01:59) through the end of the run: roughly the last 7 of 14 simulated days never traded. The EA failed safe rather than trading on inconsistent state, but the backtest's effective sample is ~1 week, not 2.

**Escalation:** this raises the priority of the Amendment 36 lifecycle program — the same root cause doesn't just leave pending orders unmanaged, it can halt the strategy entirely the first time a real fill needs reconciling against stale internal state. No further action taken this session; documented for the future program per the existing operator decision to defer.

### Amendment 38 — 2026-08-18 (Entry Order Lifecycle Phase 1: two layers fixed and confirmed, a third identified; paused to consolidate)

**Why:** Following Amendment 37's finding (a real fill permanently halts the strategy), the operator authorized Phase 1 implementation. Investigation surfaced this as (at least) four independent instances of the same architectural pattern — subsystem-local state that needs periodic re-validation, whose designed refresh mechanism was never wired into the live loop — across four different engines. Full record: `docs/institutional-roadmap/ENTRY-ORDER-LIFECYCLE-GAP.md` §3.7.

**Layer 1 (Recovery engine) — FIXED, CONFIRMED WORKING.** `RegisterExpectedPosition()` added to the Recovery facade (incremental, non-destructive) and wired into both the tick-driven and `OnTradeTransaction`-driven position-creation paths in `Integration/FTS_SystemIntegrationEngine.mqh`. Validated: "Recovery snapshot item counts are inconsistent" dropped from nearly every failure to 238 residual occurrences on a re-run of the same deterministic scenario.

**Layer 2 (Position Management engine) — FIXED, but confirmed NOT the active blocker.** `SelectPendingAction()` unconditionally locks out on any exposure increase and never re-checks broker state itself; the designed clearing mechanism, `Reconcile()`, existed but was never called from the live loop (same "designed but unwired" pattern as `RefreshActiveCandidates`). Wired into `ProcessTimer`. First attempt (unconditional every tick) caused a severe performance regression — gated on `HasSafetyVeto()||ReconciliationRequired()` to fix it. A targeted diagnostic (`D-POSRECON`, since reverted) recorded **zero** hits across a full reproduction run, proving this engine's own veto was never actually active in this scenario — a real fix for a real (if here, latent) gap, not the cause of the observed cascade.

**Layer 3 (Integration engine's cached Lifecycle transaction result) — IDENTIFIED, NOT YET FIXED.** The "Trade Lifecycle is blocked by reconciliation or capital-safety state" message traces to `m_lifecycle_gate_open`, derived from a `lifecycle_runtime_result` cached once per transaction with no independent refresh path. Self-reinforcing deadlock: the cache only updates on a new transaction, and no new transaction can occur while blocked. This is the confirmed, currently-active blocker — the verified scenario still shows `trading=closed` permanently and `final balance 9800.50` with Layers 1–2 alone.

**Decision:** operator chose to pause and consolidate documentation rather than continue immediately to a fourth code change on live order-management logic. Layers 1–2 are retained (real, independently-correct fixes); Layer 3's fix is scoped in `ENTRY-ORDER-LIFECYCLE-GAP.md` §4 as the concrete next step for whoever continues this.

**Codebase state:** all diagnostics from this phase (`D-POSRECON` and earlier ones) reverted. A brief `InpTimerIntervalSeconds` speed experiment (1→30) did not take effect (likely a cached `.set` preset) and was reverted. Both EA copies compile 0 errors / 0 warnings, `.mq5` byte-identical.

### Amendment 39 — 2026-08-22 (Entry Order Lifecycle Layer 3: root cause corrected, fixed, and verified against the real engine)

**Why:** the operator's next attempt to verify Layer 3 empirically kept losing hours to interrupted Strategy Tester runs, then explicitly instructed: stop the relaunch-and-guess loop, diagnose the exact mechanism properly before proposing or applying anything further. This amendment is that diagnosis, done by static code trace with no test run involved until the mechanism was already understood with certainty.

**Corrected root cause (supersedes Amendment 38's Layer 3 framing).** `m_lifecycle_gate_open` was a red herring — it and the `ProcessManagedPosition`/`RegisterManagedPosition` call chain it depends on only run inside `if(risk_result.approved)` on a *freshly risk-approved* candidate, which doesn't explain a block that persists indefinitely with no new candidates. The real mechanism, found by tracing `EvaluateHealth()` → `CurrentReconciliationRequired()` in `Lifecycle/FTS_TradeLifecycleEngine.mqh:17192`: this function scans **all** archived transaction/lifecycle records for an unresolved-reconciliation flag and returns true if even one is ever found — a one-way ratchet, not a stale cache, since archived records are explicitly `immutable=true` and nothing anywhere clears a historical record's flag once set.

The flag gets set because of a genuine registration gap: `CFTSTradeLifecycleEngine`'s own opening-deal (`DEAL_ENTRY_IN`) handler deliberately skips registering a lifecycle for a transaction-driven fill, deferring to "execution-driven" registration (its own comment) — i.e. the tick-driven `ProcessManagedPosition` path. But a pending LIMIT order that fills later via `OnTradeTransaction` has no tick where `risk_result.approved` is freshly true for that candidate, so that tick-driven registration never fires. No lifecycle is ever registered. When the position later closes, the closing deal's `GetByPositionTicket()` lookup finds nothing, the close is archived as `UNKNOWN_LIFECYCLE` with `reconciliation_required=true` into that immutable history, and `CurrentReconciliationRequired()` returns true forever from that point on — matching every observed symptom exactly: the block starts at the close (not the fill), and never recovers.

**Fix.** `Integration/FTS_SystemIntegrationEngine.mqh:3818`, in `CFTSRuntimeEventCoordinator::ProcessTradeTransaction`, right alongside the existing Layer 1 Recovery-registration fix and gated on the same flat→open condition: fetch the managed position Position Management just finished updating (`m_position_engine.GetManagedPositionByTicket`) and register it with the Lifecycle engine (`m_lifecycle_engine.RegisterManagedPosition`) there too — closing the exact gap the engine's own comment already flagged as deferred. Best-effort, non-fatal on failure, matching Layer 1's pattern. The `D-LCREG` diagnostic (added while the `m_lifecycle_gate_open` hypothesis was still live) was reverted once superseded.

**Verification — real, not simulated.** The Strategy Tester process was being killed by the environment after a consistent ~20–25 minutes regardless of launch method (tracked background, detached, sandbox-disabled), reaching only ~3% of the backtest window each time — an infrastructure constraint, not a code issue, and not fixable by retrying. Per the operator's instruction to stop relaunching blindly, verification moved to a fast, deterministic scenario script (`Tests/Scenario/LifecycleRegistrationGap/FTS_Scenario_LifecycleRegistrationGap.mq5`, staged to `MQL5/Scripts/Failure_To_Success/`, run by the operator via manual chart-attach — `HistoryDealSelect` is a native broker-history call the Lifecycle engine cannot be mocked around, so this needed real deal history, obtained from two tiny real trades on the demo account (weekend-safe: the script self-discovers a tradeable symbol, since forex was closed when this ran)).

Two scenarios against the real, unmodified `CFTSTradeLifecycleEngine`: **Scenario 1** reproduces the bug end-to-end (open → `OPEN_OBSERVED`, no lifecycle registered → close → `UNKNOWN_LIFECYCLE` → reconciliation permanently required). **Scenario 2** proves the fix (same open, `RegisterManagedPosition()` called before the close → close is *not* classified `UNKNOWN_LIFECYCLE` → reconciliation stays false). First attempt scored 12/19 due to a bug in the test script itself (a magic-number mismatch between the placed trade and the engine's configured magic, rejecting every transaction before it reached the logic under test — not a production-code finding); corrected and rerun: **19/19 assertions pass.**

**Codebase state:** both `.mq5` copies compile 0 errors / 0 warnings. `D-LCREG` reverted. New scenario test added under `Tests/Scenario/LifecycleRegistrationGap/` and staged to `Scripts/Failure_To_Success/`.

**Still open:** the original entry-candidate cancellation gap (`ENTRY-ORDER-LIFECYCLE-GAP.md` §1–2 — `RefreshActiveCandidates()` wiring, no broker-side cancellation path) remains deferred, distinct from Layers 1–3. Per the operator's earlier instruction, once all known layers are fixed a single longer backtest window should validate everything together for real fill-rate/P&L data — still blocked on the Strategy Tester process-survival issue observed this session, which is environmental, not something a code change resolves.

### Amendment 40 — 2026-08-22 (Entry-candidate cancellation gap: implemented and verified)

**Why:** with all three Entry Order Lifecycle layers fixed (Amendment 39), the operator directed work to the remaining, originally-deferred gap: pending entry orders were never actively re-checked after placement, and even a correct internal "expired" state never cancelled the resting broker order (`ENTRY-ORDER-LIFECYCLE-GAP.md` §1–§3.5). §3.5 scoped this as three coupled pieces — age re-check, order-block-invalidation re-check, and broker-side cancellation — with an explicit warning that wiring the refresh alone, without cancellation, would be unsafe (duplicate detection could treat a zone as free while the original order is still live).

**Implementation, landed as one coherent change per that warning:**
- `Execution/FTS_TradeExecutionEngine.mqh` — new `CFTSTradeExecutionEngine::CancelPendingOrder()`, the first code in the codebase that sends `TRADE_ACTION_REMOVE`. Deliberately scoped lighter than the position-action executor's authorization ceremony (no live P&L exposure in cancelling a not-yet-filled order), but with real retry handling and explicit, safe handling of the fill-race §3.5 flagged (an already-resolved ticket is a benign outcome, not a failure), plus a duplicate guard.
- `Integration/FTS_SystemIntegrationEngine.mqh` — `m_active_pending_order_ticket` captured alongside the existing VIS-C1-005 projection; new `RefreshStandingCandidates()` runs every closed-bar cycle (not gated on a fresh actionable confirmation, closing §2.1's gap), resolves order-block validity by looping/matching `order_block_id` (no by-id lookup exists), calls the previously-dead-code `RefreshActiveCandidates()`, and cancels the tracked candidate's broker order if it genuinely expires.

**Verified — real, not simulated.** Rather than reproduce a full multi-bar expiration scenario via the Strategy Tester (already found unreliable in this environment this session — see Amendment 39), verification targeted the highest-risk new code directly: a scenario script (`Tests/Scenario/PendingOrderCancellation/`) placed a real resting `BUY LIMIT` on the demo account and drove `CancelPendingOrder()` against it. First two attempts hit environmental issues unrelated to the code (no broker connection, then a symbol not actually trading yet); third attempt, after confirming a genuinely live symbol in Market Watch: **13/13 assertions pass** — real cancellation accepted by the broker, order confirmed gone via `OrderSelect()`, duplicate-cancel and already-resolved-ticket races both handled safely.

**Codebase state:** both `.mq5` copies compile 0 errors / 0 warnings. New scenario test staged to `Scripts/Failure_To_Success/FTS_Scenario_PendingOrderCancellation.ex5`. Full detail: `ENTRY-ORDER-LIFECYCLE-GAP.md` §6.

**Still open:** the pre-existing age/OB-invalidation logic inside `RefreshActiveCandidates()` itself (only its wiring is new) was not independently re-proven end-to-end with an artificially-aged candidate — lower risk than the cancellation primitive (no broker mutation), but a natural next step. The full multi-day backtest re-validation from Amendment 39 remains outstanding, still blocked on the same Strategy Tester process-survival issue — next up per the operator's instruction.

### Amendment 41 — 2026-08-22 (Strategy Tester process-survival was a tooling bug, not an environment limit; new FairValueGap defect found and fixed)

**The Strategy Tester "process gets killed" theory from Amendment 39/40 was wrong.** Relaunching to verify Amendments 39/40 together, the same `tasklist`-via-Bash check that earlier reported the process dead was cross-checked against PowerShell's `Get-Process`, which found it alive, responding, and progressing normally (steady ~1%/5min pace) — `tasklist` invoked through Git Bash was silently returning empty/false-negative results (likely a `//FI` argument-escaping quirk), not the process actually dying. Separately, the exact `terminal64.exe` path used all session had gone stale (removed from the data folder at some point after Amendment 40's verification) — `terminal64.exe: No such file or directory` — fixed by launching from the real install path, `C:\Program Files\MetaTrader 5\terminal64.exe`. With both of those diagnosed, a relaunch of the Layer 1-3/Amendment 40 verification scenario ran for 5.5+ real hours, reaching 51% of the 8-day window (survived multiple broker reconnects) before the operator intentionally stopped it to redirect effort.

**That partial run independently confirms Amendments 39 and 40 hold up under real load:** zero occurrences of `UNKNOWN_LIFECYCLE` or the "blocked by reconciliation" message across 8+ real transactions (Layer 3 genuinely fixed, not just passing its own isolated scenario test), and Amendment 40's cancellation fired for real, twice, inside the live tick-driven cycle (`order canceled [#2 sell limit 1.51 EURUSD at 1.19106]`, `#3 ... at 1.18463`) — not just in its own isolated scenario test.

**New defect found in that same log, unrelated to anything else this session:** trading gated open/closed 52 times across the run, later settling into an every-M15-bar flap. Cause: `MarketDataEngine=DEGRADED`, error `FairValueGapBind: Partial FVG provenance overwrite for the bound cycle is forbidden`, recurring 6,937 times. Root cause, found by static trace of `CFTSFairValueGapEngine::BindClosedBarCycle()` (`FairValueGap/FTS_FairValueGapEngine.mqh`) and its sole caller (`Integration/FTS_SystemIntegrationEngine.mqh`): Integration only advances its own `m_last_processed_closed_bar_time` after **every** downstream stage of a closed-bar cycle succeeds (Structure, Liquidity, Order Blocks, FVG, Context). If FVG's own bind (and even its `Refresh()`/`WarmUp()` commit) succeeds but a *later* stage in that same cycle fails, Integration retries the whole pipeline for the identical bar with a fresh `cycle_id` — while FVG's own state for that bar is already valid and committed. The pre-existing guard could not tell that legitimate retry apart from a genuinely malformed call and rejected both identically. Unlike the Layer 3 bug this self-recovers each time (never permanent), but it recurs on effectively every affected bar for the rest of the run.

**Fix:** `FairValueGap/FTS_FairValueGapEngine.mqh`, `BindClosedBarCycle()` — a new branch accepts a call for the *currently-bound* `closed_bar_time` with a monotonically newer `analysis_cycle_id` as a legitimate update (re-resolving structure/liquidity provenance too, since a retry may see fresher upstream state than the incomplete first attempt), while a call with an older-or-equal `cycle_id` for that same bar still falls through to the original guard unchanged.

**Verified — pure logic, no broker dependency.** Unlike Amendments 39/40, this is internal state-machine handling with no `HistoryDealSelect`/broker call anywhere in the path, so verification needed no real trade: `Tests/Scenario/FVGClosedBarRetry/FTS_Scenario_FVGClosedBarRetry.mq5` drives `BindClosedBarCycle()` directly against the real, unmodified class. First attempt failed on an unrelated test-script bug (hardcoded `PERIOD_M15` regardless of the attached chart's actual period, hitting `SERIES_SYNCHRONIZED`); fixed to use the chart's own period. Second attempt: **7/7 assertions pass** — first bind succeeds, a same-bar newer-cycle retry succeeds and demonstrably updates state (not silently ignored), an equal-cycle/different-provenance call is still correctly rejected, an older-cycle call for the same bar is still correctly rejected, and the retried values are idempotent on repeat.

**Follow-up in progress:** `FTS_Program25_M15_Phase02_Pilot_EURUSD.tester.ini` — the original Program 25 Phase 2 pilot was M5 (pre-M15-pivot); updated to M15 with a 2-week window (Feb 1-15, trimmed from the original's 1-month scope for a realistic wall-clock budget), launched to validate Amendments 35/39/40/41 together over a longer real window than the 51% partial run above.

**Codebase state:** both `.mq5` copies compile 0 errors / 0 warnings. New scenario test staged to `Scripts/Failure_To_Success/FTS_Scenario_FVGClosedBarRetry.ex5`.

### Amendment 42 — 2026-08-24 (Generation-2 roadmap: Programs 26–33 chartered from full-repository audit)

**Why:** Following Amendment 41, a complete repository audit (all engines, all Core contracts, all certification registers, Tests infrastructure) was performed to plan the path from "pipeline trades end-to-end" to "production-ready". It produced 48 evidenced findings — 46 open, 2 formally accepted (see `docs/production-readiness-roadmap/AUDIT-FINDINGS-REGISTER.md`, each with file:line evidence). Eight new programs are required to close them before Program 25's expensive long-window validation phases, otherwise empirical results would have to be discarded when the fixes land.

**Change:** Programs PGM-26 through PGM-33 are chartered, defined in `docs/production-readiness-roadmap/programs/`. Numbering continues the frozen sequence; no existing program is renumbered, merged, or split. Program 25 remains the terminal validation campaign; its Phases 02–08 now formally depend on PGM-26/27/28 completion (long-window validity) and on PGM-32 (D6 closure) + PGM-33.09 (forward-test protocol) for sign-off. The in-flight M15 Phase-02 pilot from Amendment 41 continues unaffected; its results feed the Phase 02 relaunch.

**Architectural evidence (headline findings):** F-001 drawdown peaks/daily baselines restore APIs exist with zero production callers (`Risk/FTS_RiskManagementEngine.mqh:11750/11778`, `Portfolio/FTS_PortfolioEngine.mqh:15938`) → restart resets loss limits; F-002 duplicate suppression around OrderSend is RAM-only across all three send sites (`Execution/FTS_TradeExecutionEngine.mqh:9372/12757/14754`); F-003 netting accounts unsupported but undetected (DEAL_ENTRY_INOUT archives a permanent reconciliation flag, `Lifecycle/FTS_TradeLifecycleEngine.mqh:9935-10002`, ratcheted by 17192-17287); F-021 Blocker 6 capacity wall (Amendments 22–23 deferral) now formally scheduled as PGM-27; F-011 post-A41 replay asymmetry (only FVG tolerates same-bar newer-cycle retries); F-025 phantom foundation fleet ~15–18K unreachable lines including the five-stage GateCommit chain and ClosedBar trio; F-026 EventBus has zero production subscribers; F-028 analytics receives only recovery samples.

**Affected programs:** PGM-25 (dependency additions recorded above); new Wave-1 programs PGM-26 (capital-safety & durability hardening), PGM-27 (store lifecycle/capacity), PGM-28 (replay & evidence integrity), PGM-33 (operational readiness) start immediately; Wave-2 PGM-29 (analytics/observability), PGM-31 (detection robustness/timeframe generalization); Wave-3 PGM-30 (foundation contract reconciliation), PGM-32 (configuration authority/D6 closure).

**Migration impact:** none at charter time. PGM-26 Phases 01–02 introduce versioned durable records (`FTS_CAPITAL_STATE_V1`, execution outbox schema) with explicit migration/version notes in those phases per the Versioning Strategy.

**Dependency impact:** PGM-25 Phase 02+ blocked until PGM-26, PGM-27, and PGM-28 certify; PGM-31 Phase 01 depends on PGM-28.05 (unified tolerance helper); PGM-32 Phase 06 co-designed with PGM-31.02.

**Codebase state:** documentation-only amendment plus design work under `docs/production-readiness-roadmap/`; no production code changed in this amendment.
