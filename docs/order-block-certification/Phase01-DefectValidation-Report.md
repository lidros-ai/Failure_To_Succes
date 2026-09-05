# Program 9 — Phase 01 Defect Validation Pass

**Status: COMPLETE**
**Date: 2026-07-23**
**Scope: bounded verification only. No production code was modified or remediated. No
configuration defaults were changed. Phase 03 has not begun.**

## Purpose

Phase 01 (full engine read and inventory) reported one confirmed defect but did not perform a
dedicated reachability/runtime validation pass before Phase 02 began. This report supplies that
missing pass: a complete static call/state-flow trace, a full configuration matrix across the
authoritative confirmation-mode enum, a real executable reproduction at the nearest public
boundary, an upstream-invariant analysis, a final classification, a severity assessment, and a
corrected wording of the Phase 02 claim.

## Reported finding under validation

> `QueuePendingOrderBlockEvent()` and `CommitPendingOrderBlockEvents()` appear to require
> liquidity-confirmed provenance unconditionally, even when the configured confirmation policy
> permits a block to be accepted without liquidity confirmation (`STRUCTURE_ONLY`,
> `STRUCTURE_OR_LIQUIDITY`). The default `STRUCTURE_AND_LIQUIDITY` configuration may mask the
> issue.

---

## 1. Defect call graph

All line numbers refer to `OrderBlock/FTS_OrderBlockEngine.mqh` as it exists at the start of this
validation pass (unchanged throughout).

```
CFTSOrderBlockConfirmationEngine::Confirm()                    [PUBLIC, line 9535]
  -> BuildDecision()                                           [PRIVATE, line 8788]
       -> ResolveRequirements(mode)                            [PRIVATE, line 8718]
       -> HasValidStructureConfirmation(candidate)              [PRIVATE, line 8294]
       -> FindBestLiquidityEvent() / FindCommittedLiquidityEvent()
       -> EvaluateConfirmationPolicy(structure_avail, liq_avail) [PRIVATE, line 8757]
            STRUCTURE_ONLY          -> return(structure_avail)
            LIQUIDITY_ONLY          -> return(liq_avail)
            STRUCTURE_AND_LIQUIDITY -> return(structure_avail && liq_avail)
            STRUCTURE_OR_LIQUIDITY  -> return(structure_avail || liq_avail)
       -> decision.accepted = EvaluateConfirmationPolicy(...)
       -> decision.liquidity_accepted = decision.liquidity_available   (mode-INDEPENDENT)
  -> ConfirmCandidate()                                         [PRIVATE, line 9113]
       -> confirmed_block.structure_confirmed = decision.structure_accepted   (line 9141)
       -> confirmed_block.liquidity_confirmed = decision.liquidity_accepted  (line 9144)
       -> BuildConfirmationEvent()  [PRIVATE, 8960] -- no liquidity_confirmed check
       -> BuildActivationEvent()    [PRIVATE, 9040] -- no liquidity_confirmed check
       -> FTSValidateOrderBlock()   [FREE FN, 3030] -- no liquidity_confirmed requirement
                                        (line 3198: validates liquidity_reference ONLY IF
                                         liquidity_confirmed==true; imposes no requirement that
                                         it must be true)

CFTSOrderBlockEngine::Refresh()                                 [PUBLIC, line 18584]
  -> m_confirmation_engine.Confirm(...) -> confirmation_result (candidates accepted per above)
  -> CommitBlocks(final_scoring_result)                          [PRIVATE, line 17238]
       -- persists every scored/confirmed block into m_persistent_blocks.
       -- NO liquidity_confirmed check anywhere in this function.
  -> CommitEvents(confirmation_result.events, ...)               [PRIVATE, line 17368]
       -> FindPersistentBlockById() -> source_block (the block just committed above)
       -> QueuePendingOrderBlockEvent(source_block, event, ...)   [PRIVATE, line 16095]
            line 16236: if(!block.liquidity_confirmed) { return(false); }   <-- UNCONDITIONAL
            (no branch on m_config.confirmation_mode anywhere in this function)
       -- CommitEvents() returns false on ANY single QueuePendingOrderBlockEvent() failure,
          aborting the WHOLE event batch (confirmation events AND, in a second call, lifecycle
          events) for the cycle.
  -> on CommitEvents() == false:
       RecordFailure("Refresh.CommitConfirmationEvents", ...)    [PRIVATE, line 16013]
         -> m_state = FTS_ORDER_BLOCK_ENGINE_FAILED                (line 16029)
         -> Refresh() returns false

FTS_SystemIntegrationEngine.mqh (external orchestrator, the actual production caller)
  -> m_order_blocks.Refresh(local_error)                          [line 7351]
       if false: m_order_blocks.RejectPendingOrderBlockEvents(cycle_id); return Fail(...)
                                                                    <-- cycle aborts HERE
  -> m_order_blocks.CommitPendingOrderBlockEvents(...)             [line 7368, PUBLIC, defn 20321]
       Stage 3 (line 20517-20519): independently requires
         committed.source_liquidity_event_id != 0 &&
         StringLen(committed.source_liquidity_event_fingerprint) > 0
       -- only reachable if Refresh() SUCCEEDED and something already placed a liquidity-less
          event into m_pending_order_block_events, which QueuePendingOrderBlockEvent() itself
          prevents. Under the current codebase, this second gate is a DUPLICATE, dead-for-this-
          scenario safeguard, not an independently reachable second failure point.
```

