# Program 17, Phase 06 — Orphan-Transaction Handling Audit

**Status: COMPLETE (2026-08-01). New permanent scenario test,
`Tests/Scenario/OrphanTransactionHandling/FTS_Scenario_OrphanTransactionHandling.mq5` (41 assertions),
proves the full detect → block → duplicate-suppress → resolve → unblock lifecycle of
`CFTSOrphanTransactionHandlingCoordinator` against the real, unmodified production class. 41/41 pass on
real execution, first run. No confirmed defect. Per Phase 01's reachability trace, this file has zero
instantiations anywhere in the repository — this certification is "correct if ever wired," not a claim
that it protects live capital today, per the user's own governing decision for Program 17.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 06: verify `OrphanTransactionHandlingCoordinator`
correctly detects and resolves orphaned transactions. Acceptance criterion: "A constructed orphaned-
transaction scenario is correctly detected and resolved." Certification requirement: Scenario test
(`OrphanTransactionHandling`) passes.

## 1. Architecture confirmed by direct read

`Core/FTS_OrphanTransactionHandlingCoordinator.mqh`'s own header states its purpose precisely: "Fail
closed when an authoritative broker transaction cannot be matched to known execution, lifecycle,
persistence, portfolio, or action provenance," with an explicit safety contract: "No broker mutation and
no gate-opening authority." Both public entry points and the two supporting structs central to this
phase's audit were read in full:

- **`HandleUnexpectedTransaction()`** (detection): rejects fail-closed if not configured, not running, the
  routing result lacks an authoritative event, or the supplied `SFTSOrphanOwnershipEvidence` fails its own
  `Validate()`. If the ownership evidence shows `HasCompleteKnownProvenance()==true` *and* the event's own
  route is not `FTS_TRADE_TX_ROUTE_RECOVERY`, the transaction is rejected as `EVENT_NOT_UNEXPECTED` — i.e.
  a transaction the strategy's own bookkeeping fully recognizes is never turned into an orphan incident. A
  fingerprint (`sequence_number|transaction_type|order_ticket|deal_ticket|position_ticket|
  position_identifier|event_time`) is computed and checked against existing incidents first — an exact
  duplicate report is accepted but suppressed (`incident_created=false`), never creating a second incident
  for the same underlying transaction. Otherwise a new `SFTSOrphanTransactionIncident` is built with every
  authority-blocking/reconciliation-required/health-degraded flag forced `true` (matching the struct's own
  `Validate()` contract confirmed in Phase 01/prior reading of this file — see below) and classified via
  `Classify()`.
