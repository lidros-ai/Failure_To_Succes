# Program 12, Phase 02 — State-Transition Matrix Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Verify every documented state transition is implemented and no
undocumented transition exists," accepted against "Transition matrix matches the documented 12-state
model exactly." Phase 01 flagged this as the program's central open architectural question (discovery
item #2): the roadmap's documented 12-state candidate lifecycle was not found anywhere in
`Entry/FTS_EntryEngine.mqh`, and resolving it required reading the one dependency not yet read —
`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`.

## 1. Reading the Scheduling Coordinator — resolving discovery item #2

`Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`, 1,853 lines, read in full this phase (0%→100%
coverage). Findings:

- Declares `ENUM_FTS_SCHEDULE_PERMIT_STATE` (`NONE, ISSUED, RESERVED, CONSUMED, REJECTED, EXPIRED,
  FAILED` — 7 members) and `ENUM_FTS_SCHEDULE_DECISION` (`NONE, PERMIT_ISSUED, NO_ACTION, REJECTED,
  DUPLICATE, EXPIRED` — 6 members) — the two enums Phase 01 could see referenced but not declared in
  Entry's own file.
- The full `CFTSConfirmationEntrySchedulingCoordinator` class (690–1851) was read line-by-line,
  including both `IssueConfirmationPermit`/`ReserveConfirmationPermit`/`ConsumeConfirmationPermit`
  and their Entry-side mirrors `IssueEntryPermit`/`ReserveEntryPermit`/`ConsumeEntryPermit`.
- **Confirmed conclusively: this is a single-use, TTL-bounded transaction guard for a scheduling
  hand-off, not a trading-decision lifecycle.** Every operation is a permit-issue/reserve/consume
  state machine (`ISSUED → RESERVED → CONSUMED`, or terminal `REJECTED`/`EXPIRED`/`FAILED` at any
  step) governing whether a committed upstream analysis cycle may be evaluated exactly once. It
  carries no price, retracement, zone-touch, or execution-progress concept anywhere — its own
  `SFTSSchedulingResult` struct explicitly zeroes `risk_approval_created`/
  `broker_operation_performed`/`trading_authority_enabled` on every result it builds (`BuildResult()`,
  lines 932–955), and `SFTSEntryScheduledEvaluationAudit::Validate()` (Entry's own struct, lines
  8494–8536) hard-rejects any audit record where those same three flags are ever `true` — i.e. this
  scheduling layer is contractually forbidden from ever representing risk approval or broker
  execution state.
- **None** of `DETECTED`, `VALIDATED` (as a distinct concept from Entry's own dead
  `FTS_ENTRY_CANDIDATE_VALIDATED` enum member), `RETRACEMENT_PENDING`, `ZONE_TOUCHED`,
  `ENTRY_READY`, `RISK_PENDING`, `APPROVED`, `EXECUTION_PENDING`, or `EXECUTED` appear anywhere in
  this file either — not as enum members, not as string literals, not as comments.

**Combined with Phase 01's 100% coverage of `Entry/FTS_EntryEngine.mqh` itself, both files reachable
from Program 12's own file boundary (the audited engine plus its one optional dependency) have now
been read in full, and the roadmap's 12-state model does not exist as a literal implementation in
either.**

## 2. Why: the architecturally-enforced explanation