## 2. Reachability analysis

- **Structure availability is the common case, not the exception.** `HasValidStructureConfirmation()`
  requires only that the candidate carry a `structure_confirmed==true` flag and a valid
  `structure_reference` whose `break_direction` matches the candidate's own direction. Every
  candidate produced by `CFTSOrderBlockCandidateDetector::Detect()` is built directly from a real
  structural break event (confirmed in Phase 01's inventory and re-proven quantitatively in Phase
  02: all 14 real candidates on the fixed EURUSD H4 dataset carry `structure_reference.valid==true`
  and `confirmed==true`). Structure availability is therefore true for essentially every detected
  candidate, by construction — not a rare or contrived condition.
- **Liquidity availability is not guaranteed to correlate with every structural candidate.**
  `FindBestLiquidityEvent()` requires a directionally-compatible, time-correlated Liquidity sweep to
  exist and be found; Program 6 (Liquidity)'s own architecture does not guarantee a sweep occurs
  near every genuine Order Block. It is an ordinary, expected real-market occurrence for a
  structurally-valid candidate to have no matching liquidity evidence.
- **No upstream invariant blocks a `liquidity_confirmed==false` confirmed block from being built,
  validated, committed, or event-published — until the queue stage.** `ConfirmCandidate()`,
  `BuildConfirmationEvent()`, `BuildActivationEvent()`, `FTSValidateOrderBlock()`, and
  `CommitBlocks()` all execute successfully regardless of `liquidity_confirmed`. The FIRST and ONLY
  point in the entire pipeline that rejects such a block is `QueuePendingOrderBlockEvent()`'s
  unconditional check at line 16236.
- **Configuration validation does not prevent this.** `SFTSOrderBlockEngineConfig::Validate()`
  (lines 1687-1727) only checks that `confirmation_mode` is internally consistent with the
  `require_structure_confirmation` / `require_liquidity_confirmation` booleans; it never rejects
  `STRUCTURE_ONLY` or `STRUCTURE_OR_LIQUIDITY` as configurations, and both pass `Validate()` cleanly
  with default boolean values (both `true` by default; only `confirmation_mode` needs to change).
- **Conclusion: the path is reachable through ordinary, valid configuration and ordinary,
  unremarkable real market data — not merely a theoretical edge case.**

## 3. Configuration matrix

