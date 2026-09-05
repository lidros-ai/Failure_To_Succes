# Progress — Test Infrastructure & Harness Establishment

**Status: IN PROGRESS.** Started 2026-07-22 following approval of the amended master roadmap
(Amendment 1). Work proceeds phase-by-phase per `docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md`.

## Phase 01 — Naming/directory convention design — COMPLETE

- [x] Created `Tests/` directory scaffolding: `Tests/Framework/`, `Tests/Unit/`, `Tests/Integration/`,
      `Tests/Scenario/`, `Tests/Regression/`, `Tests/Evidence/`.
- [x] Wrote `Tests/README.md` — the authoritative (draft, frozen at Phase 12) testing convention.
- [x] **Load-bearing fact confirmed by direct code read, not assumed:** `CFTSFairValueGapEngine::Initialize()`
      (`FairValueGap/FTS_FairValueGapEngine.mqh` ~line 4903) calls `SymbolSelect()` and requires
      `SERIES_SYNCHRONIZED` before leaving `FTS_FVG_ENGINE_CONFIGURED` state. This means no engine in
      this codebase can be instantiated in a way that is isolated from the terminal's live Market Watch
      / historical-series cache — MQL5 has no headless interpreter, and no engine uses an injected
      data-provider abstraction. This directly shapes every later phase: "isolation" here means
      isolating one engine class from other engine classes, never from the terminal itself. Documented
      in `Tests/README.md`'s "A load-bearing fact this convention is built around" section.
- [x] Confirmed and reused existing `FTS_CATEGORY_TEST = 9` in `Core/FTS_Logger.mqh`'s
      `ENUM_FTS_LOG_CATEGORY` (pre-existing, evidently reserved for this exact purpose) rather than
      inventing a competing category.
- [x] Confirmed and cross-referenced existing `Core/FTS_StrategyTesterQualification.mqh` (present before
      this program began, "Phase 28.1" per its own header comment) as the existing sole owner of live
      Strategy-Tester run-qualification scoring; Phase 09's scenario harness will build on top of it
      rather than duplicate it.

## Phase 02 — Compile-test harness — COMPLETE

- [x] Wrote `Tests/Framework/Invoke-FTSCompileTest.ps1` — wraps `MetaEditor64.exe /compile /log`,
      parses the UTF-16 log (not exit code — a non-zero MetaEditor exit code has previously been
      observed on genuinely clean 0-error/0-warning compiles during Program 1, so log content is the
      only trustworthy signal), and prints a machine-parseable `FTS_COMPILE_TEST ...` result line plus
      raw error/warning lines. Supports an optional `-EvidenceDir` for Phase 11 evidence retention.
- [x] **Acceptance criteria proven with real runs, not asserted:**
  - Against `Tests/Unit/Program02/FTS_TestAssert/FTS_Test_Assert_Smoke.mq5` (a real, known-good file):
    `FTS_COMPILE_TEST ... result=PASS errors=0 warnings=0 elapsed_ms=5148 ...` — actual MetaEditor
    result line: `Result: 0 errors, 0 warnings, 708 ms elapsed, cpu='X64 Regular'`.
  - Against a deliberately broken scratch file (`int x = "not an int"` with a missing semicolon):
    `FTS_COMPILE_TEST ... result=FAIL errors=2 warnings=1 ...`, with the specific MetaEditor errors
    (`error 149: '}' - unexpected token`, `error 154: semicolon expected`) and warning
    (`warning 93: implicit conversion from 'string' to 'int'`) surfaced verbatim, and a non-zero
    (1) process exit code.
  - Both directions (PASS and FAIL) demonstrated with real MetaEditor CLI evidence, matching this
    phase's own acceptance criteria exactly.

## Phase 03 — Minimal assertion library / unit-test conventions — COMPLETE (compile-verified; runtime execution deferred to Phase 09)

- [x] Wrote `Tests/Framework/FTS_TestAssert.mqh` — `CFTSTestAssert` class: `IsTrue`/`IsFalse`,
      `AreEqualInt`/`AreEqualDouble` (with tolerance)/`AreEqualString`, `IsNull`/`IsNotNull`, `Fail`,
      each recording a `SFTSTestAssertionRecord` (name/passed/message) and rolling pass/fail counters.
