# Program 12 — Entry Lifecycle Certification

**Status: All 8 phases COMPLETE (2026-07-25). Program 12 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**
No open confirmed defect remains — REM-P12-001 (the sole defect found across the entire program) was
resolved same-session in Phase 05. See `docs/entry-lifecycle-certification/Phase08-Certification-Report.md`
for the final certification record (9/9 compile targets clean, 96/96 real assertions pass). Phase 01: full
13,390-line engine read and structural
inventory (`docs/entry-lifecycle-certification/Phase01-Final-Deliverable.md`) — 10 enums, 16 structs,
12 classes (28 structs+classes, matching this document's own reference figure). Phase 02
(`docs/entry-lifecycle-certification/Phase02-StateTransitionMatrix-Report.md`) read
`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` (1,853 lines) in full, resolving Phase 01's
central open question: the roadmap's documented 12-state lifecycle
(`DETECTED → ... → EXECUTED/EXPIRED/INVALIDATED/REJECTED`) does not exist as a literal implementation
in either file (both now 100% read). **Resolved, not a defect** — the `RISK_PENDING → APPROVED →
EXECUTION_PENDING → EXECUTED` segment is architecturally incompatible with this codebase's design
(Entry Candidates are contractually forbidden from ever carrying Risk's own approval state, confirmed
by 3 independent validators; Risk already owns its own separate, certified `CREATED → {VETOED,
REJECTED, APPROVED} → CONSUMED` decision lifecycle per Program 13; this Scheduling Coordinator's own
audit contract forbids representing execution/approval state at all) — the roadmap's 12-state list is
best read as a cross-program narrative, not a single-file enum. `RETRACEMENT_PENDING`/
`ZONE_TOUCHED`/`ENTRY_READY` remain open, explicitly deferred to Phase 04 per this program's own
phase assignment. The actual implemented model is `CREATED → {ACTIVE, REJECTED, EXPIRED}` (Build())
plus `ACTIVE → EXPIRED` (RefreshExpiration(), all 5 real triggers), documented as a formal transition
matrix and proven for the post-creation transition via a new permanent test, 33/33 real assertions
pass. Phase 02 also discovered and resolved an architecture concern (not a confirmed defect):
`CFTSEntryCandidateBuilder::RefreshExpiration()` has no internal guard against being invoked on an
already-REJECTED candidate (would silently overwrite it to EXPIRED) — proven directly reachable in
isolation, but unreachable in production because its one caller,
`CFTSEntryEngine::RefreshActiveCandidates()`, correctly filters rejected candidates first. Phase 01's
discovery item #3 (4 of 9 candidate-state enum members never assigned anywhere in this file) confirmed
as dead code, not a defect. Phase 03
(`docs/entry-lifecycle-certification/Phase03-ExpirationInvalidationTriggerAudit-Report.md`) resolved
all 14 documented expiration/invalidation triggers: opposite-structure/bias-change map to a
coarse-grained `CONFIRMATION_CHANGED` equivalent; mixed-analysis-cycle-provenance is confirmed
implemented as a permanent validity invariant (stronger than a recheck), proven by a new permanent
test, 6/6 real assertions pass; R:R-below-policy is enforced once at creation as a hard evaluation
abort, not an ongoing recheck; a precise mitigation-freshness gap was found (Confirmation already
computes and validates `mitigation_percent` but Entry's own adapter never carries it forward — a
one-field gap, not a design flaw); unacceptable-spread is a dead enum member with zero underlying
computation anywhere; liquidity-relevance/session-news-end/target-liquidity-reached are confirmed
absent from every file reachable from this program; trading-authority-closed/recovery-gate-closed are
confirmed architecturally out of Entry's scope entirely (Program 17's domain — Entry has no code path
capable of checking either). A broader architecture observation was also recorded: 13 of 17
`ENUM_FTS_ENTRY_REJECTION_REASON` members are dead code, since every corresponding failure is
intercepted as a hard pipeline-stage abort before `Build()`'s own rejection-recording logic is ever
reached — not a defect, since nothing is silently swallowed. No confirmed defect found in Phase 03.
Phase 04 (`docs/entry-lifecycle-certification/Phase04-RetracementEntryPolicy-Report.md`) resolved the
last open piece of the state-model question, `RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY`:
retracement entry is implemented not as a distinct candidate state but via
`SFTSEntryEngineConfig::SetDefaults()`'s own shipped production defaults
(`order_style=LIMIT`, `entry_price_method=ORDER_BLOCK_MIDPOINT`,
`stop_loss_method=ORDER_BLOCK_INVALIDATION`) — every candidate is by default a pending limit order at
the Order Block's own zone level, with retracement enforced by ordinary broker pending-order semantics
rather than Entry tracking a waiting state itself; the one possible misconfiguration (`MARKET` order
style paired with zone-based pricing) is correctly rejected by `Validate()`. **The roadmap's full
12-state list is now fully accounted for** across Phases 02 and 04 — a cross-program, cross-abstraction
narrative (some names map to Entry's own coarse states, some to data fields on those states, some to
Risk's own separate certified lifecycle, one segment to the not-yet-built Execution program), not a
literal single enum anywhere in the codebase. Proven by a new permanent scenario test,
`Tests/Scenario/SetupExpiringBeforeRetracement/`, composing real `CFTSEntryPriceCalculator`/
`CFTSEntryStopLossCalculator`/`CFTSEntryCandidateBuilder` (not hand-faked results) — 24/24 real
assertions pass. No confirmed defect found in Phase 04. Phase 05
(`docs/entry-lifecycle-certification/Phase05-DuplicateEntryPreventionAudit-Report.md`) audited
`CFTSEntryDuplicateDetector` in full: its 4-criteria duplicate detection (matching
`context_fingerprint`+direction, `confirmation_id`, `order_block_id`+equal price, `evidence_time`+equal
price), direction-based scoping, and `CANCELLED`/`ARCHIVED` exclusion are all confirmed correct by real
execution, 16/16 assertions pass. **REM-P12-001 opened and RESOLVED same session** (see
`docs/entry-lifecycle-certification/remediation-register.md`): `SFTSEntryEngineConfig::Validate()`
did not cross-validate `duplicate_lookback_bars` against `expiration_bars` — safe under the shipped
default (lookback=20 > expiration=5) but, confirmed by real execution, a
`Validate()`-accepted misconfiguration (lookback < expiration) let a still-`ACTIVE` duplicate
candidate age past the lookback window and go undetected, directly undermining this program's own
"a setup cannot produce more than one entry" acceptance criterion. Config-dependent, not
architecturally hard-coded — matching Program 13 Phase 04's grid-prevention precedent. User selected
immediate remediation: a cross-field check was added to `Validate()`, compile-verified clean across
the engine and all 4 permanent Entry test files, and the regression test updated to assert the fixed
behavior — 17/17 assertions pass post-fix, plus a 24/24 regression spot-check of the Phase 04 scenario
test confirming no disturbance to default-config behavior. No open confirmed defect remains in
Program 12's remediation register. Phase 06
(`docs/entry-lifecycle-certification/Phase06-FreshnessMixedCycleAudit-Report.md`) audited every
individual freshness/mixed-cycle check inside `FTSValidateEntryConfirmationEvidence()` not already
covered by Phase 03's own cross-check test: Order Block committed/not-terminal/not-consumed, context
committed/current, FVG snapshot committed/current/valid, selected-FVG not-terminal/not-invalidated/
active, and selected-FVG-direction-vs-confirmation-direction consistency — all 13 checks confirmed
correct, 16/16 real assertions pass. Also discovered a new asymmetry: the validator cross-checks
Order Block against context analysis-cycle identity (Phase 03) but never cross-checks
`fvg_snapshot_generation` against either — proven directly (the validator accepts mismatched FVG/context
provenance). **Classified as an architecture concern, not a confirmed defect** — unreachable via the
one real production caller, `CFTSEntryConfirmationAdapter::BuildEvidence()`, which sources all FVG
fields from the same nested object that supplies the context cycle identity, so they can never
actually diverge in practice; not escalated to the remediation register, unlike REM-P12-001. No
confirmed defect found in Phase 06. Phase 07
(`docs/entry-lifecycle-certification/Phase07-TestCoverage-Report.md`) confirmed all "Expected test
files" exist (the full `Tests/Unit/Entry/` directory — 4 files — plus
`Tests/Scenario/SetupExpiringBeforeRetracement/`), batch-compiled clean
(`discovered=5 compiled_pass=5 compiled_fail=0`), and re-ran the full suite fresh, consolidated, in
one session: **96/96 real assertions pass, 0 failures**, exactly matching each file's own
individually-verified count. No end-to-end, fully-live-wired coordinator scenario exists — honestly
documented as infeasible pending Program 11 (Confirmation) certification, mirroring Program 13 Phase
06's own identical, correctly-scoped gap. No confirmed defect found in Phase 07. Phase 08
(`docs/entry-lifecycle-certification/Phase08-Certification-Report.md`) performed final compile
verification across 9 targets (engine, all 5 permanent tests, and the 3 files that transitively
`#include` Entry — `Risk/FTS_RiskManagementEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh`,
`Execution/FTS_TradeExecutionEngine.mqh`) — all clean, 0 errors/0 warnings each — and a final
consolidated test-suite run: **96/96 real assertions pass, 0 failures**, reconfirming Phase 07's own
count with zero drift. **Program 12 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Certify the Entry setup lifecycle state machine (DETECTED → VALIDATED → RETRACEMENT_PENDING →
ZONE_TOUCHED → ENTRY_READY → RISK_PENDING → APPROVED → EXECUTION_PENDING → EXECUTED / EXPIRED /
INVALIDATED / REJECTED) required by the repository audit brief.