All four values of `ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE` (lines 113-118) are covered.
"Confirmation" = `decision.accepted` in `BuildDecision()`. "Queue result" / "Commit result" describe
`QueuePendingOrderBlockEvent()` (called from `CommitEvents()`, called from `Refresh()`) — the only
gate that actually executes in the current codebase, since `CommitPendingOrderBlockEvents()`'s own
Stage-3 gate is unreached whenever `QueuePendingOrderBlockEvent()` already failed. "Refresh result"
is `CFTSOrderBlockEngine::Refresh()`'s return value and resulting `m_state`.

| Mode | Structure avail. | Liquidity avail. | Confirmation (`decision.accepted`) | `liquidity_confirmed` on confirmed block | Queue result (`QueuePendingOrderBlockEvent`) | Commit result (`CommitEvents`) | Refresh result |
|---|---|---|---|---|---|---|---|
| STRUCTURE_ONLY | true | false | **Accepted** | **false** | **Fails** (line 16236) | Fails, whole batch aborted | Fails; `RecordFailure` -> `m_state=FAILED` |
| STRUCTURE_ONLY | true | true | Accepted | true | Succeeds | Succeeds | Succeeds |
| STRUCTURE_ONLY | false | (any) | Rejected (never confirmed) | n/a | n/a (never queued) | n/a | Succeeds (no event to queue) |
| LIQUIDITY_ONLY | (any) | false | Rejected (never confirmed) | n/a | n/a | n/a | Succeeds |
| LIQUIDITY_ONLY | (any) | true | Accepted | **true** (accepted only when liquidity_available) | Succeeds | Succeeds | Succeeds |
| STRUCTURE_AND_LIQUIDITY | true | true | Accepted | true | Succeeds | Succeeds | Succeeds |
| STRUCTURE_AND_LIQUIDITY | true | false | **Rejected** (policy requires both) | n/a — never confirmed | n/a (never queued) | n/a | Succeeds |
| STRUCTURE_AND_LIQUIDITY | false | true | Rejected | n/a | n/a | n/a | Succeeds |
| STRUCTURE_OR_LIQUIDITY | true | false | **Accepted** | **false** | **Fails** (line 16236) | Fails, whole batch aborted | Fails; `RecordFailure` -> `m_state=FAILED` |
| STRUCTURE_OR_LIQUIDITY | false | true | Accepted | true | Succeeds | Succeeds | Succeeds |
| STRUCTURE_OR_LIQUIDITY | false | false | Rejected | n/a | n/a | n/a | Succeeds |

**Defect-exposing rows (bold): exactly two configurations of the matrix fail — `STRUCTURE_ONLY`
with structure available/liquidity unavailable, and `STRUCTURE_OR_LIQUIDITY` with structure
available/liquidity unavailable.** `LIQUIDITY_ONLY` is never exposed, because acceptance under that
mode requires `liquidity_available==true`, which makes `liquidity_confirmed` true by construction.
`STRUCTURE_AND_LIQUIDITY` (the shipped default) is never exposed, because it requires liquidity for
acceptance in the first place — an unconfirmed-liquidity candidate is simply rejected before ever
reaching `ConfirmCandidate()`.

## 4. Runtime reproduction evidence

**What could not be invoked directly, and why:** `QueuePendingOrderBlockEvent()`, `CommitEvents()`,
`CommitBlocks()`, and `CommitPendingOrderBlockEvents()`'s calling context are all private members of
`CFTSOrderBlockEngine`, reachable only through its public `Refresh()`, which requires the full
6-engine coordinator (`RuntimeContext`, `MarketDataEngine`, `IndicatorEngine`, `TimeframeEngine`,
`MarketStructureEngine`, `LiquidityEngine`). Per the constraint already established and relied upon
in Phase 01 and Phase 02 (and originally documented by Program 5's own dedicated test file), fully
wiring this live coordinator is infeasible in this project's current test environment. Production
visibility was **not** altered to work around this.

**What was invoked instead — the nearest real public boundary:** a new permanent test,
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5),
exercises the real, public `CFTSOrderBlockConfirmationEngine::Confirm()` — the exact same
confirmation logic `Refresh()` calls internally — against real candidates from the same fixed
EURUSD H4 dataset (2023.06.01-2023.09.01) used throughout Program 9, with an intentionally empty
liquidity-events array (no liquidity evidence supplied, simulating the ordinary real case where no
matching sweep exists).