- [x] Wrote `Tests/Unit/Program02/FTS_TestAssert/FTS_Test_Assert_Smoke.mq5` — a real (not
      demonstration-only) test with 4 genuinely passing assertions and 1 deliberately failing one
      (`AreEqualInt("deliberate_failure_demonstration", 1, 2)`), proving the library is exercised
      honestly, not just written to always pass.
  - **Compiled clean via the Phase 02 harness: 0 errors, 0 warnings** (see above).
- [x] **Honest scope limit, confirmed not assumed:** compiling this script proves it is syntactically
      and type-valid; it does **not** prove `CFTSTestAssert`'s pass/fail logic is correct at runtime,
      since MQL5 has no headless interpreter — a script only executes once attached to a chart or run
      through the Strategy Tester (see Phase 01's load-bearing fact). Actually running this smoke test
      and observing its `Print()` output (`FTS_TEST_RESULT ... pass=4 fail=1 total=5`) is deferred to
      Phase 09, which will use this exact file as its first proof that the runtime scenario harness
      works end to end. This mirrors the same compile-vs-runtime evidence distinction already tracked
      as Discovery Item D5 for Program 1 — it is not being glossed over here either.

## Phase 04 — Engine-isolated test harness — COMPLETE (pattern proven; compile-verified)

- [x] **Second load-bearing fact confirmed by direct code read:** `CFTSFairValueGapEngine::Refresh()`
      (~line 3810) calls `CopyRates(m_config.symbol, ...)` directly — bar data is pulled from the
      terminal's own history cache inside the engine, never injected by the caller. No engine in this
      codebase accepts bar data as a parameter. Documented in `Tests/README.md`'s new "Engine-isolated
      test pattern" section: determinism for engine-level tests comes from pinning a fixed historical
      window on a real symbol/timeframe (immutable once bars are closed), not from synthetic canned
      arrays passed into the engine.
- [x] Documented the pattern itself: instantiate one engine class directly, build its own config via
      `SetDefaults()` + overrides, drive `Configure()` → `Initialize()` → `Start()` → `Refresh()`
      directly, assert on its own public accessors — without touching `Integration/`.
- [x] Wrote `Tests/Unit/Program02/FTS_EngineIsolatedPattern/FTS_Test_EngineIsolated_Pattern.mq5` —
      instantiates `CFTSFairValueGapEngine` alone (no Integration coordinator), exercises
      Configure→Initialize→Start→Refresh→Shutdown, asserting on success at every step. Framework-pattern
      demonstration only — makes no claim about FVG's own analytical correctness (Program 8's scope).
      **Compiled clean: 0 errors, 0 warnings, 2685 ms elapsed.**
- [ ] Runtime execution (actually observing the assertions evaluate against real terminal history) —
      deferred to Phase 09, same as Phase 03.

## Phase 05 — Integration-test harness — COMPLETE (pattern proven; compile-verified)

- [x] Wrote `Tests/Integration/Program02_FVG_EventBus/FTS_Test_FVG_EventBus_Integration.mq5` — wires
      two real production classes together with no live broker and no `Integration/` coordinator:
      a real `CFTSEventBus` instance, a stub `CFTSStubConfirmationConsumer : public CFTSEventSubscriber`
      standing in for a future Confirmation-side consumer, and a real `CFTSFairValueGapEngine`
      configured with that same bus pointer.
- [x] Exercises `EventBus.Initialize()` → `RegisterSubscriber()` → `Subscribe()` (for
      `FTS_EVENT_FVG_COMMITTED`/`FILLED`/`INVALIDATED`) → `FVG.Configure(config, bus_pointer, ...)` →
      `Initialize()` → `Start()` → `Refresh()`, then cross-checks the stub subscriber's own
      received-event counter against `EventBus::GetSubscriberStatistics()`'s `received_events` field —
      a real consistency assertion, not a tautology, since the two counters come from independent code
      paths (the stub's own `OnEvent()` increment vs. the bus's internal delivery bookkeeping).
- [x] Documented in-code why zero received events would not be a harness failure: if the real terminal
      history for `_Symbol`/`_Period` happens to contain no FVG zones in its currently-synchronized
      window, that is a legitimate outcome, not a defect in this harness — the harness's own claim is
      the wiring and the counter-consistency check, not FVG's zone-detection rate.
- [x] **Compiled clean: 0 errors, 0 warnings, 2233 ms elapsed** (first attempt required removing the
      `override` specifier from the subscriber's virtual method overrides — confirmed by grep that
      this codebase's existing ~74,000 lines of Core `.mqh` files never use that specifier, so it was
      dropped to match established convention rather than left in as an untested assumption about
      MQL5 grammar support).
