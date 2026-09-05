# Program 9, Phase 03 — Structural Association Audit

**Status: COMPLETE (audit-only, per instruction — no production code modified)**
**Date: 2026-07-24**

## Scope note

This phase audits the relationship between Order Block candidates and the Market Structure
BOS/CHOCH events that justify them. The Phase 01 confirmed liquidity-gating defect (REM-001) is
**not** addressed here — it is unrelated to structural association and is carried forward unchanged
in `docs/order-block-certification/remediation-register.md`, per explicit instruction.

---

## 1. Structural association call graph

```
CFTSOrderBlockCandidateDetector::Detect() [PUBLIC, 4 overloads, line 6656/7036/7063/7119 -- all
                                            delegate to the same canonical implementation, line 6656]
  -> ValidateInputs(bars, structure_breaks[], atr_values)          [PRIVATE, line 4250]
       for each structure_breaks[i]:
         -> FTSValidateStructureBreakEvent(structure_breaks[i])     [FREE FN, MarketStructure
                                                                      engine, line 3556] -- ANY
              single failure here aborts the WHOLE Detect() call (all-or-nothing)
         -> symbol/timeframe match check against detector's own configured symbol/timeframe
         -> chronological order check: structure_breaks[i].break_time must be >= previous entry's
            (line 4455-4463) -- batch-wide, all-or-nothing
  -> main detection loop (per break_index, break_index=0..structure_break_count-1):
       -> ResolveDirection(structure_break)                        [PRIVATE, line 4475]
       -> IsDirectionEnabled(direction)                             [PRIVATE, line 4539] -- reject+continue
       -> ResolveScope(structure_break)                             [PRIVATE, line 4515]
       -> IsScopeEnabled(scope)                                     -- reject+continue
       -> ResolveClass(structure_break)                             [PRIVATE, line 4495] (BOS->
                                                                      CONTINUATION, CHOCH->REVERSAL)
       -> IsClassEnabled(block_class)                               -- reject+continue
       -> FindBreakBarIndex(bars, structure_break)                  [PRIVATE, line 4606] -- match by
            open_time or break_bar_shift; -1 if not found in supplied bars[] window -- reject+continue
            (individual rejection, NOT batch-wide)
       -> FindOriginBarIndex(bars, break_bar_index, direction, atr) [PRIVATE, line 4982] -- searches
            break_bar_index+1 .. break_bar_index+origin_search_bars (strictly OLDER bars only,
            guaranteeing origin precedes break) -- reject+continue if none qualify
       -> BuildCandidate(bars, break_bar_index, origin_bar_index, structure_break, atr)
            [PRIVATE, line 6014]
              -> BuildOrigin(), BuildDisplacement()
              -> BuildStructureReference(structure_break, out reference)  [PRIVATE, line 5303]
                   -> FTSValidateStructureBreakEvent() (re-validated)
                   -> reference.* = direct 1:1 copy of structure_break.* fields (break_time,
                      timeframe, break_type, break_direction, previous_trend, resulting_trend,
                      broken_swing_time/type, broken_level, confirmation_price,
                      penetration_distance, close_confirmed, confirmed)
                   -> FTSValidateOrderBlockStructureReference(reference)   [FREE FN, line 2450] --
                      enforces BOS/CHOCH-only (line 2490), bullish/bearish-only direction (line 2501)
              -> BuildZone() (execution-refinement geometry -- entirely separate from, and
                 evaluated AFTER, structure_reference; never mutates it)
       -> ContainsDuplicateCandidate(temporary_candidates[], candidate)    [PRIVATE, line 6362] --
            dedups on (same symbol+timeframe+direction) AND [(same origin.candle_time AND same
            structure_reference.break_time) OR (same origin.candle_time AND midpoint within
            tolerance)] -- reject+continue if duplicate
       -> AppendCandidate()

CFTSOrderBlockConfirmationEngine::Confirm() [PUBLIC, line 9535]
  -> BuildDecision()  [PRIVATE, line 8788]
       -> HasValidStructureConfirmation(candidate)   [PRIVATE, line 8294] -- defensive re-check:
            candidate.structure_confirmed==true, structure_reference internally valid, AND
            candidate.direction agrees with structure_reference.break_direction (bullish<->
            BULLISH break, bearish<->BEARISH break)
  -> ConfirmCandidate() -> confirmed_block.structure_confirmed = decision.structure_accepted
  -> FTSValidateOrderBlock(confirmed_block)  -- re-validates structure_reference (if
       structure_confirmed) plus direction/origin/displacement/zone-geometry self-consistency

Production sourcing (NOT exercised end-to-end in this phase -- requires the full 6-engine
coordinator, confirmed infeasible to wire live, same constraint as Phase 01/02):
CFTSOrderBlockEngine::Refresh() [PUBLIC, line 18584]
  -> m_structure_engine.CopyBreaks(out structure_breaks[])  [line 18746, MarketStructure engine
       method, line 9923] -- returns m_persistent_breaks, Market Structure's OWN committed/
       persistent store (NOT a raw/analytical array) -- i.e. Order Block only ever receives
       already-committed Market Structure breaks in real production.
  -> CFTSOrderBlockCandidateDetector::Detect(bars, structure_breaks, atr_values, ...)
  -> ... (confirmation, CommitBlocks, CommitEvents -- see Phase 01 defect-validation report for
       the rest of this path)
```

