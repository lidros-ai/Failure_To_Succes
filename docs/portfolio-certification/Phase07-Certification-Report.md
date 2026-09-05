# Program 18, Phase 07 — Certification

**Status: COMPLETE (2026-08-01). Program 18 (Portfolio Certification) is hereby certified
COMPILE_CERTIFIED and RUNTIME_CERTIFIED. One confirmed defect (REM-P18-001) was found, remediated,
verified, and closed in the same session. One significant scope finding (Discovery Item 1, correlated-
exposure) was resolved by the user's own decision to cite an existing, already-certified mechanism in a
sibling program rather than duplicate it.**

## Objective

Per `PGM-18-portfolio.md` Phase 07: final compile + full test-suite run; sign off this program complete.
Acceptance criterion: 0 errors, 0 warnings; all tests pass. Certification requirement: MetaEditor CLI
compile log + test run output.

## 1. Final full compile verification

`Failure_To_Success.mq5` (the root EA, transitively including `Portfolio/FTS_PortfolioEngine.mqh` and every
file this program examined or modified) was recompiled fresh: **0 errors, 0 warnings.** This confirms the
entire repository — including the REM-P18-001 fix — compiles cleanly as a whole.

## 2. Final consolidated test-suite run

Phase 06's consolidated run (four permanent test files, 70 assertions, run together in a single real
`terminal64.exe` session against a live-connected terminal) is the certification's test-suite evidence:
**0 failures recorded anywhere in the archived evidence.** No further re-run was needed since Phase 06's
run occurred in this same session, on the same freshly-recompiled `.ex5` binaries verified against the same
repository state as this phase's own root-EA compile.

## 3. Program-wide summary

| Phase | Subject | Result |
|---|---|---|
| 01 | Full engine read and inventory | 30 classes/structs confirmed (15 enums, 25 structs, 5 classes). No confirmed code defect in implemented mechanisms. Discovery Items 1 (correlated-exposure absence), 2 (dead `publish_events` flag), 3 (drawdown-peak persistence gap) recorded. |
| 02 | Margin/equity tracking audit | 26/26 real assertions pass, including a genuine broker-value comparison. No confirmed defect. |
| 03 | Exposure/concentration limit audit | 23/23 real assertions pass (after fixing one test-authoring gap). No confirmed defect. |
| 04 | Drawdown veto audit | 11/11 real assertions pass. **CONFIRMED DEFECT (REM-P18-001)**, reproduced by real execution, remediated same session (10/10 new regression assertions pass). |
| 05 | Correlated-exposure audit | User decision: cite Program 13's own already-certified per-position correlation veto as the answer. No new code; no confirmed defect. |
| 06 | Test coverage | Full 4-file, 70-assertion suite recompiled and re-run consolidated. 0 failures. |
| 07 | Certification | This report. Root EA compiles 0/0; full suite 0 failures. |

**Total real-execution evidence across the program: 70 permanent-suite assertions (Phases 02-04, plus the
REM-P18-001 regression test), all passing, gathered across four test files, all against real, unmodified
(save for the one deliberate REM-P18-001 fix) production classes via genuine `terminal64.exe` execution —
never mocked. Plus Phase 05's citation of 3 additional, already-certified real-execution assertions from
Program 13.**

## 4. Defects and discovery items — final disposition

- **REM-P18-001 (confirmed defect, RESOLVED)**: the drawdown-equity peak had no cross-restart persistence.
  Fixed by adding `CFTSPortfolioAccountEngine::SetPeakState()` / `CFTSPortfolioEngine::SetAccountPeakState()`,
  mirroring Program 13's own REM-P13-002 precedent. A bug in the fix itself was self-caught by the new
  regression test's first run (the restored peak was being silently overwritten by the next reading) and
  corrected with an `m_peak_restored` guard before the fix was considered complete. See
  `docs/portfolio-certification/remediation-register.md`.
- **Discovery Item 1 (correlated-exposure absence)**: resolved by user decision — Program 13's Risk engine
  already provides the real-world protective mechanism (a per-candidate, sizing-time, account-wide
  currency-correlation veto); no duplicate Portfolio-level implementation was built.
- **Discovery Item 2 (dead `publish_events` config flag)**: recorded, not remediated — a dead configuration
  knob, not a safety gap, out of this program's own veto-authority scope.
- **Discovery Item 3**: superseded by REM-P18-001's resolution.

## 5. Certification

**Program 18 (Portfolio Certification): COMPLETE.**
**COMPILE_CERTIFIED** — 0 errors, 0 warnings, full root-EA compile.
**RUNTIME_CERTIFIED** — 0 failures across the full permanent test suite (70 assertions), real execution.

Programs 20 (System Integration Orchestration) and 22 (Analytics), both listed as consumers of Program 18,
remain gated by their own separate dependency chains and are not automatically unblocked by this
certification alone.

## Next step

No user instruction yet authorizes starting another program. Per this engagement's own established
pattern, that requires an explicit new instruction analogous to "start program 18."
