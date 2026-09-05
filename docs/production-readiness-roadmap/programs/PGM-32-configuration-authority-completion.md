# PGM-32 — Configuration Authority Completion (closes Discovery Item D6)

**Status:** NOT_STARTED · **Priority:** P2 · **Findings closed:** F-038, F-039, F-040
**Owner:** Config/FTS_Configuration.mqh + root EA inputs + Integration config distribution
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED; D6 formally closed by roadmap
amendment with runtime evidence that every visible input reaches its consumer.

## Purpose

Complete the inputs-interface program (Amendment 32). Discovery Item D6 remains partially
resolved: only Risk+Signal policy sub-structs are mapped end-to-end (28 inputs); the
Execution, MarketData, Session, Core, Visualization and Diagnostics sub-structs are wired
in code but lack runtime evidence of authoritative routing; 17 struct-wired-but-unconsumed
Risk/Signal fields sit hidden as const globals; ~17 visualization inputs are on a DEFERRED
list; engine calibration `#define`s were left for "a separate program" — this is that
program. Production sign-off requires an operator-facing configuration surface where every
visible control has a proven live owner and every hidden field has a disposition.

## Responsibilities

1. Runtime evidence harness: input → configuration struct → Integration override → engine
   field, traced and logged at init (pattern of Amendment 31's `D25W_ENTRYCFG`, made permanent
   at debug verbosity).
2. Remaining sub-struct wiring proof (or wiring fixes) for Execution/MarketData/Session/
   Core/Visualization/Diagnostics.
3. Disposition of the 17 hidden inputs: consume, or document non-mapping and delete.
4. Deferred visual inputs: wire (with bounds-conflict resolutions) or formally retire.
5. Calibration `#define` exposure program: audit each hidden constant; expose the safe subset.
6. Refresh-policy validation guard co-designed with PGM-31.02.

## Out of scope

Changing any default value that alters certified behavior; new strategy parameters;
dashboard redesign (PGM-29 covers lifecycle certification only).

## Dependencies / consumers

- Depends on: PGM-31.02 (guard co-design); benefits from PGM-30 (retired members shrink surface).
- Consumers: PGM-25 Phase 08 sign-off requires D6 closure; PGM-23 offline optimization
  calibration work depends on authoritative config surface.
- Parallel-safe with PGM-30 after its Phase 02 lands.

## Expected production files

- `Failure_To_Success.mq5` (both copies — input surface changes)
- `Config/FTS_Configuration.mqh`, `Core/FTS_EffectivePolicy.mqh`
- `Integration/FTS_SystemIntegrationEngine.mqh` (override plumbing + trace logging)
- `INPUTS-INTERFACE-AUDIT.md` addendum or successor table under this program's directory

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 01 | Runtime evidence harness | Permanent init-time trace (debug-gated): one line per mapped input showing source value → final engine field; coverage report enumerates unmapped fields | Harness merged 0/0; run produces complete mapping table artifact |
| 02 | Sub-struct routing proof | For each remaining sub-struct section: trace actual call chain; fix any true gaps found (expected: mostly evidence gaps per D6 audit, but verify each) | Per-section evidence rows in mapping table; gaps fixed with A/B proofs like Am-31 pattern |
| 03 | Hidden-input dispositions | The 17 const-hidden Risk/Signal fields: consume via existing engines where meaningful, else delete with rationale row | Zero unexplained hidden fields remain; EA compiles 0/0; behavior unchanged (A/B run) |
| 04 | Deferred visual inputs | Resolve bounds conflict (dashboard W/H), wire granular palette instead of theme abstraction, implement-or-retire master toggles/chart-labels; each item wired-with-proof or retired-with-row | Inputs tab contains only live controls; visual-mode spot check shows controls bite |
| 05 | Calibration #defines exposure | Audit every engine calibration constant (`#define` defaults): classify OPERATOR_SAFE / INTERNAL; expose safe subset as grouped advanced inputs feeding config structs | Exposure table committed; defaults byte-equal to previous behavior |
| 06 | Policy regression guards | With PGM-31.02: config validation clauses that fail fast on known-dangerous combinations (`refresh_policy` regression; any new guard from this program's audit) | Validation unit tests |
| 07 | D6 closure | Consolidated evidence pack; roadmap amendment formally closing D6 acceptance criteria 1–6 | Amendment text applied; findings F-038/F-039/F-040 CLOSED |

## Risks / notes

- Input-surface changes touch both EA copies — deployment-sync discipline applies
  (PGM-33.02 check before any tester run).
- Exposing calibration constants invites misconfiguration: group them under an explicit
  "Advanced — change with intent" header and validate aggressively.
