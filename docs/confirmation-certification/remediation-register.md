# Program 11 (Confirmation Engine) — Remediation Register

Mirrors the structure and vocabulary of `docs/entry-lifecycle-certification/remediation-register.md`
(Program 12), `docs/risk-management-certification/remediation-register.md` (Program 13), and
`docs/order-block-certification/remediation-register.md` (Program 9). Every defect confirmed during
Program 11's audit sequence is tracked here from first discovery through resolution; entries are never
deleted, only updated.

---

## REM-P11-001 — Liquidity/Order Block/Timeframe Alignment contradictions are not independent
## mandatory gates; a sufficiently high aggregate score overrides them

**Status: RESOLVED (2026-07-25).**

**Discovered:** Program 11 Phase 03 (mandatory-gate enforcement audit), while building the
constructed high-score/single-failed-gate test the phase's own acceptance criterion requires.

**Confirmed defect, real and empirically proven (not just static trace):**
`CFTSConfirmationScoringEngine`'s four `Score*()` methods (`Confirmation/FTS_ConfirmationEngine.mqh`
10,014–10,642) each set their own component's `hard_veto` field. Direct read of that code shows:

- `ScoreStructure()` (10,135–10,137): `hard_veto = evidence.hard_veto && m_config.structure_has_veto_authority` —
  genuinely conditional on the evidence.
- `ScoreLiquidity()` (10,304): `hard_veto = false` — **hard-coded, unconditionally**.
- `ScoreOrderBlock()` (10,499): `hard_veto = false` — **hard-coded, unconditionally**.
- `ScoreTimeframeAlignment()` (10,609): `hard_veto = false` — **hard-coded, unconditionally**.

`ResolveFinalDecision()` (10,932–11,216) only produces an unconditional `REJECTED` (before the score
threshold is even evaluated) via `result.structural_veto` (Structure's own hard_veto) or
`hard_veto_count > 0`. Since Liquidity, Order Block, and Timeframe Alignment can never set their own
`hard_veto`, and the aggregate `contradiction` component's own `hard_veto` is itself inherited only
from `structure.hard_veto` (`FinalizeBreakdown()`, 10,918–10,923), **the only path to an unconditional,
score-independent rejection in the entire Scoring Engine is Structure's own veto.** A component marked
`contradictory=true` for Liquidity, Order Block, or Timeframe Alignment costs only a flat
`contradiction_penalty` (default 20.0) applied twice — once as that component's own `.penalty`
(`FinalizeBreakdown()` sums `structure.penalty+liquidity.penalty+order_block.penalty+
timeframe_alignment.penalty+contradiction.penalty`), and again via the aggregate `contradiction`
component's own penalty, which independently counts each component's own `contradictory` flag as one
"explicit contradiction" (`ScoreContradictions()`, 10,747–10,764), on top of any cross-component
direction conflicts. This is a flat subtraction from the aggregate weighted score, not a veto — if the
other three components' combined positive score is high enough to absorb it, the result is still
`CONFIRMED`.

This directly conflicts with `PGM-11-confirmation.md`'s own stated purpose: *"a high score must never
override a failed mandatory gate."* The roadmap separately names "liquidity event" and "timeframe
alignment" as their own mandatory gates (Structure/"confirmed BOS/CHOCH" is the one gate that behaves
correctly) — under the actual implementation, neither can ever independently reject a setup regardless
of how contradictory their own evidence is.

**Severity:** Medium-High. Confirmed reachable under the **shipped default configuration** — not a
misconfiguration-dependent gap like REM-P12-001. With default weights
(structure=35, liquidity=25, order_block=25, timeframe_alignment=15), default `contradiction_penalty`
(20.0), and default `confirmation_threshold` (60.0), a scenario with 3 components maxed and the 4th
marked contradictory (but with its own underlying evidence otherwise fully qualified) produces a final
score of exactly 60.0 — which still passes the `>=` threshold check, confirmed by direct execution. The
margin is razor-thin by coincidence of the current default numbers, not by design; a future weight or
threshold tuning could make an even-more-clearly-contradictory setup pass more comfortably, or (in the
other direction) could make some genuinely-fine setups fail — the arbitration is not robust either way.

