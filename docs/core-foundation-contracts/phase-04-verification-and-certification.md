# Phase 04 — Verification and Certification Closeout

**Status: Compile/audit steps complete. Runtime smoke test and Visualization rendering check pending — both require a live MT5 session (chart attach or Strategy Tester), which is outside what can be verified from this environment. Phase 06 remains separately scheduled per the top-level README.**

## Scope

Final cross-cutting verification of the whole `core-foundation-contracts` program before it is
declared complete and the next program (per the certification roadmap in the top-level `README.md`)
begins.

## Steps and results

1. **[Done]** Re-ran every acceptance check from Phases 01–03 together on the combined change set:
   `FTS_EVENT_FVG_` publish sites confirmed in the FVG engine; `Core/FTS_VisualizationRenderContext.mqh`
   confirmed clean of any `Visualization/` include; `Lifecycle/FTS_TradeLifecycleEngine.mqh` confirmed
   to still declare its one, sufficient include. No interaction effects found between the three fixes.
2. **[Done, with a scope clarification]** Full include-graph re-extraction across the repository. A
   blanket check ("does any file under `Core/` include anything outside `Core/`?") surfaces roughly a
   dozen hits — `FTS_BreakEvenStateBindingCoordinator.mqh`, `FTS_BrokerConstraintExecutionIntentAdapter.mqh`,
   `FTS_DurablePersistenceFoundation.mqh`, `FTS_ExecutionLifecycleRegistrationAdapter.mqh`, and others,
   depending on `Position/`, `Execution/`, `Portfolio/`, `Analytics/`, `Risk/`, and `Lifecycle/`. **These
   are not new instances of F4.** F4 was specifically about `Core/FTS_VisualizationRenderContext.mqh`
   and `Core/FTS_VisualizationSnapshotCoordinator.mqh` — files meant to be foundational *contract*
   definitions that had accidentally started borrowing struct definitions from an Engine file instead of
   owning them. The dozen adapter/coordinator files this broader check finds are a structurally different
   category: their name and their entire purpose (*"...Adapter"*, *"...BindingCoordinator"*,
   *"...IntegrationCoordinator"*) is to bridge two specific engines — by design, an adapter must know
   about both sides it adapts. Treating that as a violation and trying to "fix" it would mean breaking
   working, intentionally-designed integration code to satisfy an over-broad reading of a narrower
   finding. Scoped correctly: `Core/FTS_VisualizationRenderContext.mqh` and
   `Core/FTS_VisualizationSnapshotCoordinator.mqh` specifically have zero Engine-layer dependencies
   (confirmed) — that is what F4 required, and it is done.
3. **[Done]** Full compile of the root EA: `Result: 0 errors, 0 warnings, 52216 ms elapsed`, verified via
   `MetaEditor64.exe /compile` after Phases 01, 02, and 03 were all applied together.
4. **[Pending — requires a live session]** Runtime smoke test (chart attach or Strategy Tester visual
   mode) to confirm `FTS_EVENT_FVG_COMMITTED/FILLED/INVALIDATED` and `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED`
   publish at the expected cadence with no duplicates. This cannot be performed from this environment —
   it needs the user to attach the EA in MetaTrader or run Strategy Tester. Not silently skipped or
   assumed; flagged as the next concrete verification step for whoever runs it.
5. **[Pending — same reason]** Confirm Visualization renders identically to the pre-change baseline.
   Phase 02 was a pure type relocation with no field or logic changes, so no behavioral difference is
   expected, but "expected" is not "verified" — this needs an actual chart session.
6. **[Done]** Regenerated the stale documentation inventory table in
   `Documentation/FTS_Production_Implementation.md`: recomputed line count, byte size, and SHA-256
   prefix for all 70 current files (not carried forward from the old table), added the two previously
   undocumented files, and updated the summary line (68 files/~361,770 lines → 70 files/370,737 lines).
   This closes Finding 7.
7. **[Done]** `progress.md` updated with this phase's results.

## Exit condition

Steps 1, 2, 3, 6, and 7 are complete. Steps 4 and 5 (runtime verification) remain open pending a live
MT5 session — this program is compile-certified but not yet runtime-certified. Phase 06 (MarketContext
activation) is scheduled separately per the top-level `README.md` and is not a precondition for this
phase's own compile-certification steps, though a full program closeout should eventually cover it too.
