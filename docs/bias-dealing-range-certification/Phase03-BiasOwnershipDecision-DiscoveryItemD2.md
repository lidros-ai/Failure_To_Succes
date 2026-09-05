# Program 10, Phase 03 — Bias Ownership Decision (Discovery Item D2)

**Status: DECIDED (2026-07-25).**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Decide whether Confirmation should be the formal sole bias
owner, or whether a gap requires a new mechanism, with explicit justification," accepted against
"Decision is justified against Phase 01's consumer trace and the project's own new-file justification
rule." This is Discovery Item D2's own resolution.

## 1. The decision rule this program must apply

`PGM-10-bias-dealing-range.md` itself states the preference order: "extending Confirmation's public
API to expose a discrete bias state, or (**only if proven that no existing owner can hold it**) a new
lightweight coordinator, with the justification the project's own rules require before any new file."
The project's own working precedent for this exact class of question is Program 7's Discovery Item D7
architecture decision (`docs/displacement-consolidation/architecture-design.md`), which established
the operative test in practice: prefer extending an existing, architecturally-appropriate owner;
create a new file only when (a) the new concern is a genuinely distinct architectural *kind of thing*
with no natural existing owner, or (b) extending the natural owner would either reopen an
already-certified file's scope for an *unrelated* addition, or create worse architectural coupling
(e.g., forcing a stateless concern into a stateful engine, or manufacturing a dependency an engine
would not otherwise need).

## 2. Applying the rule to the evidence

**Confirmation already owns the exact computation the roadmap describes.** Phase 02's full read of
`CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()` confirmed it already produces a genuine,
weighted, multi-timeframe `dominant_direction` value (`BULLISH`/`BEARISH`/`NEUTRAL`/`CONTRADICTORY`/
`NONE`) from configurable per-timeframe weights and a tie-detection threshold — this is not a proposal
to build new decision logic, it is a proposal to **expose logic that already exists, is already
certified** (Program 11, this engagement, 2026-07-25), **and was exercised by that certification's own
test suite** (every one of the 152 permanent Confirmation test assertions constructs
`SFTSConfirmationTimeframeAlignment` fixtures and calls the exact scoring pipeline that computes this
value).

**This is not the same situation D7 avoided.** D7 declined to extend `Domain/FTS_Domain.mqh` because
displacement measurement was an *unrelated* concern being grafted onto an already-certified file — a
new architectural "kind of thing" (stateless calculation) with no natural existing owner. Here, the
opposite is true: multi-timeframe alignment computation is not unrelated to Confirmation — it is
Confirmation's own internal, already-owned, already-certified machinery. The proposed change is
additive and read-only (a new public accessor exposing an already-computed value), not a modification
to Confirmation's certified scoring/veto/reason-code logic (Program 11 Phases 03–05) that would risk
reopening that certification's substance.

**A new file would either duplicate certified logic or add no real value.** Any standalone bias
coordinator would need to either (a) re-implement the same weighted multi-timeframe scoring Confirmation
already has — duplicating certified logic, the exact anti-pattern D7's own "separate measurement from
qualification" principle was designed to prevent when Program 7 found *displacement* calculation
independently duplicated across FVG and Order Block — or (b) simply read Confirmation's own internal
state anyway, making it a thin, valueless wrapper that adds a new file and a new cross-file dependency
for no architectural benefit.

**Entry and Risk's current bias-free design is confirmed intentional, not a gap requiring urgent
consumer-side changes.** Phase 01 found neither currently reads any bias signal — both derive
direction entirely from Confirmation's own per-setup `SFTSConfirmationResult.direction`. This decision
does not require changing Entry or Risk's own logic; it only creates the *option* for a future,
separately-justified enhancement (e.g., Risk consulting standing bias for directional exposure limits,
as the roadmap's own "Consumers" section aspires to) once a stable, externally-queryable bias state
exists to consult. Building that consumption logic is explicitly out of this program's own scope
(Entry and Risk are each independently certified programs; any future change to *their* logic requires
its own justified, separately-approved work) — Phase 04 exposes the state; it does not obligate anyone
to consume it yet.

## 3. Decision

**Confirmation (`Confirmation/FTS_ConfirmationEngine.mqh`) is the formal, sole, authoritative bias
owner.** No new file is created. `CFTSConfirmationEngine` (the coordinator, not the internal
`CFTSConfirmationTimeframeAlignmentEngine` directly) will be extended with a new, additive, read-only
capability: a standing multi-timeframe bias state, computed via the existing, certified
`CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment()` pipeline, updated on its own cadence
**independent of any specific setup's `Evaluate()`/`EvaluateScheduled()` cycle** (which requires a
bound Part 6G context and other setup-specific preconditions Program 11 established are not relevant
to a standing bias state), and exposed via a new public query method.