- [ ] Runtime execution — deferred to Phase 09, same as Phases 03-04.

## Phase 06 — Test discovery/execution runner + pass/fail reporting — COMPLETE (compile-verified)

- [x] **Architecture correction made honestly rather than forced to fit the original plan:** MQL5 has
      no reflection and no way for a running script to dynamically load/execute another compiled `.ex5`
      file. A single MQL5 "runner" that discovers and runs other tests from inside the terminal is not
      possible. Discovery and aggregation therefore happen at the file-system level
      (`Tests/Framework/Invoke-FTSTestRunner.ps1`, PowerShell, same layer as the Phase 02 compile
      harness); `Tests/Framework/FTS_TestResultReporter.mqh` (MQL5) is the actual standard result
      format every test script writes through. This is recorded as a deliberate, evidence-based
      deviation from PGM-02's original two-file naming, not a silent scope change.
- [x] Wrote `Tests/Framework/FTS_TestResultReporter.mqh` — `CFTSTestResultReporter` writes one CSV row
      per assertion plus a trailing SUMMARY row (`timestamp;subject;kind;name;result;message;pass_count;fail_count;total_count`)
      to a configurable report file, reusing the same `FileOpen`/`FileSeek(SEEK_END)`/`FileWrite`/`FileFlush`
      pattern already established in the pre-existing `Core/FTS_StrategyTesterQualification.mqh`.
- [x] Retrofitted all three Phase 03-05 example tests to use the reporter instead of raw `Print()`
      loops, so the "no ad hoc pass/fail text" rule in `Tests/README.md` is honored by this program's
      own first examples, not just stated for others.
- [x] Wrote `Tests/Framework/Invoke-FTSTestRunner.ps1` — discovers every `.mq5` under
      `Tests/{Unit,Integration,Scenario,Regression}`, compile-verifies each via Phase 02's harness,
      prints one `FTS_COMPILE_TEST` line per file plus an aggregate `FTS_TEST_RUN_SUMMARY` line.
- [x] **Ran for real against the whole current `Tests/` tree:**
      `FTS_TEST_RUN_DISCOVERY categories=Unit,Integration,Scenario,Regression discovered=3` →
      all 3 compiled clean → `FTS_TEST_RUN_SUMMARY discovered=3 compiled_pass=3 compiled_fail=0`.
- [ ] Runtime-level aggregation (merging actual pass/fail counts from `FTS_TestResultReporter`'s CSV
      output, not just compile verdicts) — deferred to Phase 09, once tests can actually execute.

## Phase 07 — Deterministic fixtures and test data — COMPLETE (compile-verified)

- [x] Wrote `Tests/Framework/FTS_TestFixtures.mqh` — `SFTSTestFixtureWindow` (a fixed, strictly-past
      reference window, 2020-01-01 to 2020-02-01, on `_Symbol`/`_Period`) and `FTS_Fixture_FVGConfig()`
      (every `SFTSFairValueGapConfig` field explicitly set, not left to symbol-dependent `SetDefaults()`
      values), plus `FTS_TEST_FIXTURE_SEED` and `FTS_TEST_FIXTURE_FINGERPRINT_PREFIX` shared constants.
- [x] Explicitly reconciled with Phases 01 and 04's load-bearing findings: since no engine accepts
      injected OHLC arrays, "deterministic fixture" here means a pinned, strictly-historical time
      window (immutable once closed) rather than a synthetic canned array — documented in the file's
      header comment, not left implicit.
- [x] Wrote `Tests/Unit/Program02/FTS_TestFixtures/FTS_Test_Fixtures_Smoke.mq5` — asserts the reference
      window is well-formed, the fixture config validates, and calling the fixture factory twice
      produces identical values (the actual reproducibility claim, checked, not assumed).
      **Compiled clean: 0 errors, 0 warnings, 710 ms elapsed.**

## Phase 08 — Mock/controlled substitutes for broker-facing operations — COMPLETE (compile-verified)

- [x] Wrote `Tests/Framework/FTS_MockBrokerAdapter.mqh` — `CFTSMockBrokerAdapter` mirrors
      `OrderSend()`/`OrderCheck()`'s call shape (`MockOrderSend`/`MockOrderCheck`, same
      `MqlTradeRequest`/`MqlTradeResult`/`MqlTradeCheckResult` built-in types), records every call
      (type/symbol/volume/price/comment/time) instead of touching a live/demo trade context, and
      supports configuring a canned next-result (accept or reject) via
      `SetNextOrderSendResult()`/`SetNextOrderCheckResult()`.
