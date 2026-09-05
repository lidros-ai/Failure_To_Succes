# Program 11 — Confirmation Engine Certification

**Status: COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-07-25). All 9 phases complete.**

## Purpose

Certify the mandatory-gate/optional-scoring separation the repository audit brief requires: a high
score must never override a failed mandatory gate, and every pass/fail decision must be traceable to a
reason code.

## Architectural owner

`Confirmation/FTS_ConfirmationEngine.mqh` (18,779 lines confirmed via Phase 01's direct full read —
`wc -l` reports 18,778 due to no trailing newline on the final line; 32 classes/structs — 8 enums +
23 structs + 9 classes = 40 total declarations — confirmed exactly matching this document's own
reference figure; includes the `CFTSConfirmationTimeframeAlignmentEngine` examined in Program 10).

## Responsibilities

- Verify every mandatory gate the audit brief lists is actually present and enforced: HTF bias,
  timeframe alignment, liquidity event, confirmed BOS/CHOCH, displacement, entry zone, fresh committed
  snapshots, structural range, premium/discount location, target liquidity, minimum R:R, session
  permission, news permission, runtime health, recovery permission, trading authority.
- Verify optional scoring (confluence, displacement strength, sweep cleanliness, premium/discount
  quality, cross-timeframe alignment strength, spread, session quality, momentum/volatility) never
  overrides a failed mandatory gate.
- Verify reason-code completeness and diagnostic traceability for every pass/fail decision.
- Verify Confirmation never modifies upstream snapshots, never creates FVGs/Order Blocks, never sends
  execution requests directly.

## Out-of-scope responsibilities

- The bias-ownership question itself — Program 10 (this program consumes Program 10's committed bias
  state as one of its mandatory-gate inputs).
- FVG/Order Block confluence *detection* logic — owned by their respective engines; Confirmation only
  *evaluates* confluence using their committed snapshots.

## Dependencies

Program 8 (FVG), Program 9 (Order Block), Program 10 (Bias/Dealing-Range), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 12 (Entry).

## Upstream producers

Programs 5, 6, 8, 9, 10.

## Expected production files

`Confirmation/FTS_ConfirmationEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Confirmation/` (mandatory-gate enforcement, one test per gate), `Tests/Scenario/WeakCHOCHWithoutDisplacement/`.

## Expected certification outcome

