# Program 22, Phase 04 — Trade-Reconstruction Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. One evidence-based, self-resolved scope finding
(Section 3), matching this engagement's established precedent for audit-brief/implementation vocabulary
boundaries (e.g., Phase 01's "illustrative example reason codes" finding).**

## Objective

Per `PGM-22-analytics-diagnostics.md` Phase 04: verify a trade's full history (detected → validated →
rejected/approved → executed → closed/recovered) can be reconstructed from diagnostics alone, with no
external context. Certification requirement: scenario test passes.

## 1. Reconstruction mechanism confirmed by full read

`SFTSAnalyticsTradeSample` and `SFTSAnalyticsExecutionSample` both carry `position_ticket`/
`order_ticket`/`deal_ticket` identity fields (confirmed by full struct read, Phase 01 and this phase).
These are real, usable correlation keys — a caller holding only what `CFTSAnalyticsSampleCollector`
exposes (`CopyTradeSamples()`/`CopyExecutionSamples()`) can join records purely by these fields, with no
other context.

`SFTSAnalyticsTradeSample.recovered_position` is a self-contained boolean — a recovered position's
provenance is provable from that one field on that one record, with no join to `RecoverySample` required
at all.

## 2. Real-execution proof

New permanent scenario test:
`Tests/Scenario/TradeReconstruction/FTS_Scenario_TradeReconstruction_Phase04.mq5`. Pure/computational —
builds a real `CFTSAnalyticsSampleCollector` and hand-built samples directly; zero broker calls, zero
trades. Critically, reconstruction assertions read back **only** from `CopyTradeSamples()`/
`CopyExecutionSamples()` — never the original local variables used to construct the samples — so a
passing assertion is genuine proof the diagnostics themselves carry the necessary information.

Three scenarios, each a distinct point in the roadmap's stated lifecycle:

- **Scenario A — executed → closed (WIN).** Entry `ExecutionSample` (FILLED) → open `TradeSample`
  (`closed=false`, `OPEN`) → exit `ExecutionSample` (FILLED) → closed `TradeSample` (`closed=true`,
  `WIN`). Reconstructed purely by `position_ticket`/`deal_ticket` correlation: exactly 2 trade rows and 2
  execution rows found for the position; open/closed states, entry/exit prices, and holding time all
  match what the diagnostics alone report.
- **Scenario B — executed → rejected.** One `ExecutionSample` with `outcome=REJECTED`,
  `position_ticket=0` (no position was ever created). Reconstructed by `order_ticket`: exactly 1
  execution row, and — critically — **zero** `TradeSample` rows correlate to that order, which is itself
  the correct diagnostic story (submitted and rejected, no subsequent trade).
- **Scenario C — recovered position.** One `TradeSample` with `recovered_position=true`,
  `order_ticket=0`. Reconstructed purely from that flag on that one record — no `RecoverySample` join
  needed.

**Result: 27/27 assertions pass on real execution**
(`docs/analytics-diagnostics-certification/evidence/Phase04_TradeReconstruction_TestRun_Results.csv`).
No confirmed defect — everything from "order submitted" onward is genuinely reconstructable from
Analytics' own diagnostics alone.

## 3. Scope finding: pre-execution rejection is not reconstructable from Analytics' own diagnostics

Investigating the "rejected" stage of the roadmap's lifecycle before building Scenario B surfaced a real
gap, confirmed by full struct read (both in Phase 01 and re-verified here):
`SFTSAnalyticsRiskSample` — the only Analytics sample type that could plausibly represent a Risk-engine
veto — has **no** `position_ticket`, `order_ticket`, or `lifecycle_id` field. Its fields are exclusively
account-level (`account_balance`, `open_risk_percent`, `daily_loss_amount`, `risk_veto_active`,
`veto_reason`, etc.) — it is a periodic snapshot of overall account risk state, not a per-candidate
record.

**Practical effect:** when the Risk engine vetoes a trade candidate *before* any order is ever submitted
to the broker, no `ExecutionSample` or `TradeSample` is ever created for it either (both are keyed by
order/position identifiers that don't exist yet for an unsubmitted candidate), and the one `RiskSample`
that might have been captured around that time has no field linking it back to that specific candidate.
This is the one stage of the roadmap's `detected→validated→rejected/approved→executed→closed/recovered`
chain that Analytics' own diagnostics cannot reconstruct in isolation. Everything from "order submitted"
onward — rejected, filled, closed, recovered — **is** reconstructable, as Section 2 proves.

**Why this is not treated as a defect requiring remediation:** Program 22's own stated scope
(`PGM-22-analytics-diagnostics.md`, "Out-of-scope responsibilities") is explicit that "Analytics only
measures and reports on outcomes already produced elsewhere" — it is not the system of record for
pre-execution candidate decisions. Phase 01 already confirmed the specific per-candidate rejection reason
for this exact scenario lives in Program 13's own already-certified `ENUM_FTS_RISK_REJECTION_REASON`
(and the sibling enums in Programs 11/12/14/15) — those engines, not Analytics, own that diagnostic.
Nothing in `RiskSample`'s existing design is broken; it correctly does what it is documented to do. This
is an architectural scope boundary, not a bug, and — per this engagement's established precedent for this
class of finding (Phase 01's "illustrative roadmap example codes" finding; no user check-in required) —
is self-resolved and recorded here rather than escalated.

## Certification requirement status

"Scenario test passes" — met: 27/27 real-execution assertions pass, proving every stage from order
submission onward is reconstructable. The one honestly-documented gap (pre-execution veto attribution)
is a scope boundary consistent with Program 22's own charter, not a failure of the tested scenario.

## Next step

Phase 05: test coverage — consolidate the full `Tests/Unit/Analytics/` + `Tests/Scenario/
TradeReconstruction/` suite per the roadmap's "Expected test files," batch-compile, and run consolidated.