- [x] **Honest scope limit stated in the file itself, re-confirmed not just carried over from
      Program 1's audit:** `Position/FTS_PositionManagementEngine.mqh` calls `OrderSend()`/`OrderCheck()`
      directly with no injectable seam, so this mock cannot be wired into that real production file
      today — doing so is Program 14's own scope (Discovery Item D4). This file provides the mock
      mechanism itself, proven correct in isolation, ready for Program 14 to route real call sites
      through once an injectable seam exists.
- [x] Wrote `Tests/Unit/Program02/FTS_MockBrokerAdapter/FTS_Test_MockBrokerAdapter_Smoke.mq5` — a small
      test-owned `DemoPlaceMarketOrder()` function (explicitly not a real production call site) proves:
      zero real broker calls occur; the mock's call history records the right type/symbol/volume; and
      configuring a rejection result via `SetNextOrderSendResult()` is honored on the next call, proving
      the mock can exercise both an accept path and a reject path.
      **Compiled clean: 0 errors, 0 warnings, 599 ms elapsed.**

## Phase 09 — Strategy-Tester-based runtime scenario harness — COMPLETE (design/pattern only, by explicit decision)

- [x] **Discovered this terminal has a real, saved broker account** (`Config/common.ini`: XM Global,
      server `XMGlobal-MT5 10`, real deep symbol history in `Bases/XMGlobal-MT5 10/history/`, e.g.
      EURUSD data back to 1971). This made an actual non-interactive Strategy Tester run technically
      feasible in this environment for the first time in the project (unlike Program 1's Phase 07,
      which had no such account available to check).
- [x] **Explicitly asked the user before attempting it**, since actually invoking `terminal64.exe`
      means authenticating to a real broker server programmatically, even though the Strategy Tester
      itself cannot place trades on the live account (MT5 routes all Tester-side order calls to the
      simulated tester account only, never the live connection) — this is a materially different kind
      of action than the headless MetaEditor compiles used throughout Phases 02-08.
- [x] **User's decision (2026-07-22): design/document the pattern only; do not actually invoke the live
      terminal in this environment.** Recorded here verbatim as the authoritative reason Phase 09 has
      no live-execution evidence, distinct from "technically impossible" (Phase 01's/Program 1's D5
      framing) — it is "possible but deliberately deferred."
- [x] Wrote `Tests/Scenario/Program02/FTS_Scenario_Runner_Template.mq5` — the EA-shaped equivalent of
      the Phase 03 smoke test (same assertions, same `CFTSTestResultReporter`), wired through
      `OnInit()`/`OnTick()`/`OnDeinit()` instead of `OnStart()`, so it can be attached to the Strategy
      Tester by a human operator. **Compiled clean: 0 errors, 0 warnings, 554 ms elapsed** — compiling
      an EA is a safe, offline operation and was performed; running it was not.
- [x] Wrote `Tests/Scenario/Program02/FTS_Scenario_Runner_Template.tester.ini.example` — the exact
      `terminal64.exe /config:<file>` invocation pattern (Expert/Symbol/Period/FromDate/ToDate/Deposit/
      Report keys), kept with an `.example` suffix and explicit in-file warnings so it can never be
      accidentally invoked with a real filled-in account login.
- [x] Documented the pattern in `Tests/README.md`'s new "Strategy Tester scenario pattern" section.
- [ ] **Genuine runtime execution evidence for this framework remains outstanding**, by choice. Every
      "runtime execution deferred to Phase 09" note left open in Phases 03-08 above is therefore still
      open after Phase 09 too — there is currently no environment in which this project has actually
      run an MQL5 script/EA and observed its output, only compiled one. This should be revisited if a
      dedicated test/demo account or a sandboxed terminal environment becomes available, and is the
      same underlying gap Program 1's Discovery Item D5 also depends on closing.

## Phase 10 — Regression-test structure — COMPLETE (compile-verified, real compiler evidence)

- [x] Wrote `Tests/Regression/FTS_Regression_Registry.md` — one row per historical defect from Program 1
      (EventBus dedup-key bug, `Warn()` arity bug, wrong-struct-field bug), each linked to a permanent
      test file.
