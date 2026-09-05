# Phase 00 — Current State Audit: Core Foundation & Shared Contract Layer

**Audit method:** Direct file reads and `grep` evidence against the actual repository on disk, not
against `Documentation/FTS_Production_Implementation.md` (which was itself found to be stale — see F7,
out of scope for this program but noted for context).

**Repository baseline at time of audit:** 70 source files, 370,431 lines.

---

## F2 — Dead EventBus Contract (FVG / Previous-Levels events)

### Current state

`Core/FTS_EventBus.mqh` defines 31 event types, including:

```
FTS_EVENT_FVG_COMMITTED          = 26
FTS_EVENT_FVG_FILLED             = 27
FTS_EVENT_FVG_INVALIDATED        = 28
FTS_EVENT_CONTEXT_RANGE_COMMITTED= 29
FTS_EVENT_PREVIOUS_LEVELS_COMMITTED = 30
```

Evidence (`grep -rn "FTS_EVENT_FVG_" --include="*.mqh" .`) shows every reference to
`FTS_EVENT_FVG_COMMITTED/FILLED/INVALIDATED` is inside `Core/FTS_EventBus.mqh` itself — the enum
declaration and the bus's own internal dispatch/validation `switch` statements (lines 565, 568, 571,
2210–2212). No engine anywhere in the repository calls `Publish()` with any of these three event
types. The same is true for `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` (declaration + switch case at line
577 + validation guard at 2214, and nothing else).

Root cause, confirmed by include-graph inspection: `FairValueGap/FTS_FairValueGapEngine.mqh` and
`TimeframeEngine/FTS_PreviousPeriodLevels.mqh` each declare only `#include
<Failure_To_Success/Core/FTS_Types.mqh>` — neither includes `Core/FTS_EventBus.mqh` at all, so neither
is even capable of calling `Publish()`. This is asymmetric with the other three analytical engines,
which all include `FTS_EventBus.mqh` and self-publish their committed events:

| Engine | Includes EventBus? | Self-publishes committed event? |
|---|---|---|
| `MarketStructure/FTS_MarketStructureEngine.mqh` | Yes | Yes — `FTS_EVENT_STRUCTURE_COMMITTED` |
| `Liquidity/FTS_LiquidityEngine.mqh` | Yes | Yes — `FTS_EVENT_LIQUIDITY_COMMITTED`/`INVALIDATED` |
| `OrderBlock/FTS_OrderBlockEngine.mqh` | Yes | Yes — `FTS_EVENT_ORDER_BLOCK_*` |
| `FairValueGap/FTS_FairValueGapEngine.mqh` | **No** | **No — dead contract** |
| `TimeframeEngine/FTS_PreviousPeriodLevels.mqh` | **No** | **No — dead contract** |

### Required state

- `FairValueGap/FTS_FairValueGapEngine.mqh` includes `Core/FTS_EventBus.mqh` and publishes
  `FTS_EVENT_FVG_COMMITTED` on creation, `FTS_EVENT_FVG_FILLED` on mitigation, and
  `FTS_EVENT_FVG_INVALIDATED` on invalidation, following the same commit-then-publish pattern already
  used by Structure/Liquidity/OrderBlock.
- `TimeframeEngine/FTS_PreviousPeriodLevels.mqh` includes `Core/FTS_EventBus.mqh` and publishes
  `FTS_EVENT_PREVIOUS_LEVELS_COMMITTED` once a completed D/W/M level set is committed.
