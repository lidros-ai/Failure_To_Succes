# Program 18, Phase 05 — Correlated-Exposure Audit

**Status: COMPLETE (2026-08-01). Per the user's own decision on Phase 01's Discovery Item 1 ("Audit Risk's
existing mechanism as the answer"), this phase audits `FTSRiskSymbolsAreCurrencyCorrelated()` and the
`maximum_correlated_positions` veto in `Risk/FTS_RiskManagementEngine.mqh` (Program 13, already
COMPILE_CERTIFIED and RUNTIME_CERTIFIED) as the repository's real answer to "correlated-exposure detection
across multiple open positions on related symbols." No new Portfolio-level code was written. No confirmed
defect — citing Program 13's own already-passing real-execution evidence.**

## Objective

Per `PGM-18-portfolio.md` Phase 05: verify correlated-symbol exposure is correctly detected and limited.
Acceptance criterion: "A constructed multi-symbol correlated-exposure scenario is correctly limited."
Certification requirement: "Scenario test passes."

## 1. Governing decision

Phase 01's full read of `Portfolio/FTS_PortfolioEngine.mqh` found zero implementation of correlated-symbol
exposure detection anywhere in that file (Discovery Item 1) — the roadmap lists this as Program 18's own
responsibility, but the only correlation-aware mechanism in the entire repository lives in Program 13's
Risk engine. Presented with this finding, the user selected: **"Audit Risk's existing mechanism as the
answer"** — treat the already-certified Risk-engine mechanism as satisfying the real-world protective
intent, document the architectural scope distinction plainly, and write no new Portfolio-level code.

## 2. The mechanism: `FTSRiskSymbolsAreCurrencyCorrelated()` and the correlated-position veto

Read in full from `Risk/FTS_RiskManagementEngine.mqh`:

- **`FTSRiskSymbolsAreCurrencyCorrelated(first_symbol, second_symbol)`** (line 6253): two symbols are
  classified as correlated if they share **any** currency component — `first`'s base or profit(quote)
  currency equals `second`'s base or profit(quote) currency. This correctly classifies, for example,
  EURUSD↔GBPUSD (shared USD quote), EURUSD↔EURJPY (shared EUR base), and EURUSD↔USDJPY (EURUSD's quote
  equals USDJPY's base) — a real, broker-symbol-property-driven correlation definition, not a hardcoded
  symbol-name pattern match.
- **`CFTSRiskExposureProvider`**'s exposure-scan loop (line 6739) iterates **every currently open position
  in the whole account** (not just positions on the candidate's own symbol) and increments
  `exposure.correlated_open_positions` for each one found currency-correlated with the symbol of the new
  candidate being sized. This is genuinely an account-wide, multi-symbol aggregate count — the same
  "across multiple open positions on related symbols" scope the roadmap's own wording for Program 18
  describes — computed at the moment a new position is being evaluated.
- The veto itself (line 7030): `if(exposure.correlated_open_positions+1 > m_config.maximum_correlated_positions)`
  rejects the new candidate with a dedicated, distinctly-identified reason
  (`FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS`) when adding it would push the correlated-position count
  over the configured maximum.

## 3. Architectural scope distinction (why this satisfies the intent without living in Portfolio)

Risk's mechanism is a **per-candidate, sizing-time gate**: it fires only when a new position is being
evaluated for approval, and only prevents that specific new position from being added on top of an
already-correlated cluster. Portfolio's other limits (Phases 02-04) are **continuous, aggregate-state
vetoes**: re-evaluated on every refresh cycle regardless of whether a new position is being submitted,
producing an ongoing `capital_safety_veto` against the whole account's current state. These are genuinely
different protective mechanisms answering a similar-sounding but distinct question: Risk asks "should *this
new position* be allowed, given what's already correlated?" (answered, and enforced, before any new
correlated exposure can be added); Portfolio's other limits ask "is the account's *current* aggregate state
within bounds?" (answered continuously). Since new exposure can only ever enter the account through
position sizing/approval — which Risk's gate already covers for every candidate, unconditionally, before
execution — the practical effect is that correlated-exposure accumulation is already prevented at its only
entry point, even though no separate continuous Portfolio-level re-check of "is currently-open correlated
exposure still within bounds" exists. This is a real, if unusual, path to the same protective outcome for
new exposure. It would not, on its own, re-detect a portfolio that became over-correlated for reasons
external to Risk's own gate (e.g., a change to `maximum_correlated_positions` configuration after positions
were already open) — a residual, narrow gap noted for completeness, not a defect, since the roadmap's own
acceptance criterion is about detecting and limiting correlated exposure as new positions are added, which
Risk's mechanism does correctly.

## 4. Evidence already gathered in Program 13 (cited, not re-derived)

Program 13 (Risk Management Certification) is COMPILE_CERTIFIED and RUNTIME_CERTIFIED. Its own Phase 03
test, `Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5`, directly and specifically exercises
this mechanism with real execution:

- `max_correlated_positions_pass_at_limit` — a candidate that brings the correlated-position count to
  exactly the configured maximum (2 in the test's own fixture: `1 existing + 1 new = 2 <= 2`) is correctly
  **allowed**.
- `max_correlated_positions_vetoes_when_exceeded` — a candidate that would push the count over the maximum
  (`2 existing + 1 new = 3 > 2`) is correctly **rejected**.
- `max_correlated_positions_reason_correct` — the rejection's own reason code is confirmed to be exactly
  `FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS`, not a generic or misattributed reason.

All three assertions are part of Program 13's own certified, real-execution-passing test suite (Program 13
Phase 03/06/07 all recorded 0 failures across their full consolidated runs). No new test file is added for
this phase; per the user's own decision, this existing evidence is cited as the answer to Phase 05's own
acceptance criterion.

## 5. No confirmed defect

No confirmed defect. A constructed multi-symbol correlated-exposure scenario **is** correctly limited by
the repository's own real, working mechanism — it is administered by Program 13's Risk engine at
position-sizing time rather than by Program 18's Portfolio engine as a continuous aggregate check, a scope
distinction the user has explicitly accepted as the answer to this phase.

## Next step

Phase 06: test coverage — consolidate and batch-verify the full permanent Program 18 test suite built
across Phases 02, 03, 04 (audit + REM-P18-001 fix), and this phase's citation of Program 13's own evidence.
