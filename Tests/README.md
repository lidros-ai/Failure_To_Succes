# FTS Test Infrastructure — Conventions

**Status: FROZEN (finalized 2026-07-22, Program 2 Phase 12).** This is the authoritative testing
convention for the remaining lifetime of FTS. Changes require the same documented-justification
discipline the master roadmap itself requires for programs/phases — see
`docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md` for the full phase table this
document was produced under, and `docs/test-infrastructure/progress.md` for the complete evidence
trail (every phase's compile verification, every real finding made while building this).

This document is the single authoritative convention every later program (3-25) must follow when
writing its own tests. It exists because the repository, as of the Phase 1 audit, contained zero test
files, zero `Tests/` directory, and zero references to any MQL5 testing framework — this document and
the `Tests/` tree it describes are the first such infrastructure in the project's history.

## A load-bearing fact this convention is built around

MQL5 has no headless interpreter. Every script, Expert Advisor, or test built from this framework
executes **inside the MetaTrader 5 terminal** — either attached to a live/demo chart (scripts, manually
or via a scripted attach), or run through the Strategy Tester (`terminal64.exe /config:<file>`, Experts
only). There is no way to instantiate an MQL5 class or run MQL5 code outside the terminal process.

This was confirmed directly, not assumed, while designing this harness: `CFTSFairValueGapEngine::Initialize()`
(`FairValueGap/FTS_FairValueGapEngine.mqh`) calls `SymbolSelect()` and requires `SERIES_SYNCHRONIZED` on
the configured symbol/timeframe before it will leave `FTS_FVG_ENGINE_CONFIGURED` state — i.e., even a
single engine "in isolation" still depends on the terminal's live Market Watch and historical-series
cache, not just on the objects it is directly composed with. Every engine in this codebase follows the
same MetaTrader API pattern (`SymbolInfoDouble`, `SeriesInfoInteger`, `iBarShift`, etc. called directly,
not through an injected data-provider interface).

**Consequence for this convention:** "isolation" in this codebase means isolating one engine's class
from the *other engine classes* it would normally be composed with inside `Integration/FTS_SystemIntegrationEngine.mqh`
— never isolating it from the terminal itself, which is not possible in MQL5. Every category of test
below still runs inside a real (or Strategy-Tester-simulated) terminal session against a real, selected
symbol.

## Directory layout

```
Tests/
  README.md                        This document.
  Framework/                       Shared test tooling. Not tests themselves.
    FTS_TestAssert.mqh              Minimal assertion / result-recording library (Phase 03).
    FTS_TestResultReporter.mqh      Standard machine-parseable result format (Phase 06).
    Invoke-FTSCompileTest.ps1       Compile-test harness, MetaEditor CLI wrapper (Phase 02).
    Invoke-FTSTestRunner.ps1        Test discovery/aggregation runner, PowerShell not MQL5 — see
                                    Phase 06's implementation note in
                                    docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md
                                    (MQL5 has no reflection/dynamic-load capability).
    FTS_TestFixtures.mqh            Deterministic fixed-window/config fixture data (Phase 07).
    FTS_MockBrokerAdapter.mqh       Mock/controlled substitute for broker-facing calls (Phase 08).
    FTS_TestTemplate.mq5            Copy-and-fill starting point for every future program (Phase 12) —
                                    a .mq5, not a .mqh: the actual test entry point must be a compilable
                                    script, not an include (same category of correction as the runner).
  Unit/
    <Program>/<EngineOrClass>/FTS_Test_<Subject>.mq5
  Integration/
    <ProgramPair-or-Concept>/FTS_Test_<Subject>.mq5
  Scenario/
    <Program>/FTS_Scenario_<Subject>.mq5    Strategy-Tester-run Expert Advisors (Phase 09).
    <Program>/FTS_Scenario_<Subject>.ini    Matching Strategy Tester /config file.
  Regression/
    FTS_Regression_Registry.md             One row per tracked historical defect (Phase 10).
    FTS_Test_Regression_<DefectSlug>.mq5    One test per tracked historical defect.
  Evidence/
    <YYYYMMDD-HHMMSS>_<program>_<phase>/    One retained evidence folder per certification run (Phase 11).
```

## Test categories, precisely defined for this codebase

- **Unit test** — a single `.mq5` script that instantiates exactly one production class (an engine,
  coordinator, or struct's methods), configures it with fixture data from `FTS_TestFixtures.mqh`, and
  asserts on its outputs. Attached to a chart, or run via the compile-test harness's script-execution
  mode. Lives under `Tests/Unit/<Program>/<EngineOrClass>/`.
- **Integration test** — a single `.mq5` script that instantiates two or more real engine/coordinator
  classes and verifies their real interaction (e.g., through a real `CFTSEventBus` instance, or a real
  Configure/Initialize call chain), without going through the full `Integration/FTS_SystemIntegrationEngine.mqh`
  composition. Lives under `Tests/Integration/<ProgramPair-or-Concept>/`.
- **Scenario test** — a full Expert Advisor, run through the Strategy Tester across multiple simulated
  bars/ticks, for behavior that cannot be exercised in a single script invocation (multi-day EventBus
  publication cadence, dealing-range transitions spanning several sessions, etc.). Lives under
  `Tests/Scenario/<Program>/`, paired with its own Strategy Tester `.ini` config. Builds on the existing
  `Core/FTS_StrategyTesterQualification.mqh` runtime-evidence collector already present in the codebase
  (Phase 28.1 of the original build) rather than duplicating it — that collector remains the sole owner
  of live-run qualification scoring; this framework's scenario harness supplies the pass/fail test
  assertions around it.
- **Regression test** — a unit or integration test permanently retained under `Tests/Regression/`
  because it reproduces a defect that was found and fixed once already (starting with the three real
  defects found during Program 1: the EventBus dedup-key bug, the `CFTSLogger::Warn()` arity bug, and
  the wrong-struct-field bug). A regression test's only job is to fail if that specific defect is
  reintroduced.

## Naming convention

- Unit/integration test files: `FTS_Test_<Subject>.mq5`, one assertion-bearing scenario per file,
  `<Subject>` in PascalCase describing exactly what is being verified (e.g.,
  `FTS_Test_EventBus_PublishDedupByFingerprintAndType.mq5`).
- Scenario test files: `FTS_Scenario_<Subject>.mq5` plus a same-named `.ini`.
  Regression test files: `FTS_Test_Regression_<DefectSlug>.mq5`.
- Every test file's `OnStart()` (script) or `OnInit()`/`OnTick()` (scenario EA) must call into
  `Tests/Framework/FTS_TestRunner.mqh`'s registration/reporting API — no test may `Print()` its own
  ad hoc pass/fail text outside the standard reporter (Phase 06), so results stay machine-parseable.

## Diagnostic category reuse

The existing `Core/FTS_Logger.mqh` already defines `FTS_CATEGORY_TEST = 9` in `ENUM_FTS_LOG_CATEGORY` —
present in the codebase before this program began, and evidently reserved for exactly this purpose. This
framework reuses it rather than inventing a competing category, per the project's "one owner per
concept" rule.

## Engine-isolated test pattern (Phase 04)

A second load-bearing fact, confirmed the same way as the first (direct code read, not assumed):
`CFTSFairValueGapEngine::Refresh()` (`FairValueGap/FTS_FairValueGapEngine.mqh` ~line 3810) calls
`CopyRates(m_config.symbol, ...)` directly — bar data is pulled from the terminal's own history cache
inside the engine, not injected by the caller. No engine in this codebase accepts bar data as a
parameter. Combined with Phase 01's `SymbolSelect()`/`SERIES_SYNCHRONIZED` finding, this means:

- **Determinism for engine-isolated tests comes from pinning a fixed historical window on a real
  symbol/timeframe, not from synthetic canned OHLC arrays passed into the engine.** Once a bar is
  closed, its OHLC values are immutable in the terminal's history cache, so re-running the same test
  against the same symbol/timeframe/date-range produces the same result every time — that is this
  codebase's actual notion of a "deterministic fixture" for engine-level tests (see
  `FTS_TestFixtures.mqh`, Phase 07, for the fixed reference windows this project standardizes on).
- **The pattern:** a unit test script instantiates exactly one engine class directly (e.g.
  `CFTSFairValueGapEngine`), builds its own config struct via `SetDefaults()` + explicit overrides
  (never reusing a shared global instance from `Integration/`), calls `Configure()` → `Initialize()` →
  `Start()` → `Refresh()` itself, and asserts on the engine's own public accessors
  (`GetSnapshot()`, `ZoneCount()`, `GetZone()`, etc.) — without ever touching
  `Integration/FTS_SystemIntegrationEngine.mqh`. This isolates the engine from every *other* engine; it
  cannot isolate it from the terminal's symbol/history subsystem, which is not possible in MQL5.
- **Scope discipline:** a Program 2 example test using another program's engine (e.g. FVG, owned by
  Program 8) demonstrates the *pattern* only — it is not a claim about that engine's analytical
  correctness, which remains that program's own certification responsibility.

