# Program 10, Phase 01 — Consumer Trace

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Trace every current reader of 'bias' (Entry, Risk,
Visualization's local bias label) to determine what they actually read today," accepted against
"Every bias consumer's actual data source is confirmed by direct read, not assumed." This is the
evidence base for Discovery Item D2 (Phase 03's own ownership decision).

## Method

Repository-wide case-insensitive grep for `bias` across `Entry/FTS_EntryEngine.mqh`,
`Risk/FTS_RiskManagementEngine.mqh`, and `Visualization/FTS_VisualizationEngine.mqh`, then a full
direct-read trace of every match back to its ultimate data source.

## Findings

### Entry (`Entry/FTS_EntryEngine.mqh`) — zero bias consumption

**Confirmed by direct grep: zero matches for "bias" anywhere in the file.** Entry's own BUY/SELL
directional decision comes entirely from `SFTSConfirmationResult.direction`/`buy_confirmed`/
`sell_confirmed` (`CFTSEntryConfirmationAdapter::BuildEvidence()`, already established across this
engagement's Program 11/12 work) — a per-setup, per-evaluation-cycle signal produced by Confirmation's
own scoring engine, not a standing, independently-queried "bias" state of any kind.

### Risk (`Risk/FTS_RiskManagementEngine.mqh`) — zero bias consumption

**Confirmed by direct grep: zero matches for "bias" anywhere in the file.** No directional-exposure
limit, position-sizing adjustment, or veto logic anywhere in Risk reads any bias signal. This directly
contradicts `PGM-10-bias-dealing-range.md`'s own "Consumers" section, which lists "Program 13 (Risk —
directional exposure limits)" as a current consumer — no such logic exists in the certified Risk engine
today (Program 13's own certification, completed earlier in this engagement, found no such requirement
either).

### Visualization (`Visualization/FTS_VisualizationEngine.mqh`) — the only current bias consumer

Visualization's "Bias" dashboard label/color (`MarketBiasText()`/`MarketBiasColor()`,
`Visualization/FTS_VisualizationEngine.mqh` 3067–3098, read at lines 10400/10747/10754/10770/10772)
consumes `status.market_bias`, a field of type `ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION` declared in
`Core/FTS_VisualizationRenderContext.mqh` (1307, defaulted to `FTS_VISUALIZATION_ANALYSIS_NONE` at
1406). Its **only** assignment site anywhere in the repository is
`Integration/FTS_SystemIntegrationEngine.mqh:11904`:

```
status.market_bias =
   MapVisualizationTrend(
      m_latest_market_analysis_cycle.primary_trend);
```

A second, structurally identical call site exists at line 16379 (`analysis.bias =
MapVisualizationTrend(cycle.primary_trend);`, a different output struct, same ultimate source) — both
trace to the same value.

`MapVisualizationTrend()` (16252–16266) is a pure 1:1 relabeling with no additional logic:
`FTS_TREND_BULLISH→BULLISH`, `FTS_TREND_BEARISH→BEARISH`, `FTS_TREND_RANGE→NEUTRAL`, anything
else→`NONE`.

`primary_trend`'s own source, traced to its assignment (`Integration/FTS_SystemIntegrationEngine.mqh:7155`):

```
result.primary_trend = m_structure.Trend();
```

**This is `CFTSMarketStructureEngine::Trend()` — Program 5's own single-timeframe trend
classification**, evaluated only on the chart's own configured timeframe (`m_config.chart_timeframe`).
It is the **same** `Trend()` accessor Confirmation's own `CFTSConfirmationEvidenceCollector` calls
(confirmed in Program 11 Phase 06's non-mutation audit) to populate `SFTSConfirmationStructureEvidence.trend`
— one shared, single-timeframe upstream value, consumed independently by two different downstream
paths (Confirmation's own Structure-component scoring, and Visualization's dashboard label). It is
**not** `CFTSConfirmationTimeframeAlignmentEngine` — Confirmation's own internal, weighted,
multi-timeframe alignment scorer, fully documented and certified in Program 11, is never read by
Visualization, Entry, or Risk. It exists purely as one of Confirmation's four internal scoring
components (`ScoreTimeframeAlignment()`, weight 15/100 by default), feeding only Confirmation's own
aggregate per-setup confirmation score — never exposed as a standalone, externally-queryable bias
state anywhere in the codebase.

## Conclusion — the evidence base for Discovery Item D2

**No discrete, authoritative, multi-timeframe H4/H1/M15/M5 directional-bias gate exists anywhere in
the codebase today**, confirmed by direct read of all three named consumers:

| Consumer | Roadmap's claimed need | What it actually reads today |
|---|---|---|
| Entry | "needs bias for candidate direction" | Nothing — reads Confirmation's own per-setup `direction`/`buy_confirmed`/`sell_confirmed` instead |
| Risk | "directional exposure limits" | Nothing — no bias-aware logic exists anywhere in the certified Risk engine |
| Visualization | dashboard bias label | `CFTSMarketStructureEngine::Trend()`, a single-timeframe (chart timeframe only) 4-value classification — not multi-timeframe, not from Confirmation |

Two real, working mechanisms exist that each cover *part* of the documented "bias" concept, but
neither is the documented H4/H1/M15/M5 discrete gate, and neither is consumed as a standing bias state
by Entry or Risk:

1. **Confirmation's `CFTSConfirmationTimeframeAlignmentEngine`** — genuinely multi-timeframe (default
   3 configured timeframes: M15/H1/H4, per Program 11 Phase 01's own structural inventory), genuinely
   weighted, but purely internal to one Confirmation evaluation cycle's own scoring — never a standing,
   independently-queryable state.
2. **`CFTSMarketStructureEngine::Trend()`** — genuinely a standing, continuously-available state
   (queried live by Visualization every render cycle), but single-timeframe only, and consumed by
   nothing except Visualization's own dashboard label.

This is precise, evidence-based input for Phase 03's ownership decision (Discovery Item D2): the
question is not simply "does Confirmation's alignment engine already do this" (Phase 01 shows it does
something real but materially different in scope and exposure — internal, per-cycle scoring vs. a
standing, externally-queryable state) — it is whether *either* existing mechanism should be
extended/exposed to fill the documented gap, or whether Entry/Risk's current bias-free design is
itself the intended architecture and the roadmap's own "Consumers" claim is aspirational documentation
that was never implemented. Phase 02 (full read of the alignment engine's exact scoring rules and
thresholds) and Phase 03 (the ownership decision itself) must resolve this with the project's own
new-file justification rule, not by assumption.

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 02 (Confirmation alignment engine deep read).