Three cases were run, compiled clean (0 errors, 0 warnings), and executed for real in the MT5
terminal (live market data, no mocks). Full output archived at
`docs/order-block-certification/evidence/Phase01_DefectValidation_ConfirmationEngine_TestRun_Results.csv`.
**All 26/26 assertions passed:**

| Case | Confirmation mode | Result |
|---|---|---|
| `structure_only` | `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY` | All 14 real candidates **accepted** on structure alone; `liquidity_confirmed_count==0`; every confirmed block has `structure_confirmed==true`, `liquidity_confirmed==false`. |
| `structure_or_liquidity` | `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY` | Identical outcome to above. |
| `structure_and_liquidity_control` | `FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY` (shipped default) | All 14 candidates **rejected** (`accepted_candidate_count==0`) — the block state that triggers the queue-stage defect is never produced under the default. |

This is real, executable, production-code proof (not a reimplementation) that the confirmation
stage genuinely produces confirmed, active-bound `SFTSOrderBlock` records with
`liquidity_confirmed==false` under `STRUCTURE_ONLY` and `STRUCTURE_OR_LIQUIDITY`, using real market
data. Combined with the static fact that `QueuePendingOrderBlockEvent()`'s complete body contains
exactly one unconditional check on this field (`if(!block.liquidity_confirmed) return(false);`,
line 16236) with no branch on `confirmation_mode` anywhere in the function, this constitutes
sufficient proof, without needing to execute the private method itself, that every one of these
real confirmed blocks would be deterministically rejected by it.

## 5. Upstream-invariant analysis

Checked and ruled out, in order of the pipeline:

| Candidate invariant | Verdict |
|---|---|
| `SFTSOrderBlockEngineConfig::Validate()` rejects `STRUCTURE_ONLY`/`STRUCTURE_OR_LIQUIDITY` | **No** — both pass with default booleans. |
| `EvaluateConfirmationPolicy()` itself requires liquidity for these modes | **No** — by design, it explicitly does not (that is the entire point of these two modes). |
| `ConfirmCandidate()` refuses to build a block when `liquidity_accepted==false` | **No** — it unconditionally proceeds; only skips building `liquidity_reference`. |
| `FTSValidateOrderBlock()` requires `liquidity_confirmed==true` | **No** (line 3198) — it validates the `liquidity_reference` contents only IF `liquidity_confirmed` happens to be true; it never requires it to be true. |
| `CommitBlocks()` filters out `liquidity_confirmed==false` blocks before persisting | **No** — no such check exists in this function. |
| `LiquidityHistoryRequired()` forces liquidity events to be treated as available under these modes | **No** — it only controls whether a Liquidity-engine *fetch failure* is fatal; it does not manufacture liquidity availability, and an empty (zero-match) fetch is not a failure. |
| `CommitPendingOrderBlockEvents()` Stage 3 acts as an independent second reachable gate | **No** (see call graph) — it is unreached for this failure mode because `QueuePendingOrderBlockEvent()` already fails first, inside `Refresh()`, before `CommitPendingOrderBlockEvents()` is ever called by the real orchestrator (`FTS_SystemIntegrationEngine.mqh` line 7351-7363 aborts the cycle on `Refresh()` failure and never proceeds to line 7368). |

**No invariant anywhere in the pipeline prevents the reachable, defect-triggering state.**

## 6. Classification

## **Confirmed Defect**