## Strategy Tester scenario pattern (Phase 09)

Scripts (`OnStart`) cannot be driven by the Strategy Tester — only Expert Advisors
(`OnInit`/`OnTick`/`OnDeinit`) can. A scenario test is therefore the EA-shaped equivalent of a unit
test: same assertion calls, same `CFTSTestResultReporter`, but wired through `OnInit()` (and `OnTick()`
for genuinely multi-bar observations) instead of `OnStart()`. See
`Tests/Scenario/Program02/FTS_Scenario_Runner_Template.mq5` for the reference shape, and
`FTS_Scenario_Runner_Template.tester.ini.example` for the matching `terminal64.exe /config:<file>`
invocation pattern.

**This project treats actually invoking the Strategy Tester as a deliberate, confirm-first action, not
something to automate silently** — even though the Tester itself cannot place trades on a live account
(MT5 architecturally routes all Tester-side `OrderSend`/`OrderCheck` calls to the simulated tester
account), running it still means the terminal authenticates to a real broker server. This decision was
made explicitly, by asking the user, during Program 2 Phase 09 (2026-07-22) — see
`docs/test-infrastructure/progress.md` for the record. The reference `.ini` file is kept with an
`.example` suffix specifically so it is never accidentally invoked with a filled-in real account login.

## What this program does NOT do

- It does not write tests for any specific engine's analytical correctness — that is each numbered
  program's own job, using this framework.
- It does not eliminate the need for a mock broker layer by consolidating live broker calls — Program 14
  does that. `FTS_MockBrokerAdapter.mqh` (Phase 08) provides a substitutable seam sufficient for
  isolated testing today; it is not a claim that Position Management's direct broker calls have been
  removed.
