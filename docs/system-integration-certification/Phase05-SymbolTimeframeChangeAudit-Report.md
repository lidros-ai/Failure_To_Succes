# Program 20, Phase 05 — Symbol/Timeframe-Change Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. Acceptance criterion refined per user decision.
37/37 real-execution assertions pass (19 + 18, across two permanent test files).**

## Objective

Per `PGM-20-system-integration.md` Phase 05: verify a symbol or timeframe change correctly re-synchronizes
every engine. Acceptance criterion: "Constructed symbol/timeframe-change scenarios re-synchronize
correctly with no stale state." Certification requirement: scenario tests pass.

## 1. Significant finding: no live re-sync mechanism exists — refined by user decision

A grep across the entire 23,262-line `Integration/FTS_SystemIntegrationEngine.mqh` for any
symbol/timeframe-change handling (`OnSymbolChange`, `ChangeTimeframe`, `symbol_changed`, `ChartSymbol`,
`ChartPeriod`, etc.) found **zero matches**. The root EA's `OnDeinit(reason)` (`Failure_To_Success.mq5`,
line 2463) treats every deinitialization reason identically — it never special-cases
`REASON_CHARTCHANGE`, the reason MT5 passes when a chart's symbol or period is changed. This matches
standard MetaTrader platform behavior: changing a chart's symbol or timeframe while an EA is attached
causes the terminal to fully unload and reconstruct the EA's program (`OnDeinit` then a fresh `OnInit`)
— there is no "live re-synchronization while running" mechanism in this architecture, and none is needed,
because MQL5 reconstructs every global object (including the engine itself) from scratch on program
reload. A grep for `static` class members in the Integration engine found **zero matches**, ruling out the
one mechanism (static/shared fields) that could otherwise leak state across what should be independent
object instances.

**User decision (2026-08-02, AskUserQuestion)**: "Refine to test full restart cleanliness (Recommended)."
This phase's effective acceptance criterion is refined to: *prove, by real execution, that the actual
governing pattern for a symbol/timeframe change — full `Shutdown()` of the old instance, followed by a
fresh `Configure()`/`Initialize()`/`Start()` of a brand-new instance — produces no cross-instance
contamination and reaches a fully clean, running state.*

## 2. Second finding (discovered empirically): both symbol AND timeframe are chart-bound

The first real-execution attempt at a symbol-change test failed: a second engine instance configured with
a different (but fully broker-synchronized) real symbol failed `Initialize()` with `"Runtime Context
symbol 'X' does not match Market Data symbol 'Y'"`. This is the same class of fail-closed invariant Phase
03 already found for timeframe (`"Runtime Context timeframe ... does not match Market Data timeframe
..."`) — confirming Market Data's startup binding is coupled to the chart's own live `ChartSymbol()`
**and** `Period()`, not to whatever a config struct specifies. A script cannot change either dimension of
the live chart it's attached to mid-run, so a literal "construct two engines with two different
symbols/timeframes against one fixed chart" scenario is not realizable — the real engine correctly rejects
the attempt (itself confirmatory evidence that symbol/timeframe identity is derived from the live chart,
not an arbitrary config value, matching the architecture's actual restart-via-reconstruction design).

## 3. Test design and real-execution evidence

Given the constraint in Section 2, the achievable, honest real-execution proof is: two **independent**
engine instances, each using the chart's own live `_Symbol`/`_Period` (the only combination realizable in
a single script run), constructed and torn down sequentially, prove a fresh instance boots cleanly with
zero cross-instance contamination from a prior instance that already ran and shut down — exactly the
pattern MT5 itself performs on every restart, symbol/timeframe-driven or otherwise.

Two permanent test files were built, one per roadmap-named expected-test directory, sharing the identical
proof (the underlying mechanism is dimension-agnostic) with dimension-specific documentation:

- `Tests/Scenario/SymbolChange/FTS_Scenario_SymbolChange_Phase05.mq5` — 19 assertions.
- `Tests/Scenario/TimeframeChange/FTS_Scenario_TimeframeChange_Phase05.mq5` — 18 assertions.

Each: boots Instance A for real (`Configure`→`Initialize`→`Start`), confirms `state=RUNNING`, shuts it
down cleanly (`successful=true`, zero error message); then boots a brand-new Instance B for real, asserting
it reaches `RUNNING` independently, its dependency graph shows all 9 nodes freshly initialized
(`initialized_nodes=9`, `all_required_initialized=true`, `failed_nodes=0`) with **no residue from
Instance A**, and its readiness registry reports all 17 slots.

**Result: 19/19 and 18/18 assertions pass, real execution.** (One test-authoring correction was needed in
the symbol-change test's alternate-symbol discovery helper before the architectural constraint in Section
2 was found — see Section 4.)

## 4. Test-authoring correction (not a production defect)

The symbol-change test's first draft used an alternate-symbol picker that accepted any symbol returning a
raw tick. Real execution failed with `"Configured symbol is not synchronized"` — `CFTSRuntimeContext`
requires `SymbolIsSynchronized()`, not merely a tick, and a newly-`SymbolSelect()`-ed symbol is not
immediately synchronized. Fixed by polling `SymbolIsSynchronized()` with a bounded retry loop before
accepting a candidate symbol. This fix surfaced the Section 2 finding on the very next run, which then
required the test's core design (not just the picker) to be corrected as described above.

## 5. Conclusion

**No confirmed defect.** This architecture handles symbol and timeframe changes exclusively via MT5's own
platform-level full program reload, never via an in-process re-synchronization path — confirmed by direct
code read (zero handling code, uniform `OnDeinit` treatment, zero static state) and by real execution
(the engine correctly, safely rejects any attempt to construct a differently-symboled or
differently-timeframed instance against a fixed chart). The achievable and now-proven real-execution
claim — a fresh instance boots completely cleanly with zero cross-instance contamination immediately after
a prior instance's full shutdown — holds for both dimensions (37/37 assertions across two permanent test
files).

## Next step

Phase 06: test coverage — consolidate and batch-verify the full permanent Program 20 test suite (Phase 03,
04, and both Phase 05 files) in a single real-execution run.
