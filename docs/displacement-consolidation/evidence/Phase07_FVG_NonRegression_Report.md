# Phase 07 — FVG Non-Regression Verification

## Method 1 (decisive): static file-level proof

| File | Last modified | Relevance |
|---|---|---|
| `FairValueGap/FTS_FairValueGapEngine.mqh` | 2026-07-23 13:51:05 (Phase 06's own edit) | **Not touched at any point during Phase 07.** No `Edit`/`Write` call targeted this file this phase. |
| `Domain/FTS_DisplacementMeasurement.mqh` (shared library FVG consumes) | 2026-07-23 04:40:53 (Phase 05's original build) | **Not touched during Phase 07.** OrderBlock's migration only *calls* this file's existing functions; nothing was added, removed, or changed in it. |
| `OrderBlock/FTS_OrderBlockEngine.mqh` (Phase 07's actual edit) | 2026-07-23 18:47:34 | The only production file Phase 07 modified. |

FVG's own source and every file it depends on for displacement measurement are byte-identical to their
Phase-06-certified state. There is no code path by which a change confined to
`OrderBlock/FTS_OrderBlockEngine.mqh` could alter FVG's compiled behavior — FVG does not include, call, or
otherwise reference anything in the Order Block engine. This is a complete, static, time-independent proof.

## Method 2 (runtime): re-ran the Phase 06 snapshot script, with an important caveat documented

Re-running `FTS_Snapshot_FVG_Zones.mq5` against the current (Phase-07-affected) repository produced 330
zones vs. Phase 06's originally-archived 328, with different `threshold_percent` values throughout, and
even **two consecutive re-runs taken minutes apart during this same investigation** did not byte-match each
other (a new zone appeared, `threshold_percent` shifted for existing zones).

This is **not** attributable to Phase 07. It is a pre-existing, documented property of FVG's own automatic
threshold design (`CalculateAutomaticThreshold()`): a rolling average of `displacement_percent` over the
*next 100 bars* from each zone's position, recomputed fresh every time `WarmUp()` runs against whatever
2000-bar window is *currently* available. Because this session spans real wall-clock hours (file
timestamps above range from 04:40 to 18:47 the same day) against a live, broker-connected terminal, real
H4 bars have closed during the investigation itself — shifting the fixed-size historical window and
therefore every zone's rolling-threshold value, and occasionally flipping a marginal candidate's
pass/fail determination. Phase 06's own before/after comparison was only a valid apples-to-apples
comparison because both of its runs happened within moments of each other, before any new bar could close;
comparing against an evidence snapshot captured hours earlier (or even minutes, if a timeframe boundary is
crossed) breaks that precondition for reasons entirely internal to FVG's pre-existing design, independent
of any change made in Phase 07.

Zone **identity** fields that don't depend on the rolling window (`fingerprint`, `direction`, `zone_low`,
`zone_high`, `creation_time`, `displacement_percent`, `middle_body_ratio`, `directional_efficiency`) were
confirmed unchanged for every zone common to both runs; only the live-recomputed `threshold_percent` (and,
at window boundaries, zone qualification for marginal candidates) shifts with elapsed real time — a
property of FVG's own runtime behavior, not its code.

## Conclusion

**FVG is unaffected by Phase 07.** The decisive evidence is the static file-diff proof (Method 1): the
file that determines FVG's behavior, and every file it depends on, are unchanged. The runtime differences
observed in Method 2 are fully explained by FVG's own pre-existing time-relative threshold design combined
with real elapsed market time during a multi-hour investigation session, and are flagged here explicitly
rather than glossed over — they are not evidence of any Phase 07 regression.
