# FTS Regression Registry

One row per historical defect this project has found and fixed, and the permanent test that guards
against it recurring. Every entry here was a real defect caught during this project's own work — none
are hypothetical or invented for demonstration purposes.

**Naming convention:** a file named `FTS_Test_Regression_<DefectSlug>_ExpectFail.mq5` is a permanent
regression fixture whose entire purpose is to fail to compile — it guards a compile-time-catchable
defect. `Tests/Framework/Invoke-FTSTestRunner.ps1` inverts its pass/fail interpretation automatically
(see that file's `$expectFail` handling); it is intentionally excluded from the normal "everything must
compile clean" expectation. A file without that suffix is a normal test expected to compile clean and
(once runtime execution is available — see Phase 09) run clean.

| Defect | Found during | Test file | Compile-time catchable? | Verified |
|---|---|---|---|---|
| `CFTSEventBus::PublishCommittedContextEvent()` dedups by fingerprint string alone, ignoring event type — a zone's fingerprint reused across COMMITTED/FILLED/INVALIDATED is silently swallowed as a false duplicate | Program 1, Phase 01 (EventBus publication contract) | `FTS_Test_Regression_EventBusDedupByFingerprintOnly.mq5` | No — this is a runtime logic behavior, not a type/syntax error. The fix lives entirely in what callers pass (a composite `fingerprint\|event_type` key), not in the shared method itself, which still behaves this way by design of this test | Compile-verified 0 errors/0 warnings. **Runtime execution (observing the actual duplicate-suppression behavior) deferred — see Phase 09/`docs/test-infrastructure/progress.md`.** |
| `CFTSLogger::Warn()` called with 4 arguments (copying `Error()`'s signature: category, component, message, error_code) — `Warn()` only accepts 3 (category, component, message) | Program 1, Phase 05 (Previous-Period-Levels activation) | `FTS_Test_Regression_LoggerWarnArity_ExpectFail.mq5` | **Yes.** Confirmed by direct compiler evidence: `error 199: wrong parameters count, 4 passed, but 3 requires`. MQL5's static arity checking rejects this defect outright | **Verified for real** — this exact fixture was compiled and produced exactly this error, then confirmed to correctly flip the test runner's `FTS_COMPILE_TEST_EXPECTATION` verdict to `expectation_met=True` |
| An edit assumed `SFTSVisualizationMarketAnalysis` had a `previous_levels` field; it does not — that field (`SFTSPreviousPeriodLevelsSnapshot previous_levels`) belongs to `SFTSVisualizationPart6GContext` instead | Program 1, Phase 06 (MarketContext activation / Part6G wiring) | `FTS_Test_Regression_WrongStructField_ExpectFail.mq5` | **Yes.** Confirmed by direct compiler evidence: `error 256: undeclared identifier 'previous_levels'`. MQL5's static member-existence checking rejects this defect outright — even though the original instance was actually caught by manual review before a compile was attempted, this fixture proves the compiler would have caught it regardless | **Verified for real** — compiled, produced exactly this error, test runner verdict `expectation_met=True` |

## A finding worth stating plainly

All three real defects found during this project's work to date turned out to be **compile-time
catchable** by MQL5's own static checking (arity checking, member-existence checking) — the EventBus
dedup issue is the only one of the three that is a genuine runtime *logic* defect rather than something
the compiler itself would reject. This matters for how much confidence to place in compile-only
verification (Phases 02-08 of this program, all still awaiting runtime execution per Phase 09's
decision): it means compile-clean is a stronger signal in this codebase than "compile-clean" usually is
in languages with weaker static checking, but it is not a complete substitute for runtime evidence —
the one defect that *would* need a real run to catch is exactly the kind of thing future engines are
most likely to introduce (a logic-level assumption about shared infrastructure behavior), not a typo.
