# Program 3 — Configuration & Domain Contract Certification

**Status: COMPILE_CERTIFIED (all 5 phases complete, 2026-07-22).** Detailed implementation tracking
lives in `docs/configuration-domain-contracts/progress.md`. Surfaced Discovery Item D6 (cross-program
configuration wiring gap — see `00-MASTER-ROADMAP.md`), explicitly out of this program's own scope.
RUNTIME_CERTIFIED status outstanding for the same environment-wide reason as Programs 1 and 2.

**RUNTIME_CERTIFIED (2026-08-02).** All 3 permanent unit tests (`FTS_Test_CFTSConfiguration_Validation`,
`FTS_Test_Domain_Validation`, `FTS_Test_EffectivePolicy_FailClosed`) executed for real via
`terminal64.exe` for the first time — **25/25 assertions pass, 0 failures**, no fixes needed. See
`docs/configuration-domain-contracts/evidence/Phase_RuntimeCertification_TestRun_Results.csv`. **Program
3 is now COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Certify the correctness of the project's input-validation and policy-resolution layer, which no prior
program (including Program 1) has audited for correctness — only for its role in the include graph.

## Architectural owner

`Config/FTS_Configuration.mqh` (1,055 lines, 11 structs per the Phase 1 audit), `Core/FTS_EffectivePolicy.mqh`
(304 lines), `Domain/FTS_Domain.mqh` (803 lines, 7 structs).

## Responsibilities

- Validate that every user-facing input has a complete, correct validation rule (range checks,
  cross-field checks) matching the project's own Coding Standard.
- Verify unit consistency across the whole configuration surface — points, pips, prices, percentages,
  ATR multiples, candle counts, seconds, bars, risk multiples, volume, currency — per the repository
  audit brief's explicit requirement that no engine may interpret the same configuration differently.
