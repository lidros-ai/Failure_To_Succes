# Program 12, Phase 06 — Freshness/Mixed-Cycle Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Verify entry from stale or mixed-analysis-cycle snapshots is
rejected," accepted against a passing constructed stale-snapshot scenario. Phase 03 already proved
the one *cross-object* mixed-cycle check (`order_block_analysis_cycle_id`/`snapshot_generation` must
equal `context_analysis_cycle_id`/`snapshot_generation`). This phase covers the remaining freshness
checks in the same validator function that Phase 03 did not individually exercise, and, in doing so,
surfaced one new asymmetry in the mixed-cycle coverage itself.

## 1. Full catalog of `FTSValidateEntryConfirmationEvidence()`'s freshness/mixed-cycle checks

Re-read in full this phase (Entry/FTS_EntryEngine.mqh lines 2353–2513). Beyond the identity/score
checks already covered in earlier phases, it enforces:

| # | Check | Field(s) | Category |
|---|---|---|---|
| 1 | Order Block committed | `order_block_committed` | Freshness (not provisional) |
| 2 | Order Block not terminal | `!order_block_terminal` | Freshness (not stale/dead) |
| 3 | Order Block not consumed | `!order_block_consumed` | Freshness (not already spent) |
| 4 | Context committed | `context_committed` | Freshness (not provisional) |
| 5 | Context current | `context_current` | Freshness (not stale) |
| 6 | Order Block ↔ context cycle match | `order_block_analysis_cycle_id`/`snapshot_generation` == `context_analysis_cycle_id`/`snapshot_generation` | **Mixed-cycle** (proven Phase 03) |
| 7 | FVG snapshot committed | `fvg_snapshot_committed` | Freshness (not provisional) |
| 8 | FVG snapshot current | `fvg_snapshot_current` | Freshness (not stale) |
| 9 | FVG snapshot valid | `fvg_snapshot_valid` | Freshness |
| 10 | Selected FVG not terminal (if any active) | `selected_fvg_state` ∉ {FILLED, INVALIDATED, EXPIRED} | Freshness |
| 11 | Selected FVG not invalidated | `!selected_fvg_invalidated` | Freshness |
| 12 | Selected FVG active | `selected_fvg_active` | Freshness |
| 13 | Selected FVG direction matches confirmation direction | `selected_fvg_direction` vs `confirmation_direction` | Directional consistency (adjacent concern) |

**Checks 1, 4, 7 were confirmed correct this phase** (Scenarios D, F, I) — not previously exercised by
any earlier phase's test. **Checks 2, 3, 5, 8, 9, 10, 11, 12, 13 were also confirmed correct this
phase** (Scenarios B, C, E, G, H, J, K, L, M1/M2) — the full freshness surface the roadmap's own
"stale... snapshot" language describes.

## 2. New discovery: FVG-context mixed-cycle asymmetry (Scenario N)

Check 6 (order_block ↔ context cycle match) is the **only** cross-object cycle-identity check the
validator performs. **`fvg_snapshot_generation` is independently validated for non-zero and
freshness (checks 7–9), but is never cross-checked against `context_snapshot_generation` or
`order_block_snapshot_generation`.** Scenario N constructs otherwise-fully-valid evidence with
`fvg_snapshot_generation = context_snapshot_generation + 1` (order_block and context still correctly
matched to each other) and confirms `FTSValidateEntryConfirmationEvidence()` **accepts** it — real,
direct proof of the gap.

**Why this is not reachable in production:** `CFTSEntryConfirmationAdapter::BuildEvidence()` (read in
full in Phase 01) sources every FVG field (`fvg_snapshot_id`, `fvg_snapshot_generation`,
`fvg_snapshot_fingerprint`, `fvg_generated_time`, `fvg_snapshot_committed`, `fvg_snapshot_current`,
`fvg_snapshot_valid`) from `confirmation.context_evidence.fvg_*` — **the same nested struct** that
also supplies `context_analysis_cycle_id`/`context_snapshot_generation`. Since both are read from one
shared object at one point in time, they cannot actually diverge through the real production
pathway — the invariant holds by construction, not by validation.

