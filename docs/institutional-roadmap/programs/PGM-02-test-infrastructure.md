# Program 2 — Test Infrastructure & Harness Establishment

**Status: COMPILE_CERTIFIED (all 12 phases, built 2026-07-22; formal level per Amendment 2).** Every
phase has real MetaEditor CLI compile evidence (0 errors/0 warnings across every non-`_ExpectFail` file;
exact expected compiler errors for both `_ExpectFail` regression fixtures). **RUNTIME_CERTIFIED status
is withheld** because genuine runtime execution (actually running an MQL5 script/EA and observing its
output) has never been performed in this environment — a real broker account was found during Phase 09
making it technically possible, but the user explicitly chose to defer a live Strategy Tester run rather
than authenticate to a real account programmatically. This is the same class of gap as Program 1's
Discovery Item D5. Elevated by Amendment 1 (2026-07-22, see `00-MASTER-ROADMAP.md` Roadmap Change Log)
from a recommended-first program to a **formal, binding prerequisite for every program from 3 through
25** — per Amendment 2, that gate is satisfied at the COMPILE_CERTIFIED level reached here, and Programs
3-25 are now unblocked to begin. Detailed implementation tracking (with compile evidence for every
phase) lives in `docs/test-infrastructure/progress.md`.

**RUNTIME_CERTIFIED (2026-08-02).** All 7 permanent Program 2 test/harness-pattern files executed for
real via `terminal64.exe` — **50/50 assertions pass, 0 failures** (excluding `FTS_Test_Assert_Smoke`'s
one intentionally-failing `deliberate_failure_demonstration` assertion, which its own header documents as
a deliberate self-test proving the harness correctly reports real failures, not a defect — see
`Tests/Regression/FTS_Regression_Registry.md`). Three of the seven (`FTS_Test_EngineIsolated_Pattern`,
`FTS_Test_FVG_EventBus_Integration`, `FTS_Test_Regression_EventBusDedupByFingerprintOnly`) had never been
run for real before; all three failed on first real execution with the same class of stale-test-fixture
gap already documented for Program 1 (missing `SFTSEvent.source` population / missing
`BindClosedBarCycle()` call) — fixed by adding the missing setup, re-run clean. See
`docs/test-infrastructure/evidence/Phase_RuntimeCertification_TestRun_Results.csv`. **Program 2 is now
COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

**Phase 09's own originally-deferred Strategy Tester gap closed (2026-08-03).** The evidence above used
`terminal64.exe`-attached scripts (`OnStart()`), not the Strategy Tester itself — Phase 09's original
deferral was specifically about never having run an Expert Advisor (`OnInit()`/`OnTick()`) through the
real Strategy Tester, since doing so requires the terminal to authenticate to a real broker server. The
user explicitly authorized this on 2026-08-03. `FTS_Scenario_Runner_Template.mq5` (the `OnInit()`-based
EA built for exactly this purpose in Phase 09) was invoked via
`terminal64.exe /config:FTS_Scenario_Runner_Template.tester.ini` (EURUSD, M5, 2026.05.03-2026.08.03, no
live trades possible — Strategy Tester architecturally routes all trade calls to the simulated tester
account) — **4/4 assertions pass**, confirmed genuine by `OnInit()` being the only entry point this file
has (it cannot be run as a plain script). See `FTS_TestResults.csv`, `FTS_Scenario_Runner_Template`
SUMMARY row at 2026.08.03 04:42:40. No prior claim in this document is altered by this — it is
additional, more specific evidence closing Phase 09's own long-standing deferral.

## Purpose

Establish the testing convention, directory structure, and minimal assertion/runner tooling this
codebase currently has none of, so that every subsequent program's "expected test files" and
"certification requirements" are achievable rather than aspirational. Per Amendment 1, this program's
scope is expanded to explicitly guarantee twelve named minimum capabilities (see "Responsibilities"),
repository-native and suitable for the full remaining lifetime of FTS — not a one-off convenience for
Program 1's retrofit.

## Architectural owner

New — no existing owner. Justification for a new area (per the governing instruction to explain before
creating anything new): the repository was searched exhaustively (`find . -iname "*test*"` and
directory listing across the full repository) and contains zero test files, zero `Tests/` directory,
and zero references to any MQL5 testing framework. No existing file or engine could plausibly absorb
this responsibility — it is infrastructure that must exist before any engine's tests can be written.

## Responsibilities (twelve minimum capabilities, Amendment 1)

This program must establish, at minimum, all twelve of the following. Each is traced to a specific
phase below so the mapping from requirement to deliverable is explicit and auditable:

1. **Compile-test harnesses** — a non-interactive way to invoke MetaEditor CLI, parse its log output,
   and produce a pass/fail compile verdict any later program or CI-like process can rely on. (Phase 02)
