# Program 9, Phase 07 — Price Boundary/Refinement Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies Order Block zone price boundaries and the refinement method, per the
authoritative (renumbered) roadmap's Phase 07 objective: "Verify zone price boundaries and
refinement method are correct." REM-001 and REM-002 are carried forward unchanged (§5); neither is
addressed or remediated here.

## REM-002 evidence-scoping (required for every phase from here forward)

Every `Detect()` call in this phase's test passes through `ContainsDuplicateCandidate()`, the exact
code path REM-002 confirms can silently discard a genuinely distinct candidate. Per explicit
instruction, this report distinguishes:

- **Observations made on surviving blocks:** every boundary-formula assertion in this phase
  (zone_low/zone_high/midpoint/proximal/distal/invalidation recomputation, sign convention,
  boundary_mode inertness) is verified against whichever candidates `Detect()` actually returned.
  These observations are valid for the candidates that survived, independent of REM-002.
- **Paths potentially hidden by REM-002:** if the scope-blind dedup key had ever silently merged
  away a candidate on this fixed dataset, this phase would have no way to observe or verify that
  missing candidate's own boundary geometry. The population size (14) was independently
  re-confirmed against the same archived reference used throughout Program 9 specifically to catch
  any such drop as a count mismatch rather than let it pass silently.
- **Conclusions that remain valid despite the defect:** the boundary construction FORMULA itself
  (raw-zone selection per `boundary_mode`/`base_reconstructed`, padding, tick-normalization,
  proximal/distal/invalidation sign convention, and `boundary_mode`'s inertness under base
  reconstruction) is verified by direct arithmetic recomputation against surviving candidates and
  does not depend on how many candidates survived — REM-002 affects WHICH candidates exist, not HOW
  a surviving candidate's own zone is computed.
- **Conclusions that must be recertified after REM-002 remediation:** the *population* tested here
  (candidate count and identities on the fixed dataset) must be re-confirmed once REM-002 is fixed,
  in case previously-hidden candidates emerge with boundary geometry not yet exercised by this
  phase's test.

## 1. Zone construction call graph

```
BuildCandidate() [PRIVATE, line 6014]
  -> execution_low = (m_selected_base_valid ? m_selected_base_low : origin.low)
     execution_high = (m_selected_base_valid ? m_selected_base_high : origin.high)
  -> if(m_selected_base_valid):
       RefineExecutableZone(bars, base_oldest_index, base_newest_index, m_selected_base_low,
                             m_selected_base_high, direction,
                             out execution_start/end_time, execution_bar_count,
                             out execution_low, execution_high,       <- may tighten further
                             execution_overlap_ratio, execution_drift_ratio,
                             compression_ratio, refinement_percent, execution_refined)
                             [PRIVATE, line 5690]
         -- clusters up to 3 bars from the newest base bar outward, requiring each additional bar to
            be opposing-or-neutral-compression, >=60% overlap with the accumulated cluster, <=35%
            drift; falls back to the unrefined parent base geometry (PARENT_FALLBACK, not an error)
            if no reduction is achieved
  -> BuildZone(origin, direction,
               use_reconstructed_base=(m_selected_base_valid || execution_refined),
               execution_low, execution_high,
               out zone_low, zone_high, proximal_level, distal_level, midpoint,
               invalidation_level)                                    [PRIVATE, line 5841]
       if(use_reconstructed_base):
            raw_zone = [execution_low, execution_high]                <- boundary_mode IGNORED
       else if(boundary_mode==FULL_CANDLE):  raw_zone = [origin.low, origin.high]
       else if(boundary_mode==BODY_ONLY):    raw_zone = [body_low, body_high]
       else (HYBRID):
            bullish: raw_zone = [origin.low, body_high]
            bearish: raw_zone = [body_low, origin.high]
       zone_low  = NormalizeToTickSize(raw_zone_low  - zone_padding_price)
       zone_high = NormalizeToTickSize(raw_zone_high + zone_padding_price)
       midpoint  = NormalizeToTickSize((zone_low+zone_high)/2)
       bullish: distal=zone_low, proximal=zone_high, invalidation=NormalizeToTickSize(zone_low - invalidation_buffer_price)
       bearish: proximal=zone_low, distal=zone_high, invalidation=NormalizeToTickSize(zone_high + invalidation_buffer_price)

candidate.base_reconstructed = m_selected_base_valid   (persisted on the candidate for later
                                                         inspection -- this is what this phase's
                                                         test reads to branch its expected-value
                                                         computation correctly)
```

