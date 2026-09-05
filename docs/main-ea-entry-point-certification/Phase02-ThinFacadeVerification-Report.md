# Program 24, Phase 02 — Thin-Facade Verification

**Status: COMPLETE (2026-08-02). No confirmed defect. Every handler confirmed to delegate its actual
trading-relevant work to Integration, by direct code-path audit.**

## Objective

Per `PGM-24-main-ea-entry-point.md` Phase 02: confirm no analytical/risk/execution logic exists outside
calls into Integration. Acceptance criterion: every handler's body is a direct call into Integration,
with no independent trading logic. Certification requirement: code-path audit (a static analysis
deliverable, matching this engagement's precedent for phases whose own certification requirement names
an audit rather than a runtime test — e.g. Program 23 Phase 02).

## 1. Per-handler disposition

| Handler | Trading-relevant work performed independently? | Disposition |
|---|---|---|
| `OnInit()` | None. Validates `input` ranges, builds a config struct, calls `Configure`/`Initialize`/`Start` on `g_integration_engine`, and validates *Integration's own reported* post-start health/gate flags for internal consistency. | **Thin facade — confirmed.** |
| `OnTick()` | None. Single call to `g_integration_engine.ProcessTick()`; `new_bar`/`closed_bar_time`/`position_results` are all *outputs* of that call, not computed here. | **Thin facade — confirmed.** |
| `OnTimer()` | None. Single call to `g_integration_engine.ProcessTimer()`; all subsequent work (dashboard refresh, diagnostics print, health/FVG-provenance/runtime-result observation) reads already-computed Integration state via getters — nothing here computes a trading decision. | **Thin facade — confirmed.** |
| `OnTradeTransaction()` | None. Single call to `g_integration_engine.ProcessTradeTransaction()`. | **Thin facade — confirmed.** |
| `OnChartEvent()` | None. Filters to `CHARTEVENT_CHART_CHANGE` (a pure event-type gate, not trading logic), then a single call to `g_integration_engine.ProcessChartEvent()`. | **Thin facade — confirmed.** |
| `OnDeinit()` | None. Delegates to `FTSRootShutdownIntegration()`, which itself delegates the actual engine teardown to `g_integration_engine.Stop()`/`.Shutdown()` (root-owned stages are timer/file/chart-object housekeeping — see Phase 04). | **Thin facade — confirmed.** |
| `OnTester()` | None (Strategy-Tester-only). Delegates to `g_tester_qualification.Evaluate()`, a pass/fail optimization-criterion scorer with no effect on trading. | **Thin facade — confirmed (out of live-trading scope entirely).** |
| `OnTesterInit()` / `OnTesterDeinit()` | None — trivial log-only bodies. | **Thin facade — confirmed.** |

## 2. Zero broker calls and zero live market/account reads, root file and both auxiliary modules

Grep across `Failure_To_Success.mq5`, `Core/FTS_InstitutionalValidationHarness.mqh`, and
`Core/FTS_StrategyTesterQualification.mqh` combined, for every broker-mutating function
(`OrderSend`/`OrderModify`/`OrderClose`/`PositionClose`/`PositionModify`/`CTrade`/`OrderCheck`/`trade.`)
and every live market/account-data read (`SymbolInfoDouble`/`AccountInfoDouble`/`iClose`/`iOpen`/`iHigh`/
`iLow`/`CopyRates`/`SymbolInfoInteger`): **zero matches across all three files.** The root file and its
two directly-wired auxiliary modules do not compute anything from live market or account state — every
trading-relevant value they touch is either an `input` parameter or a value already computed and returned
by `g_integration_engine`.

## 3. The two auxiliary modules do not constitute "logic outside Integration" in the sense the
acceptance criterion is concerned with

`CFTSInstitutionalValidationHarness` and `CFTSStrategyTesterQualification` (both read in full, Phase 01)
are wired directly into the event handlers and technically execute "outside" a call into Integration —
but neither computes a trading decision, a price, a size, or an order. Both are purely observational:
they record pass/fail outcomes of values Integration already computed, to a CSV audit trail
(`CFTSInstitutionalValidationHarness`) or to a Strategy-Tester optimization score
(`CFTSStrategyTesterQualification`). The acceptance criterion's concern — "analytical, risk, or execution
logic... that bypasses the audited engine pipeline" — does not describe either module: neither one *ever
overrides or substitutes for* a decision Integration makes. Read-only observation of an already-final
result is not a competing decision path.

One capability deserves explicit note as the closest thing to "logic" in the routing path:
`CFTSInstitutionalValidationHarness::ShouldInject{Tick,Timer,Transaction}Failure()`. When explicitly
enabled (`InpEnableControlledFaultInjection`, **default `false`**) and a configured tick/timer/transaction
counter is reached, the corresponding event handler returns early *without calling Integration* for that
one cycle, logging a "CONTROLLED FAULT" entry. This is a deliberate, narrowly-scoped, opt-in test
scaffold for exercising the EA's own fail-safe routing-failure path (`FTSRootRecordRoutingFailure()` →
health report) — it does not compute or substitute a trading decision; it simulates the *absence* of one
cycle's processing to prove the surrounding fail-safe logging/health-reporting machinery works. This is
explicitly out of the default runtime path and does not compromise the thin-facade property for normal
operation.

## 4. No confirmed defect

Every event handler's body is confirmed, by direct read, to be a thin delegation into
`g_integration_engine` (or, for `OnTester()`, into the Strategy-Tester-only scorer). No analytical, risk,
or execution logic exists in `Failure_To_Success.mq5` or its two directly-wired auxiliary modules that
computes or overrides a trading decision independently of Integration.

## Certification requirement status

"Code-path audit" — met, per Sections 1–3 above.

## Next step

Phase 03: fail-closed startup audit — build a real Integration test proving a constructed
configuration-failure scenario at startup never permits a trade, exercising the `OnInit()` rollback paths
already identified in Phase 01/02.