The path is reachable through valid, `Validate()`-passing configuration and ordinary real market
data (a structurally-valid candidate with no correlating liquidity sweep), and it fails contrary to
the selected confirmation policy: `STRUCTURE_ONLY` and `STRUCTURE_OR_LIQUIDITY` are documented and
coded to accept such a candidate, yet the engine cannot carry that acceptance through to a
committed, published lifecycle event — `Refresh()` itself fails and the whole engine transitions to
`FTS_ORDER_BLOCK_ENGINE_FAILED`.

## 7. Severity assessment

**Effect, if this configuration were ever selected:**

- **Engine cycle failure — severe and self-perpetuating.** `CommitBlocks()` (which has no
  liquidity gate) persists the confirmed block into `m_persistent_blocks` successfully, but the same
  cycle's `CommitEvents()` then fails on that same block's confirmation event, so `Refresh()`
  returns false and `RecordFailure()` sets `m_state=FTS_ORDER_BLOCK_ENGINE_FAILED`. Because
  candidate detection re-scans the configured history window on every `Refresh()` call (not
  incrementally), the same already-persisted, still-unconfirmed-in-events block is very likely to
  be re-detected, re-confirmed, and re-queued on the *next* cycle too — and fail again, identically.
  This is not a one-off failure; under real market data it would recur every cycle for as long as
  any such candidate remains within the detection window, effectively bricking the Order Block
  engine's ability to make forward progress.
- **Event loss / block-event divergence.** The block itself lands in persistent storage
  (`m_statistics.confirmed_blocks` etc. increment), but its `CONFIRMED`/`ACTIVATED` lifecycle events
  are never queued, committed, or published to the EventBus. Consumers (Program 11 Confirmation,
  Program 21 Visualization) would never observe this block's lifecycle event even though the block
  exists — a genuine block/event divergence.
- **Cascading orchestrator failure.** `FTS_SystemIntegrationEngine.mqh` (line 7351-7363) treats
  `Refresh()` failure as fatal for the whole Order Block portion of that cycle and calls
  `RejectPendingOrderBlockEvents()`, aborting further processing for that cycle.
- **Snapshot divergence.** `RecordFailure()` calls `UpdateSnapshot()` while the engine is in the
  `FAILED` state, so the published snapshot would reflect a failed engine even though a real,
  policy-compliant candidate was correctly evaluated moments earlier.

**Configuration-risk distinction (explicitly requested):**

- **Current default production risk: NONE.** The shipped default (`STRUCTURE_AND_LIQUIDITY`,
  confirmed via `SetDefaults()`, line 1482-1483) never reaches the defect-triggering state — proven
  both by static analysis (§5) and by this pass's own runtime reproduction (§4, `control` case: 0
  candidates accepted without liquidity, so no liquidity-unconfirmed block is ever built).
- **Configuration-expansion risk: SEVERE.** Any future feature, operator setting, or default change
  that selects `STRUCTURE_ONLY` or `STRUCTURE_OR_LIQUIDITY` would deterministically and repeatedly
  break the Order Block engine on ordinary real market data — not a rare corner case, but the
  expected common case for any structurally-valid candidate lacking a coincident liquidity sweep.
- **Future maintainability risk: MODERATE-HIGH.** The defect exists in two independent locations
  embedding the same incorrect assumption (`QueuePendingOrderBlockEvent()` line 16236 and
  `CommitPendingOrderBlockEvents()` Stage 3, line 20517-20519). A future fix that only touches one
  location would appear to work today (since the second is currently unreached) but would
  reintroduce the identical failure the moment `QueuePendingOrderBlockEvent()`'s gate is corrected —
  both locations must be fixed together.

## 8. Recommended remediation scope (not performed in this pass)