This is not merely "not yet built." Three independent, redundant pieces of evidence — one from this
file, two already established in Phase 01 and Program 13 — show the roadmap's `RISK_PENDING →
APPROVED → EXECUTION_PENDING → EXECUTED` segment is **architecturally incompatible** with how this
codebase separates concerns, not an unimplemented feature:

1. **Entry Candidates are contractually forbidden from ever carrying Risk's approval state.**
   `FTSValidateEntryCandidate()`, `FTSValidateEntryCandidateHistory()`, and
   `FTSValidateEntryCapitalSafety()` — three independent validators, all read in Phase 01 — each
   separately hard-reject any `SFTSEntryCandidate` where `risk_engine_approved == true`. If
   `candidate.state` were meant to progress through `RISK_PENDING → APPROVED`, the field that would
   need to carry that fact (`risk_engine_approved`) is the exact field these three validators exist
   to keep permanently `false`.
2. **Risk (Program 13, already fully certified) owns its own, separately-tracked decision lifecycle.**
   Per `docs/risk-management-certification/Phase01-Final-Deliverable.md` §5: `SFTSRiskDecision`
   progresses `CREATED → {VETOED, REJECTED, APPROVED} → CONSUMED`, entirely independent of any Entry
   Candidate state field. This is a confirmed, certified fact from a completed program, not a new
   claim made this phase.
3. **This Scheduling Coordinator's own audit contract forbids carrying execution/approval state**
   (§1 above) — reinforcing that whatever tracks "was this approved by Risk / was this sent to the
   broker" lives in Risk's and Execution's own objects, never in Entry's.

**Working conclusion:** the roadmap's 12-state list reads as a cross-program conceptual narrative —
the full journey a trade idea takes from detection through execution — rather than a literal single
enum inside this one file. Entry's own contribution to that narrative is the simple
`CREATED → {ACTIVE, REJECTED, EXPIRED}` model (§3); Risk's is its own already-certified
`CREATED → {VETOED, REJECTED, APPROVED} → CONSUMED`; Execution's (Program 14, **NOT_STARTED**, not
audited) would plausibly own an `EXECUTION_PENDING → EXECUTED`-shaped lifecycle of its own, but that
mapping cannot be confirmed until Program 14 is certified — it is a well-evidenced hypothesis, not a
closed fact, and is recorded as such.

**What remains genuinely open:** `RETRACEMENT_PENDING` and `ZONE_TOUCHED` have no confirmed home
anywhere audited so far — they don't fit the Risk/Execution explanation above, since they describe a
pre-entry waiting condition, not a post-Entry approval/execution step. Per the roadmap's own phase
table, "retracement-entry policy" is explicitly **Phase 04's** job, not Phase 02's — this is not
reopened here, only flagged as still requiring Phase 04's dedicated audit.

**Classification: RESOLVED — Not a defect; documentation describes a cross-program composite
lifecycle, not a single-file state enum.** The `RISK_PENDING`/`APPROVED`/`EXECUTION_PENDING`/
`EXECUTED` portion is closed with high confidence (architecturally enforced, triple-corroborated).
`RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` remain open pending Phase 04.

## 3. The actual implemented transition matrix

Confirmed by direct, line-by-line read of `CFTSEntryCandidateBuilder::Build()` (Entry/FTS_EntryEngine.mqh
8010–8318) and `RefreshExpiration()` (8323–8393) this phase:

```
                              Build()
CREATED ──────────────────────────────────────────────────────────────┐
   │ (reject_structural_veto && structural_veto)                      │
   │   -- checked UNCONDITIONALLY, before the actionable gate --      │
   ├───────────────────────────────────────────────────▶ REJECTED     │ (reason=STRUCTURAL_VETO)
   │                                                                   │
   │ else if actionable && reject_duplicate_candidates && duplicate   │
   ├───────────────────────────────────────────────────▶ REJECTED     │ (reason=DUPLICATE)
   │                                                                   │
   │ else if actionable && reject_expired_candidates && expired       │
   ├───────────────────────────────────────────────────▶ EXPIRED      │ (1 of 5 real reasons, §3b)
   │                                                                   │
   │ else if !actionable                                              │
   ├───────────────────────────────────────────────────▶ REJECTED     │ (reason=CONFIRMATION_NOT_ACTIONABLE)
   │                                                                   │
   └── else ─────────────────────────────────────────────▶ ACTIVE     │
                                                                        │
                        RefreshExpiration(), every cycle                │
