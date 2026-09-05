# Program 12, Phase 05 — Duplicate-Entry Prevention Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-12-entry-lifecycle.md`: "Verify a setup cannot produce more than one entry," accepted
against "repeated evaluation of the same setup never re-enters." Phase 01 located
`CFTSEntryDuplicateDetector` but did not read it in structural depth. This phase performed the full
audit.

## 1. Full read: `CFTSEntryDuplicateDetector` (Entry/FTS_EntryEngine.mqh 6742–7084)

`IsDuplicate()` scans persisted candidate history **newest-first** and flags a duplicate via any
**one** of four independent criteria, after first requiring the stored candidate be "comparable"
(`IsComparable()`: valid, same symbol/timeframe, not `CANCELLED`/`ARCHIVED` state, and within
`duplicate_lookback_bars` age of the reference time) and the **same direction** as the incoming
candidate (opposite-direction setups on the same symbol/timeframe are never duplicates of each
other, by design):

1. Matching `context_fingerprint` (non-empty) + same direction.
2. Matching `confirmation_id` (non-zero).
3. Matching `order_block_id` (non-zero) + materially equal entry price (within half a point,
   `PricesEqual()`).
4. Matching `evidence_time` + materially equal entry price.

The caller (`CFTSEntryEngine::Evaluate()` → `CFTSEntryCandidateBuilder::Build()`) always passes the
**full, unfiltered persisted candidate array** (`m_candidates`) as history — confirmed by direct read
of the call site (line 10148–10150) — so there is no additional pre-filtering scoping concern beyond
what `IsComparable()`/`IsDuplicate()` themselves apply. `CommitCandidate()` (line 8894–8945) has **no
eviction logic** — it hard-fails once the 2,000-candidate cap is reached rather than silently
overwriting old entries — so there is no risk of an active candidate being evicted out of history
before its own lookback window naturally expires.

**All four criteria, the direction-based scoping, and the `CANCELLED`/`ARCHIVED` exclusion are
confirmed correct by real execution this phase** (§3).

## 2. The confirmed, config-dependent gap

`SFTSEntryEngineConfig::Validate()` independently enforces `duplicate_lookback_bars >= 1` and
`expiration_bars >= 1`, but **never cross-validates the two against each other** — confirmed by a full
re-read of `Validate()` (lines 949–1177) this phase, finding no such check anywhere among its 12
individual field checks.

**Why this matters:** `IsComparable()`'s lookback-age filter and a candidate's own expiration are two
independent clocks measured against the same `expiration_bars`-vs-`duplicate_lookback_bars` pair. The
shipped default (`duplicate_lookback_bars=20`, `expiration_bars=5` — Entry/FTS_EntryEngine.mqh lines
43–44) is safe *only* because lookback comfortably exceeds expiration: a candidate always expires
(and is excluded from history comparison for an unrelated reason — expiry itself doesn't remove it
from `m_candidates`, but a genuinely still-*live* duplicate can only exist while ACTIVE, which never
outlives 5 bars) well before it could ever fall outside the 20-bar lookback window. **Nothing in the
code enforces this relationship.** If `duplicate_lookback_bars` is configured smaller than
`expiration_bars` (e.g. lookback=3, expiration=10), a candidate that is still genuinely `ACTIVE` (not
yet expired — 5 < 10) but older than 3 bars becomes invisible to `IsComparable()`'s lookback filter,
and an exact duplicate of it (matching all four criteria, including `confirmation_id`) passes through
`IsDuplicate()` undetected.

