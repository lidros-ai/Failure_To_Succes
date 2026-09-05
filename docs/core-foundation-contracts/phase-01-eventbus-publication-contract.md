# Phase 01 — EventBus Publication Contract Completion (F2a)

**Status: COMPLETE. Implemented and compile-verified (0 errors, 0 warnings, MetaEditor64.exe /compile, 45937 ms elapsed, 2026-07-22).**

## Scope

**Scope history (2026-07-22):** This phase originally covered three engines (FVG, Previous-Period-Levels,
MarketContext). Prerequisite reads found both Previous-Period-Levels and MarketContext to be entirely
unwired engines (never instantiated anywhere in the repository), not simply missing an EventBus publish
call — a materially different and larger class of fix than FVG's. Both were split into their own
follow-up phases (`phase-05-previous-period-levels-activation.md`, `phase-06-marketcontext-activation.md`)
so this phase could stay scoped to the one genuinely mechanical fix. See
`phase-00-current-state-audit.md`'s F8 revision note for the full evidence trail on why MarketContext's
fix is not what it first appeared to be.

This phase now covers only: `FairValueGap/FTS_FairValueGapEngine.mqh` does not include
`Core/FTS_EventBus.mqh` and therefore cannot self-publish its committed events, unlike Market Structure,
Liquidity, and Order Block. This phase closes that gap, mirroring Liquidity's working implementation
pattern exactly.

## Preconditions (must be read before editing, not assumed)

- `Core/FTS_EventBus.mqh` — **done.** `Publish()` signature and the `PublishCommittedContextEvent()`
  helper (line 2194) confirmed by direct read.
- `FairValueGap/FTS_FairValueGapEngine.mqh` — **done.** Exact lines where a zone transitions to created,
  partially filled, fully filled, and invalidated confirmed by direct read (see evidence below). One
  remaining check before editing: confirm the full-fill block's conditional invalidation
  (`m_config.invalidate_on_full_fill`, ~line 4556) is the only invalidation path in the 6,042-line file.
- `Liquidity/FTS_LiquidityEngine.mqh` — **done.** Real, working per-record publish pattern read in full
  (~line 15120-15189) as the template to mirror.

## Confirmed evidence from prerequisite reads

- `Core/FTS_EventBus.mqh` already ships a purpose-built, idempotent helper for exactly the FVG (and
  Context/PreviousLevels) event types: `bool PublishCommittedContextEvent(const string fingerprint,
  const ENUM_FTS_EVENT_TYPE event_type, SFTSEvent &event, bool &duplicate_suppressed, string
  &error_message)` (line 2194). It internally suppresses duplicate publication by fingerprint
  (`m_context_fingerprints[]`), so the idempotency guarantee (non-negotiable rule 11) does not need to
  be built in the producer engine — it already exists in the bus and just needs to be called.
- `Liquidity/FTS_LiquidityEngine.mqh` (~line 15120-15189) shows the real, working reference pattern:
  the engine holds an injected `m_event_bus` pointer (set during Configure/Initialize, gated by
  `m_config.publish_events && m_event_bus!=NULL`), builds a fully populated `SFTSEvent` per committed
  record (source/symbol/timeframe/fingerprint/message plus type-specific fields), and calls the bus's
  typed helper once per committed transition — not once per aggregate snapshot only.
