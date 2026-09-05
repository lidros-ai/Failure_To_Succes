# Program 3 — Configuration & Domain Contract Certification

Detailed phase-by-phase implementation tracking for Program 3, in the same style as
`docs/core-foundation-contracts/` (Program 1) and `docs/test-infrastructure/` (Program 2). The
authoritative scope/phase definition lives in
`docs/institutional-roadmap/programs/PGM-03-configuration-domain.md` (5 phases); this folder tracks the
actual implementation work and evidence as it happens.

**Scope note:** this program certifies the internal correctness of `Config/FTS_Configuration.mqh`,
`Core/FTS_EffectivePolicy.mqh`, and `Domain/FTS_Domain.mqh` only. A major cross-program finding —
`CFTSConfiguration` is documented as the project's intended configuration-translation layer but is never
instantiated anywhere — is tracked separately as Discovery Item D6 in
`docs/institutional-roadmap/00-MASTER-ROADMAP.md`, explicitly out of this program's scope to resolve.

## Files

- `progress.md` — running log of every action taken, in execution order, with evidence for each.