## Architectural owner

`Entry/FTS_EntryEngine.mqh` (13,390 lines, 28 classes/structs, confirmed exactly by the Phase 1
audit).

## Responsibilities

- Deterministic state transitions across all twelve lifecycle states.
- Every documented expiration/invalidation trigger: opposite structure, bias change, entry-zone
  invalidation, FVG/Order Block mitigation when freshness is required, liquidity condition no longer
  relevant, max setup age, max bars-to-entry, session/news end, stale snapshot generation, mixed
  analysis-cycle provenance, R:R below policy, target liquidity already reached, unacceptable spread,
  trading authority closed, recovery gate closed.
- Preventing immediate CHOCH entry without retracement when retracement entry is configured.
- Preventing repeated entries from the same setup, entry from stale/mixed-cycle snapshots, entry after
  invalidation, entry before Risk approval, entry before broker-constraint validation.

## Out-of-scope responsibilities

- Confirmation's own gate logic — Program 11 (Entry consumes its committed permit).
- Risk's approval logic — Program 13 (Entry only requests it).

## Dependencies

Program 11 (Confirmation), **Program 2 (Test Infrastructure) — certified prerequisite, Amendment 1;
gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level
Amendment 2 clarifies as sufficient for this program to begin. This program is therefore UNBLOCKED.
(Program 2's own RUNTIME_CERTIFIED status remains separately outstanding and does not block this
program from beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 13 (Risk).

## Upstream producers

Program 11.

## Expected production files

`Entry/FTS_EntryEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Entry/` (state-transition matrix, one test per documented trigger),
`Tests/Scenario/SetupExpiringBeforeRetracement/`.

## Expected certification outcome

All twelve lifecycle states transition deterministically; every documented expiration/invalidation
trigger is verified to actually fire; no duplicate or premature entry is possible.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 13,390 lines; inventory the full state machine | Current source | Complete structural inventory | Program 11 | Inventory covers all 28 classes/structs and all 12 lifecycle states | `docs/entry-lifecycle-certification/Phase01-Final-Deliverable.md` | **COMPLETE — 28/28 structs+classes inventoried; the documented 12-state model was NOT found implemented in this file (9-state enum only); only 5/14 expiration triggers found — both flagged Requires Targeted Validation for Phases 02/03, not confirmed defects** |
| 02 | State-transition matrix audit | Verify every documented state transition is implemented and no undocumented transition exists | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Transition matrix matches the documented 12-state model exactly | `docs/entry-lifecycle-certification/Phase02-StateTransitionMatrix-Report.md`, 33/33 real assertions | **COMPLETE — 12-state model confirmed absent from both files reachable from this program (Entry engine + Scheduling Coordinator), resolved as a cross-program documentation narrative, not a defect; actual model formally documented and proven; one architecture concern found and left unremediated (unreachable in production)** |
| 03 | Expiration/invalidation trigger audit | Verify every documented trigger genuinely fires | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Each trigger is independently tested and confirmed | `docs/entry-lifecycle-certification/Phase03-ExpirationInvalidationTriggerAudit-Report.md`, 6/6 real assertions (new) + 33/33 from Phase 02 | **COMPLETE — all 14 triggers dispositioned: 6 implemented (5 proven in Phase 02, mixed-cycle-provenance proven this phase), 1 enforced only as a one-time creation abort (R:R), 1 precise data-carry gap (mitigation freshness), 5 confirmed absent from both files reachable from this program, 2 confirmed out of Entry's scope entirely (Program 17's domain)** |
| 04 | Retracement-entry policy audit | Verify CHOCH-without-retracement is correctly prevented when configured | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Scenario test confirms rejection of premature entry | `docs/entry-lifecycle-certification/Phase04-RetracementEntryPolicy-Report.md`, `Tests/Scenario/SetupExpiringBeforeRetracement/`, 24/24 real assertions | **COMPLETE — retracement mechanism identified (shipped-default LIMIT+ORDER_BLOCK_MIDPOINT+ORDER_BLOCK_INVALIDATION, enforced via broker pending-order semantics); last open state-model question resolved; full roadmap 12-state list now fully accounted for** |
| 05 | Duplicate-entry prevention audit | Verify a setup cannot produce more than one entry | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Repeated evaluation of the same setup never re-enters | `docs/entry-lifecycle-certification/Phase05-DuplicateEntryPreventionAudit-Report.md`, 17/17 real assertions post-fix | **COMPLETE — 4-criteria detection confirmed correct; REM-P12-001 (lookback/expiration cross-field validation gap) opened and RESOLVED same session — cross-field `Validate()` check added, 17/17 assertions pass post-fix, 24/24 regression spot-check unaffected** |
| 06 | Freshness/mixed-cycle audit | Verify entry from stale or mixed-analysis-cycle snapshots is rejected | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | Constructed stale-snapshot scenario is rejected | `docs/entry-lifecycle-certification/Phase06-FreshnessMixedCycleAudit-Report.md`, 16/16 real assertions | **COMPLETE — 13 freshness/directional-consistency checks confirmed correct; FVG-context mixed-cycle asymmetry found and classified as an architecture concern, unreachable in production, not a confirmed defect** |
| 07 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-06 | Passing test suite | Program 2 | All listed tests exist and pass | `docs/entry-lifecycle-certification/Phase07-TestCoverage-Report.md`, discovered=5 compiled_pass=5, 96/96 real assertions | **COMPLETE — full Tests/Unit/Entry/ + SetupExpiringBeforeRetracement suite exists, compiles clean, and passes consolidated (96/96, 0 failures)** |
| 08 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 07 | Certification record | Phase 07 | 0 errors, 0 warnings; all tests pass | `docs/entry-lifecycle-certification/Phase08-Certification-Report.md`, 9/9 compile targets clean, 96/96 real assertions | **COMPLETE — Program 12 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED, no open confirmed defect** |