2. **Unit-test conventions** — a documented, minimal MQL5 assertion library and the rules for what
   counts as a "unit" test in this codebase (single class/function, no live terminal state). (Phase 03)
3. **Engine-isolated test harnesses** — a pattern for instantiating a single engine class with mocked/
   controlled dependencies, so an engine can be tested without the full Integration pipeline running.
   (Phase 04)
4. **Integration-test harnesses** — a pattern for wiring two or more real engines together (e.g., FVG →
   Confirmation, or the full Lifecycle coordinator pair) offline, without requiring a live broker
   connection. (Phase 05)
5. **Runtime scenario tests** — Strategy-Tester-driven, multi-bar scenario tests for behavior that
   cannot be exercised by a single-shot script (e.g., multi-day EventBus publication, dealing-range
   transitions). (Phase 09)
6. **Regression-test structure** — a dedicated, permanent directory and registry mapping each
   previously-fixed defect to a standing test that fails if the defect is reintroduced. (Phase 10)
7. **Deterministic fixtures and test data** — canned OHLC bar sequences, canned configuration objects,
   and fixed fingerprint/seed values so tests are reproducible run-to-run, not dependent on live market
   data. (Phase 07)
8. **Mock or controlled substitutes for broker-facing operations** — a substitutable interface standing
   in front of `OrderSend`/`OrderCheck`/`PositionGetInteger`/`PositionGetDouble`/order-history calls, so
   engine-isolated and unit tests never touch a live or demo trade context. (Phase 08)
9. **Pass/fail reporting** — a standard, machine-parseable result format (not just human-readable log
   text) every harness (compile, unit, integration, scenario) reports through. (Phase 06)
10. **Test naming and directory conventions** — the standing rule for where a test file lives and how
    it is named, so discovery is mechanical, not ad hoc. (Phase 01)
11. **Evidence retention for certification** — where compile logs, test run output, and regression
    comparisons are stored and how a later reviewer (or a future program) references them as proof, not
    narrative. (Phase 11)
12. **A standard test template every later program must use** — a literal file every future program
    copies as its starting point, already wired to the assertion library, the runner, and the evidence-
    retention convention. (Phase 12)

## Out-of-scope responsibilities

- Writing tests for any specific engine's analytical logic — that is each engine program's own
  responsibility, using the harness this program provides.
- Strategy Tester broker-model calibration, walk-forward, Monte Carlo — that is Program 25's scope,
  which consumes this program's harness but adds robustness-specific tooling on top.
- Fully eliminating the need for a mock broker layer by consolidating live broker calls — that is
  Program 14's scope. Phase 08 (below) builds a mock/controlled-substitute interface sufficient for
  engine-isolated testing *today*, but a fully clean seam is only possible once Program 14 consolidates
  every broker-facing call behind a single authority (Discovery Item D4). This program's Phase 08
  explicitly documents that dependency rather than silently assuming it away.

## Dependencies

None (foundational, alongside Program 1).

## Consumers

Every program from 3 through 25 (Amendment 1: formally blocking, not merely a convenience dependency).

## Upstream producers

None (foundational).

## Expected production files

None — this program produces test/tooling infrastructure, not production trading logic. No file under
the existing engine folders should change as a result of this program, with one narrow exception: Phase
08's broker-facing mock/controlled-substitute interface may require a thin, explicitly-scoped seam
(e.g., an injectable execution-adapter interface) in production files that currently call broker
functions directly — if so, that change is itself subject to the "no placeholders, complete files only,
one owner per concept" rules and must be justified in this program's own progress log, not assumed.

## Expected test files (produced by this program)

- `Tests/README.md` — the testing convention document (naming, directory layout, unit vs. integration
  vs. scenario definitions).
- `Tests/Framework/FTS_TestAssert.mqh` — the minimal assertion library.
- `Tests/Framework/Invoke-FTSTestRunner.ps1` — test discovery/aggregation runner (PowerShell, not MQL5
  — see Phase 06's implementation note: MQL5 has no reflection/dynamic-load capability, so one running
  MQL5 script cannot discover and execute other compiled scripts; discovery/aggregation is a
  file-system-level concern instead).
- `Tests/Framework/FTS_TestResultReporter.mqh` — the standard machine-parseable pass/fail report format.
- `Tests/Framework/FTS_MockBrokerAdapter.mqh` — the mock/controlled substitute for broker-facing
  operations.
- `Tests/Framework/FTS_TestFixtures.mqh` — deterministic OHLC/config/fingerprint fixture data.
- `Tests/Framework/FTS_TestTemplate.mqh` — the standard template every later program copies.
- `Tests/Unit/`, `Tests/Integration/`, `Tests/Scenario/`, `Tests/Regression/` — directory scaffolding,
  each with at least one working smoke-test example.
