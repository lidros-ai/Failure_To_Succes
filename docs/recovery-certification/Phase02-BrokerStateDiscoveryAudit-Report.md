# Program 19, Phase 02 — Broker-State Discovery Audit

**Status: COMPLETE (2026-08-02). New permanent scenario test (31 assertions) proves
`CFTSRecoveryBrokerDiscovery`'s ownership classification, inclusion filtering, and duplicate-ticket
rejection are all correct, both via deterministic injection and via a real, read-only query against the
live connected terminal. 31/31 pass on real execution, first run. No confirmed defect.**

## Objective

Per `PGM-19-recovery.md` Phase 02: verify existing positions/pending orders are correctly discovered on
restart. Acceptance criterion: "Discovery matches actual broker state in a constructed restart test."
Certification requirement: scenario test (`ExistingPositionRestart`) passes.

## 1. Target mechanism

`CFTSRecoveryBrokerDiscovery` (`Recovery/FTS_RecoveryEngine.mqh`, lines 4982-6266), specifically:

- `ClassifyOwnership()`: a position is `fts_owned` if its magic number equals the configured
  `magic_number` (default `21000001`); `manual_position` if magic is `0`; `foreign_ea_position` otherwise.
- `ShouldInclude()`: FTS-owned positions are always included; manual and foreign-EA positions are included
  only if `include_manual_positions`/`include_foreign_ea_positions` are enabled (both default `false`).
- `DiscoverFromBroker()`: the real-restart path — queries `PositionsTotal()`/`PositionGetTicket()`/
  `PositionGet*()` directly against the live terminal.
- `DiscoverInjected()`: the deterministic test path — accepts a caller-supplied array, applies the same
  classification/inclusion/registration logic.

## 2. Test design

`Tests/Scenario/ExistingPositionRestart/FTS_Scenario_ExistingPositionRestart_Phase02.mq5`, 31 assertions:

- **Part A (injected, default config)**: three positions — one FTS-owned (magic=21000001), one manual
  (magic=0), one foreign-EA (magic=77777) — confirms only the FTS-owned one registers, the other two are
  correctly classified and excluded, and the Registry's own `BrokerCount()`/`CopyBrokerPositions()` reflect
  exactly the included position with correct `fts_owned`/`manual_position`/`foreign_ea_position` flags.
- **Part A2 (injected, inclusive config)**: same three positions with `include_manual_positions=true` and
  `include_foreign_ea_positions=true` — confirms all three now register with zero exclusions.
- **Part A3 (injected, duplicate ticket)**: two positions sharing the same `position_ticket` — confirms
  `DiscoverInjected()` fails, classifies the result as `DUPLICATE_TICKET`, asserts `capital_safety_veto`,
  and confirms the first occurrence registered before the duplicate was rejected (fail-closed, not
  silently merged or overwritten).
- **Part B (real execution, read-only)**: calls `DiscoverFromBroker()` against the actual, live-connected
  terminal — no position is placed, modified, or closed, only `PositionsTotal()`/`PositionGetTicket()`/
  `PositionGet*()` are queried. Confirms `broker_backed=true`, `injected=false`, `connected=true`,
  `source_position_count` exactly equals `PositionsTotal()` observed at call time, and that
  `registered_count + excluded_manual_count + excluded_foreign_count + invalid_count == discovered_count`
  (every discovered real position is accounted for exactly once) and `registry.BrokerCount() ==
  result.registered_count`.

## 3. Real execution

Compiled clean (0 errors, 0 warnings). Staged to `MQL5/Scripts/Failure_To_Success/` and manually attached
to a chart by the user (the automated `terminal64.exe /config` launch again failed to trigger). Result,
polled from `MQL5/Files/FTS_TestResults.csv`: **31/31 assertions pass, first run.** Evidence archived at
`docs/recovery-certification/evidence/Phase02_ExistingPositionRestart_TestRun_Results.csv`.

## 4. No confirmed defect

Ownership classification is exact and magic-number-driven with no ambiguity; inclusion filtering correctly
defaults to FTS-owned-only (the safe default) and correctly opts in when configured; duplicate tickets are
rejected fail-closed rather than silently merged; the real broker-query path's aggregate counts are
internally consistent with the actual, live account state at test time. No confirmed defect.

## 5. Next step

Phase 03: clean-restart reconciliation audit — build `Tests/Scenario/CleanRestart/` proving zero broker
positions and zero expected positions produce zero recovery items and no false reconciliation-required
flag, exercising `CFTSRecoveryPositionMapper::BuildMappings()` and the full `AnalyzePipeline()` orchestration
through `CFTSRecoveryEngine::RecoverInjected()`/`AnalyzeCurrentState()`.