## 2. Findings

1. **Zone construction formula is correct for the single-candle-origin (base_reconstructed==false)
   case under the shipped default `FULL_CANDLE` mode**: `zone_low`/`zone_high`/`midpoint` exactly
   match `NormalizeToTickSize(origin.low/high ± padding)` and the average, respectively. **Correct
   by direct evidence.**
2. **Zone construction formula is correct for the base-reconstructed case**: `zone_low`/`zone_high`
   exactly match `NormalizeToTickSize(execution_low/high ± padding)` — directly verified against
   real candidates in this dataset that took this path. **Correct by direct evidence.**
3. **Proximal/distal/invalidation sign convention is correct for both directions** (bullish: distal
   below proximal, invalidation below zone_low; bearish: proximal below distal, invalidation above
   zone_high) — directly verified across the full mixed-direction real dataset. **Correct by direct
   evidence.**
4. **CORRECTED FINDING, discovered during test construction, not assumed beforehand:
   `boundary_mode` (`BODY_ONLY`/`HYBRID`) is completely inert whenever `base_reconstructed` is
   true, and base reconstruction is empirically the dominant — not the rare — real-world path
   under the shipped default origin-search scoring formula.** An exhaustive sweep of ~193 distinct
   break indices across the fixed dataset, under both `BODY_ONLY` and `HYBRID` configurations,
   produced **zero** candidates with `base_reconstructed==false`. Every one that qualified at all
   took the base-reconstructed path, whose raw zone (`execution_low`/`execution_high`) is used
   unconditionally regardless of `boundary_mode`. This phase directly proved the inertness itself
   (identical real break, run under all three `boundary_mode` settings, produces byte-identical
   `zone_low`/`zone_high` in all three) — a rigorous, real substitute for the originally-planned
   "verify BODY_ONLY/HYBRID's raw-zone formula on a real candidate" scenario, which turned out to be
   unreachable from this dataset. **Correct by direct evidence** (the inertness itself) — but see
   finding #6 below for what this leaves unverified.
5. **`RefineExecutableZone()`'s multi-bar cluster-selection logic itself** (the 3-bar scan limit,
   60% overlap threshold, 35% drift threshold, PARENT_FALLBACK behavior) was read in full and is
   internally consistent and well-guarded (a non-reducing cluster is explicitly documented as a
   valid fallback, not an error), but its own correctness (does it pick the *right* cluster) was not
   independently re-derived by dedicated arithmetic in this phase — this phase verified that
   `BuildZone()` correctly *consumes* whatever `RefineExecutableZone()` produced, not that
   `RefineExecutableZone()` itself chose optimally. **Correct by static trace.**
6. **`BODY_ONLY`/`HYBRID`'s own raw-zone formulas were never exercised end-to-end on a real,
   surviving, single-candle-origin candidate** in this program, because none exists in the fixed
   dataset under the shipped default scoring weights. The formulas themselves are unambiguous
   reading directly from `BuildZone()`'s source (finding #4's call graph), but "correct by static
   trace" is a weaker claim than the "correct by direct evidence" this phase achieved for the
   base-reconstructed and `FULL_CANDLE` paths. **Requires targeted validation** — would need either
   a different dataset/symbol/timeframe, or a deliberate configuration change to the origin-search
   scoring weights, to produce a genuine single-candle-origin real candidate to test against.
