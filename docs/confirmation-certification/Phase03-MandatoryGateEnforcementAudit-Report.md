# Program 11, Phase 03 — Mandatory-Gate Enforcement Audit

**Status: COMPLETE (2026-07-25). One confirmed defect opened and RESOLVED same session: REM-P11-001.**

## Objective

Per `PGM-11-confirmation.md`: "Verify each gate genuinely blocks a setup when failed, regardless of
score," accepted against "A constructed high-score, single-failed-gate setup is correctly rejected,
for every gate," with certification requirement "Unit test per gate passes."

## 1. Scope carried forward from Phase 02

Phase 02 found only 4 of the roadmap's ~15 named mandatory gates are wired into
`CFTSConfirmationScoringEngine`'s scoring/veto mechanism: Structure ("confirmed BOS/CHOCH"),
Liquidity ("liquidity event"), Order Block, and Timeframe Alignment — plus three narrower,
conditionally-enforced context-level checks (fresh committed snapshots, structural range/
premium-discount self-consistency, entry-zone/FVG-direction compatibility). Phase 03's job is to
prove — with a real, constructed, high-score test, not just static trace — that each of these
actually rejects when it should, "regardless of score."

## 2. Method

Built `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5`, testing
`CFTSConfirmationScoringEngine::Evaluate()` directly with hand-constructed evidence fixtures (the same
"engine-isolated fixture" pattern used in Program 13 Phase 03 and Program 12 Phase 05). Design: build
a scenario where 3 of the 4 scoring components are at maximum score (Structure=35, Liquidity=25,
Order Block=25, Timeframe Alignment=15 — default weights sum to 100), and the 4th is deliberately
marked contradictory/vetoed while **still carrying its own maximum underlying evidence quality**. This
isolates whether the mechanism is a genuine score-independent veto, or merely a fixed penalty a high
enough aggregate score can outweigh. Every fixture was built to satisfy the real
`FTSValidateConfirmationXxxEvidence()` validators (re-read in full this phase), not simplified past
what production evidence must look like.

## 3. Test results (real execution via `terminal64.exe`, EURUSD H4)

**31/31 assertions pass.** Archived at
`docs/confirmation-certification/evidence/Phase03_MandatoryGateEnforcement_TestRun_Results.csv`.

| # | Gate | Test | Result |
|---|---|---|---|
| A | **Structure** ("confirmed BOS/CHOCH") | Structure hard-veto injected, other 3 components maxed (positive control) | **REJECTED regardless of score** — `structural_veto=true` short-circuits `ResolveFinalDecision()` before the threshold is even evaluated. Gate works exactly as the roadmap requires. |
| B | **Liquidity** ("liquidity event") | Liquidity marked `contradictory=true`, its own underlying evidence still maxed, other 3 components maxed | Score computes to exactly **60.0** (100 positive − 40 penalty: liquidity's own 20-point penalty plus the aggregate contradiction component's independent 20-point penalty for the same flag) — **still `>=` the 60.0 threshold → CONFIRMED.** Liquidity never independently vetoes (`hard_veto` is hard-coded `false` in `ScoreLiquidity()`). **Defect (REM-P11-001).** |
| C | **Order Block** | Order Block marked `contradictory=true`, same pattern | Same result: score 60.0, **CONFIRMED**. `hard_veto` hard-coded `false` in `ScoreOrderBlock()`. **Defect (REM-P11-001).** |
| D | **Timeframe Alignment** | Alignment marked `FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY`, `alignment_score` still 1.0, other 3 maxed | Same result: score 60.0, **CONFIRMED**. `hard_veto` hard-coded `false` in `ScoreTimeframeAlignment()`. **Defect (REM-P11-001).** |
| E | Baseline sanity | All 4 components maxed, none contradictory | Score exactly 100.0, CONFIRMED BUY — validates the fixtures themselves compute the expected weighted contributions before trusting B/C/D's arithmetic. |
| F | Fresh committed snapshot / context validity | Minimal valid `SFTSConfirmationContextEvidence` | `Validate()` passes. |
| G | Structural range / premium-discount self-consistency | `dealing_range_available=true` with `equilibrium_price` outside `[low,high]` vs. a consistent control | Inconsistent case correctly fails `Validate()` with "Committed premium/discount context is invalid."; consistent case correctly passes. Gate works as designed (conditional self-consistency, not a directional-favorability check — see Phase 02 §9 item 2). |
| H/I | Entry zone (`DirectionallyCompatible`) | Active bearish FVG vs. BUY/SELL confirmation direction | BUY correctly incompatible, SELL correctly compatible. Gate works as designed. |

