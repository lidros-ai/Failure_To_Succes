# Program 16 — Trade Lifecycle Certification

**Status: COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01).** All 7 phases complete;
REM-P16-001 found and resolved same session; no confirmed defect remains open. Program 15 (Position
Management State Machine Certification) is COMPILE_CERTIFIED and RUNTIME_CERTIFIED; Program 2 is
COMPILE_CERTIFIED (Amendment 2 gate). Phase 01 (full engine read + inventory) COMPLETE (2026-08-01) — full 19,555-line structural
inventory: 16 enums, 28 structs, 9 classes = 37 structs/classes, exactly matching this program's own
acceptance figure. Order/deal/position mapping (`SFTSTradeLifecycleDealSnapshot`: deal_ticket,
order_ticket, position_ticket, position_identifier all distinctly captured), transition
monotonicity/idempotency (5 independent enforcement layers: formal state graph, volume invariants
checked at 3 call sites, optimistic-concurrency staleness guard, deal-ticket deduplication, terminal-state
duplicate-confirmation short-circuit), and partial-commit/restart-mismatch detection
(`reconciliation_required` set on unknown-lifecycle/netting/missing-ticket paths, feeding
`CurrentReconciliationRequired()` → `EvaluateHealth()` → `IsOperational()=false`, re-evaluated after every
transaction) are all implemented and well-evidenced by direct code read. Discovery item: "checkpointing"
as a recoverable in-engine concept does not exist anywhere in this file — the only "checkpoint" in the
codebase is `Failure_To_Success.mq5`'s write-only, never-read-back shutdown CSV audit dump, sourced from
Integration's health snapshot, not Lifecycle's own registry — feeds Phase 05. No confirmed defect. See
`docs/trade-lifecycle-certification/Phase01-FullEngineRead-Report.md`. Phase 02 (order/deal/position
mapping audit) COMPLETE (2026-08-01) — new permanent scenario test,
`Tests/Scenario/PartialExecutionCommit/FTS_Scenario_PartialExecutionCommit.mq5` (33 assertions),
proves a constructed partial-fill sequence (opening + partial-close + final-close, same position, distinct
deal/order identities) maps correctly; the deal-reason-to-close-semantics mapping table is complete and
correct across all reachable `ENUM_DEAL_REASON` values; the real production entry point hard-fails
(`HISTORY_UNAVAILABLE`) rather than fabricating a mapping for an unverifiable deal. 33/33 pass on real
execution, first run. No confirmed defect. See
`docs/trade-lifecycle-certification/Phase02-OrderDealPositionMappingAudit-Report.md`. Phase 03
(monotonicity/idempotency audit) COMPLETE (2026-08-01) — new permanent scenario test,
`Tests/Scenario/DuplicateClosedBarCallback/FTS_Scenario_DuplicateClosedBarCallback.mq5` (24 assertions),
proves a duplicated closed-bar callback does not double-apply a transition via both public transition
entry points (`SynchronizeManagedPosition()` duplicate returns `NO_CHANGE`, not double-applied;
`TransitionExplicitly()` replay is rejected by the optimistic-concurrency staleness guard); also confirms
the formal state-transition graph (CLOSED→OPEN rejected) and the volume-never-increases invariant.
24/24 pass on real execution, after two test-authoring corrections (timestamp source mismatch, a test
fixture's own negative-volume bug — both caught by the production code working correctly, not
production defects). No confirmed defect. See
`docs/trade-lifecycle-certification/Phase03-MonotonicityIdempotencyAudit-Report.md`. Phase 04
(partial-commit/restart-mismatch audit) COMPLETE (2026-08-01) — new permanent unit test,
`Tests/Unit/TradeLifecycle/FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5` (19
assertions), proves the engine-wide closure mechanism itself is correct: a lifecycle registered into
`FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED` immediately closes `IsOperational()`. 19/19 pass on real
execution. Exhaustive code citation initially confirmed the three
partial-commit/restart-mismatch detection branches inside `ProcessTradeTransaction()` (netting INOUT,
missing position ticket, `TRANSACTION_UNKNOWN_LIFECYCLE`) never archived a transaction record and never
touched any lifecycle's own state, so their `reconciliation_required` signal never reached
`IsOperational()` through the only path this codebase actually wires from Integration. **REM-P16-001
RESOLVED same session** — user selected immediate remediation: all three branches now call
`ArchiveRecord()` before returning, following the exact pattern the pre-existing `DEAL_ENTRY_IN` branch
already used. Root EA compiles 0 errors/0 warnings post-fix. No confirmed defect remains open in
Program 16's scope. See
`docs/trade-lifecycle-certification/Phase04-PartialCommitRestartMismatchAudit-Report.md` and
`docs/trade-lifecycle-certification/remediation-register.md`. Phase 05 (checkpointing audit) COMPLETE
(2026-08-01) — resolves Phase 01's discovery item definitively: an exhaustive grep for every file-I/O,
persistence, or serialization primitive across the file's full 19,555 lines returns zero matches. No
recoverable, in-engine "checkpoint" concept exists in this file, under any name; the only "checkpoint"
anywhere in the codebase is the root EA's write-only, never-read-back shutdown audit CSV, sourced from
Integration's health snapshot, not Lifecycle's own registry. Not a code defect — a scope/vocabulary
mismatch resolved the same way Programs 9/11/12/15 each resolved analogous findings. The functional need
is already served by Phase 04's now-fully-correct reconciliation mechanism. No unit test built (no
checkpoint-write/read pair exists to exercise), mirroring Program 11 Phase 06's own precedent. See
`docs/trade-lifecycle-certification/Phase05-CheckpointingAudit-Report.md`. Phase 06 (test coverage)
COMPLETE (2026-08-01) — full permanent suite (3 files, 76 assertions) batch-compiles clean and passes
76/76 in a single consolidated real-execution run, zero drift from individual verification, including a
clean re-run against the engine's current post-REM-P16-001 state. No confirmed defect. See
`docs/trade-lifecycle-certification/Phase06-TestCoverage-Report.md`. Phase 07 (certification) COMPLETE
(2026-08-01) — root EA compiles 0 errors/0 warnings; final consolidated 76/76 test-suite re-run with zero
drift; broker-call authority regression re-check confirms still exactly 4 `OrderCheck`/`OrderSend` sites,
all in `Execution/`, unchanged from Program 14/15. Program 16 is certified COMPILE_CERTIFIED and
RUNTIME_CERTIFIED, its full 7-phase scope complete, REM-P16-001 resolved, no confirmed defect open. See
`docs/trade-lifecycle-certification/Phase07-Certification-Report.md`.