- No duplicate publication per closed bar (idempotency, per the project's non-negotiable rule 11).

### Verification command used

```
grep -rn "FTS_EVENT_FVG_\|FTS_EVENT_PREVIOUS_LEVELS_COMMITTED" --include="*.mqh" .
```

---

## F4 — Core/Visualization Layering Inversion

### Current state

`Core/FTS_VisualizationRenderContext.mqh` (475 lines, undocumented in
`Documentation/FTS_Production_Implementation.md`'s inventory table) declares:

```
#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>
```

The file itself is well-built: `SFTSVisualizationSnapshotProvenance` and
`SFTSVisualizationRenderContext` implement genuine transactional-integrity patterns (fingerprint
reproducibility via `BuildFingerprint()`/`BuildSourceFingerprint()`, cross-field identity validation,
mandatory-vs-required provenance checks, `IsForChart()` symbol/timeframe matching). This is not a
defect in the logic — it is a defect in the file's *position* in the include graph.

The reason for the `#include` of the Visualization engine is that the payload types it wraps —
`SFTSVisualizationMarketAnalysis`, `SFTSVisualizationTradePlan`, `SFTSVisualizationPositionSnapshot`,
`SFTSVisualizationRuntimeStatus` — are defined inside `Visualization/FTS_VisualizationEngine.mqh`
itself, not in a Core contract file. `Core/FTS_VisualizationSnapshotCoordinator.mqh` (366 lines, also
undocumented) then includes `Core/FTS_VisualizationRenderContext.mqh`, so the inversion propagates.

This directly contradicts the project's own stated rule (Documentation §1: Core "must remain at the
base of the include graph") and the general Foundation-layer principle that Core defines contracts and
engines consume them, never the reverse.

### Required state

- The payload struct definitions (`SFTSVisualizationMarketAnalysis`, `SFTSVisualizationTradePlan`,
  `SFTSVisualizationPositionSnapshot`, `SFTSVisualizationRuntimeStatus`, and any structs they
  transitively depend on, e.g. `SFTSVisualizationStructureMarker`) move into a Core-owned location
  (`Core/FTS_VisualizationRenderContext.mqh` is the natural home, since it already owns the
  higher-level provenance/render-context contracts).
- `Visualization/FTS_VisualizationEngine.mqh` includes `Core/FTS_VisualizationRenderContext.mqh` for
  these types instead of defining them.
- `Core/FTS_VisualizationRenderContext.mqh` no longer includes anything under `Visualization/`.
- No field, semantic, or validation-logic change — this is a pure relocation.

### Verification command used

```
grep -oP '#include\s+["<]\K[^">]+' Core/FTS_VisualizationRenderContext.mqh
grep -n "^struct SFTSVisualization" Visualization/FTS_VisualizationEngine.mqh
```

---

## F5 — Lifecycle Engine Implicit Dependency

### Original finding (superseded — see correction below)

`Lifecycle/FTS_TradeLifecycleEngine.mqh` (19,556 lines) declares exactly one `#include`:

```
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
```

Despite this, the file makes extensive use of Core types, Logger, Error, Performance, ModuleManager,
EventBus, and RuntimeContext symbols (confirmed by its class/struct count of 37 and its role per the
documentation: "Order/deal/position provenance, transaction routing, checkpointing and durable
persistence"). It compiles today only because `Integration/FTS_SystemIntegrationEngine.mqh` includes
`Core/FTS_Types.mqh`, `Core/FTS_Logger.mqh`, `Core/FTS_Error.mqh`, `Core/FTS_Performance.mqh`,
`Core/FTS_ModuleManager.mqh`, `Core/FTS_EventBus.mqh`, `Core/FTS_RuntimeContext.mqh`, and several
analytical engines *before* it reaches `#include Lifecycle/FTS_TradeLifecycleEngine.mqh` in its own
include list — every symbol Lifecycle needs is already present in the assembled translation unit by
the time the preprocessor inserts Lifecycle's contents.

This means the file's declared dependency surface misrepresents its true dependency surface. It cannot
be compiled or unit-tested in isolation, and any future reordering of Integration's include sequence
is a silent compile-break risk.

### Corrected finding (2026-07-22, during Phase 03 implementation)

The paragraph above was written from the file's size, class count, and documented role — an inference,
not a direct symbol-usage check. A full symbol sweep during Phase 03 found it does not hold up:

```
grep -c "FTS_CATEGORY_\|m_logger\.\|Logger\." Lifecycle/FTS_TradeLifecycleEngine.mqh          → 0
grep -c "ErrorHandler\|SFTSErrorContext\|FTS_ERROR_" Lifecycle/FTS_TradeLifecycleEngine.mqh    → 0
grep -c "SFTSEvent\b\|EventBus\|FTS_EVENT_" Lifecycle/FTS_TradeLifecycleEngine.mqh             → 0
grep -c "RuntimeContext\|SFTSSymbolContext" Lifecycle/FTS_TradeLifecycleEngine.mqh             → 0
grep -c "ModuleManager\|CFTSModule\b" Lifecycle/FTS_TradeLifecycleEngine.mqh                   → 0
grep -c "PerformanceMonitor\|GetMicrosecondCount" Lifecycle/FTS_TradeLifecycleEngine.mqh       → 1 (GetMicrosecondCount is a native MQL5 built-in — needs no include)
```

Every class (`CFTSTradeLifecycle*`, 9 of them) and every struct/enum (`SFTSTradeLifecycle*`,
`ENUM_FTS_TRADE_LIFECYCLE_*`) the file references is either self-defined within this same file, or is
`SFTSManagedPosition`/`ENUM_FTS_POSITION_DIRECTION` — both confirmed to come from
`Position/FTS_PositionManagementEngine.mqh`, the file's one existing include. None of the 9 classes
inherit from an external base class (`grep "^class CFTSTradeLifecycle.*:"` returns nothing).

**The file's single declared include is genuinely sufficient. There is no hidden dependency here.**
The original finding is retracted, not implemented — no code change is warranted for F5 as originally
described. See `phase-03-lifecycle-dependency-declaration.md` for how this was resolved.

### Verification commands used

```
grep -oP '#include\s+["<]\K[^">]+' Lifecycle/FTS_TradeLifecycleEngine.mqh
grep -oE "\bCFTS[A-Za-z]+\b" Lifecycle/FTS_TradeLifecycleEngine.mqh | sort -u
grep -oE "\bSFTS[A-Za-z]+\b" Lifecycle/FTS_TradeLifecycleEngine.mqh | sort -u
grep -rn "^struct SFTSManagedPosition\b" --include="*.mqh" .
grep -n "^class CFTSTradeLifecycle.*:" Lifecycle/FTS_TradeLifecycleEngine.mqh
```

---

## F8 — MarketContext Event Proxy-Publish (CORRECTED — see revision note)

> **Revision note (2026-07-22):** The original F8 write-up below, produced from a single grep hit, was
> incomplete. A full read of `MarketContext/FTS_MarketContextEngine.mqh` and
> `Integration/FTS_SystemIntegrationEngine.mqh` (lines 7600-7720) during Phase 01 prerequisite work
> found a materially different and more serious picture, documented in the "Corrected finding" section
> below. The original text is retained for the record, not because it is still accurate.

### Original finding (superseded)

`FTS_EVENT_CONTEXT_RANGE_COMMITTED` has exactly one publisher in the entire repository:
`Integration/FTS_SystemIntegrationEngine.mqh` (line ~7671), not
`MarketContext/FTS_MarketContextEngine.mqh`. This is the same root cause as F2:
`MarketContext/FTS_MarketContextEngine.mqh` declares only `#include Core/FTS_Types.mqh` — it does not
include `Core/FTS_EventBus.mqh` and is therefore incapable of publishing its own committed event.
Integration is acting as a proxy publisher for another engine's committed analytical data, which is
inconsistent with the self-publish pattern used by Structure/Liquidity/OrderBlock, and blurs
Integration's stated role ("composes engines, does not own analytical publication").

### Corrected finding

Direct reads establish two distinct facts the original grep-only pass missed:

1. **`CFTSMarketContextEngine` is never instantiated anywhere in the repository** — confirmed by
   `grep -rn "CFTSMarketContextEngine\b" --include="*.mqh" --include="*.mq5" .`, which returns only the
   class declaration and constructor inside its own defining file. `Integration/FTS_SystemIntegrationEngine.mqh`
   never references `CFTSMarketContextEngine`, `m_market_context`, or `MarketContextEngine` at all. This
   means MarketContext — the premium/discount/dealing-range engine — is dead code, structurally
   identical to the Previous-Period-Levels finding (F2b), not a "proxy publish" problem. There is
   currently no dealing range, no premium/discount classification, and no `SFTSMarketContextSnapshot`
   produced anywhere in the running system.
2. **The `FTS_EVENT_CONTEXT_RANGE_COMMITTED` that Integration publishes (line ~7669-7674) has nothing to
   do with MarketContext's dealing range.** It fires on a locally-built `confirmation_context` struct
   whose fingerprint (`CTX6G|...`, line 7612-7622) is composed only from Structure, Liquidity, Order
   Block, and FVG fingerprints — no range/premium/discount/equilibrium/dealing field appears anywhere in
   `confirmation_context` (confirmed by grep). This publish call sits directly in the middle of a
   `Fail(...)`-guarded control path that `CFTSConfirmationEngine::BindCommittedContext()` depends on
   immediately afterward (line 7688) — **it is live, load-bearing code for the current Confirmation
   pipeline**, not a discardable proxy. Integration has repurposed the `FTS_EVENT_CONTEXT_RANGE_COMMITTED`
   event type to mean "the Confirmation input context is committed," a different concept from what its
   name and its adjacency to the FVG event group in `Core/FTS_EventBus.mqh` implies.

### Required state (revised)

Two independent problems, not one:

- MarketContext needs the same class of activation work as Previous-Period-Levels (instantiate, drive,
  and — once it produces real dealing-range snapshots — give it its own EventBus publish). This is
  tracked separately as **Phase 06** (`phase-06-marketcontext-activation.md`), not part of Phase 01.
- The event-type collision must be resolved deliberately: `FTS_EVENT_CONTEXT_RANGE_COMMITTED` is
  currently serving Integration's Confirmation-context-ready signal, and touching that call site risks
  breaking the one Confirmation gating path that currently works. The lower-risk resolution — allocate a
  new, distinct event type for MarketContext's actual dealing-range commit once it is wired up in Phase
  06, and leave Integration's existing (if confusingly-named) use of `FTS_EVENT_CONTEXT_RANGE_COMMITTED`
  untouched — is recorded as the decision in Phase 06's plan, made directly rather than left open, since
  renaming a live gating path for a dead engine's future need is not an equal trade-off.

### Verification commands used

```
grep -rn "FTS_EVENT_CONTEXT_RANGE_COMMITTED" --include="*.mqh" .
grep -rn "CFTSMarketContextEngine\b" --include="*.mqh" --include="*.mq5" .
grep -n "confirmation_context\." Integration/FTS_SystemIntegrationEngine.mqh | grep -i "range\|premium\|discount\|equilibrium\|dealing"
```

---

## Cross-cutting acceptance check for this program

**Revised scope (2026-07-22):** F8's remediation moved to Phase 06 (see revision note above) since it
turned out to require activating an entire dead engine, not a mechanical publish-call move. This
program's own closeout (Phase 04) now covers F2a (FVG, Phase 01), F4 (Phase 02), and F5 (Phase 03).
F2b (Previous-Levels, Phase 05) and F8 (MarketContext, Phase 06) are follow-up phases tracked in the
same `docs/core-foundation-contracts/` set but verified independently once each lands, since they
depend on activating engines that do not run today.

After F2a and F4 are corrected (F5 required no correction — see phase-03 doc), the following must all
be true:

1. `grep -rn "FTS_EVENT_FVG_" --include="*.mqh" .` shows a `Publish()`/`PublishCommittedContextEvent()` call site inside `FairValueGap/FTS_FairValueGapEngine.mqh` for all three FVG event types. **[done]**
2. `grep -oP '#include\s+["<]\K[^">]+' Core/FTS_VisualizationRenderContext.mqh` shows no path under `Visualization/`. **[done]**
3. `grep -oP '#include\s+["<]\K[^">]+' Lifecycle/FTS_TradeLifecycleEngine.mqh` still shows exactly one entry — confirmed sufficient, not a gap. **[verified, no change needed]**
4. Root EA (`Failure_To_Success.mq5`) compiles with 0 errors, 0 warnings, unchanged behavior on every path not touched by this program. **[done — verified via MetaEditor64.exe /compile after Phase 01 and again after Phase 02]**

Separately, once Phase 05 and Phase 06 land:

5. `grep -rn "FTS_EVENT_PREVIOUS_LEVELS_COMMITTED" --include="*.mqh" .` shows a real publish call site inside `TimeframeEngine/FTS_TimeframeEngine.mqh`.
6. MarketContext produces a real, instantiated `SFTSMarketContextSnapshot` and publishes its own (newly allocated) event type — `Integration/FTS_SystemIntegrationEngine.mqh`'s existing `FTS_EVENT_CONTEXT_RANGE_COMMITTED` call site for the Confirmation-context signal remains untouched and continues to pass its existing tests.