## 2. Provenance ownership map

| Data | Owner | Representation | Notes |
|---|---|---|---|
| Raw structural break identity | Market Structure engine | `m_persistent_breaks[]` (`CFTSMarketStructureEngine`) | Order Block never independently re-verifies "is this truly committed" beyond the break's own `confirmed` field and internal-consistency validation — it trusts `CopyBreaks()`'s entire return set. |
| Per-candidate structural reference | `CFTSOrderBlockCandidateDetector` (at detection time), then the persisted `SFTSOrderBlock` | `SFTSOrderBlockStructureReference` (full: break_time, timeframe, break_type, break_direction, previous/resulting_trend, broken_swing_time/type, broken_level, confirmation_price, penetration_distance, close_confirmed, confirmed, valid) | Built once via `BuildStructureReference()`, never rebuilt or mutated afterward except by the coordinator re-running detection each cycle from the same source break. |
| Cycle-level structure binding | `CFTSOrderBlockEngine` (coordinator) | `m_bound_structure_event_id` / `m_bound_structure_fingerprint` (via `BindClosedBarCycle()`) | A *transaction-level* assurance that the current cycle has *some* non-empty committed Structure context — NOT a per-block cross-check that a given candidate's own `structure_reference` equals the latest bound break. Distinct purpose from the per-candidate reference above. |
| Committed lifecycle event | `CFTSOrderBlockEngine` | `SFTSCommittedOrderBlockEvent.source_structure_event_id` + `.source_structure_fingerprint` | Reduced projection: ID + fingerprint only, not the full `SFTSOrderBlockStructureReference`. |
| Commit-transaction snapshot | `CFTSOrderBlockEngine` | `SFTSCommittedOrderBlockSnapshot` | No structure-reference data at all — only aggregate counts and the latest committed *event's* id/fingerprint (order-block-event, not structure-specific). |