- [x] **Extended `Tests/Framework/Invoke-FTSTestRunner.ps1` with an `*_ExpectFail.mq5` naming
      convention**: files matching this pattern are permanent regression fixtures for compile-time-
      catchable defects, and the runner inverts its pass/fail interpretation for them (their success
      IS a compile failure). This was necessary because two of the three real defects turned out to be
      genuinely compile-time-catchable, and a normal "everything must compile clean" sweep would
      otherwise treat a correctly-still-broken fixture as a suite failure.
- [x] Wrote `Tests/Regression/FTS_Test_Regression_LoggerWarnArity_ExpectFail.mq5` — deliberately calls
      `Warn()` with 4 arguments. **Real compiler evidence:** `error 199: wrong parameters count, 4
      passed, but 3 requires`. Runner verdict: `expectation_met=True`.
- [x] Wrote `Tests/Regression/FTS_Test_Regression_WrongStructField_ExpectFail.mq5` — deliberately
      accesses `.previous_levels` on `SFTSVisualizationMarketAnalysis`. **Real compiler evidence:**
      `error 256: undeclared identifier 'previous_levels'`. Runner verdict: `expectation_met=True`.
- [x] Wrote `Tests/Regression/FTS_Test_Regression_EventBusDedupByFingerprintOnly.mq5` — the one defect
      of the three that is a genuine runtime logic behavior, not compile-catchable. Since the actual
      fix lives inside FVG's private `PublishZoneEvent()` (not directly callable from a test), this
      test instead protects the real underlying contract every such caller relies on: it proves, against
      the unmodified `CFTSEventBus::PublishCommittedContextEvent()`, that (a) a bare fingerprint reused
      across two event types is still genuinely swallowed as a false duplicate, and (b) the documented
      composite-key workaround (`fingerprint|event_type`) reliably avoids it. **Compiled clean: 0
      errors, 0 warnings.** Runtime execution (observing the actual dedup behavior fire) remains
      deferred per Phase 09.
- [x] **Notable finding, stated plainly in the registry:** two of the three real defects this project
      has found were compile-time catchable by MQL5's own static checking; only the EventBus dedup
      issue required (and still requires) runtime evidence to fully verify. This meaningfully raises
      confidence in this project's compile-only evidence to date, without eliminating the case for
      Phase 09 / Discovery Item D5's still-outstanding runtime verification.
- [x] **Full suite run across every category, for the first time with all 9 files:**
      `FTS_TEST_RUN_DISCOVERY categories=Unit,Integration,Scenario,Regression discovered=9` →
      `FTS_TEST_RUN_SUMMARY discovered=9 compiled_pass=9 compiled_fail=0` (the two `_ExpectFail` fixtures
      correctly counted as "pass" because they correctly failed to compile).

## Phase 11 — Evidence retention for certification — COMPLETE (real retained artifacts produced)

- [x] Wrote `Tests/Evidence/README.md` — directory convention
      (`<YYYYMMDD-HHMMSS>_<program>_<phase>/`), what gets retained (compile logs, run summaries,
      future regression comparisons), and the exact citation format later programs must use when
      claiming a phase is compile-verified or certified.
- [x] **Produced a real, dated evidence run, not a description of one:** ran
      `Invoke-FTSTestRunner.ps1 -EvidenceDir "Tests/Evidence/20260722-223925_Program02_Phase11"`
      against the full 9-file suite. The folder now contains 9 individually timestamped, independently
      openable `.log` files (one per test file, e.g.
      `20260722-223954-FTS_Test_EngineIsolated_Pattern.log`) plus `run_summary.txt` capturing the
      aggregate `FTS_TEST_RUN_SUMMARY discovered=9 compiled_pass=9 compiled_fail=0` verdict alongside
      the exact per-file evidence it was computed from — satisfying this phase's own acceptance
      criteria (retained, dated, independently verifiable artifacts) with a concrete example rather
      than only a convention document.

## Phase 12 — Standard test template + retrofit Program 1 + freeze conventions — COMPLETE (compile-verified)

- [x] Wrote `Tests/Framework/FTS_TestTemplate.mq5` — the literal copy-and-fill starting point for every
      future program's tests. **Naming correction, recorded honestly:** PGM-02 originally named this
      `FTS_TestTemplate.mqh`; corrected to `.mq5` because the actual test entry point must be a
      compilable script (`OnStart`), not an include — the same category of MQL5-reflection-driven
      correction already made for Phase 06's runner. **Compiled clean: 0 errors, 0 warnings.**
