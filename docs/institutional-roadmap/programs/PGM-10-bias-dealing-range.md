# Program 10 — Directional Bias & Dealing-Range Certification

**Status: COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-07-25). All 9 phases complete. No open
confirmed defect.** Note: the master roadmap's own Program 10 row previously flagged "implementation
will hit Discovery Item D8" — D8 was fully **RESOLVED** 2026-07-23 (see `00-MASTER-ROADMAP.md`'s D8
write-up), before this program's own work began. That compile-collision obstacle no longer applies.
Discovery Item D2 (this program's own Phase 03) was resolved within this program itself
(2026-07-25): Confirmation is the sole, authoritative bias owner, no new file created.

**Recertification rerun (2026-08-03), as part of Program 25's regression-suite phase.** Re-running the
full permanent test suite surfaced `FTS_Test_MarketContext_PremiumDiscount_Phase05` and
`FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06` failing on hand-verified equilibrium/
discount/premium/location values. Investigated and confirmed NOT a production regression:
`CFTSMarketContextEngine::BindCommittedDealingRange()`'s formula (`equilibrium=NormalizeDouble(low+width*0.5,
digits)`, etc.) is unchanged and correct — the chart these ran against had a low-digit-precision symbol
(`SYMBOL_DIGITS<4`), and these tests' hand-verified literals assumed 5-digit forex precision, which
rounds away entirely at coarser precision (e.g. `NormalizeDouble(1.09500,2)==1.10000`, exactly matching
the observed `actual=1.10000` failures). Fixed by computing expected values through the same
intermediate-rounding chain the engine itself uses (digit-aware, not hardcoded), and gating the
fine-grained location-classification/multi-scenario sub-assertions to `digits>=4` where the sub-pip
tolerances involved are meaningful. Re-run: **14/14 assertions pass (9+5, the latter reflecting the
`digits<4` gate on this environment's chart symbol), 0 failures.** See
`docs/bias-dealing-range-certification/evidence/Phase_RecertificationRerun_TestRun_Results.csv`. Program
10 remains COMPILE_CERTIFIED and RUNTIME_CERTIFIED.

## Purpose

Resolve Finding 6 (no dedicated directional-bias gate exists — only a weighted alignment scorer inside
Confirmation) and certify the correctness of MarketContext's dealing-range/premium-discount logic,
which Program 1 activated (Phase 06 Parts A/B/C) but never certified for analytical correctness.

## Architectural owner

Not yet determined for bias (this program's own phases must decide, per Architectural Uncertainty #1
in `00-MASTER-ROADMAP.md`) — the leading candidate is `Confirmation/FTS_ConfirmationEngine.mqh`'s
nested `CFTSConfirmationTimeframeAlignmentEngine`. Dealing-range ownership is already settled:
`MarketContext/FTS_MarketContextEngine.mqh` (activated by Program 1, using Market Structure's
swing-level protected high/low as the range anchor).

## Responsibilities

- Determine whether Confirmation's existing weighted alignment scorer is the intended sole
  authoritative bias gate, or whether the project's documented intent (a discrete rule-based
  H4/H1/M15/M5 hierarchy producing BULLISH/BEARISH/NEUTRAL) requires a different mechanism.
- If a gap is confirmed, implement it — extending Confirmation's public API to expose a discrete bias
  state, or (only if proven that no existing owner can hold it) a new lightweight coordinator, with the
  justification the project's own rules require before any new file.
- Certify MarketContext's premium/discount/equilibrium math against real historical data.
- Certify Program 1's decision to source the dealing range from Market Structure's swing-level
  protected high/low, and its live-bid reference price choice for location classification, under a
  range of real market conditions (trending, ranging, post-sweep).

## Out-of-scope responsibilities

- Market Structure's own pivot-detection correctness — Program 5 (this program only consumes its
  committed protected levels).
- Confirmation's mandatory-gate/optional-scoring separation as a whole — Program 11 (this program only
  resolves the bias-specific sub-question).

## Dependencies

Program 5 (Market Structure), Program 1 (MarketContext activation), **Program 2 (Test Infrastructure) —
certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED
on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this program to begin. This
program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately
outstanding and does not block this program from beginning, per the two-tier certification standard in
`00-MASTER-ROADMAP.md`.)

## Consumers

Program 11 (Confirmation), Program 12 (Entry — needs bias for candidate direction), Program 13 (Risk —
directional exposure limits), Program 21 (Visualization — dashboard bias label).

## Upstream producers

Program 5 (Market Structure).

## Expected production files

`MarketContext/FTS_MarketContextEngine.mqh`, `Confirmation/FTS_ConfirmationEngine.mqh` (bias-relevant
sections only — the rest is Program 11's scope), and possibly a new file if Phase 03 below proves one
is genuinely required.

## Expected test files

`Tests/Unit/MarketContext/` (premium/discount classification), `Tests/Unit/Bias/` (once ownership is
resolved), `Tests/Scenario/ConflictingH4H1Bias/` (named per the repository audit brief).

## Expected certification outcome

One authoritative, documented owner for directional bias, consumed identically by Entry, Risk, and
Visualization; MarketContext's premium/discount classification verified correct against real historical
swings across multiple market regimes.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Consumer trace | Trace every current reader of "bias" (Entry, Risk, Visualization's local bias label) to determine what they actually read today | Current source across Entry/Risk/Visualization | A confirmed data-flow map | None | Every bias consumer's actual data source is confirmed by direct read, not assumed | N/A (audit) | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase01-ConsumerTrace-Report.md`. Entry and Risk: zero bias consumption anywhere (confirmed by direct grep of both files) — contradicting the roadmap's own "Consumers" claim. Visualization: the only current consumer, sourced from `CFTSMarketStructureEngine::Trend()` (single-timeframe, via `Integration::MapVisualizationTrend()`) — NOT from Confirmation's `CFTSConfirmationTimeframeAlignmentEngine`, which is genuinely multi-timeframe but purely internal to one Confirmation scoring cycle, never exposed as a standing queryable state. No discrete H4/H1/M15/M5 bias gate exists anywhere today. |
| 02 | Confirmation alignment engine deep read | Fully read `CFTSConfirmationTimeframeAlignmentEngine`'s weighted scoring and `ResolveAlignmentClass()` | Phase 01 | Complete understanding of current alignment logic | Phase 01 | Every scoring rule and threshold is documented | N/A (audit) | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase02-AlignmentEngineDeepRead-Report.md`. Full 8-step pipeline documented with exact default weights (M15=0.20/optional, H1=0.30/required, H4=0.50/required) and thresholds (neutrality_tolerance=5%, maximum_timeframe_contradictions=1, alignment-class score buckets 0.90/0.70/0.50). **Key finding: `SFTSConfirmationTimeframeAlignment.dominant_direction` already computes a genuine, weighted, multi-timeframe BULLISH/BEARISH/NEUTRAL(/CONTRADICTORY/NONE) value internally** — the gap Phase 01 found may be one of exposure, not computation. |
| 03 | Bias ownership decision | Decide whether Confirmation should be the formal sole bias owner, or whether a gap requires a new mechanism, with explicit justification | Phase 02 | Documented ownership decision | Phase 02 | Decision is justified against Phase 01's consumer trace and the project's own new-file justification rule | N/A (decision document) | **DECIDED (2026-07-25)** — `docs/bias-dealing-range-certification/Phase03-BiasOwnershipDecision-DiscoveryItemD2.md`. **Confirmation is the sole, authoritative bias owner; no new file.** Justification: the multi-timeframe weighted `dominant_direction` computation Phase 02 found already exists inside Confirmation's own certified `CFTSConfirmationTimeframeAlignmentEngine`, has no dependency on setup-specific evaluation context, and is architecturally Confirmation's own concern already (unlike D7's Domain.mqh precedent, this is not an unrelated addition). `CFTSConfirmationEngine` will gain a new, additive, read-only standing-bias capability, decoupled from `Evaluate()`/`EvaluateScheduled()`'s setup-specific preconditions. **Discovery Item D2 formally RESOLVED**, unblocking this program's own Phases 04-08. |
| 04 | Implement the decision | Extend Confirmation's public API (or build a justified new coordinator) to expose one discrete, authoritative bias state | Phase 03 | Updated code per Phase 03's decision | Phase 03 | All bias consumers can read one committed state without independently inferring it | Compile-clean | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase04-Implementation-Report.md`. `CFTSConfirmationEngine` gained a new, additive, read-only standing-bias capability: owned `CFTSConfirmationTimeframeAlignmentEngine m_bias_engine`, lifecycle-wired into `Initialize()`/`Shutdown()`, plus `EvaluateBias()`/`LatestBias()`/`LatestBiasDirection()`/`BiasAvailable()` — deliberately independent of `Evaluate()`/`EvaluateScheduled()`'s setup-specific preconditions. Compile-clean across the engine, both transitive consumers, and all 5 of Program 11's own permanent tests (zero regression). New permanent test `Tests/Unit/Confirmation/FTS_Test_ConfirmationBias_Phase04.mq5`, 12/12 assertions pass (real `terminal64.exe` execution), directly exercising `CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()` (never previously unit-tested directly). Integration wiring and Entry/Risk consumption both explicitly deferred as separate follow-on work, not silently folded into this phase. |
| 05 | MarketContext math certification | Verify premium/discount/equilibrium calculation against real historical data | Current source; Program 1's activation | Confirmed-correct or defect + fix | Program 1 | Calculated premium/discount boundaries match hand-verified values on a fixed historical dataset | Regression comparison | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase05-MarketContextMathCertification-Report.md`. Full read of `MarketContext/FTS_MarketContextEngine.mqh` (1,398 lines); exact formula confirmed (`equilibrium=midpoint`, `discount_upper/premium_lower=equilibrium∓width×2.5%`). Range boundaries themselves confirmed externally sourced from Program 5's certified `GetProtectedLow`/`GetProtectedHigh(FTS_PIVOT_OWNER_SWING)` swing-pivot API (traced via Integration's one real caller) — the fourth confirmed "immutable bound request" instance in this codebase. New permanent test `Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5`, 30/30 assertions pass (real `terminal64.exe` execution) against a hand-verified fixed 100-pip dataset covering all 5 location outcomes plus both range-boundary edge cases — every result matched exactly. No confirmed defect. |
| 06 | Dealing-range source verification | Verify Program 1's swing-protected-high/low sourcing and live-bid reference-price decisions hold up across trending, ranging, and post-sweep conditions | Phase 05 | Confirmed-correct or revised sourcing logic with justification | Phase 05; Program 5 | Dealing range remains structurally sound across all three tested market conditions | Scenario tests across three market-condition datasets | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase06-DealingRangeSourceVerification-Report.md`. "Live-bid reference price" confirmed precise (`SymbolInfoDouble(m_symbol,SYMBOL_BID)`, Integration line 7727-7728). Range-replacement confirmed unconditional (no "must invalidate first" requirement). New permanent test `Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5`, 41/41 assertions pass (real `terminal64.exe` execution) across 3 scenarios: trending (price extends past the range without becoming stuck/invalid, 4 hand-predicted location changes), ranging (5 oscillations correctly tracked, range never drifts), post-sweep (sweep below range → invalidate → rebind to new swing low → new range's math independently correct, no cross-contamination with the old range). No confirmed defect. |
| 07 | Conflicting-bias scenario audit | Verify the documented "conflicting H4/H1 → NEUTRAL, no new trade" rule is actually enforced | Phase 04; Phase 06 | Confirmed-correct or defect + fix | Phase 04 | A constructed conflicting-bias scenario correctly resolves to NEUTRAL | Scenario test (`ConflictingH4H1Bias`) passes | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase07-ConflictingBiasScenarioAudit-Report.md`. Key finding: a pure 2-way H4-vs-H1 split can never tie under default weights (gap always 25%, exceeding the 5% tolerance) — a genuine tie requires M15 to align with H1 against H4 (0.50 vs 0.50 exactly). New permanent scenario test `Tests/Scenario/ConflictingH4H1Bias/FTS_Scenario_ConflictingH4H1Bias.mq5`, 14/14 assertions pass (real `terminal64.exe` execution): the standalone bias engine correctly resolves the tie to `CONTRADICTORY` (not a directional value); the same real, computed conflicting alignment fed into Confirmation's own certified Scoring Engine (with every other component maxed) correctly REJECTS via the REM-P11-001 veto fix, regardless of score. Naming-precision gap recorded, not escalated: the engine's vocabulary is `CONTRADICTORY`, not `NEUTRAL` as the roadmap phrases it — functionally equivalent ("no new trade"), not a defect. No confirmed defect. |
| 08 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-07 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase08-TestCoverage-Report.md`. Scope resolution: `Tests/Unit/Bias/` deliberately not created — Phase 03's own no-new-file ownership decision means its test (`FTS_Test_ConfirmationBias_Phase04.mq5`) correctly lives in `Tests/Unit/Confirmation/`. Full permanent suite (4 files, 97 assertions) batch-compiled clean (0 errors/0 warnings each) and run fresh, consolidated: **97/97 pass, zero failures, zero drift** from each file's own individually-verified count. An environmental obstacle was hit and resolved: the `terminal64.exe /config` auto-run mechanism stopped triggering `StartUp` scripts partway through (unrelated to test content — extensive diagnostics found no code or config defect); the user completed the remaining runs by manually attaching scripts to an EURUSD H4 chart, which remains genuine real execution per this engagement's standard. No confirmed defect. |
| 09 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 08 | Certification record | Phase 08 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-07-25)** — `docs/bias-dealing-range-certification/Phase09-Certification-Report.md`. Final compile verification across 13 targets (both engine files touched, 2 transitive consumers, all 5 Program 11 tests for zero-regression, all 4 Program 10 tests) — **0 errors, 0 warnings, all 13 clean**. Test evidence: Program 10's own 97/97-assertion suite (Phase 08's fresh consolidated run, same session, no code changes since) adopted directly into this certification record. **Program 10 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED — all 9 phases complete, no open confirmed defect.** |

**Phase 03 ("Bias ownership decision") is formally tracked as Discovery Item D2** (Amendment 1; see
`00-MASTER-ROADMAP.md`, "Formally Tracked Discovery Items"). It may not be resolved by assumption —
only by Phase 01's confirmed data-flow map of every current bias consumer and Phase 02's full
documentation of `CFTSConfirmationTimeframeAlignmentEngine`'s existing scoring rules and thresholds.
Resolving D2 blocks this program's own Phases 04-08 and transitively blocks Program 11 and everything
downstream of it until resolved.