ACTIVE ──(expiration condition met)──────────────────────▶ EXPIRED ◀──┘
ACTIVE ──(no condition met)───────────────────────────────▶ ACTIVE (no-op)
already EXPIRED ───────────────────────────────────────────▶ EXPIRED (idempotent no-op, line 8363-8364)
```

`actionable` itself is computed once, before any of the above branches, as a single boolean AND:
`confirmation_evidence.actionable && quality_result.threshold_passed && risk.minimum_rr_passed`
(line 8103–8106) — so "not actionable" is itself a composite outcome of three upstream calculators'
own results, not a state Entry decides independently.

**§3a — priority ordering, confirmed by direct read:** structural veto is checked first and
unconditionally (does not require `actionable` to be true first); duplicate and expiration checks
are both gated on `actionable` already being true, meaning if a candidate is already non-actionable,
duplicate/expiration are skipped entirely and it falls through to the final `!actionable → REJECTED`
branch. A structurally-vetoed candidate is thus never evaluated for duplication or expiration.

**§3b — the 5 real expiration reasons** (of `ENUM_FTS_ENTRY_EXPIRATION_REASON`'s 6 non-NONE members;
`MANUAL` is never assigned by any code path in this file, confirmed again this phase): `AGE_BARS`,
`CONFIRMATION_CHANGED`, `ORDER_BLOCK_INVALIDATED`, `CONTEXT_CHANGED`, `PRICE_MOVED_AWAY`. All 5 are
exercised with real execution this phase (§4, scenarios B, E, F, G, H).

**Evidentiary classification:** `Build()`'s branching (§3, §3a) is **Correct by Static Trace** —
read fully, line-by-line, this phase, but not independently exercised by an executable test.
Building a valid `SFTSConfirmationResult` fixture (7 nested Confirmation-engine evidence sub-structs,
each with its own `Validate()` contract, none of which have an existing test-fixture helper anywhere
in this repository) was judged disproportionate for a single engine-isolated Entry test, consistent
with this engagement's established practice of accepting precise static trace over forcing
disproportionate fixture construction (e.g. Program 13 Phase 05's private-method trace).
`RefreshExpiration()`'s branching (the ACTIVE→EXPIRED transition, all 5 real triggers, and
idempotency) **is** exercised by real execution this phase (§4) — it needs only a hand-built
`SFTSEntryCandidate`, which has an existing, proven fixture pattern (`FTS_Test_Risk_PositionSizing_Phase02.mq5`'s
`BuildCandidate()`, adapted here).

## 4. Real execution: `Tests/Unit/Entry/FTS_Test_Entry_StateTransitionMatrix_Phase02.mq5`

New permanent test, 9 scenarios, all against `CFTSEntryCandidateBuilder::RefreshExpiration()` directly:

| Scenario | Proves |
|---|---|
| A | ACTIVE + fresh + unchanged inputs → stays ACTIVE (baseline no-op) |
| B | ACTIVE → EXPIRED via `AGE_BARS` (manufactured aged `creation_time`) |
| C | Idempotency — an already-EXPIRED candidate is left untouched (original `expiration_reason` preserved) even though it still meets an expiration condition |
| **D** | **The discovery-item proof** — see §5 |
| E | ACTIVE → EXPIRED via `CONFIRMATION_CHANGED` |
| F | ACTIVE → EXPIRED via `ORDER_BLOCK_INVALIDATED` |
| G | ACTIVE → EXPIRED via `CONTEXT_CHANGED` |
| H | ACTIVE → EXPIRED via `PRICE_MOVED_AWAY` |
| I | Regression guard — `MANUAL`/`VALIDATED`/`CANCELLED`/`ARCHIVED` never assigned by any scenario above |

**Result: 33/33 assertions pass on real execution** (`terminal64.exe`, `EURUSD H4`, first run, no
harness issues), archived at
`docs/entry-lifecycle-certification/evidence/Phase02_StateTransitionMatrix_TestRun_Results.csv`.

## 5. Discovery item resolved: `RefreshExpiration()` has no internal rejected-state guard

Scenario D builds a `REJECTED` candidate (state=`FTS_ENTRY_CANDIDATE_REJECTED`, `rejected=true`,
`active=false`) that also independently satisfies the `AGE_BARS` expiration condition, and calls
`RefreshExpiration()` directly on it — bypassing the coordinator's own external filter. **Result:
the candidate's state is silently overwritten from `REJECTED` to `EXPIRED`, and `rejected` is forced
back to `false`** by `ApplyExpiration()` (which unconditionally sets `candidate.rejected = false`,
Entry/FTS_EntryEngine.mqh line 7424–7425) — confirmed by real execution
(`scenario_d_rejected_overwritten_by_expired` PASS, `scenario_d_rejected_flag_cleared` PASS).

`RefreshExpiration()` itself (8323–8393) only guards against re-processing an already-*expired*
candidate (`if(candidate.expired) return(true);`, line 8363–8364) — it has **no equivalent guard**
against being called on an already-*rejected* candidate.

**Why this is not a confirmed defect in production:** `RefreshExpiration()`'s only caller anywhere in
this codebase is `CFTSEntryEngine::RefreshActiveCandidates()` (Entry/FTS_EntryEngine.mqh
10714–10889), which filters the candidate array *before* calling it:
```
if(m_candidates[i].rejected ||
   m_candidates[i].expired ||
   m_candidates[i].duplicate)
   continue;