**Classification: Architecture concern, not a confirmed defect** — the same category as Phase 02's
`CFTSEntryCandidateBuilder::RefreshExpiration()` finding (a safety property that holds today purely
because of how the one real caller happens to source its data, not because the callee validates its
own invariant). `FTSValidateEntryConfirmationEvidence()` is a free function callable with any
hand-built or future-refactored `SFTSEntryConfirmationEvidence`, not only the one the real adapter
produces — nothing stops a different or future caller from independently setting `fvg_snapshot_generation`
and creating exactly the mixed-provenance state the validator's own name promises to prevent. **Not
escalated to the remediation register** — unlike REM-P12-001 (reachable through a `Validate()`-accepted
production configuration), this gap requires bypassing the one real evidence-construction path
entirely, which is a materially different (and currently entirely theoretical) risk profile. Recorded
here for visibility; no remediation sought or performed this phase.

## 3. Real execution: `Tests/Unit/Entry/FTS_Test_Entry_FreshnessMixedCycle_Phase06.mq5`

New permanent test, 15 scenarios against the real `FTSValidateEntryConfirmationEvidence()` function
(reusing and extending Phase 03's fixture pattern, now including a non-terminal selected FVG so every
individual freshness field can be independently broken):

- **A**: fully-valid baseline (with an active selected FVG) passes.
- **B–D**: Order Block terminal / consumed / not-committed, each independently rejected.
- **E–F**: context not-current / not-committed, each independently rejected.
- **G–I**: FVG snapshot not-current / not-valid / not-committed, each independently rejected.
- **J–L**: selected FVG terminal-state (FILLED) / invalidated / inactive, each independently rejected.
- **M1–M2**: BUY-with-bearish-FVG and SELL-with-bullish-FVG directional conflicts, both rejected.
- **N**: the discovery-item proof — FVG/context cycle mismatch **accepted** by the validator (proves
  the gap).
- **O**: regression guard — the Phase 03 OB-vs-context mixed-cycle rejection still fires correctly.

**Result: 16/16 assertions pass on real execution**, first run, no harness issues (`terminal64.exe`,
EURUSD H4), archived at
`docs/entry-lifecycle-certification/evidence/Phase06_FreshnessMixedCycle_TestRun_Results.csv`.

## 4. Summary of Phase 06 findings

| Finding | Classification |
|---|---|
| 9 individual freshness checks (Order Block commit/terminal/consumed, context commit/current, FVG snapshot commit/current/valid, selected-FVG terminal/invalidated/active) | **Confirmed correct**, real execution proof (this phase) |
| Directional consistency (selected FVG vs confirmation direction) | Confirmed correct, real execution proof (this phase) |
| OB-vs-context mixed-cycle guard | Confirmed correct (Phase 03), reconfirmed as a regression guard this phase |
| FVG-vs-context mixed-cycle asymmetry | **Architecture concern, not a confirmed defect** — real gap at the validator level, unreachable via the one real production caller; not remediated, not escalated to the remediation register |

No confirmed defect found this phase. No production code was modified.

---

## Artifacts produced

- This report.
- `Tests/Unit/Entry/FTS_Test_Entry_FreshnessMixedCycle_Phase06.mq5` (new permanent test, 16/16 assertions pass).
- `docs/entry-lifecycle-certification/evidence/Phase06_FreshnessMixedCycle_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 12 Phase 07 (test coverage) is next per the roadmap's own phase table — batch-compiling and
consolidating the full `Tests/Unit/Entry/` + `Tests/Scenario/SetupExpiringBeforeRetracement/` suite
built across Phases 02–06 into one recorded pass/fail run. Per this engagement's standing methodology,
Phase 07 requires fresh explicit user approval before starting.