**Finding (see findings register #6):** three-tier progressive reduction of structural provenance
(full struct → ID+fingerprint → nothing) as data moves from candidate to committed event to
transaction snapshot. This is a common, defensible event-sourcing footprint pattern, but this audit
did not verify whether downstream consumers (Program 11 Confirmation) need more than the
ID+fingerprint to independently re-verify structural association without re-querying Market
Structure — classified as **requires targeted validation**.

## 3. Eligibility matrix

| Structure event type | Eligible? | Enforced at | Evidence |
|---|---|---|---|
| `FTS_BREAK_NONE` | No | `FTSValidateStructureBreakEvent()` (MarketStructure, line 3597) AND `FTSValidateOrderBlockStructureReference()` (OrderBlock, line 2490) | Static trace — `ENUM_FTS_BREAK_TYPE` has exactly 3 values (NONE/BOS/CHOCH); both validators explicitly whitelist only BOS/CHOCH. |
| `FTS_BREAK_BOS` | Yes → `FTS_ORDER_BLOCK_CONTINUATION` | `ResolveClass()`, line 4495-4510 | Directly tested (`bullish_bos`, `bearish_bos` scenarios): candidate produced, `block_class==CONTINUATION`. |
| `FTS_BREAK_CHOCH` | Yes → `FTS_ORDER_BLOCK_REVERSAL` | `ResolveClass()`, line 4495-4510 | Directly tested (`bullish_choch`, `bearish_choch` scenarios): candidate produced, `block_class==REVERSAL`. |

**BOS and CHOCH are treated differently exactly once** (class mapping, continuation vs. reversal),
and identically everywhere else (eligibility, direction resolution, structure-reference validation,
confirmation policy). This is a confirmed, directly-tested, deliberate architectural distinction —
not an inconsistency.

## 4. Direction compatibility matrix

| Break direction | Candidate direction (`ResolveDirection`) | Confirmation-time re-check (`HasValidStructureConfirmation`) | Evidence |
|---|---|---|---|
| `FTS_BREAK_DIRECTION_BULLISH` | `FTS_ORDER_BLOCK_BULLISH` | requires `structure_reference.break_direction==BULLISH` | Directly tested (`bullish_bos`, `bullish_choch`). |
| `FTS_BREAK_DIRECTION_BEARISH` | `FTS_ORDER_BLOCK_BEARISH` | requires `structure_reference.break_direction==BEARISH` | Directly tested (`bearish_bos`, `bearish_choch`). |
| `FTS_BREAK_DIRECTION_NONE` | `FTS_ORDER_BLOCK_DIRECTION_NONE` → rejected by `IsDirectionEnabled()`/`BuildCandidate()` | n/a (never reaches confirmation) | Static trace only (not independently constructed as a scenario — `FTSValidateStructureBreakEvent()` itself already rejects direction=NONE at the batch-validation stage, so this path is doubly guarded). |
| **Mismatch** (candidate.direction disagrees with its own structure_reference.break_direction) | Not producible via the normal pipeline — `ResolveDirection()` always derives candidate.direction consistently from the break | `HasValidStructureConfirmation()` rejects (`no_structure_rejection_count` increments) | Directly tested via **direct post-hoc mutation** of a real detected candidate's `direction`/`origin.block_direction`/`origin` candle-color/`displacement.direction`/zone proximal-distal fields (kept mutually self-consistent) while leaving `structure_reference.break_direction` at its original value — the one field the mismatch check is designed to catch. Confirms the defensive check works, while confirming (as a secondary finding) that reaching this state requires deliberately bypassing several independent self-consistency invariants that never actually diverge via any real candidate-detection path. |

**Swing-type compatibility** (also enforced, `FTSValidateStructureBreakEvent()` lines 3705-3725):
bullish breaks must break a swing HIGH; bearish breaks must break a swing LOW. Verified by
construction in all four BOS/CHOCH scenarios (each `BuildControlledBreak()` call sets
`swing.type` consistently with the requested direction) — **correct by direct evidence** for the
combinations tested, **correct by static trace** for the general rule (the validator code itself).

## 5. Freshness and sequence validation analysis

Two independent layers, both enforced entirely inside `CFTSOrderBlockCandidateDetector::Detect()`'s
`ValidateInputs()` and `FindBreakBarIndex()`:

1. **Per-event internal consistency** (`FTSValidateStructureBreakEvent()`): `break_time` must be
   strictly later than `broken_swing.time`; `event.confirmed` must be `true`; `break_bar_shift>=1`.
   A single violating entry anywhere in the supplied array fails the **entire** `Detect()` call
   (`ValidateInputs()` returns `false` on the first invalid entry it finds) — **directly tested**
   (`unconfirmed` scenario: one `confirmed=false` break in a 1-entry array → whole call fails with
   `"...is not confirmed."`).
2. **Batch-wide chronological ordering** (`ValidateInputs()`, line 4455-4463): every subsequent
   entry's `break_time` must be `>=` the previous entry's. A single out-of-order pair anywhere in
   the array fails the **entire** `Detect()` call — **directly tested** (`sequence` scenario: two
   valid, individually-consistent breaks supplied in descending time order → whole call fails with
   `"...is not chronological."`).
3. **No explicit staleness/recency check exists.** Whether a break is "too old" is determined
   entirely by whether `FindBreakBarIndex()` can locate a bar in the *currently supplied* `bars[]`
   array matching its `open_time` or `break_bar_shift` — an out-of-window break (internally valid,
   correctly ordered, just referencing a bar the caller didn't include) is rejected **individually**
   (`rejected_origin_count` increments for that entry only), and does **not** poison the rest of the
   batch — **directly tested** (`stale` scenario: one out-of-window break + one valid break in the
   same call → 1 candidate produced, `rejected_origin_count>=1`, `detect_succeeds==true`).

**Requires targeted validation (findings register #1):** the all-or-nothing batch validation (points
1 and 2) means that in real production — where `structure_breaks[]` is Market Structure's *entire*
persistent break history, re-supplied unfiltered on every `Refresh()` cycle (per the call graph in
§1) — a single malformed or out-of-sequence entry anywhere in Market Structure's committed history
would fail Order Block's *entire* candidate detection for that cycle, with no partial-batch
recovery. Order Block has no independent defense against this; it fully trusts Market Structure's
own commit integrity. Phase 03 has established that this behavior exists, but has not yet
determined whether it is an intentional fail-fast design or an architectural weakness — no
conclusion either way should be inferred without further evidence.

## 6. Duplicate-association analysis

- **A single Market Structure break, supplied once, produces at most one raw candidate** — the
  main detection loop calls `BuildCandidate()` exactly once per `break_index`, and
  `FindOriginBarIndex()` deterministically selects a single highest-scoring origin per break (no
  intra-break fan-out).
- **If the identical break is supplied twice** (duplicate array entries — e.g. an upstream
  re-supply artifact), both indices independently reproduce the same origin/candidate, and
  `ContainsDuplicateCandidate()` collapses the second into a duplicate (`duplicate_rejection_count`
  increments) — **directly tested** (`duplicate` scenario: same break at indices 0 and 1 → 1
  candidate, `duplicate_rejection_count>=1`).
- **Two genuinely distinct breaks legitimately coexist as two distinct candidates**, each retaining
  its own `structure_reference.break_time` — **directly tested** (`multi` scenario: two
  independently-qualifying BOS/BULLISH breaks 150+ bars apart → 2 candidates, confirmed distinct
  `structure_reference.break_time` values).
- **Dedup key is origin-centric, not break-centric**: `ContainsDuplicateCandidate()`'s second rule
  (same origin + midpoint within tolerance) would also collapse two *different* breaks that happen
  to select the *same* origin bar and produce near-identical zone geometry, even though their
  `structure_reference.break_time` values differ — this was not independently constructed as a test
  scenario (doing so reliably would require contriving two distinct real breaks that both
  deterministically select the identical origin bar, which the fixed dataset does not naturally
  provide within this audit's time budget) — **requires targeted validation** if this scenario is
  considered a priority in a later phase.

## 7. Warm-up versus live parity analysis

- **No distinct warm-up execution path was identified during Phase 03.** Repeated deterministic
  execution was therefore used as the closest executable proxy for warm-up parity. This was
  confirmed by exhaustive grep: zero matches for `WarmUp`, `Bootstrap`, `Backfill`, or `Rebuild`
  (except the unrelated `RebuildLifecycleStatistics()`, a pure statistics recount) across the entire
  23,056-line file.
- The one schema field that could carry a warm-up/live distinction,
  `SFTSCommittedOrderBlockEvent.historical_reconstruction`, is hard-assigned `false`
  unconditionally at its only write site (line 16456) — **dead for this purpose**. Flagged as an
  **architecture concern** (findings register #2): a vestigial field suggesting a
  warm-up/reconstruction distinction was designed but never wired up, or is intentionally always
  false because the single-path architecture makes it unnecessary.
- **Consequence:** "warm-up vs. live parity" cannot be tested as parity between two genuinely
  different implementations, because only one implementation exists. The closest available,
  honest proxy — and what this phase actually tested — is determinism: running the same public
  `Detect()` entry point twice on byte-identical input and confirming byte-identical output
  (candidate count and every `structure_reference` field) — **directly tested** (`parity` scenario,
  58/58 assertions include `parity_identical_candidate_count` and
  `parity_identical_structure_reference_fields`, both PASS). This proves internal self-consistency,
  not cross-implementation parity, since there is no second implementation to compare against.
- **Reconstructed (base/execution-refined) blocks preserve structure provenance identically** —
  confirmed by code trace: `BuildStructureReference()` is called in `BuildCandidate()` (line
  6097-6101) entirely independently of, and prior to, the base-reconstruction/execution-refinement
  block that follows (line 6132-6142, gated on `m_selected_base_valid`). The refinement logic only
  ever mutates `execution_start_time/end_time/low/high/overlap_ratio/drift_ratio/compression_ratio`
  — it has no code path that reads or writes `structure_reference`. **Correct by static trace** (not
  independently re-verified at runtime in this phase, since triggering base reconstruction requires
  a specific multi-bar origin pattern not deliberately constructed here — see untested assumptions).

## 8. Runtime tests and results

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_StructuralAssociation_Phase03.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_StructuralAssociation_Phase03.mq5).
Compiles clean (0 errors, 0 warnings). Executed for real in the MT5 terminal against real EURUSD H4
market data (2023.06.01-2023.09.01, no mocks). Full output archived at
`docs/order-block-certification/evidence/Phase03_StructuralAssociation_TestRun_Results.csv`.

**Final result: 58/58 assertions pass, 0 failures.**

| Required scenario | Covered by | Result |
|---|---|---|
| Bullish BOS | `bullish_bos_*` (7 assertions) | All PASS |
| Bearish BOS | `bearish_bos_*` (7 assertions) | All PASS |
| Bullish CHOCH | `bullish_choch_*` (7 assertions) | All PASS |
| Bearish CHOCH | `bearish_choch_*` (7 assertions) | All PASS |
| Direction mismatch | `mismatch_*` (5 assertions) | All PASS |
| Stale reference | `stale_*` (3 assertions) | All PASS |
| Invalid sequence | `sequence_*` (3 assertions) | All PASS |
| Missing committed provenance | `unconfirmed_*` (3 assertions) | All PASS |
| Duplicate break reference | `duplicate_*` (3 assertions) | All PASS |
| Multi-candidate association | `multi_*` (4 assertions, self-probing for a real qualifying second index) | All PASS |
| Warm-up reconstruction (proxy: determinism) | `parity_*` (4 assertions) | All PASS |

### Directly tested vs. static-trace vs. untested (explicit separation, as required)

**Directly tested (real executable evidence, this phase):**
- BOS/CHOCH → CONTINUATION/REVERSAL class mapping, both directions.
- Structure/direction mismatch rejection via the real, public `Confirm()` boundary.
- Individual (non-batch-poisoning) rejection of an out-of-window break.
- Whole-batch rejection on internal-consistency failure (`unconfirmed`) and on
  chronological-order failure (`sequence`).
- Duplicate-break collapsing to one persisted candidate.
- Two distinct breaks producing two distinct, correctly-attributed candidates.
- Determinism of the single detection code path across two independent calls.

**Static code-trace conclusions (not independently re-verified by runtime evidence in this phase):**
- Eligibility limited to BOS/CHOCH (the validator code itself was read; not every possible
  malformed `ENUM_FTS_BREAK_TYPE` value was runtime-constructed, since MQL5 enums cannot hold
  out-of-range values from managed code paths).
- Order Block only ever receives already-committed Market Structure breaks in real production
  (`CopyBreaks()` returns `m_persistent_breaks`) — not exercised end-to-end because that requires
  the full 6-engine coordinator, confirmed infeasible to wire live (same constraint as Phase 01/02).
- Origin-bar causal ordering (`FindOriginBarIndex()`'s search range is strictly `break_bar_index+1`
  and older) — implied by every successful candidate's geometry, not independently asserted as its
  own dedicated check in this phase's test file (Phase 02's test already covers `bar_count`
  determinism for the origin-selection algorithm generally).
- Cross-timeframe rejection (`ValidateInputs()`'s timeframe-mismatch check) — read in the source,
  not constructed as a runtime scenario in this phase.
- Reconstructed-block structure-provenance preservation (§7) — read in the source, not triggered at
  runtime in this phase.
- All 4 public `Detect()` overloads delegate to the same canonical implementation, with no
  provenance-validation bypass — read in the source for all 4 signatures.

**Untested assumptions (explicitly flagged, no evidence either way in this program):**
- That `CFTSMarketStructureEngine`'s own internal commit logic never places a malformed or
  out-of-sequence break into `m_persistent_breaks` — Order Block trusts this entirely; Market
  Structure's own certification is out of this program's scope.
- Real-world frequency of the "stale reference" and "invalid sequence" conditions in live
  operation — this phase proves the code's reaction to them, not how often they actually occur
  against real, unmodified Market Structure output.
- Whether two genuinely distinct real breaks can naturally select the identical origin bar often
  enough in practice to make the origin-centric (not break-centric) duplicate-dedup key (§6) a
  practical concern.

## 9. Findings register

| # | Finding | Classification |
|---|---|---|
| 1 | All-or-nothing batch validation in `Detect()`'s `ValidateInputs()`: a single malformed or out-of-sequence structure break anywhere in the supplied array fails candidate detection for the *entire* cycle, with no partial-batch recovery. Order Block has no independent defense against a Market-Structure-side data quality issue. Phase 03 established that this behavior exists, but did not determine whether it is an intentional fail-fast design or an architectural weakness — no conclusion either way should be inferred without further evidence. | **Requires targeted validation** |
| 2 | `SFTSCommittedOrderBlockEvent.historical_reconstruction` is a vestigial field, hard-assigned `false` at its only write site — dead code suggesting an unimplemented or intentionally-unused warm-up/reconstruction distinction. | **Architecture concern** |
| 3 | BOS/CHOCH eligibility and direction compatibility (bullish↔BULLISH, bearish↔BEARISH, matching swing-high/swing-low) are correctly and consistently enforced across candidate detection and confirmation. | **Correct by direct evidence** |
| 4 | BOS→CONTINUATION, CHOCH→REVERSAL class mapping is correct and is the only point where BOS and CHOCH are treated differently. | **Correct by direct evidence** |
| 5 | The direction/structure-reference mismatch defensive check (`HasValidStructureConfirmation()`) correctly rejects a corrupted candidate, but reaching that state requires simultaneously bypassing at least four other independent self-consistency invariants (origin.block_direction, origin candle-color, displacement.direction, zone proximal/distal ordering) that a real candidate-detection path never allows to diverge — i.e. this defensive check protects against a state the normal pipeline cannot actually produce. Not a defect; a genuinely redundant-in-practice safety net. | **Correct by direct evidence** (of the check) / **Architecture concern** (of its practical unreachability) |
| 6 | Structural provenance is progressively reduced across three representational tiers (full struct → ID+fingerprint → nothing); whether downstream consumers need more than ID+fingerprint was not verified. | **Requires targeted validation** |
| 7 | The duplicate-candidate dedup key is origin-centric (same origin bar + tolerance), not break-centric; two distinct breaks that happen to select the same origin bar would be collapsed even though their `structure_reference.break_time` differ. Not constructed as a test scenario in this phase. | **Requires targeted validation** |
| 8 | Order Block only ever receives already-committed Market Structure breaks in real production (`CopyBreaks()` sources from `m_persistent_breaks`). | **Correct by static trace** |
| 9 | Origin bar is always causally ordered strictly before its break bar. | **Correct by static trace** |
| 10 | Cross-timeframe structure references are rejected (batch-wide), not silently allowed. | **Correct by static trace** |
| 11 | Reconstructed (base/execution-refined) blocks preserve structure provenance identically to non-reconstructed ones. | **Correct by static trace** |
| 12 | REM-001 (Phase 01 liquidity-gating defect) — carried forward, unaffected by structural-association findings. | **Confirmed defect** (see remediation register) |

No new confirmed defects were found in structural association itself.

## 10. Updated remediation register

See [`docs/order-block-certification/remediation-register.md`](remediation-register.md) — new file,
containing REM-001 (the Phase 01 liquidity-gating defect, carried forward unchanged, status
remains OPEN, not resolved) with full identifier, affected modes/methods, current exposure, runtime
consequence, required dual-location fix, required regression cases, and recommended remediation
phase, per the required format.

## 11. Phase 03 certification recommendation

**Recommend: Phase 03 ACCEPTED as COMPLETE.** No confirmed defects found in structural association.
One architecture concern (#2) and three requires-targeted-validation items (#1, #6, #7) are recorded
for future attention but do not block certification of this phase's own acceptance criterion
("every committed Order Block's structural reference resolves to a real, committed Structure
event") — which is satisfied by direct evidence (BOS/CHOCH eligibility, direction compatibility,
mismatch rejection) and static trace (committed-only sourcing) as detailed above.

**Certification requirement met:** "Unit test passes" — 58/58 assertions pass on real market data,
0 failures, permanent test file added.

**Recommendation for Phase 04 scope:** proceed to Phase 04 (Displacement association audit) per the
existing roadmap ordering, or address REM-001 first if the user prefers to close the outstanding
defect before continuing the audit sequence — both are reasonable; this is the user's call.

**No production code was modified in this phase.**

---

## Artifacts produced

- This report.
- `docs/order-block-certification/remediation-register.md` (new).
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_StructuralAssociation_Phase03.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase03_StructuralAssociation_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 04. Per instruction, stopping here.