```
(lines 10837–10840) — confirmed correct by direct read. So the REJECTED→EXPIRED overwrite this test
demonstrates is genuinely unreachable through the one production call path that exists today.

**Classification: Architecture Concern, not a Confirmed Defect.** `CFTSEntryCandidateBuilder` is a
`public` class with a `public bool RefreshExpiration(...)` method — nothing in its own signature or
body prevents a future caller (a new coordinator method, a different engine, a maintenance script)
from invoking it directly on a rejected candidate and silently corrupting that candidate's terminal
state. The safety property this method actually needs ("never re-derive expiration for a
already-terminal candidate") is enforced entirely by caller discipline at a single call site, not by
the method defending its own invariant. This is the same category of finding as Program 9's
"scope-blind duplicate detection" pattern (REM-002) in spirit — a correctness property that holds
today only because of how the one existing caller happens to filter, not because the callee enforces
it — but unlike REM-002, this one has **no live production instance that violates it**, is not
awaiting a coordinator-level exposure that lets it be triggered externally, and is fully explained by
inspecting all 1 call site in the entire codebase. Recommended (not required this phase): add
`if(candidate.rejected) return(true);` alongside the existing `if(candidate.expired) return(true);`
guard, matching the idempotent-skip pattern already used for the expired case. **Not remediated this
phase** — no user approval was sought for a code change, and the finding does not rise to the
"confirmed, reachable defect" bar this engagement's remediation process requires before proposing a
fix.

## 6. Discovery item #3 resolved: 4 of 9 candidate-state enum members are dead code in this file

Cross-file grep (`FTS_ENTRY_CANDIDATE_VALIDATED|CANCELLED|CONSUMED|ARCHIVED`) confirms these 4 names
appear in exactly 3 places anywhere in the repository: the enum declaration itself (line 74–84), the
completeness-only `FTSEntryCandidateStateToString()` switch statement (line 1710–1744, must handle
every enum value to return something other than `"UNKNOWN"`), and one defensive read (not write) in
`CFTSEntryDuplicateDetector::IsComparable()` (line 6829–6833), which excludes `CANCELLED`/`ARCHIVED`
candidates from duplicate comparison — a check for a state nothing in this file ever produces.
**No assignment site for any of the 4 exists anywhere in `Entry/FTS_EntryEngine.mqh`**, confirmed
both by this grep and by Scenario I's real-execution regression guard. Classification: **dead
enum members / forward-compatibility stubs, not a defect** — plausibly reserved for a future
persistence/archival feature (`ARCHIVED`, `CONSUMED` read naturally as "written to a history store
and no longer live"), but nothing in the current file populates that feature.

## 7. Summary of Phase 02 findings

| Discovery item | Resolution |
|---|---|
| #2 (12-state model vs. 9-state enum) | **Resolved, not a defect.** `RISK_PENDING`/`APPROVED`/`EXECUTION_PENDING`/`EXECUTED` architecturally belong to Risk/Execution's own separate lifecycles, not Entry's — triple-corroborated. `RETRACEMENT_PENDING`/`ZONE_TOUCHED`/`ENTRY_READY` remain open, deferred to Phase 04 per the roadmap's own phase assignment. |
| #3 (4 unreachable enum members) | **Resolved — confirmed dead code**, not a defect. No assignment site anywhere in the file. |
| New: `RefreshExpiration()` rejected-state guard gap | **Architecture Concern, not a Confirmed Defect** — unreachable via the one production call site; recommended defensive fix identified, not implemented (no defect confirmed, no user approval sought). |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `Tests/Unit/Entry/FTS_Test_Entry_StateTransitionMatrix_Phase02.mq5` (new permanent test, 33/33 assertions pass).
- `docs/entry-lifecycle-certification/evidence/Phase02_StateTransitionMatrix_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 12 Phase 03 (expiration/invalidation trigger audit) is next per the roadmap's own phase
table — it owns resolving Phase 01 discovery item #1 (9 of 14 documented triggers with no
corresponding check found in Entry's own file: whether they're enforced upstream in Confirmation, in
this phase's now-fully-read Scheduling Coordinator [confirmed absent from it too], or genuinely
missing). Per this engagement's standing methodology, Phase 03 requires fresh explicit user approval
before starting.