- `Tests/Evidence/` — the evidence-retention location (compile logs, run output, regression baselines).
- A runnable script (`.mq5` and/or shell script wrapping MetaEditor CLI) that executes the full suite
  and reports pass/fail non-interactively.

## Expected certification outcome

The harness itself compiles clean and its own smoke tests pass, proving the tooling works before any
other program relies on it. All twelve responsibilities above have a corresponding working deliverable,
not just a design document. This program's certification is procedural (the harness works, end to end,
against real Program 1 code) rather than analytical (no trading logic of its own to certify).

## Phases (twelve, Amendment 1 — expanded from the prior six-phase table)

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Naming/directory convention design | Determine test naming and directory conventions, and how unit/integration/scenario/regression are distinguished in this repository (no built-in framework exists) | Repository audit findings; MQL5 language/MetaEditor CLI capabilities | A written convention: directory layout, naming rules, category definitions | None | Convention document reviewed and internally consistent with the project's own Testing Philosophy section | Documentation only, no code yet | **COMPLETE** — `Tests/README.md` written; load-bearing `SymbolSelect`/`SERIES_SYNCHRONIZED` terminal-dependency fact confirmed by direct code read |
| 02 | Compile-test harness | Build a non-interactive MetaEditor CLI wrapper that compiles a target file/project and parses its log into a pass/fail verdict | Phase 01's convention | A compile-test script + parseable pass/fail output | Phase 01 | Running the harness against a known-good file reports PASS; against a deliberately broken file reports FAIL with the specific error surfaced | Reproducible run output; demonstrated on both a passing and a failing case | **COMPLETE** — `Invoke-FTSCompileTest.ps1`; proven both directions with real MetaEditor CLI runs (0/0 PASS case; 2 errors/1 warning FAIL case) |
| 03 | Minimal assertion library / unit-test conventions | Build the smallest MQL5 assertion/result-recording library needed to write real unit tests, and document what qualifies as a "unit" here | Phase 01's convention | `Tests/Framework/FTS_TestAssert.mqh` | Phase 01 | Compiles clean; a hand-written trivial test using it passes and a deliberately-failing one correctly reports failure | Compile-clean; manual pass/fail demonstration | **COMPLETE (compile-verified; runtime execution deferred to Phase 09)** — `FTS_TestAssert.mqh` + smoke test, 0 errors/0 warnings |
| 04 | Engine-isolated test harness | Establish a pattern for instantiating a single engine class with mocked/controlled dependencies, independent of the full Integration pipeline | Phase 03 | A documented pattern + one working example (e.g., FVG engine tested in isolation) | Phase 03 | A real engine class is exercised in isolation and produces a correct, assertable result without Integration running | Compile-clean; example test passes | **COMPLETE (compile-verified; runtime execution deferred to Phase 09)** — pattern documented (second load-bearing fact: `CopyRates()` pulls terminal history directly, no injection seam); FVG-isolated example compiles clean |
| 05 | Integration-test harness | Establish a pattern for wiring two or more real engines together offline (no live broker), for cross-engine contract verification | Phase 04 | A documented pattern + one working example (e.g., FVG → EventBus → a stub Confirmation consumer) | Phase 04 | Two real engines interact correctly through a real (not stubbed) EventBus in an offline test | Compile-clean; example test passes | **COMPLETE (compile-verified; runtime execution deferred to Phase 09)** — FVG + real `CFTSEventBus` + stub subscriber, compiles clean |
| 06 | Test discovery/execution runner + pass/fail reporting | Provide a way to run all tests in a category non-interactively, collect results, and report them in a standard machine-parseable format | Phases 02-05 | `Tests/Framework/Invoke-FTSTestRunner.ps1` (discovery/aggregation, PowerShell — see implementation note below), `Tests/Framework/FTS_TestResultReporter.mqh` (standard result format, MQL5) | Phases 02-05 | Running the harness against all demonstration tests so far reports correct pass/fail counts in the standard format | Compile-clean; reproducible, parseable run output | **COMPLETE** — real run against the full `Tests/` tree: `discovered=3 compiled_pass=3 compiled_fail=0`. **Implementation note:** MQL5 has no reflection/dynamic-load capability, so a single MQL5 program cannot discover and execute other compiled scripts from inside the terminal — this is a confirmed language constraint, not a design preference, and is why discovery/aggregation live in PowerShell (same layer as Phase 02) while the result *format* itself remains MQL5 (`FTS_TestResultReporter.mqh`), used by every test script |
| 07 | Deterministic fixtures and test data | Build canned OHLC bar sequences, canned configuration objects, and fixed fingerprint/seed values so tests are reproducible | Phase 06 | `Tests/Framework/FTS_TestFixtures.mqh` | Phase 06 | The same fixture produces byte-identical input across repeated runs; at least one fixture covers a multi-day bar sequence | Compile-clean; reproducibility demonstrated across 2+ runs | NOT_STARTED |
| 08 | Mock/controlled substitutes for broker-facing operations | Build a substitutable interface standing in front of `OrderSend`/`OrderCheck`/position/order-history calls, so isolated tests never touch a live/demo trade context | Phase 07 | `Tests/Framework/FTS_MockBrokerAdapter.mqh` + documented seam pattern | Phase 07 | A test using the mock adapter exercises an order-placing code path with zero real broker calls, and can assert on the mock's recorded call history | Compile-clean; demonstrated zero real broker calls in a mock-driven test; explicit documented note that full engine-isolation for Position/Execution awaits Program 14's consolidation (Discovery Item D4) | NOT_STARTED |
| 09 | Strategy-Tester-based runtime scenario harness | Establish how scenario tests (requiring bar-by-bar simulation, e.g. multi-day EventBus publication checks) get automated via Strategy Tester `/config`, since unit-level MQL5 scripts cannot simulate market data over time | Phase 06 | A documented, reproducible Strategy Tester invocation pattern + at least one working scenario test | Phase 06 | A real Strategy Tester run using this pattern produces a pass/fail result file that can be read programmatically | Reproducible Strategy Tester run with parseable output | **COMPLETE, design/pattern only, by explicit user decision** — a real saved broker account was found in this terminal, making live execution technically possible; the user was asked and chose design/document only, not a live run (2026-07-22). Pattern (`FTS_Scenario_Runner_Template.mq5`, compile-verified) and `.ini` invocation format (`.example`, unexecuted) both delivered. Genuine runtime pass/fail evidence remains outstanding — see `docs/test-infrastructure/progress.md` |
| 10 | Regression-test structure | Establish a dedicated, permanent regression directory and registry mapping each fixed defect to a standing test | Phases 06, 09 | `Tests/Regression/` scaffolding + registry document | Phases 06, 09 | At least the three real bugs found during Program 1 (EventBus dedup-key bug, `Warn()` arity bug, wrong-struct-field bug) each have a named regression test that fails if the defect is reintroduced | Compile-clean; all three regression tests demonstrated to fail against a deliberately-reintroduced version of their bug, and pass against current code | NOT_STARTED |
| 11 | Evidence retention for certification | Define and build where compile logs, test run output, and regression comparisons are stored, and the reference format later programs must use to cite them as proof | Phases 02, 06, 10 | `Tests/Evidence/` convention + retention policy document | Phases 02, 06, 10 | A full run of the harness (compile + unit + integration + scenario + regression) produces retained, dated evidence artifacts that a reviewer can independently open and verify | Evidence artifacts exist and are independently verifiable, not narrative-only | **COMPLETE** — `Tests/Evidence/README.md` + a real dated run (`20260722-223925_Program02_Phase11/`, 9 retained logs + summary) |
| 12 | Standard test template + retrofit Program 1 + freeze conventions | Produce the literal template file every later program copies; prove the whole harness end-to-end by writing the first real (non-demonstration) tests against Program 1's committed EventBus/MarketContext/Previous-Levels code; finalize and freeze the convention document | Phases 01-11; Program 1's committed code | `Tests/Framework/FTS_TestTemplate.mqh`; real unit/integration/regression tests for Program 1; finalized `Tests/README.md` | Phases 01-11 | Program 1's `PublishCommittedContextEvent()` idempotency and the three activated engines' commit-then-publish sequencing are covered by real, passing tests; the template is used, unmodified in structure, by Program 3 (first real future consumer) without rework | All tests pass; Program 3's tests conform to the template on first attempt; full evidence trail retained per Phase 11 | **COMPLETE for EventBus + FVG + MarketContext** (`FTS_TestTemplate.mq5` — corrected from `.mqh`, same reflection constraint as Phase 06; 3 real retrofit tests, all compile-clean); **Previous-Period-Levels retrofit explicitly deferred** — `CFTSTimeframeEngine`'s `CFTSModule`-based multi-layer lifecycle was not mapped within this program's scope, a recorded gap not a silent omission; `Tests/README.md` finalized to **FROZEN**; Program 3 template-validation is an open item until Program 3 actually begins |

## Certification Requirements (this program)

In addition to the project-wide Certification Requirements standard in `00-MASTER-ROADMAP.md`
(which this program itself defines the mechanics of): all twelve phases above complete with retained
evidence (Phase 11's convention), and Program 3 successfully uses the Phase 12 template as its first
real consumer without requiring rework of the template itself.