**Evidentiary basis:** Confirmed by direct, precise code trace (all four `Score*()` methods and
`ResolveFinalDecision()`/`FinalizeBreakdown()`/`ScoreContradictions()` read in full) **and** by real,
direct execution — `Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5`,
run via `terminal64.exe`, 31/31 assertions pass on the corrected (empirically-verified) expected
values, including three assertions (`B_liquidity_contradiction_still_confirms_DEFECT`,
`C_order_block_contradiction_still_confirms_DEFECT`,
`D_timeframe_alignment_contradiction_still_confirms_DEFECT`) that directly encode and pass while
documenting this defect. A parallel positive-control assertion
(`A_structure_veto_rejected_regardless_of_score`) confirms the test methodology correctly detects a
gate that *does* work as the roadmap requires, ruling out a test-harness artifact. This is Correct by
Direct Evidence, not static-trace-only.

**Fix implemented (2026-07-25):** user selected "Fix now" when asked. Added three new config fields to
`SFTSConfirmationEngineConfig` (`Confirmation/FTS_ConfirmationEngine.mqh`, immediately after
`structure_has_veto_authority`), each defaulting to `true` in `SetDefaults()`, mirroring Structure's
own field exactly:

```
bool   liquidity_has_veto_authority;
bool   order_block_has_veto_authority;
bool   timeframe_alignment_has_veto_authority;
```

Modified the three `hard_veto` assignments in `ScoreLiquidity()`, `ScoreOrderBlock()`, and
`ScoreTimeframeAlignment()` from a hardcoded `false` to:

```
result.breakdown.<component>.hard_veto =
   result.breakdown.<component>.contradictory &&
   m_config.<component>_has_veto_authority;
```

**A second, independently-discovered defect had to be fixed for the first fix to actually take
effect**: the `AppendRejection(...)` call inside each of the three methods' contradictory-branch also
hardcoded a literal `false` for the `hard_veto` parameter — a *separate* value from the
`result.breakdown.<component>.hard_veto` field, and the one that actually drives
`result.hard_veto_count` (confirmed by reading `AppendRejection()`'s own body:
`rejection.hard_veto=hard_veto; ... if(hard_veto) result.hard_veto_count++;`). Fixing only the
breakdown field would have left `ResolveFinalDecision()`'s `rejection_count>0 && hard_veto_count>0`
check permanently unable to see the veto. All three `AppendRejection()` calls were updated to pass
`result.breakdown.<component>.hard_veto` instead of the literal `false`.

No change was needed to `ResolveFinalDecision()`, `FinalizeBreakdown()`, or `ScoreContradictions()` —
`FinalizeBreakdown()` already correctly ORs all four components' `hard_veto` fields into the aggregate
`result.breakdown.hard_veto`, and `ResolveFinalDecision()` already correctly checks
`result.hard_veto_count > 0`; both were simply unreachable for these three components before this fix
because nothing ever set the values they depend on.

**Compile verification:** `Confirmation/FTS_ConfirmationEngine.mqh` itself (0 errors/0 warnings), plus
the two production files that transitively `#include` it (`Entry/FTS_EntryEngine.mqh`,
`Integration/FTS_SystemIntegrationEngine.mqh`), both 0 errors/0 warnings. Repository-wide grep
confirmed no other test file exercises `CFTSConfirmationScoringEngine`/`CFTSConfirmationEngine`
directly, so no other regression surface exists.

**Regression test updated to assert the fixed behavior:**
`Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5` tests B/C/D were
rewritten from "prove the gap exists" to "prove each component now independently vetoes regardless of
score" (`hard_veto` now asserted `true`, `rejected` now asserted `true`, `confirmation_valid` now
asserted `false` — inverting the pre-fix assertions). A new Test J was added, confirming the new
authority toggle itself: with `liquidity_has_veto_authority=false` explicitly set, the pre-fix
soft-penalty-only behavior is still reachable (CONFIRMED despite contradictory evidence) — proving the
fix is a genuine opt-out-capable gate, not a hardcoded behavior change with no escape hatch. **38/38
assertions pass**, first run after the fix, real execution via `terminal64.exe`
(`docs/confirmation-certification/evidence/REM-P11-001_Remediation_TestRun_Results.csv`).

---

## Change log

- 2026-07-25: REM-P11-001 opened during Program 11 Phase 03, confirmed by direct code trace and real
  execution proof (`Tests/Unit/Confirmation/FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03.mq5`,
  31/31 assertions pass) in the same session.
- 2026-07-25: REM-P11-001 resolved same day — user selected immediate remediation. Two-part fix (new
  per-component veto-authority config toggles, plus a second, independently-discovered bug in the
  `AppendRejection()` call sites that would have silently neutralized the first fix); compile-verified
  clean across the engine and both transitive consumers; regression test rewritten and extended,
  38/38 assertions pass.