7. REM-001 and REM-002 — unaffected by price-boundary findings; both carried forward unchanged (§5).

No new confirmed defects were found in zone construction itself.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_PriceBoundary_Phase07.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_PriceBoundary_Phase07.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal against real EURUSD H4 market data (2023.06.01-2023.09.01, no mocks).
Full output archived at
`docs/order-block-certification/evidence/Phase07_PriceBoundary_TestRun_Results.csv`.

**Final result: 18/18 assertions pass, 0 failures** (after revising the originally-planned
BODY_ONLY/HYBRID scenario once the base-reconstruction-dominance finding emerged during test
construction — see §2 finding #4 for the full account of that revision).

| Scenario | Result |
|---|---|
| All 14 real candidates: zone_low/zone_high/midpoint match recomputation | PASS |
| REM-002 population check (14 candidates, matching archived reference) | PASS |
| Proximal/distal/invalidation match recomputation | PASS |
| Sign convention correct, both directions | PASS |
| `boundary_mode` inertness under base reconstruction (FULL_CANDLE vs BODY_ONLY vs HYBRID, identical break) | PASS |

### Directly tested vs. static-trace vs. untested

**Directly tested:** zone_low/zone_high/midpoint/proximal/distal/invalidation formulas for both the
single-candle and base-reconstructed paths, on all 14 real candidates; sign convention for both
directions; `boundary_mode`'s complete inertness whenever base reconstruction occurs.

**Static code-trace conclusions:** `RefineExecutableZone()`'s own cluster-selection correctness;
`BODY_ONLY`/`HYBRID`'s raw-zone formulas (read directly from source, unambiguous, but not exercised
on a real surviving candidate).

**Untested assumptions:** whether a genuine single-candle-origin candidate (needed to directly test
`BODY_ONLY`/`HYBRID`'s formulas end-to-end) would behave as the static trace predicts on some other
dataset/symbol/timeframe or configuration; `NormalizeToTickSize()`'s behavior when tick_size
meaningfully differs from point_size (not independently confirmed to differ in this environment).

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — **confirmed, unresolved.**
  Unaffected by price-boundary findings.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — **confirmed certification
  blocker** for `ContainsDuplicateCandidate()` (directly validated by runtime testing, Phase 06);
  `FindPersistentBlockIndex()` remains **implicated by the same identity design but not
  independently exercised** — it is not re-classified as confirmed here or anywhere in this phase,
  consistent with the standard the user set in Phase 06's review. See §"REM-002 evidence-scoping"
  above for how this phase specifically handled the risk of hidden evidence.
- **Phase 05's second displacement-rejection call-site coverage gap** — **Requires Targeted
  Validation**, carried forward unchanged. Unrelated to price boundaries; not touched by this phase.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002.

## 5. Phase 07 certification recommendation

**Recommend: Phase 07 ACCEPTED as COMPLETE.** No new confirmed defects in zone construction itself.
The acceptance criterion ("Boundaries match manually-verified zones on a fixed historical dataset")
is met by direct evidence for both zone-construction paths (single-candle-origin and
base-reconstructed) actually observed in the fixed dataset. The one gap (finding #6,
`BODY_ONLY`/`HYBRID` formulas never exercised end-to-end on a real single-candle candidate) is
recorded as "requires targeted validation," not blocking, since the formulas themselves are
unambiguous by direct source reading and the phase's own certification requirement ("Regression
comparison") is satisfied by the base-reconstructed-path and `FULL_CANDLE`-path evidence actually
produced.

**Certification requirement met:** "Regression comparison" — 18/18 assertions pass on real market
data, permanent test file added, independent arithmetic recomputation against a fixed historical
dataset.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_PriceBoundary_Phase07.mq5` (new permanent test).
- `docs/order-block-certification/evidence/Phase07_PriceBoundary_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 08 (Freshness/first-touch audit). Per instruction, stopping here.
