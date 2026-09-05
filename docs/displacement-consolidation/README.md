# Program 7 — Displacement Model Consolidation

Detailed phase-by-phase implementation tracking for Program 7. The authoritative scope/phase definition
lives in `docs/institutional-roadmap/programs/PGM-07-displacement-consolidation.md` (9 phases). This
program is also the discovery point for Discovery Item D1 (displacement logic ownership), tracked in
`docs/institutional-roadmap/00-MASTER-ROADMAP.md`.

**Status: PAUSED after Phase 02, awaiting user decision on Phase 03's consolidation-model choice.** See
`progress.md` for the completed side-by-side comparison and the concrete divergence case found — this
turned out to be a bigger decision than "which file hosts a shared function": the two existing
implementations measure genuinely different things, and whichever becomes authoritative will change live
zone-detection behavior for both FVG and Order Block, not just refactor code organization. Asked the user
how to proceed; awaiting their answer before Phase 03 (and everything after it) continues.

## Files

- `progress.md` — running log of every action taken, in execution order, with evidence for each.