**Classification: Confirmed defect, config-dependent — not architecturally hard-coded.** Matching the
precedent set by Program 13 Phase 04's grid-prevention finding (a shipped-safe default that a
permitted, `Validate()`-accepted reconfiguration can undermine), this is real and reachable, not
merely theoretical — proven by direct construction in Scenario G (§3). Unlike that precedent, this is
a **validation-completeness gap** (the two individually-valid fields interact in a way `Validate()`
doesn't check) rather than an inherent, expected trade-off of relaxing a single safety knob — closer
in character to the validation-completeness gaps Program 3 found and fixed in the shared configuration
layer. Recorded as **REM-P12-001** in a new `docs/entry-lifecycle-certification/remediation-register.md`
(mirroring Programs 9/13's own register format). **Not remediated automatically** — a fix decision is
being sought from the user before any code change, matching this engagement's standing process for
every previously-confirmed defect (REM-001/002, REM-P13-001/002).

## 3. Real execution: `Tests/Unit/Entry/FTS_Test_Entry_DuplicateDetection_Phase05.mq5`

New permanent test, 9 scenarios against the real `CFTSEntryDuplicateDetector` class:

| Scenario | Proves |
|---|---|
| A | Criterion 2 (`confirmation_id` match) detects a duplicate |
| B | Criterion 1 (`context_fingerprint` + same direction) detects a duplicate, independent of confirmation_id/order_block_id |
| C | Criterion 3 (`order_block_id` + equal price) detects a duplicate, independent of confirmation_id/context |
| D | Criterion 4 (`evidence_time` + equal price) detects a duplicate, independent of the other three |
| E | Opposite direction on otherwise-identical candidates is correctly **not** a duplicate |
| F | A near-expiry (age 4/5 bars) still-live duplicate is correctly caught under the shipped default — the 20-vs-5 safety margin confirmed concretely, not just by comparing constants |
| **G** | **The discovery-item proof** — `Validate()` accepts a lookback=3/expiration=10 misconfiguration; a still-ACTIVE (age 5, not yet expired) exact-`confirmation_id` duplicate is **not detected** |
| H | A candidate genuinely beyond a *correctly-configured* lookback window is correctly not flagged (the boundary itself works as designed) |
| I | `ARCHIVED`-state stored candidates are excluded from comparison (defensively coded; Phase 02 confirmed this state is never actually produced anywhere in this file) |

**Result: 16/16 assertions pass on real execution**, first run, no harness issues (`terminal64.exe`,
EURUSD H4), archived at
`docs/entry-lifecycle-certification/evidence/Phase05_DuplicateDetection_TestRun_Results.csv`.

## 4. Summary of Phase 05 findings

| Finding | Classification |
|---|---|
| 4-criteria duplicate detection, direction scoping, `CANCELLED`/`ARCHIVED` exclusion | **Confirmed correct**, real execution proof |
| Full unfiltered history passed to the detector; no eviction risk | Confirmed correct by direct read |
| `duplicate_lookback_bars` vs `expiration_bars` cross-field gap | **Confirmed defect (REM-P12-001), config-dependent — RESOLVED same session.** Safe under shipped default, real and reachable when misconfigured; user selected immediate remediation |

---

## Addendum — REM-P12-001 resolved same session

The user was asked whether to fix REM-P12-001 immediately or defer it, and selected immediate
remediation. A cross-field check was added to `SFTSEntryEngineConfig::Validate()`:

```
if(duplicate_lookback_bars < expiration_bars)
  {
   error_message = "Duplicate lookback must be at least as long as the expiration window.";
   return(false);
  }
```

Since every component that owns a config (including `CFTSEntryDuplicateDetector::Initialize()`
itself) calls `configuration.Validate()` before accepting it, this one gate closes the gap everywhere
at once. Compile-verified clean (0 errors/0 warnings) on the engine itself and all 4 permanent Entry
test files. `FTS_Test_Entry_DuplicateDetection_Phase05.mq5`'s Scenario G was rewritten to assert the
fixed behavior (misconfiguration now rejected) plus a new Scenario G2 confirming the
`lookback == expiration` boundary remains accepted — **17/17 assertions pass**. A regression
spot-check re-run of `FTS_Scenario_SetupExpiringBeforeRetracement.mq5` (exercises `Validate()` via
several components' default-config paths) confirms no disturbance to shipped-default behavior — still
24/24 pass. Full detail in `docs/entry-lifecycle-certification/remediation-register.md`.

---

## Artifacts produced

- This report.
- `docs/entry-lifecycle-certification/remediation-register.md` (new — REM-P12-001 opened and resolved).
- `Entry/FTS_EntryEngine.mqh` (modified — `SFTSEntryEngineConfig::Validate()` cross-field check added).
- `Tests/Unit/Entry/FTS_Test_Entry_DuplicateDetection_Phase05.mq5` (new permanent test, 17/17 assertions pass post-fix).
- `docs/entry-lifecycle-certification/evidence/Phase05_DuplicateDetection_TestRun_Results.csv` (pre-fix, 16/16).
- `docs/entry-lifecycle-certification/evidence/REM-P12-001_Remediation_TestRun_Results.csv` (post-fix, 17/17 + 24/24 regression spot-check).
- `docs/institutional-roadmap/programs/PGM-12-entry-lifecycle.md` and `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

REM-P12-001 is resolved; no open confirmed defect remains in Program 12's remediation register.
Program 12 Phase 06 (freshness/mixed-cycle audit) is next per the roadmap's own phase table. Per this
engagement's standing methodology, Phase 06 requires fresh explicit user approval before starting.
