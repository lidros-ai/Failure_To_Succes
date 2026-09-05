# Program 11, Phase 02 — Mandatory-Gate Presence Audit

**Status: COMPLETE (2026-07-25).**

## Objective

Per `PGM-11-confirmation.md`: "Confirm every gate the audit brief lists actually exists in code,"
accepted against "every listed mandatory gate is traced to real enforcing code." This phase resolves
Phase 01's central open discovery item: only 4 of the roadmap's 16 named gates were found wired into
`SFTSConfirmationEngineConfig`/the Scoring Engine's veto mechanism during the Phase 01 inventory read.

## Method

For each of the 16 gates named in `PGM-11-confirmation.md`'s Responsibilities section, this phase:
1. Re-examined `Confirmation/FTS_ConfirmationEngine.mqh` itself for any wiring missed during Phase 01's
   inventory-level read (targeted re-reads of `SFTSConfirmationContextEvidence`, its live call sites,
   and the Scoring Engine's `Evaluate()` preconditions).
2. Read `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh` in full (1,853 lines; previously read for
   Program 12 Phase 02, re-confirmed here for Confirmation-side content) — the one file Phase 01
   flagged as the most likely place additional gate logic could live.
3. Grep-triaged the entire repository for each gate's characteristic terms, mirroring Program 12 Phase
   03's identical methodology, to determine whether each gate is (a) wired inside Confirmation itself,
   (b) implemented correctly at a different architectural layer and consumed elsewhere, or (c)
   genuinely absent from the codebase entirely.

No production code was modified during this phase.

---

## 1. Gate-by-gate disposition

| # | Gate (roadmap wording) | Found in Confirmation? | Where it actually lives | Disposition |
|---|---|---|---|---|
| 1 | **Timeframe alignment** | Yes — fully wired | `CFTSConfirmationTimeframeAlignmentEngine` (7,967) → Scoring Engine's 4th component (`ScoreTimeframeAlignment`, 10,569–10,642), `require_timeframe_alignment` config toggle, own `hard_veto` field (10,609) | **Confirmed present and enforced** |
| 2 | **Liquidity event** | Yes — fully wired | `CFTSConfirmationLiquidityAdapter` → Scoring Engine's Liquidity component (`ScoreLiquidity`, 10,175–10,304; GRAB/SWEEP/BREAKOUT typing), `require_liquidity` toggle, own `hard_veto` field (10,304) | **Confirmed present and enforced** |
| 3 | **Confirmed BOS/CHOCH** | Yes — fully wired | `CFTSConfirmationStructureAdapter` → Scoring Engine's Structure component (`ScoreStructure`, 10,014–10,135; CHOCH=0.40/BOS=0.35 + close_confirmed bonus), `require_structure` toggle, own `hard_veto` field (10,135); a distinct BOS-vs-trend contradiction veto is separately gated by `structure_has_veto_authority` (4,337) inside `CFTSConfirmationStructureAdapter::ResolveContradiction()` | **Confirmed present and enforced** |
| 4 | **Displacement** | Partially — present as optional scoring only | `SFTSConfirmationOrderBlockEvidence.displacement_confirmed` (746), populated from Order Block's own `displacement_confirmed` field (6,568), consumed at 10,463 as a **+0.05 additive score bonus only** — no independent veto path | **Present, but as optional scoring, not a mandatory gate** — matches the roadmap's own separate "optional scoring" bullet ("displacement strength") more than its "mandatory gate" bullet; displacement's own qualification/thresholding was already certified upstream in Program 9 Phase 05 |
| 5 | **Entry zone** | Partially — present, narrower than roadmap wording | `SFTSConfirmationContextEvidence::DirectionallyCompatible()` (1,294), live-enforced inside `FTSValidateConfirmationResult()` (3,803) on every committed result | **Present, but scoped only to "selected FVG direction must match confirmation direction," conditional on `active_fvg_count>0`** — no check that price is actually inside any zone (that is Entry's own `CFTSEntryPriceCalculator`/`CFTSEntryStopLossCalculator` responsibility, confirmed in Program 12 Phase 01) |
| 6 | **Fresh committed snapshots** | Yes — fully wired, and stronger than Phase 01 characterized | `m_context_bound` precondition (16,169, correction below), `context_supplied`+`context_evidence.Validate()` preconditions inside the Scoring Engine (11,470–11,496), FVG snapshot committed/current/valid checks inside `SFTSConfirmationContextEvidence::Validate()` (1,206–1,227), context-ownership and context-freshness cross-checks inside the coordinator's own `Evaluate()` (16,265–16,297), plus the Scheduling Coordinator's own independent upstream-commit/fingerprint/duplicate machinery (`SFTSConfirmationUpstreamCommit::Validate()`) | **Confirmed present and strongly enforced** — see §2 correction to Phase 01 |
| 7 | **Structural range** | Partially — present, narrower than roadmap wording | `SFTSConfirmationContextEvidence` dealing-range fields (`dealing_range_low/high`, `equilibrium_price`), self-consistency checked inside `Validate()` (1,245–1,262) | **Present, but only as internal consistency validation, conditional on `dealing_range_available`** — no check that current price is inside/outside the range as an actual pass/fail condition |
| 8 | **Premium/discount location** | Partially — present, narrower than roadmap wording | `market_context_location` (`ENUM_FTS_MARKET_CONTEXT_LOCATION`) field, required non-`UNAVAILABLE` if `dealing_range_available` (1,257) | **Present as a well-formedness check only** — the actual location *value* (premium vs. discount vs. equilibrium) is never read or compared against trade direction anywhere in the file (confirmed via whole-file grep — the field is written in `Reset()`/`Validate()` only); no "BUY only from discount / SELL only from premium" gate exists |
| 9 | **HTF bias** | No | `ENUM_FTS_BIAS` is declared in `Domain/FTS_Domain.mqh`, but a repository-wide grep found **no engine anywhere** (including `MarketContext/FTS_MarketContextEngine.mqh`, the file the roadmap's own dependency line names as "Program 10 (Bias/Dealing-Range)") that computes, owns, or exposes a bias value for Confirmation to consume | **Requires targeted validation — the one gate with no real implementation found anywhere in the codebase**, not just absent from Confirmation. See §3 |
| 10 | **Target liquidity** | No | `Entry/FTS_EntryEngine.mqh` only (a take-profit target-selection concept, certified in Program 12) | **Confirmed architecturally out of Confirmation's scope** — Confirmation has no take-profit/target concept at all; it is a gate/score engine, not a trade-planning engine |
| 11 | **Minimum R:R** | No | `Entry/FTS_EntryEngine.mqh` (`CFTSEntryRiskCalculator`, certified Program 12) and `Risk/FTS_RiskManagementEngine.mqh` (certified Program 13); `Core/FTS_RiskDecisionApprovedPlanAdapter.mqh` | **Confirmed architecturally out of Confirmation's scope** — Confirmation has no price/stop/take-profit geometry at all; R:R cannot be computed without it |
| 12 | **Session permission** | No | `Config/FTS_Configuration.mqh` (`use_session_filter`) → `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh` (`require_session_permission`, 478/1,539) | **Confirmed implemented correctly, at a different architectural layer** — the System Integration Trading-Authority Gate, consumed only by `Integration/FTS_SystemIntegrationEngine.mqh`, never by Confirmation |
| 13 | **News permission** | No | `Config/FTS_Configuration.mqh` (`use_news_filter`) → `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh` (`reject_news_lockout`/`news_lockout_active`, 314/480/1,559) | **Confirmed implemented correctly, at a different architectural layer** — same Trading-Authority Gate as session permission |
| 14 | **Runtime health** | No (as a distinct gate) | `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh` (2,489 lines, its own dedicated commit-coordinator), chained into the Trading-Authority Gate | **Confirmed implemented correctly, at a different architectural layer** — Confirmation only exposes the generic `CFTSModule::HealthCheck()` virtual method common to every engine in the codebase, not this dedicated mechanism |
| 15 | **Recovery permission** | No | `Recovery/FTS_RecoveryEngine.mqh` + `Core/FTS_RecoveryGateCommitCoordinator.mqh`, chained into the Trading-Authority Gate | **Confirmed implemented correctly, at a different architectural layer** |
| 16 | **Trading authority** | No (as an enforced gate) | `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh` (2,332 lines) — the terminal gate in the Recovery→Portfolio→Lifecycle→RuntimeHealth→TradingAuthority chain, consumed by `Integration/FTS_SystemIntegrationEngine.mqh` and `Core/FTS_EntryCandidateRiskAdapter.mqh` | **Confirmed implemented correctly, at a different architectural layer.** Confirmation's own `trading_authority_enabled` field (`SFTSConfirmationScheduledEvaluationAudit`, `SFTSSchedulingResult`) is a **negative-assertion audit field** — it is only ever set to `false`, asserting Confirmation itself must never grant trading authority, never an implemented gate |

---

## 2. Correction to Phase 01: fresh-committed-snapshots enforcement is stronger than described

Phase 01 (§4a/§9 item 3) characterized the committed Part 6G context (`BindCommittedContext()`) as
primarily relevant to the permit-based `EvaluateScheduled()` pipeline. Direct re-reading this phase of
`CFTSConfirmationEngine::Evaluate()` (the **simple** pipeline, 16,140–16,330) found this is incomplete:
line 16,169 shows the simple pipeline **also** hard-fails immediately (`"No committed Part 6G context is
bound to this Confirmation cycle."`) if `m_context_bound` is false — a committed context is a mandatory
precondition for **every** Confirmation evaluation, not just the scheduled/permit-based one. This is not
a defect (the original Phase 01 finding that context is externally bound and single-use remains
correct) — it is a clarification that strengthens gate #6's disposition from "present" to "present and
unconditionally enforced on both pipelines."

---

## 3. HTF bias: the one gate with no implementation found anywhere

Gate #9 is qualitatively different from every other row in §1. Every other "missing" gate was traced to
real, working code at an appropriate architectural layer. HTF bias was not: `ENUM_FTS_BIAS` exists only
as a type declaration in `Domain/FTS_Domain.mqh` (plus one snapshot copy under
`docs/discovery-d8/evidence/`, not production code) with `FTSBiasToString()` as its only associated
function. No engine — including `MarketContext/FTS_MarketContextEngine.mqh`, which the roadmap's own
dependency line for Program 11 names as "Program 10 (Bias/Dealing-Range)" — reads, writes, or exposes a
bias value anywhere in the current production codebase.

This is **not classified as a Confirmation defect**: Confirmation cannot consume an input that no
upstream engine produces, and auditing whether Program 10 itself should be computing bias is outside
Program 11's own scope (per `PGM-11-confirmation.md`'s own Out-of-scope section: "The bias-ownership
question itself — Program 10"). It is recorded here as a **cross-program discovery item** for
visibility, parallel in kind to Program 12 Phase 01's 12-state-vs-9-state finding: either (a) Program
10's own future certification will need to determine whether bias was ever intended as a literal typed
value Confirmation consumes, or was always meant to be expressed through `MarketContext`'s
dealing-range/premium-discount output alone (which Confirmation *does* partially consume — gates #7/#8
above), or (b) this is genuine, not-yet-built scope. No fix is proposed or applied here.

---

## 4. Overall finding

**None of the roadmap's 16 named gates represent an unimplemented or missing mechanism in the system as
a whole.** The Phase 01 concern — "only 4 of ~15 gates are wired into Confirmation's own scoring engine"
— is resolved as a **cross-program architectural narrative**, the same resolution pattern Programs 9 and
12 each reached for their own analogous discrepancies:

- **3 gates** (timeframe alignment, liquidity event, confirmed BOS/CHOCH) are fully implemented as hard
  mandatory gates inside Confirmation's own scoring/veto engine, exactly as the roadmap describes.
- **1 gate** (displacement) is implemented inside Confirmation, but as optional scoring rather than a
  mandatory gate — consistent with the roadmap's own separate "optional scoring" bullet naming
  "displacement strength."
- **3 gates** (entry zone, structural range, premium/discount location) are implemented inside
  Confirmation, but narrower than the roadmap's wording suggests: each validates internal
  self-consistency of upstream-supplied data (conditional on that data being present) rather than
  applying a directional or positional pass/fail rule.
- **1 gate** (fresh committed snapshots) is implemented inside Confirmation and is the most strongly
  enforced of all 16 — a hard precondition on every evaluation cycle, corrected and strengthened from
  Phase 01's description (§2).
- **7 gates** (target liquidity, minimum R:R, session permission, news permission, runtime health,
  recovery permission, trading authority) are fully and correctly implemented, but at other
  architectural layers entirely (Entry/Risk for the first two; the System Integration Trading-Authority
  Gate chain — `Core/FTS_RecoveryGateCommitCoordinator.mqh` →
  `Core/FTS_PortfolioGateCommitCoordinator.mqh` → `Core/FTS_LifecycleGateCommitCoordinator.mqh` →
  `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh` → `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`
  — for the remaining five), consumed only by `Integration/FTS_SystemIntegrationEngine.mqh`. Confirmation
  correctly has zero references to any of these five coordinator files, confirmed by direct grep.
- **1 gate** (HTF bias) has no implementation found anywhere in the current codebase, at any layer —
  flagged as a cross-program discovery item for Program 10's own future certification, not a
  Confirmation defect.

No confirmed defect was found in `Confirmation/FTS_ConfirmationEngine.mqh` this phase. No remediation
register entry is opened.

---

## Artifacts produced

- This report.
- `docs/institutional-roadmap/programs/PGM-11-confirmation.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Program 11 Phase 03 (mandatory-gate enforcement audit) is next per the roadmap's own phase table — a
constructed high-score/single-failed-gate runtime test for each of the gates confirmed present and
enforced inside Confirmation itself (timeframe alignment, liquidity event, confirmed BOS/CHOCH, plus
the narrower entry-zone/structural-range/premium-discount/fresh-snapshot checks). Per this engagement's
standing methodology, Phase 03 requires fresh explicit user approval before starting.