Both gates should be changed from an unconditional `liquidity_confirmed` requirement to a
requirement conditioned on the block's own `confirmation_mode`-derived acceptance — i.e., a
lifecycle event should only require liquidity provenance to be *present and valid* when the block's
own confirmed state actually claims `liquidity_confirmed==true`; a block that was legitimately
accepted on structure alone should be queueable/committable with an empty/absent liquidity
reference. This affects exactly two locations (`QueuePendingOrderBlockEvent()` line 16236-16250,
and `CommitPendingOrderBlockEvents()` Stage 3, line 20517-20519) and should be scoped as a dedicated
fix — most naturally inside Phase 03 (Structural association audit) or a dedicated remediation
phase, per the original Phase 01 report's own recommendation. No remediation was performed in this
pass, per explicit scope instruction.

## 9. Corrected Phase 02 claim wording

The original Phase 02 report's conclusion overstated what the fixed-dataset test proves. Corrected
wording:

> The fixed-date test demonstrates that the detector is not limited to selecting the nearest
> opposing candle and that the tested candidates preserve the archived origin-selection results. It
> does not independently prove every scoring term, tie-break rule, or candidate-selection branch.

**Exact mapping of Phase 02's 12 assertions to the 14 candidates** (for full transparency, since
several assertions are conjunctions over all candidates rather than 14 independently-reported
checks):

| # | Assertion name | What it checks | Per-candidate or aggregate? |
|---|---|---|---|
| 1-5 | `history_copied`, `atr_values_ready`, `breaks_built`, `detector_initialized`, `detect_succeeds` | Test setup/harness preconditions | N/A — not about candidates |
| 6 | `candidate_count_matches_reference` | `detected_candidate_count==14` | Aggregate (single count) |
| 7 | `majority_candidates_searched_past_nearest_candle` | count of candidates with `bar_count>1` is `>=10` | Aggregate threshold, not per-candidate |
| 8 | `at_least_one_candidate_nearest_candle_won_on_merit` | count of candidates with `bar_count==1` is `>=1` | Aggregate threshold, not per-candidate |
| 9 | `bar_counts_match_archived_reference` | **all 14** candidates' `bar_count` equal the archived exact values, via a single ANDed loop | **All 14 are compared**, but reported as **one** pass/fail — a mismatch on any single candidate would not identify which one without re-running with instrumentation |
| 10 | `every_candidate_has_valid_structure_reference` | `structure_reference.valid && confirmed` for every candidate | All candidates checked, one aggregate result |
| 11 | `every_candidate_direction_matches_break_direction` | candidate direction agrees with its structure reference's break direction, for every candidate | All candidates checked, one aggregate result |
| 12 | `every_candidate_displacement_impulsive` | `displacement.valid && impulsive` for every candidate | All candidates checked, one aggregate result |

- **All 14 candidates were compared against archived expected values** — but only on the single
  field `bar_count` (assertion 9), which is what the origin-selection claim specifically requires.
  Other numeric fields from the archived CSV (`points`, `atr_ratio`, `aggregate_body_ratio`) were
  **not** independently re-checked by this test; exact numeric parity on a 2-candidate subset (index
  0 and index 4) was separately established by Program 7 Phase 09's own displacement-migration test.
- **Bullish and bearish cases were both covered.** Of the 14 real candidates, 8 are bullish
  (direction=1: indices 0,1,2,3,5,6,11,13) and 6 are bearish (direction=2: indices 4,7,8,9,10,12),
  per the archived dataset. The aggregate assertions above apply uniformly across both directions;
  no direction-specific assertion exists (nor was one required by Phase 02's stated acceptance
  criterion).

Phase 02's evidence and PASS status **remain accepted and recorded as complete**, unchanged by this
correction — only the report's characterization of what the test proves has been made precise.

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation.mq5` (new
  permanent regression test; compiles clean, 26/26 real assertions pass).
- `docs/order-block-certification/evidence/Phase01_DefectValidation_ConfirmationEngine_TestRun_Results.csv`

**No production code was modified. No configuration defaults were changed. No remediation was
performed.**

## Next step

Awaiting approval to begin Phase 03 (Structural association audit), which is also the recommended
home for the remediation scoped in §8.