- `FairValueGap/FTS_FairValueGapEngine.mqh` hook points, found by direct read:
  - Zone creation commits at `AddZone()` (`zone.state=FTS_FVG_STATE_ACTIVE`, line ~4172) → `FTS_EVENT_FVG_COMMITTED`.
  - Full fill transition at line ~4531-4563 (`zone.state=FTS_FVG_STATE_FILLED`) → `FTS_EVENT_FVG_FILLED`; the same block conditionally sets `zone.invalidated=true` when `m_config.invalidate_on_full_fill` is set → this doubles as the `FTS_EVENT_FVG_INVALIDATED` site for that path. One more targeted read is needed to confirm this is the only invalidation path in the file before wiring it.
  - Partial fill at line ~4566-4587 does **not** by itself warrant a bus event under the Liquidity precedent (Liquidity only publishes COMMITTED/INVALIDATED-class transitions, not a third "touched" event).
  - The engine already has its own internal commit-then-publish boundary, `PublishCommittedSnapshot()` (line 1723), with idempotency logic nearly identical to the bus helper's. The chosen approach is granular per-zone publication at the transition sites above (matching Liquidity's proven pattern), not a single aggregate publish from `PublishCommittedSnapshot()`.
  - The engine has **no existing `m_event_bus` member at all** — it must be added (constructor/Configure-injected, following Liquidity's exact pattern) in addition to the `#include`.

## Implementation steps

1. Add `#include <Failure_To_Success/Core/FTS_EventBus.mqh>` to `FairValueGap/FTS_FairValueGapEngine.mqh`.
2. Add an injected `m_event_bus` pointer member, set via the engine's `Configure()`/`Initialize()` path, mirroring `Liquidity/FTS_LiquidityEngine.mqh`'s `m_config.publish_events && m_event_bus!=NULL` gating exactly.
3. Publish `FTS_EVENT_FVG_COMMITTED` at zone creation (inside `AddZone()`, after `zone.state=FTS_FVG_STATE_ACTIVE` is set and the zone is otherwise fully validated).
4. Publish `FTS_EVENT_FVG_FILLED` at the full-fill transition (~line 4531-4563).
5. Publish `FTS_EVENT_FVG_INVALIDATED` at the invalidation transition within the same block, once confirmed to be the only invalidation path.
6. All three via `PublishCommittedContextEvent()`, passing the zone's own `fingerprint` field.
7. Idempotency: already provided by `PublishCommittedContextEvent()`'s built-in fingerprint suppression — verify empirically (no duplicate publish for the same zone/transition) rather than re-derive.

## Out of scope for this phase

- No change to FVG's actual analytical logic, mitigation rules, or zone geometry.
- No change to displacement logic (Finding 3 — deferred to pipeline step 5).
- No change to Previous-Period-Levels (`phase-05-previous-period-levels-activation.md`) or MarketContext (`phase-06-marketcontext-activation.md`).
- No change to `Integration/FTS_SystemIntegrationEngine.mqh`'s existing `FTS_EVENT_CONTEXT_RANGE_COMMITTED` call site — that event is unrelated to FVG and is live, load-bearing code for the Confirmation pipeline (see Phase 06 for why it is left untouched here).
- No change to any consumer — none currently subscribe to these FVG event types, so no consumer code changes are required in this phase.

## Acceptance criteria

- [x] `grep -rn "FTS_EVENT_FVG_" --include="*.mqh" .` shows a `PublishCommittedContextEvent()` call site inside `FairValueGap/FTS_FairValueGapEngine.mqh` for all three event types.
- [x] Root EA compiles with 0 errors, 0 warnings — **verified via `MetaEditor64.exe /compile` against the actual root EA, not claimed: `Result: 0 errors, 0 warnings, 45937 ms elapsed, cpu='X64 Regular'`.**
- [ ] EventBus statistics (`PublishCount`/equivalent) show non-zero, non-duplicate counts for `FVG_COMMITTED`, `FVG_FILLED`, and `FVG_INVALIDATED` across one warm-up + live cycle with at least one FVG created and filled — **not yet verified; requires a runtime attach or Strategy Tester run, which was out of scope for this compile-only pass.**

## Implementation notes recorded during the actual edit (not anticipated in the plan above)

- The FVG engine's `Configure()` originally took only `(config, error_message)` with no dependency-injection parameters at all — unlike Liquidity, which already takes `event_bus` among others. Rather than break the one existing call site, a `Configure(config, event_bus, error_message)` overload was added and the original 2-arg signature now delegates to it with `event_bus=NULL`. This kept the change backward-compatible by construction, not by omission.
- Publishing was placed in a new `PublishCommittedZoneEvents()` helper, called **after `CommitTransaction()`** in both the historical warm-up path and `Refresh()` — not inside `AddZone()` or the full-fill block themselves. Both of those run mid-transaction and can still be rolled back by `AbortTransaction()` later in the same cycle; publishing there would have told the EventBus about a zone that could subsequently be un-committed, violating the project's own "no publication before commit" rule.
- `PublishCommittedContextEvent()`'s duplicate-suppression is keyed on the fingerprint string alone, not on `(fingerprint, event_type)`. A zone's `fingerprint` is built from its immutable geometry and never changes across its lifecycle, so publishing `FVG_FILLED`/`FVG_INVALIDATED` with the raw zone fingerprint after `FVG_COMMITTED` had already consumed that same string would have been silently swallowed as a false duplicate. Fixed by combining the zone fingerprint with the event type into a per-transition dedup key (`"%s|%d"` of fingerprint and event type), so each transition type gets its own suppression slot while a genuine re-publish of the same transition is still correctly deduped.
