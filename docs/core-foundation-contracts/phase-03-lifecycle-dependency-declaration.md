# Phase 03 — Lifecycle Engine Explicit Dependency Declaration (F5)

**Status: CLOSED — original finding retracted after direct verification. No code change made.**

## Original scope (as audited in Phase 00, before verification)

`Lifecycle/FTS_TradeLifecycleEngine.mqh` (19,556 lines) declares exactly one `#include`
(`Position/FTS_PositionManagementEngine.mqh`) but was believed to use Core/Logger/Error/Performance/
ModuleManager/EventBus/RuntimeContext symbols that currently resolve only because
`Integration/FTS_SystemIntegrationEngine.mqh` happens to include them earlier in its own include list.
The plan was to make the file's declared dependencies match its true dependencies.

## What the prerequisite read actually found

The original F5 finding was written from the file's size (19,556 lines), class count (37), and its
documented role — an inference about what a file like that would typically need, not a direct
symbol-usage check. Running the actual check the plan called for:

```
grep -c "FTS_CATEGORY_\|m_logger\.\|Logger\." Lifecycle/FTS_TradeLifecycleEngine.mqh          → 0
grep -c "ErrorHandler\|SFTSErrorContext\|FTS_ERROR_" Lifecycle/FTS_TradeLifecycleEngine.mqh    → 0
grep -c "SFTSEvent\b\|EventBus\|FTS_EVENT_" Lifecycle/FTS_TradeLifecycleEngine.mqh             → 0
grep -c "RuntimeContext\|SFTSSymbolContext" Lifecycle/FTS_TradeLifecycleEngine.mqh             → 0
grep -c "ModuleManager\|CFTSModule\b" Lifecycle/FTS_TradeLifecycleEngine.mqh                   → 0
grep -c "PerformanceMonitor\|GetMicrosecondCount" Lifecycle/FTS_TradeLifecycleEngine.mqh       → 1
```

The single "Performance" hit is `GetMicrosecondCount()` — a native MQL5 built-in function, not a
symbol from `Core/FTS_Performance.mqh`; it needs no include at all. A full inventory of every class and
struct the file references (`grep -oE "\bCFTS[A-Za-z]+\b"` / `"\bSFTS[A-Za-z]+\b"`) showed every single
one is either defined within this same file (the 9 `CFTSTradeLifecycle*` classes and their matching
`SFTSTradeLifecycle*`/`ENUM_FTS_TRADE_LIFECYCLE_*` types) or is `SFTSManagedPosition` /
`ENUM_FTS_POSITION_DIRECTION` — both confirmed (via `grep -rn "^struct SFTSManagedPosition\b"`) to come
from `Position/FTS_PositionManagementEngine.mqh`, the file's one existing include. None of the 9 classes
inherit from an external base class.

**Conclusion: the file's single declared include is genuinely sufficient. There is no hidden
dependency, and no compile-fragility risk from Integration's include order.** The original Phase 00
finding is retracted rather than implemented.

## Decision

No code change made to `Lifecycle/FTS_TradeLifecycleEngine.mqh`. Adding includes for Core files this
file does not use would be unjustified complexity with no corresponding defect to fix — the project's
own coding standard is to trust what's verified, not pad against a hypothetical that direct evidence
rules out. `phase-00-current-state-audit.md`'s F5 section has been corrected in place (original text
retained, marked superseded) with the same evidence trail recorded here.

## Acceptance criteria

- [x] Definitive symbol-usage list built by direct grep, not assumption.
- [x] Confirmed the file's one declared include is sufficient for everything it actually references.
- [x] No isolated-compile stub needed — there is no missing include to prove was added; the file was
      already self-contained relative to its true dependency surface.
- [x] Root EA compile state unaffected (no edit made to this file in this phase).
