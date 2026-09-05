# Program 8, Phase 04 — Invalidation Policy Audit

**Status: COMPLETE (2026-07-25). No confirmed defect; policy confirmed correct by design and by real
execution.**

## Objective

Per `PGM-08-fair-value-gap.md`: "Confirm `invalidate_on_full_fill` is the correct policy, not just the
only one," accepted against "Policy decision justified against real Confirmation/Entry consumption
needs," certification requirement "N/A (audit) or compile-clean if revised."

## 1. Key finding: the flag does not gate actionability at all

Re-reading `UpdateZoneLifecycle()`'s full-fill branch precisely: `zone.active=false` and
`zone.state=FTS_FVG_STATE_FILLED` are **both set unconditionally**, before the
`if(m_config.invalidate_on_full_fill)` block that separately sets `zone.invalidated`/
`invalidation_time`/`terminal_reason`. Since `IsTerminal()` already returns `true` via
`state==FTS_FVG_STATE_FILLED` alone, and `IsActionable()` requires `!IsTerminal()`, **a fully-filled
zone is excluded from active/actionable classification regardless of this flag's value.**

Consequently, `invalidate_on_full_fill`'s only observable effects are:
1. Whether `zone.invalidated`/`invalidation_time`/`terminal_reason` get populated.
2. Whether `PublishCommittedZoneEvents()` additionally fires `FTS_EVENT_FVG_INVALIDATED` alongside
   `FTS_EVENT_FVG_FILLED` on the same closed bar (per Phase 01's own finding).

## 2. Real execution proof

Built `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_InvalidationPolicy_Phase04.mq5` — runs `WarmUp()`
twice against **identical** real historical data (300 real H4 bars), once with
`invalidate_on_full_fill=true` and once with it `false`. **21/21 assertions pass, first run.** Archived
at `docs/fair-value-gap-certification/evidence/Phase04_InvalidationPolicy_TestRun_Results.csv`.

- `zone_count`, `active_count` (both raw and cross-checked against the published snapshot's own
  `active_count`), `fully_filled_count`, and the summed `fill_percent` checksum across all zones are
  **byte-identical** between the two runs.
- Real fully-filled zones exist in this dataset (non-vacuous — the comparison below isn't trivially
  satisfied by zero fills).
- With the policy **on**: `invalidated_count` exactly equals `fully_filled_count` (every fully-filled
  zone is also marked invalidated, none more, none fewer).
- With the policy **off**: `invalidated_count` is exactly `0` (never fires independently of the flag).

This confirms the static-trace finding with real execution: toggling `invalidate_on_full_fill` changes
only the `invalidated` metadata/event surface, never the actionable-zone population any consumer would
actually query.

## 3. Policy correctness judgment

Per Program 11's own consumption trace (Confirmation reads FVG only via the published
`SFTSConfirmationContextEvidence` aggregate counts — `bullish_fvg_count`/`bearish_fvg_count`/
`active_fvg_count`/`dealing_range_available` — sourced from the same `IsActionable()`-driven snapshot
counters this test exercised directly) and Program 8's own "Consumers" list (Confirmation, and
Visualization read-only), **no currently-audited consumer branches on `zone.invalidated` as distinct
from `zone.fully_filled`.** Given that:

- The flag's only real effect is an additional EventBus notification and descriptive metadata, not a
  decision-relevant behavioral gate.
- A fully-filled Fair Value Gap has had its entire imbalance absorbed by confirmed price action — it no
  longer represents unexecuted institutional order flow, matching standard SMC/ICT theory that a fully
  mitigated FVG is considered closed/invalidated, not merely "filled and still notionally live."
- The shipped default (`invalidate_on_full_fill=true`) additionally marks this semantically meaningful
  terminal state and fires the corresponding EventBus event for any future consumer that might want to
  react to it specifically — at zero cost to current actionability logic, which is already correct
  either way.

**`invalidate_on_full_fill=true` is confirmed the correct policy**, not merely the only one available.
No revision is warranted; no production code changed in this phase.

## 4. Conclusion

**No confirmed defect.** The invalidation policy is justified against real consumption needs: it adds
semantically correct terminal-state metadata and event notification without altering the
already-correct actionability gate that governs what any real consumer (Confirmation, Visualization)
actually observes.

---

## Artifacts produced

- This report.
- `Tests/Unit/FairValueGap/FTS_Test_FairValueGap_InvalidationPolicy_Phase04.mq5` (new permanent test
  file, 21 assertions).
- `docs/fair-value-gap-certification/evidence/Phase04_InvalidationPolicy_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-08-fair-value-gap.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 05 (overlap policy audit).