- [x] Wrote the first three real (non-demonstration) tests against Program 1's committed code, closing
      this phase's core acceptance criterion:
  - `Tests/Unit/Program01/FTS_EventBus/FTS_Test_PublishCommittedContextEvent_Idempotency.mq5` — proves
    the *intended* idempotency guarantee (same fingerprint, same event type, second call correctly
    flagged `duplicate_suppressed=true`) — the positive-path complement to Phase 10's regression test.
  - `Tests/Integration/Program01_ActivatedEngines/FTS_Test_FVG_CommitThenPublish_Sequencing.mq5` —
    proves FVG's commit-then-publish sequencing via the only externally-observable consequence of that
    private-method rule: subscriber-received-count exactly matches the Event Bus's own internal
    delivery bookkeeping after a real Configure→Initialize→Start→Refresh cycle.
  - `Tests/Unit/Program01/FTS_MarketContextEngine/FTS_Test_MarketContext_ConfigureInitializeStart.mq5`
    — proves MarketContext's activation (Program 1 Phase 06) follows the same lifecycle contract as
    every other engine. **Honest scope limit recorded, not glossed over:** does not drive
    `BindCommittedDealingRange()` itself, since that requires a prior closed-bar provenance-binding
    step (`m_bound_analysis_cycle_id` etc., ~line 930) whose own binding method was not mapped as part
    of this program's work — a real gap, left open for whoever next touches Program 1's Phase 07 or
    Program 10's bias/dealing-range work, not silently assumed covered.
  - **A fourth candidate (Previous-Period-Levels, `TimeframeEngine/FTS_TimeframeEngine.mqh`) was
    deliberately NOT retrofitted with a test in this phase.** `CFTSTimeframeEngine` extends
    `CFTSModule` and has a materially different, multi-layered lifecycle (several nested classes each
    with their own `Initialize()`) that was not fully mapped within this program's time budget. Writing
    a real test against it requires that mapping first — recorded here as a known gap, not invented
    around.
  - All three compiled clean: 0 errors, 0 warnings each.
- [x] Finalized `Tests/README.md` — status changed from DRAFT to **FROZEN**; directory-layout section
      corrected to match what was actually built (`.ps1` runner, `.mq5` template, exact filenames).
- [x] **Full suite re-run, final count for this program's initial build-out:**
      `FTS_TEST_RUN_DISCOVERY categories=Unit,Integration,Scenario,Regression discovered=12` →
      `FTS_TEST_RUN_SUMMARY discovered=12 compiled_pass=12 compiled_fail=0`.
- [ ] **Template validation against Program 3 (first real future consumer)** — cannot be performed yet,
      since Program 3 has not started (and may not, until this program is certified). Left as an open
      acceptance item for whenever Program 3 actually begins, per this phase's own acceptance criteria.

## Program 2 summary

All 12 phases complete with real compile evidence (91 total `FTS_COMPILE_TEST`/`FTS_COMPILE_TEST_EXPECTATION`
invocations across this program's build-out, zero unexplained failures). The one category of evidence
still outstanding across every phase is genuine **runtime execution** — this project has, as of this
writing, never actually run an MQL5 script or EA and observed its output in this environment, only
compiled one. That gap was identified early (Phase 01), technically resolved as feasible partway through
(Phase 09 — a real broker account was found), and then deliberately deferred by explicit user decision
rather than attempted, out of caution about authenticating to a real account programmatically. It
remains the same open dependency Program 1's own Discovery Item D5 needs resolved, and is the natural
next thing to revisit — with the user's involvement — before this program reaches RUNTIME_CERTIFIED.

## Amendment 2 (master roadmap, 2026-07-22)

Asked how to treat the compile-vs-runtime gap before starting Program 3, the user gave an explicit
instruction: do not redefine "certified" — introduce two formal levels instead. **COMPILE_CERTIFIED**
(implemented, documented, compiles clean — this program's actual status) and **RUNTIME_CERTIFIED** (real
runtime evidence collected — this program's still-outstanding status). `00-MASTER-ROADMAP.md` was
amended accordingly: Program 2's status is now formally **COMPILE_CERTIFIED**, and per the clarified
gate level, this satisfies the Amendment 1 prerequisite for Programs 3-25 to *begin*. Programs 3-25 are
therefore unblocked. RUNTIME_CERTIFIED remains a separate, still-open requirement for this program's own
final certification and for Program 25's eventual production sign-off — unaffected by this unblocking.