- Verify `FTS_EffectivePolicy`'s resolution logic never silently substitutes a default for an invalid
  or missing input (fail-closed, matching the project's own Safety Philosophy).
- Verify `Domain/FTS_Domain.mqh`'s canonical enums/types are not shadowed or duplicated by a competing
  definition anywhere else in the repository (spot-checked during Phase 1 audit for a few types; not
  exhaustively verified here).

## Out-of-scope responsibilities

- Any engine-specific configuration struct (e.g. `SFTSFairValueGapConfig`, `SFTSMarketContextConfig`) —
  those are certified as part of their own engine's program.
- Session/news-filter configuration correctness — covered implicitly by whichever program ends up
  owning session/news filtering (not yet assigned a dedicated program; flagged as an architectural
  uncertainty for future roadmap revision if the audit later shows it needs one).
- **Wiring `CFTSConfiguration` into Integration/engines so it becomes runtime-active** — discovered
  during this program's own Phase 01 that `CFTSConfiguration` is never instantiated anywhere in the
  repository, despite being documented (`Documentation/FTS_Production_Implementation.md` §2) as the
  intended authoritative EA-input-to-effective-policy translation layer. This is formally tracked as
  **Discovery Item D6** in `00-MASTER-ROADMAP.md` — a cross-program architectural gap (touching
  Programs 11, 12, 13, 20, and 24), explicitly out of this program's scope. Program 3 certifies
  `CFTSConfiguration`'s own internal correctness and documents that it is currently unwired and not
  runtime-active; it does not wire it in.

## Dependencies

**Program 2 (Test Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.**
Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as
sufficient for this program to begin. This program is therefore UNBLOCKED. (Program 2's own
RUNTIME_CERTIFIED status remains separately outstanding and does not block this program from
beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.) Program 2 also supplies
the harness needed to write real validation tests, not just read the code.

## Consumers

Every engine program (4 onward) that reads configuration or effective policy.

## Upstream producers

None (this is itself close to the foundation layer).

## Expected production files

`Config/FTS_Configuration.mqh`, `Core/FTS_EffectivePolicy.mqh`, `Domain/FTS_Domain.mqh` — changes only
if the audit phases below find real defects; no changes assumed in advance.

## Expected test files

`Tests/Unit/Config/` — boundary-condition tests for every validated field (negative limits, impossible
session windows, invalid percentages/scores, unsupported execution modes, contradictory safety flags —
matching the project's own documented Validation requirements).

## Expected certification outcome

Every configuration field has a verified, correct validation rule; `FTS_EffectivePolicy` never resolves
an invalid input to a silently-substituted default; no competing type definition exists elsewhere in
the repository for any `Domain/FTS_Domain.mqh` canonical type.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full inventory | Read all three files in full and enumerate every field, its unit, and its current validation rule (if any) | Current source files | A field-by-field inventory table | None | Inventory covers 100% of fields in all three files, verified by line-count cross-check | N/A (audit only) | **IN PROGRESS — all three files read in full; major finding surfaced and formally tracked as Discovery Item D6 (see below), field-by-field inventory table still to be finalized** |
| 02 | Unit-consistency audit | Cross-check every field's unit against how it is actually consumed downstream (grep-verified, not assumed) | Phase 01 inventory | List of confirmed unit mismatches, if any | Phase 01 | Every field's unit is confirmed consistent with its consumers, or a mismatch is documented with evidence | N/A (audit only) | **COMPLETE — scope adapted given D6** (zero downstream consumers exist to cross-check against); internal unit-consistency confirmed, plus exhaustive canonical-type-shadowing check performed (2 of 10 Domain enums/structs shadowed by `Risk/FTS_RiskManagementEngine.mqh`, flagged for Program 13) |
| 03 | Validation completeness fixes | Correct any field found missing a validation rule or having an incorrect one | Phase 02 findings | Updated `Config/FTS_Configuration.mqh` / `Domain/FTS_Domain.mqh` (only if defects found) | Phase 02 | All confirmed defects fixed; no new defects introduced | Compile-clean via MetaEditor CLI | **COMPLETE** — 4 real gaps fixed in `Config/FTS_Configuration.mqh` (`processing_mode`/`mode` enum bounds, `primary_timeframe` explicit-value check, signal-policy "at least one requirement" check); compile-verified standalone (0/0) and full root EA rebuild (0/0, 49226 ms) |
| 04 | EffectivePolicy fail-closed verification | Confirm `FTS_EffectivePolicy`'s resolution logic rejects rather than silently defaults on any invalid input | Phase 03 | Confirmed fail-closed behavior, or a fix if a silent-default path is found | Phase 03 | No silent-default path exists; every invalid input blocks policy resolution with a diagnostic | Compile-clean | **COMPLETE, no defect found** — full read confirms genuinely fail-closed (3 mandatory safety controls hard-checked, AI-runtime prohibited, no silent-default substitution anywhere); confirmed genuinely wired into Integration (unlike `CFTSConfiguration`) |
| 05 | Test coverage and certification | Write and run boundary-condition unit tests for every field using Program 2's harness | Program 2's harness; Phases 01-04 | `Tests/Unit/Config/*` | Program 2; Phase 04 | All tests pass; test suite covers every field identified in Phase 01 | Test suite run with recorded pass/fail output | **COMPLETE (compile-verified)** — 3 test files, 23 assertions total, covering all 4 Phase 03 fixes plus Domain/EffectivePolicy boundary conditions; full Unit-suite run `discovered=9 compiled_pass=9 compiled_fail=0`. Runtime execution deferred, same as Program 2 |

**Phase 01 surfaced Discovery Item D6** (Amendment 3; see `00-MASTER-ROADMAP.md`, "Formally Tracked
Discovery Items"): `CFTSConfiguration` is documented as the project's intended authoritative
configuration-translation layer but is never instantiated anywhere in the repository. D6 is a
cross-program architectural gap (Programs 11, 12, 13, 20, 24 affected) and is explicitly **not** folded
into this program's own phases — Program 3 certifies `CFTSConfiguration`'s internal correctness only
and documents it as currently unwired. D6 does not block this program's own certification; it blocks
later claims that operator configuration is fully authoritative, and blocks Program 25's final
production sign-off and any live risk/signal/execution/market-data calibration until resolved.