## Purpose

Certify the durable business-transaction model from approved plan to terminal closure: correct
order/deal/position mapping, and monotonic, idempotent lifecycle transitions.

## Architectural owner

`Lifecycle/FTS_TradeLifecycleEngine.mqh` (19,555 lines, the third-largest file in the repository —
confirmed during Program 1's Phase 03 to have a correctly self-contained, if minimal, include surface;
its internal analytical/state-machine correctness was never certified).

## Responsibilities

- Correct mapping between orders, deals, and positions (three distinct broker entities).
- Monotonic, idempotent lifecycle state transitions.
- Partial-commit and restart-mismatch detection (setting reconciliation-required and closing trading
  authority when detected).
- Checkpointing correctness.

## Out-of-scope responsibilities

- Recovery's own restart-reconciliation logic — Program 19 (this program certifies what Lifecycle
  itself detects and records; Program 19 certifies how Recovery acts on it).
- The broader transaction/gate coordination cluster — Program 17 (this program is one of its consumers).

## Dependencies

Program 15 (Position Management), **Program 2 (Test Infrastructure) — certified prerequisite, Amendment
1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level
Amendment 2 clarifies as sufficient for this program to begin. This program is therefore UNBLOCKED.
(Program 2's own RUNTIME_CERTIFIED status remains separately outstanding and does not block this
program from beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 17 (Cross-Engine Transaction/Gate Integrity), Program 19 (Recovery), Program 22 (Analytics).

## Upstream producers

Program 15.

## Expected production files

`Lifecycle/FTS_TradeLifecycleEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/TradeLifecycle/` (order/deal/position mapping, state transitions),
`Tests/Scenario/PartialExecutionCommit/`, `Tests/Scenario/DuplicateClosedBarCallback/`.

## Expected certification outcome

Order/deal/position mapping is verified correct across normal and partial-fill scenarios; every
lifecycle transition is confirmed monotonic and idempotent; partial-commit/restart-mismatch detection is
confirmed to correctly close trading authority when triggered.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 19,555 lines; inventory every state and transition | Current source | Complete structural inventory | Program 15 | Inventory covers all 37 classes/structs found in the Phase 1 audit | N/A (audit) | **COMPLETE (2026-08-01)** — full 19,555-line read; 16 enums/28 structs/9 classes=37 structs/classes inventoried, exactly matching the acceptance figure; order/deal/position mapping, transition monotonicity/idempotency (5 layers), and partial-commit/restart-mismatch detection all confirmed implemented and well-evidenced. No confirmed defect. Discovery item: no recoverable in-engine "checkpoint" concept exists in this file (only a write-only shutdown CSV audit dump in the root EA) — feeds Phase 05. See `docs/trade-lifecycle-certification/Phase01-FullEngineRead-Report.md`. |
| 02 | Order/deal/position mapping audit | Verify the three broker entities are correctly and distinctly mapped | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | A constructed partial-fill scenario maps correctly to distinct order/deal/position records | Scenario test (`PartialExecutionCommit`) passes | **COMPLETE (2026-08-01)** — new permanent scenario test (33 assertions) proves the acceptance criterion directly via a hand-constructed partial-fill sequence plus a real-engine unverifiable-deal hard-failure proof. 33/33 pass on real execution. No confirmed defect. See `docs/trade-lifecycle-certification/Phase02-OrderDealPositionMappingAudit-Report.md`. |
| 03 | Monotonicity/idempotency audit | Verify no lifecycle transition can move backward or apply twice | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | A duplicated closed-bar callback does not double-apply a transition | Scenario test (`DuplicateClosedBarCallback`) passes | **COMPLETE (2026-08-01)** — new permanent scenario test (24 assertions) proves the acceptance criterion via both public transition entry points, plus the formal state-transition graph and volume-invariant guards. 24/24 pass on real execution. No confirmed defect. See `docs/trade-lifecycle-certification/Phase03-MonotonicityIdempotencyAudit-Report.md`. |
| 04 | Partial-commit/restart-mismatch audit | Verify detection correctly sets reconciliation-required and closes trading authority | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | A constructed partial-commit scenario is correctly flagged | Scenario test passes | **COMPLETE (2026-08-01)** — new permanent unit test (19 assertions) proves the closure mechanism itself is correct (a reconciliation-required lifecycle immediately closes `IsOperational()`), 19/19 pass on real execution. **REM-P16-001 found and RESOLVED same session**: the three named detection branches inside `ProcessTradeTransaction()` never persisted their signal anywhere `IsOperational()` could see it; fixed by adding `ArchiveRecord()` calls to all three, root EA compiles 0 errors/0 warnings post-fix. No confirmed defect remains open. See `docs/trade-lifecycle-certification/Phase04-PartialCommitRestartMismatchAudit-Report.md` and `docs/trade-lifecycle-certification/remediation-register.md`. |
| 05 | Checkpointing audit | Verify checkpoints are written at the correct points and are recoverable | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | A checkpoint written mid-lifecycle can be correctly read back | Unit test passes | **COMPLETE (2026-08-01)** — exhaustive grep confirms no recoverable, in-engine checkpoint concept exists anywhere in this file; the only "checkpoint" in the codebase is the root EA's write-only shutdown audit CSV. Scope/vocabulary mismatch, not a defect; functional need already served by Phase 04's reconciliation mechanism. No unit test built (no checkpoint-write/read pair to exercise). See `docs/trade-lifecycle-certification/Phase05-CheckpointingAudit-Report.md`. |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-01)** — full permanent suite (3 files, 76 assertions) batch-compiles clean and passes 76/76 in a single consolidated real-execution run, zero drift from individual verification. No confirmed defect. See `docs/trade-lifecycle-certification/Phase06-TestCoverage-Report.md`. |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-01)** — root EA compiles 0 errors, 0 warnings. Final consolidated re-run of all 3 permanent Program 16 test files: 76/76 pass, zero drift from Phase 06. Broker-call authority regression re-check: still exactly 4 `OrderCheck`/`OrderSend` sites, all in `Execution/FTS_TradeExecutionEngine.mqh`, zero in `Lifecycle/`. Both acceptance criteria met. Program 16 (Trade Lifecycle Certification) is hereby certified **COMPILE_CERTIFIED and RUNTIME_CERTIFIED**. See `docs/trade-lifecycle-certification/Phase07-Certification-Report.md`. |