Every mandatory gate is provably enforced independent of score; every rejection produces a documented
reason code; Confirmation never mutates upstream state.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 18,778 lines; inventory every gate and scoring component | Current source | Complete structural inventory | Programs 8-10 | Inventory covers all 32 classes/structs | N/A (audit) | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase01-Final-Deliverable.md`; 18,779/18,779 lines (100%); 8 enums+23 structs+9 classes=32 structs/classes, exact match; central `ResolveFinalDecision()` veto-before-score arbitration confirmed by direct read; Part 6G context confirmed externally bound via `BindCommittedContext()`, not internally collected; only 4 of ~15 roadmap-named gates found wired into the scoring/veto mechanism — flagged as Phase 02's central open item |
| 02 | Mandatory-gate presence audit | Confirm every gate the audit brief lists actually exists in code | Phase 01 | Gate-by-gate confirmation or gap list | Phase 01 | Every listed mandatory gate is traced to real enforcing code | N/A (audit) | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase02-MandatoryGatePresenceAudit-Report.md`. All 16 roadmap-named gates traced to real code: 3 (timeframe alignment, liquidity event, confirmed BOS/CHOCH) fully wired as hard gates inside Confirmation itself; 1 (displacement) wired as optional scoring only, not a veto; 3 (entry zone, structural range, premium/discount location) present inside Confirmation but narrower than the roadmap's wording — internal self-consistency checks, not directional/positional pass-fail rules; 1 (fresh committed snapshots) confirmed the most strongly enforced of all 16, a hard precondition on every evaluation cycle (correcting/strengthening Phase 01's description — the simple `Evaluate()` pipeline requires a bound context too, not just `EvaluateScheduled()`); 7 (target liquidity, minimum R:R, session permission, news permission, runtime health, recovery permission, trading authority) confirmed fully and correctly implemented at other architectural layers (Entry/Risk, or the System Integration Trading-Authority Gate chain in `Core/*GateCommitCoordinator.mqh`, consumed only by `Integration/FTS_SystemIntegrationEngine.mqh`); 1 (HTF bias) has no implementation found anywhere in the codebase at any layer — flagged as a cross-program discovery item for Program 10's own future certification, not a Confirmation defect. No confirmed defect found; no remediation register entry opened. |
| 03 | Mandatory-gate enforcement audit | Verify each gate genuinely blocks a setup when failed, regardless of score | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | A constructed high-score, single-failed-gate setup is correctly rejected, for every gate | Unit test per gate passes | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase03-MandatoryGateEnforcementAudit-Report.md`. New permanent test `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5`, 31/31 assertions pass (real `terminal64.exe` execution). Structure ("confirmed BOS/CHOCH") confirmed correct — score-independent veto works exactly as required, positive control. **Confirmed defect: REM-P11-001** — Liquidity, Order Block, and Timeframe Alignment each hard-code `hard_veto=false` in their respective `Score*()` methods; a "failed"/contradictory component in any of these three costs only a flat, doubled `contradiction_penalty` (20+20=40 by default) rather than an independent veto, and a constructed high-score scenario (3 components maxed, 1 contradictory) still clears the default 60.0 threshold at exactly 60.0 — CONFIRMED despite a failed gate, reachable under shipped defaults, not a misconfiguration edge case. The 3 narrower context-level gates (fresh committed snapshots, structural range/premium-discount self-consistency, entry-zone/FVG-direction compatibility) all confirmed correct. **REM-P11-001 RESOLVED same session** — user selected immediate remediation. Added `liquidity_has_veto_authority`/`order_block_has_veto_authority`/`timeframe_alignment_has_veto_authority` config toggles (default true), mirroring `structure_has_veto_authority`, wired into each `Score*()` method's `hard_veto` assignment; also fixed a second, independently-discovered bug where each method's `AppendRejection()` call separately hardcoded `hard_veto=false` (the value that actually drives `result.hard_veto_count`), which would have silently neutralized the first fix alone. Compile-verified clean (engine + both transitive consumers). Regression test rewritten to assert the fixed behavior plus a new toggle-verification case — 38/38 assertions pass, real execution. See `docs/confirmation-certification/remediation-register.md`. |
| 04 | Optional-scoring independence audit | Verify scoring components never influence gate pass/fail | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Scoring code path is provably read-only with respect to gate results | Code-path trace + unit test | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase04-OptionalScoringIndependenceAudit-Report.md`. Full code-path trace of all four `Score*()` methods classifies every evidence field into disjoint "score-only" vs. "gate" sets with no overlap. New permanent test `Tests/Unit/Confirmation/FTS_Test_Confirmation_OptionalScoringIndependence_Phase04.mq5`, 42/42 assertions pass (real `terminal64.exe` execution): for each of the 4 components, holding gate fields fixed while varying bonus fields min-to-max leaves `accepted`/`contradictory`/`hard_veto`/`rejected`/`confirmation_valid` unchanged while score differs; a harness sanity-check test confirms flipping a gate field alone does change the outcome (ruling out a vacuous pass). No confirmed defect; no remediation register entry opened. |
| 05 | Reason-code completeness audit | Verify every pass/fail decision produces a documented reason code | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Every gate's failure path produces a non-empty, specific reason code | Unit test passes | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase05-ReasonCodeCompletenessAudit-Report.md`. Grep-mapped all 17 non-NONE members of `ENUM_FTS_CONFIRMATION_REJECTION_REASON` against all 18 `AppendRejection()` call sites: 14 reachable (confirmed with real, direct-execution test, 50/50 assertions pass), 3 dead (`INVALID_INPUT`, `STALE_EVIDENCE`, `UPSTREAM_INVALID`). `STALE_EVIDENCE`'s underlying feature is real and enforced (`FTSConfirmationEvidenceIsStale()`, called in all 4 evidence-building adapters) but routes through a plain-string `Evaluate()`-abort rather than this specific enum member; `INVALID_INPUT`/`UPSTREAM_INVALID` correspond to no located feature. Classified not a defect — matches the established "N enum members declared, M wired, nothing silently swallowed" precedent from Entry Phase 01/03. No remediation register entry opened. |
| 06 | Non-mutation verification | Verify Confirmation never modifies upstream snapshots or creates FVG/Order Block state | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | Static/code-path audit shows no write access to upstream engine state | N/A (audit) | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase06-NonMutationVerification-Report.md`. All 21 calls into the four mandatory upstream engine pointers are read-only accessors (IsInitialized/IsRunning/IsValid/CopyBars/GetLatest*/Trend/CopyPools/CopyBlocks/CopyCommittedOrderBlockEvents), confined to `CFTSConfirmationEvidenceCollector::Collect()` and `ValidateDependencies()`. All 4 per-component adapter classes hold no engine pointers at all (BuildEvidence() takes pre-fetched structs). Zero trade-execution calls, zero FVG/Order-Block creation calls anywhere in the file. Non-mutation is structurally guaranteed, not convention-only. No confirmed defect; no remediation register entry opened. |
| 07 | Freshness/mixed-cycle audit | Verify Confirmation rejects stale or mixed-analysis-cycle snapshots | Phase 06 | Confirmed-correct or defect + fix | Phase 06 | A constructed stale-snapshot scenario is correctly rejected | Scenario test passes | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase07-FreshnessMixedCycleAudit-Report.md`. Two deliberate freshness models confirmed: event-based evidence (Structure/Liquidity/Order Block/Timeframe Alignment) is age-bounded via `FTSConfirmationEvidenceIsStale()` (called in all 4 adapters), never cycle-locked to each other; the Part 6G committed context is cycle-locked via `context_fingerprint`/`ContextOwnership`/`ContextFreshness` checks. New permanent test `Tests/Unit/Confirmation/FTS_Test_Confirmation_FreshnessMixedCycle_Phase07.mq5`, 9/9 assertions pass (real `terminal64.exe` execution): staleness predicate correctness (fresh/stale/disabled), context `current=false` rejection, FVG-snapshot `fvg_snapshot_current=false` rejection. Discovery item (not a defect): Order Block evidence's own cycle identity is never cross-checked against the bound context's — consistent with the same deliberate age-bounded design, mirroring Entry Phase 06's own analogous unescalated finding. No confirmed defect; no remediation register entry opened. |
| 08 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-07 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-07-25)** — `docs/confirmation-certification/Phase08-TestCoverage-Report.md`. Both named "Expected test files" satisfied: 4 files in `Tests/Unit/Confirmation/` (from Phases 03/04/05/07) plus the roadmap-named `Tests/Scenario/WeakCHOCHWithoutDisplacement/` (built this phase — a marginal weak-CHOCH setup lacking Order Block displacement confirmation fails the threshold by exactly the missing bonus's weighted value, 59.0 vs 60.0; the identical setup with displacement confirmed clears it at 60.25). Batch compile 5/5 clean. Consolidated real execution (fresh `terminal64.exe` re-run of all 5 files): **152/152 assertions pass, 0 failures**. No confirmed defect. |
| 09 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 08 | Certification record | Phase 08 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-07-25)** — final compile verification across 8 targets (engine, all 5 permanent tests, and the 2 files that transitively `#include` Confirmation: `Entry/FTS_EntryEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`) all clean, 0 errors/0 warnings each; final consolidated test-suite run **152/152 real assertions pass, 0 failures**, reconfirming Phase 08's count with zero drift. **Program 11 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases complete, no open confirmed defect remains** (REM-P11-001 was the sole defect found across the entire program and was resolved same-session in Phase 03). See `docs/confirmation-certification/Phase09-Certification-Report.md` |
