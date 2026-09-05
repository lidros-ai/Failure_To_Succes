# Core Foundation & Shared Contract Stabilization

**Program status:** Phase 00 (audit) complete. Implementation not started. No production code has been modified.

## Why this program exists

A repository-wide audit of Failure_To_Success (70 source files, 370,431 lines) identified 8 findings.
Four of them — and only four — are shared-contract, ownership, or compile-graph integrity issues that
sit underneath every analytical pipeline stage rather than belonging to a specific pipeline stage
(Timeframe, Market Structure, Liquidity, Displacement, FVG/Order Block, Bias, Confirmation, Entry,
Risk/Execution). Per the project's own dependency-ordering rule, shared contracts, ownership, and
compile blockers must be corrected before any pipeline stage is certified against them. This program
is that correction.

The other 4 findings from the same audit (dual broker-order authority, displacement duplication, the
missing directional-bias gate, and documentation drift) are intentionally **out of scope** here — each
belongs to a later, explicitly ordered phase and is tracked separately.

## Scope

| # | Issue | Files |
|---|---|---|
| F2 | `FTS_EVENT_FVG_COMMITTED`/`FVG_FILLED`/`FVG_INVALIDATED` and `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` are defined in the EventBus but have zero producers anywhere in the repository | `Core/FTS_EventBus.mqh`, `FairValueGap/FTS_FairValueGapEngine.mqh`, `TimeframeEngine/FTS_PreviousPeriodLevels.mqh` |
| F4 | `Core/FTS_VisualizationRenderContext.mqh` inverts the Core/Engine layering by `#include`-ing `Visualization/FTS_VisualizationEngine.mqh` to reuse its payload struct definitions | `Core/FTS_VisualizationRenderContext.mqh`, `Core/FTS_VisualizationSnapshotCoordinator.mqh`, `Visualization/FTS_VisualizationEngine.mqh` |
| F5 | `Lifecycle/FTS_TradeLifecycleEngine.mqh` declares only one `#include` yet depends on Core/Logger/Error/EventBus symbols that resolve only by accident of Integration's include order | `Lifecycle/FTS_TradeLifecycleEngine.mqh` |
| F8 | `FTS_EVENT_CONTEXT_RANGE_COMMITTED` is published by Integration on MarketContext's behalf instead of MarketContext self-publishing (same root cause as F2 — MarketContext has no EventBus include) | `MarketContext/FTS_MarketContextEngine.mqh`, `Integration/FTS_SystemIntegrationEngine.mqh` |

## What this program is not

- It does not touch analytical logic (Structure, Liquidity, Displacement, FVG/OB validity rules, Bias, Confirmation, Entry).
- It does not touch broker execution paths (Finding 1 — Position/Execution dual authority — is deferred to the Risk/Execution/Lifecycle phase, step 10 of the certification order).
- It introduces no new files. All four findings are corrected within existing files by (a) adding missing `#include`/`Publish()` wiring, (b) relocating struct definitions between two existing files, and (c) declaring already-true dependencies explicitly.

## Documents in this program

- `phase-00-current-state-audit.md` — full as-is evidence for F2, F4, F5, F8, reproduced from the repository audit with exact line references and grep evidence.
- `phase-01-eventbus-publication-contract.md` — F2 + F8: wire FVG, Previous-Levels, and MarketContext into the EventBus; remove Integration's proxy publish.
- `phase-02-visualization-layering-correction.md` — F4: relocate the four Visualization payload structs into Core so the include graph points the correct direction.
- `phase-03-lifecycle-dependency-declaration.md` — F5: make Lifecycle's declared `#include` list match its true dependency surface.
- `phase-04-verification-and-certification.md` — cross-cutting compile/runtime verification, program closeout, and the deferred documentation-drift fix (F7).
- `phase-05-previous-period-levels-activation.md` — split out of F2b during Phase 01 prerequisite reads: `CFTSPreviousPeriodLevels` was found to be entirely unwired (never instantiated anywhere), a materially larger fix than the mechanical event-wiring done in Phase 01.
- `phase-06-marketcontext-activation.md` — corrected F8: `CFTSMarketContextEngine` was found to be equally unwired (never instantiated anywhere), and the event Integration currently publishes under `FTS_EVENT_CONTEXT_RANGE_COMMITTED` turned out to be an unrelated, live, load-bearing Confirmation-context signal — not a MarketContext proxy as originally described. This phase activates MarketContext under a newly allocated event type instead of touching that live path.
- `progress.md` — task checklist and status tracker across all phases, updated as implementation proceeds.

## Scope note (2026-07-22)

Phase 01 was originally planned to cover three engines (FVG, Previous-Period-Levels, MarketContext).
Prerequisite reads found both Previous-Period-Levels and MarketContext to be a different class of
problem than originally audited — not a missing event, but entirely dead/never-instantiated engines —
so both were split out (Phase 05, Phase 06) to keep Phase 01 focused on the one genuinely mechanical
fix (FVG). Phase 06 additionally corrects the original F8 description: Integration's existing
`FTS_EVENT_CONTEXT_RANGE_COMMITTED` publish is unrelated to MarketContext and is left untouched; a new
event type is allocated for MarketContext instead. The top-level finding count (F2, F4, F5, F8) is
unchanged in substance, only the phase breakdown: F2a = FVG (Phase 01), F2b = Previous-Levels (Phase 05),
F8 = MarketContext with corrected scope (Phase 06).

## Relationship to the overall FTS certification roadmap

This is Phase 00 of the full 22-phase engine-by-engine correction order (Core contracts → Market Data →
Timeframe → Market Structure → Liquidity → Order Block → Fair Value Gap → Directional Bias/dealing-range
→ Confirmation → Entry → Risk → Broker constraints → Execution → Position Management → Trade Lifecycle →
Portfolio → Persistence → Recovery → System Integration → Visualization → Tests → Main EA). No later
phase should be certified as complete until this one has passed its acceptance criteria (see
`phase-00-current-state-audit.md`).
