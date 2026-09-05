# Program 24, Phase 01 — Full File Read

**Status: COMPLETE (2026-08-02). No confirmed defect. Complete structural inventory; strong preliminary
evidence gathered for Phase 02 (thin-facade verification).**

## Objective

Per `PGM-24-main-ea-entry-point.md` Phase 01: read all 2,523 lines of `Failure_To_Success.mq5` in full.
Acceptance criterion: inventory covers every MT5 event handler.

## 1. Genuine full read

Read `Failure_To_Success.mq5` in its entirety (all 2,523 lines, in 4 sequential passes covering the
whole file with no gaps). Additionally read, in full, the two auxiliary root-level modules the file
directly wires into its event handlers — since Phase 02's "no logic outside calls into Integration"
claim cannot be assessed from the root file's own text alone if it delegates to code that itself lives
outside Integration:

- `Core/FTS_InstitutionalValidationHarness.mqh` (324 lines, complete).
- `Core/FTS_StrategyTesterQualification.mqh` (255 lines, complete).

## 2. Structural inventory

**MT5 event handlers (9) — every one present in the file:**

| Handler | Lines | Behavior |
|---|---|---|
| `OnInit()` | 1826–2060 | Fail-closed startup sequence (see Section 4) |
| `OnTick()` | 2065–2153 | Dispatch-guarded call into `g_integration_engine.ProcessTick()` |
| `OnTimer()` | 2158–2333 | Dispatch-guarded call into `g_integration_engine.ProcessTimer()`, then read-only dashboard refresh/diagnostics/health observation |
| `OnTradeTransaction()` | 2338–2412 | Dispatch-guarded call into `g_integration_engine.ProcessTradeTransaction()` |
| `OnChartEvent()` | 2418–2458 | Filters to `CHARTEVENT_CHART_CHANGE` only, then calls `g_integration_engine.ProcessChartEvent()` |
| `OnDeinit()` | 2463–2493 | Calls `FTSRootShutdownIntegration()` |
| `OnTester()` | 2498–2505 | Strategy-Tester-only optimization score, delegates to `g_tester_qualification.Evaluate()` |
| `OnTesterInit()` | 2510–2514 | Trivial — logs and returns `INIT_SUCCEEDED` |
| `OnTesterDeinit()` | 2519–2522 | Trivial — logs only |

**Struct (1):** `SFTSRootShutdownAudit` — an 8-field shutdown-stage completion record with its own
`Validate()` requiring every mandatory cleanup stage to be true for a `successful` shutdown.

**Enum (1):** `ENUM_FTS_ROOT_VISUAL_THEME` (dashboard theme selector, purely a visualization input).

**Root-scope helper functions (16):** `FTSRootCanDispatchEvent`, `FTSRootBeginEventDispatch`,
`FTSRootEndEventDispatch` (re-entrancy guard), `FTSRootRecordRoutingFailure`, `FTSRootResolveTimeframe`,
`FTSRootResolveTimerInterval`, `FTSRootValidateInputs` (pure input-range validation),
`FTSRootBuildConfiguration` (maps `input` parameters into `SFTSSystemIntegrationConfig`),
`FTSRootPrintOperation`, `FTSRootReportHealth` (both logging-only, read Integration's own health),
`FTSRootValidateStartedRuntime` (post-start consistency assertions over Integration's self-reported
gates — see Section 4), `FTSRootAppendShutdownError`, `FTSRootCloseRuntimeAuthority`,
`FTSRootWriteShutdownCheckpoint` (CSV audit write), `FTSRootCleanupChartObjects` (prefix-scoped
`ObjectsDeleteAll`), `FTSRootShutdownIntegration` (the 8-stage shutdown orchestration).

**Root-owned engine instances (3):** `g_integration_engine` (`CFTSSystemIntegrationEngine`, the single
audited orchestrator this program's Out-of-scope section defers to), `g_validation_harness`
(`CFTSInstitutionalValidationHarness`), `g_tester_qualification` (`CFTSStrategyTesterQualification`).

**Inputs:** ~90 `input` parameters across 13 named groups (General Runtime, Runtime Scheduling, Runtime
Processing, Runtime Prerequisites, Optional Modules, Durable Persistence, Broker Position Snapshot
Authority, Capital Safety, Dashboard ×2, Visualization ×4, Institutional Runtime Validation, Strategy
Tester Qualification, Safe Shutdown) — entirely configuration surface, all consumed only by
`FTSRootValidateInputs()`/`FTSRootBuildConfiguration()` to build the Integration config struct or the two
auxiliary modules' config structs.

## 3. Zero broker-call functions in the root file

Grep of the complete file for every broker-mutating function used elsewhere in this codebase
(`OrderSend`/`OrderModify`/`OrderClose`/`PositionClose`/`PositionModify`/`CTrade`/`OrderCheck`/`trade.`):
**zero matches.** Every tick/timer/transaction/chart event's actual processing is delegated to
`g_integration_engine`; the root file never places, modifies, or closes anything itself.

## 4. Two auxiliary modules assessed as part of this inventory

The root file directly calls into two Core modules from inside its event handlers — both read in full to
assess whether either constitutes "logic outside Integration" for Phase 02's purposes:

- **`CFTSInstitutionalValidationHarness`**: purely observational. Records lifecycle/health/FVG-provenance/
  runtime-result pass-fail observations to a CSV report; computes nothing that feeds back into any
  trading decision. Its one active capability, `ShouldInject{Tick,Timer,Transaction}Failure()`, is an
  explicit, default-disabled (`InpEnableControlledFaultInjection=false`), counter-triggered
  fail-injection scaffold used to test the EA's own fail-safe routing-failure path — when triggered, it
  causes the event handler to skip calling Integration for exactly one cycle and log a "CONTROLLED
  FAULT" entry. This is a testing/observability feature, not trading logic: it never computes a trading
  signal, price, size, or order, and is opt-in.
- **`CFTSStrategyTesterQualification`**: purely observational counters (ticks/bars/timers/transactions/
  routing failures/health/runtime-evidence) feeding a pass/fail scoring formula consumed only by
  `OnTester()` — a Strategy-Tester-only optimization criterion with no effect on live or demo trading
  behavior.

Neither module computes a trading decision, reads live market data independently, or calls a broker
function (confirmed by the same zero-match grep extended to both files).

`FTSRootValidateStartedRuntime()` (in the root file itself) also deserves note: it is not itself a
trading decision — it is a post-start *assertion* that Integration's own self-reported gate/health flags
are internally consistent (e.g., "entries cannot be enabled while the trading gate is closed"), and fails
closed (returns `false`, causing `OnInit` to roll back and return `INIT_FAILED`) if Integration's own
reported state looks unsafe. This is exactly the kind of verification a "thin but correct" facade should
perform — it reads Integration's own output and enforces the same invariants Integration itself claims to
hold, rather than computing anything independently.

## 5. No confirmed defect

Nothing found in this phase rises to the level of a code defect. The file is, on this first full read,
consistent with its stated purpose: a startup/shutdown/event-routing facade over
`CFTSSystemIntegrationEngine`, with two clearly-scoped, non-trading auxiliary observability modules and a
fail-closed startup sequence.

## Next step

Phase 02: thin-facade verification — formalize, per handler, that every body is a direct call into
Integration with no independent trading logic, building on the evidence already gathered above.
