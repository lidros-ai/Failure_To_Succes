## START HERE (returning sessions): read [HANDOFF.md](HANDOFF.md) first — current position, next actions, hard rules.

# FTS Production-Readiness Roadmap (Generation 2)

**Status:** ACTIVE â€” governs all work from 2026-08-24 onward
**Supersedes:** nothing; extends `docs/institutional-roadmap/` (frozen, Programs 1â€“25)
**Baseline:** Master Roadmap Amendment 41 (2026-08-22) + full-repository audit of 2026-08-24
**Companion documents:** [`00-MASTER-PLAN.md`](00-MASTER-PLAN.md) (start here), [`AUDIT-FINDINGS-REGISTER.md`](AUDIT-FINDINGS-REGISTER.md) (47 findings, evidence-linked), [`programs/`](programs/) (PGM-26â€¦PGM-33)

## Why this directory exists

Programs 1â€“24 are COMPLETE (compile + runtime certified). Program 25 (End-to-End
Validation) is in progress: the pipeline executes real orders end-to-end, entry-order
lifecycle layers 1â€“3 and candidate cancellation are fixed, and an M15 Phase-02 pilot is
in flight. A full-repository audit (every engine, every Core contract, every certification
register) found that what separates the current state from production is no longer
feature work â€” it is a specific, enumerated set of capital-safety gaps, capacity walls,
replay asymmetries, observability holes, architectural debt, and operational tooling.
Those findings are registered with file:line evidence in
[`AUDIT-FINDINGS-REGISTER.md`](AUDIT-FINDINGS-REGISTER.md) and converted into eight new
programs, continuing the frozen PGM numbering:

| # | Program | Priority | One-line purpose |
|---|---|---|---|
| 26 | [Capital-Safety & Durability Hardening](programs/PGM-26-capital-safety-durability-hardening.md) | P0 | Loss limits survive restart; OrderSend crash window closed; account-mode assumptions explicit |
| 27 | [Persistent Store Lifecycle & Capacity](programs/PGM-27-store-lifecycle-capacity.md) | P0 | Resolve Blocker 6 â€” remove the 5,000-entry append-only wall before long windows / live |
| 28 | [Closed-Bar Replay & Evidence Integrity](programs/PGM-28-replay-evidence-integrity.md) | P1 | Make same-bar retry uniform across Structure/Liquidity/OB/FVG; fix evidence-classification looseness |
| 29 | [Analytics & Observability Wiring](programs/PGM-29-analytics-observability-wiring.md) | P1 | Feed the analytics engine; complete visualization lifecycle certification |
| 30 | [Foundation Contract Reconciliation](programs/PGM-30-foundation-contract-reconciliation.md) | P2 | Wire-or-retire ~15â€“18K lines of phantom foundation code so documented safety = executed safety |
| 31 | [Detection Robustness & Timeframe Generalization](programs/PGM-31-detection-robustness-timeframe-generalization.md) | P1 | ATR-relative tolerances, refresh-policy guard, warm-up de-blocking, calendar-aware closes |
| 32 | [Configuration Authority Completion](programs/PGM-32-configuration-authority-completion.md) | P2 | Close Discovery Item D6; every visible input has a proven live owner |
| 33 | [Operational Readiness & Platform Hygiene](programs/PGM-33-operational-readiness-platform-hygiene.md) | P1 | Deployment sync automation, runbook, dedup-key robustness, documentation reconciliation |

Terminal milestone: **complete PGM-25 Phases 02â€“08 on top of these programs â†’ FTS v1.0
production sign-off** per the readiness definition in `Documentation/FTS_Production_Overview.md`.

## Rules

Same governance as the institutional roadmap, inherited unchanged:
no implementation without a program/phase; no status inflation without compile log or
run evidence; every change ends with both EA copies byte-identical, compiled 0 errors /
0 warnings; temporary diagnostics (`D-*`) added â†’ run â†’ reverted; evidence CSVs land in
`docs/<domain>/evidence/`. Adding these programs requires a Roadmap Change Log entry â€”
the proposed **Amendment 42** text is included in [`00-MASTER-PLAN.md`](00-MASTER-PLAN.md) Â§9.

