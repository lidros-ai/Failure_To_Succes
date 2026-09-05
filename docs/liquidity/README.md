# Program 6 — Liquidity Certification

Detailed phase-by-phase implementation tracking for Program 6, in the same style as prior programs. The
authoritative scope/phase definition lives in `docs/institutional-roadmap/programs/PGM-06-liquidity.md`
(11 phases); this folder tracks the actual implementation work and evidence as it happens.

`Liquidity/FTS_LiquidityEngine.mqh` is 17,034 lines — the largest single file certified so far
(surpassing Program 5's 12,393-line Market Structure engine). Audited via targeted reads of each major
class (`CFTSLiquidityPoolDetector`, `CFTSEqualLiquidityDetector`, `CFTSLiquiditySweepDetector`,
`CFTSLiquidityScoringEngine`, the main `CFTSLiquidityEngine`, and the query/diagnostics facades) rather
than one linear read, matching Programs 4 and 5's approach to their own largest files. Per PGM-06's own
text, this engine already holds the *reference* EventBus publish pattern Program 1 used as the template
for activating FVG and MarketContext — a positive prior signal for Phase 08, not a substitute for
verifying it directly.

## Files

- `progress.md` — running log of every action taken, in execution order, with evidence for each.