**This is the correct architectural placement, not merely the path of least resistance**, because:
- The computation is already Confirmation's own, already certified, already load-bearing.
- `CFTSConfirmationTimeframeAlignmentEngine` itself has no dependency on Part 6G context, Order Block
  evidence, Liquidity evidence, or Structure evidence beyond raw per-timeframe trend inputs — it is
  structurally capable of running standalone, on its own trigger, decoupled from a full setup
  evaluation cycle (confirmed by its own `Initialize`/`BuildAlignment` signature, Phase 02).
- Extending Confirmation's own public query surface (mirroring the `CFTSConfirmationQueryFacade`
  pattern Program 11 already certified) is architecturally consistent with how every other certified
  engine in this codebase exposes committed state (Risk, Entry, Order Block all follow the identical
  "resolve one committed result, expose read-only accessors" pattern).

## 4. What Phase 04 must implement, precisely scoped

- A new standing state field(s) on `CFTSConfirmationEngine` (e.g. `m_latest_bias_alignment`) holding
  the most recent `SFTSConfirmationTimeframeAlignmentResult`, updated by a new method (e.g.
  `EvaluateBias(timeframe_inputs[], ...)`) that calls the coordinator's own already-owned
  `CFTSConfirmationTimeframeAlignmentEngine` instance directly — **not** routed through
  `Evaluate()`/`EvaluateScheduled()`'s setup-specific preconditions (bound context, Order Block
  targeting, etc.), since Phase 02 confirmed the alignment engine has no such dependency.
- A new public accessor (e.g. `LatestBias()` returning `dominant_direction` and/or the full
  `SFTSConfirmationTimeframeAlignmentResult`) on `CFTSConfirmationEngine`, mirroring
  `CFTSConfirmationQueryFacade`'s existing read-only-accessor pattern.
- Integration's own wiring (`Integration/FTS_SystemIntegrationEngine.mqh`) must be updated to call
  this new standing-bias update path on its own cadence (e.g. once per closed execution-timeframe bar,
  independent of whether a Confirmation setup-evaluation permit cycle ran that bar) and to source
  Visualization's `status.market_bias`/`analysis.bias` from it instead of (or alongside) the current
  single-timeframe `MarketStructure::Trend()` value — the exact wiring change, and whether to retain
  `MarketStructure::Trend()` as a fallback/comparison value or replace it outright, is Phase 04's own
  implementation decision, informed by real compile/regression verification, not decided here.
- Compile-clean is Phase 04's own certification requirement (per the roadmap's own phase table) — no
  further architectural decision is needed before implementation begins.

## 5. Discovery Item D2 — formal resolution

**RESOLVED (2026-07-25).** Per the master roadmap's own D2 entry, resolution criteria were "a
documented ownership decision justified against the Phase 01 consumer trace and the project's own
new-file justification rule" — satisfied by §§1–3 above. Per D2's own blocking-impact table, this
formally unblocks Program 10's own Phases 04–08. It also formally unblocks Programs 11–25 per that
same table's "Programs that may not proceed until resolved" list — though Program 11 (Confirmation)
was already independently certified earlier in this engagement (2026-07-25, same day), consistent
with the finding that Confirmation currently has zero dependency on any resolved bias state (Phase 01)
and so was never actually blocked by D2's substance, only by the master roadmap's own conservative
blanket listing. This is a documentation reconciliation, not a defect in Program 11's own
certification — Program 11's work did not touch, depend on, or require any bias-ownership decision
anywhere in its own 9 phases.

---

## Artifacts produced

- This decision document.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated, including D2's formal resolution.

## Next step

Phase 04 (implement the decision — extend Confirmation's public API).