## 4. Confirmed defect: REM-P11-001

**Liquidity, Order Block, and Timeframe Alignment are not independent mandatory gates.** Direct code
read of all four `Score*()` methods (`Confirmation/FTS_ConfirmationEngine.mqh` 10,014–10,642) shows
only `ScoreStructure()` conditionally sets `hard_veto` from evidence; `ScoreLiquidity()`,
`ScoreOrderBlock()`, and `ScoreTimeframeAlignment()` each hard-code `hard_veto = false`
unconditionally. `ResolveFinalDecision()` only produces an unconditional, score-independent rejection
via Structure's own veto (directly, or via the aggregate `contradiction` component, whose own
`hard_veto` is itself inherited only from `structure.hard_veto`). A "failed" Liquidity/Order
Block/Timeframe Alignment gate costs only a flat `contradiction_penalty` (default 20.0, applied
twice — once as the component's own penalty, once via the aggregate contradiction component's
independent count of that same flag) subtracted from the aggregate score — not a veto. Confirmed
reachable under the **shipped default configuration**, not a misconfiguration-dependent edge case:
the constructed scenario's score lands at exactly 60.0 against a 60.0 threshold, passing by the
narrowest possible margin under current default numbers.

This directly conflicts with `PGM-11-confirmation.md`'s own stated purpose ("a high score must never
override a failed mandatory gate") for 3 of the 4 gates the Scoring Engine actually implements. Full
detail, evidentiary basis, and severity assessment recorded in
`docs/confirmation-certification/remediation-register.md` as **REM-P11-001**.

## 5. Remediation (same session)

User selected immediate remediation. Added `liquidity_has_veto_authority`/
`order_block_has_veto_authority`/`timeframe_alignment_has_veto_authority` config toggles (default
`true`), mirroring `structure_has_veto_authority` exactly, and wired each into its `Score*()` method's
`hard_veto` assignment. **A second, independently-discovered bug had to be fixed for this to actually
work**: each method's `AppendRejection()` call also hardcoded a literal `false` for `hard_veto` —
a value distinct from the breakdown field, and the one that actually drives
`result.hard_veto_count` — so fixing only the breakdown field would have been silently ineffective.
Both fixes compile-verified clean (engine + both transitive consumers, `Entry/FTS_EntryEngine.mqh` and
`Integration/FTS_SystemIntegrationEngine.mqh`). The permanent test was rewritten to assert the fixed
behavior (tests B/C/D now expect REJECTED) and extended with a new Test J proving the authority
toggle's opt-out path still works (`liquidity_has_veto_authority=false` reproduces the old
soft-penalty-only behavior on purpose) — **38/38 assertions pass**, real execution via
`terminal64.exe`. Full fix detail in `docs/confirmation-certification/remediation-register.md`
(REM-P11-001, status RESOLVED).

## 6. Summary

| Gate | Enforcement verdict |
|---|---|
| Structure ("confirmed BOS/CHOCH") | **Confirmed correct** — score-independent veto works as designed |
| Liquidity ("liquidity event") | **Fixed (REM-P11-001)** — now an independent gate via `liquidity_has_veto_authority` (default true) |
| Order Block | **Fixed (REM-P11-001)** — now an independent gate via `order_block_has_veto_authority` (default true) |
| Timeframe Alignment | **Fixed (REM-P11-001)** — now an independent gate via `timeframe_alignment_has_veto_authority` (default true) |
| Fresh committed snapshot | Confirmed correct (conditional self-consistency check) |
| Structural range / premium-discount | Confirmed correct (conditional self-consistency check, not a directional-favorability gate) |
| Entry zone (FVG direction) | Confirmed correct (conditional directional-compatibility check) |

---

## Artifacts produced

- This report.
- `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5` (new permanent
  test file, 38 assertions after the REM-P11-001 fix — up from 31 at first run).
- `docs/confirmation-certification/evidence/Phase03_MandatoryGateEnforcement_TestRun_Results.csv`
  (first run, 31/31, documenting the defect) and
  `docs/confirmation-certification/evidence/REM-P11-001_Remediation_TestRun_Results.csv` (post-fix
  run, 38/38).
- `docs/confirmation-certification/remediation-register.md` (new, REM-P11-001 opened and resolved
  same session).
- `Confirmation/FTS_ConfirmationEngine.mqh` (production fix — see remediation register for exact
  diff description).
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

REM-P11-001 is resolved; no open confirmed defect remains in Program 11's remediation register. Per
this engagement's standing methodology, Phase 04 (optional-scoring independence audit) requires fresh
explicit user approval before starting.
