# Program 5 — Market Structure Certification

Detailed phase-by-phase implementation tracking for Program 5, in the same style as prior programs. The
authoritative scope/phase definition lives in
`docs/institutional-roadmap/programs/PGM-05-market-structure.md` (11 phases); this folder tracks the
actual implementation work and evidence as it happens.

`MarketStructure/FTS_MarketStructureEngine.mqh` is 12,393 lines — the largest single file certified so
far. Given the scale, phases are audited via targeted reads of the specific classes/methods each audit
question concerns (`CFTSSwingDetector`, `CFTSStructureClassifier`, `CFTSStructureBreakDetector`, the main
`CFTSMarketStructureEngine`, and the query/diagnostics facades), rather than one linear top-to-bottom
read, matching how Program 4's two largest files (`TimeframeEngine`, `IndicatorEngine`) were handled.

## Files

- `progress.md` — running log of every action taken, in execution order, with evidence for each.