- **`RegisterResolution()`** (resolution): rejects fail-closed if not configured/running, the resolution
  receipt fails its own `Validate()`, the referenced incident does not exist, or the incident is already
  resolved. On success, the incident's `unresolved` flag and all its blocking/reconciliation flags are
  cleared **only if no other incident remains unresolved** (`HasUnresolvedIncidents()` is re-evaluated
  after the update) — resolving one incident does not blindly clear trading-authority-blocked status while
  a sibling incident is still open. Critically, `result.message` for a fully-resolved state reads "All
  orphan incidents resolved; **gate recommit remains external**" — this coordinator never authorizes gate
  reopening itself, confirmed structurally by `SFTSOrphanResolutionReceipt::Validate()` itself: a receipt
  with `gate_opening_authorized==true` is rejected as invalid (`"Orphan handler cannot authorize gate
  opening."`). This is a deliberate architectural boundary, not an oversight: an external recovery/gate
  authority (out of this program's own scope) must independently decide to reopen trading.
- **`SFTSOrphanTransactionIncident::Validate()`** (read in prior session, re-confirmed this phase): an
  "unresolved" incident (`unresolved=true`, the `Reset()` default) *must* have every authority-blocking and
  reconciliation-required flag `true` and `resolution==FTS_ORPHAN_RESOLUTION_UNRESOLVED` — the struct
  cannot represent a permissive "unresolved but not locked down" state. `broker_operation_performed` and
  `synthetic_provenance_created` must both be `false` for *any* valid incident (resolved or not),
  confirming this coordinator is a passive, non-mutating observer that never touches the broker or
  fabricates provenance.
- **`Classify()`**: a deterministic priority chain — duplicate → broker-intervention → external-manual-
  activity (magic-number mismatch) → lifecycle/persistence/portfolio-missing (partial known provenance) →
  execution-record-missing (a correlated intent/plan/magic exists but no execution record) → a per-event-
  type "unknown X" fallback for a transaction with *no* correlation signal at all. This ordering matters:
  an incident is only classified as a plain "unknown deal/order/position" when every more-specific
  correlation signal (intent, plan, magic-number match) is absent, confirmed directly by test Part C below.

## 2. Test design and real execution

The scenario models a single authoritative `DEAL_EXECUTED` transaction whose ownership search is complete
but finds no execution record, managed position, lifecycle record, persistence record, or portfolio
record, and no magic-number correlation — a deal the strategy's own bookkeeping never recorded, the
canonical "orphan" case this coordinator exists to handle. Eight parts, all against the real, unmodified
`CFTSOrphanTransactionHandlingCoordinator`:

- **Part A** — fail-closed guards before the runtime is usable: detection rejected before `Configure()`,
  rejected after `Configure()` but before `BeginRuntime()`, then `BeginRuntime()` itself succeeds and
  `TradingAuthorityBlocked()` is confirmed false before any incident exists.
- **Part B** — `HandleUnexpectedTransaction()` rejects ownership evidence whose `search_complete` flag is
  false, proving the evidence-validation gate is enforced before an incident can ever be created.
- **Part C** — detection: the unexpected transaction is accepted, a new incident is created (not resolved),
  trading authority and recovery are both correctly flagged as required, `broker_operation_performed` and
  `gate_opening_authorized` are both false, and — proving `Classify()`'s priority chain directly rather
  than assuming it — the incident's `orphan_class` is confirmed to be exactly
  `FTS_ORPHAN_TX_CLASS_UNKNOWN_DEAL` (not `EXECUTION_RECORD_MISSING`, which would fire instead if any
  intent/plan/magic-number correlation signal were present).
- **Part D** — duplicate suppression: reporting the identical transaction a second time is accepted but
  does not create a second incident; `IncidentCount()` remains 1.
- **Part E** — resolution: a resolution receipt with an incomplete reconciliation flag
  (`persistence_consistent=false`) is correctly rejected and the incident remains unresolved; a fully
  reconciled receipt is then accepted, marks the incident resolved, unblocks trading authority (the only
  incident), and — proving the gate-opening boundary directly — `gate_opening_authorized` is confirmed
  false on the result even for a fully successful resolution.
- **Part F** — re-resolving an already-resolved incident is rejected (`ALREADY_RESOLVED`); resolving a
  fabricated unknown incident ID is rejected (`INCIDENT_NOT_FOUND`).
- **Part G** — `GetIncident()` retrieves the now-resolved incident and confirms its `unresolved` flag is
  cleared while `broker_operation_performed`/`synthetic_provenance_created` remain false — the passive-
  observer invariant holds through the full incident lifecycle, not just at creation.
- **Part H** — after `InvalidateRuntime()`, `IsRunning()` is false and a second, distinct unexpected
  transaction is correctly rejected.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings, first attempt — no
signature or logic corrections were needed before the first compile (one pre-compile self-correction was
made while authoring the test: the intended incident classification was initially assumed to be
`UNKNOWN_DEAL` with `magic_number_matches=true`, but re-reading `Classify()`'s exact branch order showed
that combination actually routes to `EXECUTION_RECORD_MISSING` instead; the ownership fixture was
corrected to `magic_number_matches=false` before compiling, matching the intended "no correlation signal
at all" scenario). Staged to `MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config`
launch again failed to trigger; the user manually attached the compiled script to a chart. Result, polled
from `MQL5/Files/FTS_TestResults.csv`: **41/41 assertions pass, 0 failures, first run.** Evidence archived
at
`docs/cross-engine-integrity-certification/evidence/Phase06_OrphanTransactionHandling_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. `CFTSOrphanTransactionHandlingCoordinator` correctly detects an authoritative,
unmatched broker transaction as an orphan incident, correctly suppresses duplicate reports of the same
transaction without creating redundant incidents, correctly refuses resolution until reconciliation is
complete, correctly resolves a fully-reconciled incident while independently tracking whether other
incidents remain blocking, and never once performs a broker operation, fabricates provenance, or
authorizes gate reopening itself — the latter is a deliberate, structurally-enforced architectural
boundary (recommit authority lives elsewhere), not a gap in this coordinator's own scope. As with every
other file in this program's unreachable set, this certification is scoped to internal correctness against
the file's own documented contract, not to live production behavior — see Phase 01's reachability map and
the user's own "audit anyway, as future-facing" decision.

## Next step

Phase 07: mutation-after-publication audit — verify no committed/published transaction record can be
mutated afterward. Certification requirement is "N/A (audit)" (a static/code-path audit), similar in
spirit to Phase 05's approach; likely no new test file required.
