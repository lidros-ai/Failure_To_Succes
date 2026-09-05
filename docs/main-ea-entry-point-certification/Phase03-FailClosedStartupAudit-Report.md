# Program 24, Phase 03 — Fail-Closed Startup Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. Real execution confirms zero trading authority
under every constructed failure scenario.**

## Objective

Per `PGM-24-main-ea-entry-point.md` Phase 03: verify every `OnInit` failure path correctly prevents
trading. Acceptance criterion: a constructed configuration-failure scenario at startup never permits a
trade. Certification requirement: Integration test passes.

## 1. Testing approach

`OnInit()` cannot itself be invoked from a separate script — it is the root EA's own MT5 lifecycle entry
point, not a callable function. Phase 02 already confirmed, by direct code read, that `OnInit()`'s entire
fail-closed behavior consists of checking each of `Configure()`/`Initialize()`/`Start()`'s return values
and rolling back (`FTSRootShutdownIntegration()` + `return INIT_FAILED`/`INIT_PARAMETERS_INCORRECT`) on
any failure — it performs no independent authorization of its own. This phase therefore tests the
underlying mechanism `OnInit()`'s fail-closed guarantee rests on directly: that
`CFTSSystemIntegrationEngine` itself never exposes trading authority except at the end of a fully
successful `Configure → Initialize → Start` chain.

## 2. Real-execution proof

New permanent test:
`Tests/Integration/OnInitFailClosed/FTS_Test_MainEA_OnInitFailClosed_Phase03.mq5`. Pure/computational —
constructs a real `CFTSSystemIntegrationEngine` directly; `Initialize()`/`Start()` are never reached for
the invalid-config scenarios and deliberately not called at all for the partial-lifecycle scenario, so no
live trading pipeline is ever engaged.

**Scenario A — six structurally invalid configurations**, each violating exactly one
`SFTSSystemIntegrationConfig::Validate()` rule (the same rules `FTSRootValidateInputs()`/
`FTSRootBuildConfiguration()` feed into before `OnInit()` would ever call `Configure()`): empty symbol,
implicit (`PERIOD_CURRENT`) timeframe, out-of-bounds timer interval, zero `strategy_id`, non-positive
`magic_number`, and disabled mandatory Part 6H scheduled confirmation. Each was fed to a real
`Configure()` call and confirmed: `Configure()` returns `false`, `IsConfigured()` stays `false`, and —
critically — `IsRunning()`, `TradingGateOpen()`, `EntriesEnabled()`, and `ExecutionEnabled()` are all
`false` afterward.

**Scenario B — partial lifecycle**: a fully valid configuration (mirroring exactly what
`FTSRootBuildConfiguration()` produces for valid inputs) is `Configure()`'d successfully, but
`Initialize()`/`Start()` are deliberately never called — simulating an `OnInit()` that stopped partway
through its sequence. Confirmed: even after a successful `Configure()`, `IsRunning()`,
`TradingGateOpen()`, `EntriesEnabled()`, and `ExecutionEnabled()` are all still `false`. This is the exact
invariant the root's own `SharedInfrastructureReleased()` stale-lifecycle guard in `OnInit()` depends on.

**Result: 40/40 assertions pass on real execution**
(`docs/main-ea-entry-point-certification/evidence/Phase03_OnInitFailClosed_TestRun_Results.csv`).
No confirmed defect.

## 3. Implementation note (test-authoring, not a production finding)

`CFTSSystemIntegrationEngine` is large enough that declaring multiple independent local instances within
one MQL5 function overflows the compiler's 2 MB local-variables-section limit. The test uses a single
shared engine instance reused across every sub-scenario — safe because `Configure()` only refuses
re-entry when `m_initialized||m_running` is already `true`, and every Scenario A sub-case is a rejected
`Configure()` call that never sets either flag.

## Certification requirement status

"Integration test passes" — met: 40/40 real-execution assertions pass, directly proving the mechanism
`OnInit()`'s fail-closed design depends on.

## Next step

Phase 04: shutdown ordering audit — verify `OnDeinit` triggers Integration's reverse-order shutdown
correctly, and that shutdown completes without leaking timers, objects, or subscriptions.
