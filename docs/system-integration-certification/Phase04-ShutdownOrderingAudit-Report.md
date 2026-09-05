# Program 20, Phase 04 — Shutdown Ordering Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. Acceptance criterion refined per user decision.
30/30 real-execution assertions pass, first attempt.**

## Objective

Per `PGM-20-system-integration.md` Phase 04: verify shutdown occurs in reverse dependency order.
Acceptance criterion: "Shutdown order is the exact reverse of startup order." Certification requirement:
integration test passes.

## 1. Significant finding: literal full-graph LIFO does not hold — refined by user decision

Full direct read of `CFTSSystemIntegrationEngine::Stop()` (lines 22214-22421) and `::Shutdown()` (lines
22426-22723) shows shutdown is **not** a literal, strict reverse of the full 9-node startup dependency
order documented in Phase 01-03.

**What IS exact-reverse** — the 6 core engine-owning dependency-graph stages: Downstream, Execution, Risk,
Entry, MarketAnalysis, RuntimeContext. Startup order (Phase 03, confirmed by real execution): RuntimeContext
→ MarketAnalysis → Entry → Risk → Execution → Downstream. Both `Stop()` and `Shutdown()` tear these down in
the exact reverse sequence: Downstream → Execution → Risk → Entry → MarketAnalysis → RuntimeContext. This
is the safety-critical part of the criterion — no engine is ever torn down while something still running
depends on it — and it holds precisely.

**What is NOT in strict LIFO position** — 3 auxiliary nodes:
- **Scheduler**: at startup, initialized second (right after RuntimeContext). At shutdown, `Shutdown()`
  tears it down third (after RuntimeEvents and Visualization, before Downstream) — not last-but-one as
  strict LIFO would require. `Stop()` tears it down fourth (between Risk and Entry) — a different
  position again.
- **RuntimeEvents**: at startup, initialized second-to-last (after Downstream, before Visualization). At
  shutdown, `Shutdown()` tears it down *first* — not second, as strict LIFO would require.
- **Visualization**: at startup, initialized last. At shutdown, `Shutdown()` tears it down *second* (right
  after RuntimeEvents) — not first, as strict LIFO would require. `Stop()` tears it down first.

Both `Stop()` and `Shutdown()` front-load these three auxiliary nodes early in the teardown sequence
(quiesce new-event intake and visualization first) rather than placing them in their literal
reverse-dependency slot. Runtime gates are closed via `CloseRuntimeGates()` at the very start of both
methods, before any teardown call, so nothing still-running can depend on an already-quiesced auxiliary
node by the time it is touched — this is a deliberate defense-in-depth ordering, not an unsafe deviation.
The Event Bus is shut down last of all, after every other publisher/subscriber has been given a chance to
stop (confirmed by a direct code comment at the `Shutdown()` call site, line ~22644-22648).

**User decision (2026-08-02, AskUserQuestion)**: "Treat as confirmed-correct, refine criterion
(Recommended)." No production code change. This phase's effective acceptance criterion is refined to: *the
6 core engine-owning stages shut down in exact reverse of their startup order in both `Stop()` and
`Shutdown()`; the 3 auxiliary nodes are deliberately front-loaded for defense-in-depth and this is
confirmed safe, not a defect.*

## 2. Test design and real-execution evidence

Unlike Phase 03's startup audit, `Stop()`/`Shutdown()` are **not fail-fast** — every teardown step is
attempted regardless of an earlier step's failure (accumulating `successful=false` rather than returning
early), confirmed by direct code read. This means Phase 03's fault-injection technique (proving order via
a short-circuited failure) does not apply here: post-hoc state converges to "fully torn down" regardless of
internal call order, so it cannot be used to re-derive the sequence the way Phase 03 re-derived startup
order.

Instead, new permanent test `Tests/Integration/FullShutdownSequence/FTS_Integration_FullShutdownSequence_Phase04.mq5`
proves, by real execution against the live connected terminal, that the exact sequence read directly from
source completes with **zero errors** from a fully-booted real engine, for both legitimate real-world call
patterns:

- **Part A**: explicit `Stop()` then `Shutdown()` (a pause/resume-capable pattern) — boots the engine for
  real (`Configure`→`Initialize`→`Start`), calls `Stop()` for real (asserting `successful=true`, zero
  accumulated error message, `state=STOPPED`, `running=false`, `initialized=true` still), then calls
  `Shutdown()` on the already-stopped engine (asserting `successful=true`, zero error message,
  `state=SHUTDOWN`, `running=false`, `initialized=false`, readiness registry freed to 0 slots).
- **Part B**: `Shutdown()` called directly on a still-running engine (the typical `OnDeinit()` pattern,
  skipping an explicit `Stop()`) — boots the engine for real, confirms the precondition (`running=true`),
  then calls `Shutdown()` directly (exercising its own internal `Stop()` branch, since `m_running=true`
  triggers it), asserting the same clean-completion and fully-torn-down postconditions as Part A.

Both scenarios exercise the entire teardown chain read in Section 1 against real, live objects (real Event
Bus, real chart-attached engines) — proving by execution, not just static reading, that this specific
ordering works correctly in practice with zero runtime errors.

**Result: 30/30 assertions pass, real execution, first attempt** — no test-authoring corrections were
needed this phase, unlike Phase 03.

## 3. Conclusion

**No confirmed defect.** Shutdown ordering satisfies the refined acceptance criterion: the 6 core
engine-owning stages shut down in exact reverse of startup order in both `Stop()` and `Shutdown()`,
confirmed by direct code read; the 3 auxiliary nodes (Scheduler, RuntimeEvents, Visualization) are
deliberately reordered for defense-in-depth without violating dependency safety (gates closed first); and
both real-world shutdown call patterns complete cleanly with zero errors against the live, fully-booted
engine, proven by real execution (30/30 assertions, first attempt).

## Next step

Phase 05: symbol/timeframe-change audit — locate and verify the engine's symbol/timeframe-change handling
(not yet found in the top-level engine during Phase 01-04's reads), then build
`Tests/Scenario/TimeframeChange/` and `Tests/Scenario/SymbolChange/` proving re-synchronization with no
stale state, by real execution.
