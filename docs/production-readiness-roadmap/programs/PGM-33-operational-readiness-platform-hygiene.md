# PGM-33 — Operational Readiness & Platform Hygiene

**Status:** NOT_STARTED · **Priority:** P1 · **Findings closed:** F-031, F-032, F-034…F-036, F-043…F-045 (+ F-004 runbook half)
**Owner:** Root EA + Integration robustness + tooling + documentation
**Certification outcome:** COMPILE+RUNTIME_CERTIFIED per phase; an operator other than the
author can deploy, start, monitor, recover, and stop the EA using only the runbook.

## Purpose

Remove operational fragility that does not live in strategy code: manual two-copy
deployment (a stale Experts copy silently runs old trading logic — a repeatedly-observed
historical failure), single-slot dedup keys, silent best-effort backfill failures,
unthrottled failure logging, logger suppression gaps, stray build artifacts in source,
missing tester report artifacts, and the absence of a written operations runbook including
the known-halt playbook. Also: documentation reconciliation so the 15 recorded stale-status
contradictions stop misleading contributors.

## Responsibilities

1. Documentation reconciliation (immediate value; do first).
2. Deployment sync automation (hash gate).
3. Integration dedup-key hardening; backfill-failure surfacing.
4. Logging hygiene (root throttle + logger fixes); source-tree cleanup.
5. Tester `.htm` report artifact resolution.
6. Operations runbook incl. incident/known-halt playbook and forward-test protocol.

## Out of scope

Analytics semantics (PGM-29); visualization (PGM-29); capital-safety mechanics (PGM-26).

## Dependencies / consumers

- Depends on: none. Parallel-safe with everything; Phase 01 should start immediately.
- Consumers: every program (sync gate protects all tester work); PGM-25 Phases 06–08
  (forward/demo protocol); D6 closure evidence uses the mapping-table conventions here.

## Expected production files

- `Tests/Framework/Invoke-FTSDeploymentCheck.ps1` (new)
- `Integration/FTS_SystemIntegrationEngine.mqh` (dedup ring; backfill counters)
- `Failure_To_Success.mq5` (logging throttle)
- `Core/FTS_Logger.mqh` (suppression/rate-limit fixes)
- `docs/operations/RUNBOOK.md` (new)
- Reconciled docs across `docs/institutional-roadmap/`, GAP doc, certification reports

## Phase table

| Phase | Title | Work | Acceptance |
|---|---|---|---|
| 01 | Documentation reconciliation (F-044) | Apply the contradiction table: fix roadmap header amendment count; rewrite Overall-Progress block as of A41+this-plan; replace Next Approved Action with pointer to generation-2 plan; reconcile Program-25 status rows to one truth; annotate stale REM verdicts inside old reports with pointer-to-register notes; correct GAP-doc §3.7 framing + §4/§5 environment claims per Amendment 41; canonicalize the duplicated D12 document (single file + redirect note); record D-numbering skip note | Each of the 15 contradictions has a before/after row in evidence; grep spot-checks pass |
| 02 | Deployment sync automation (F-035) | `Invoke-FTSDeploymentCheck.ps1`: SHA256-compare Include↔Experts root-EA copies (+optionally all includes staged for tester); non-zero-exit on mismatch with remediation hint; wire into pre-tester checklist section of runbook | Script proven by intentional-mismatch test; adopted in runbook quick-start |
| 03 | Dedup keys & backfill surfacing (F-031, F-032) | Replace single-slot transaction/event keys with small bounded ring (dedup against last N=8) preserving existing key format; backfill failures (A36/37/A39 registrations) increment a surfaced counter + degrade health instead of `m_last_error` only | Unit tests: alternating distinct transactions no longer suppressed; forced-backfill-failure scenario shows counter+health degradation and recovery |
| 04 | Logging hygiene (F-034, F-046) | Throttle root routing-failure prints (per-key rate window like initial-sync retry); Logger: keyed duplicate-suppression (small ring) instead of single slot; rate limiter counts emitted-only; file-open failure honors config strictly or escalates | Unit tests per behavior; persistent-failure scenario shows bounded log growth |
| 05 | Source-tree hygiene (F-045) | Remove stray `.log` artifacts from source dirs; add/refresh ignore rules; convention note (diagnostics never committed) | Tree scan clean; convention documented in Tests README addendum |
| 06 | Tester report artifacts (F-043) | Diagnose Report=/ReplaceReport=1 ineffectiveness in this environment; produce .htm via supported path (GUI export procedure if headless impossible); codify procedure | One run produces archived .htm; procedure in runbook |
| 07 | Operations runbook + halt playbook (F-036 context, F-004 runbook half) | Write `docs/operations/RUNBOOK.md`: attach/start/stop/restart procedures; management-only interpretation; checkpoint CSV reading; gate-state triage flowchart; known-halt playbook (incl. controlled reconciliation-resolution procedure from PGM-26.03); forward/demo attach protocol (PGM-25.07 dependency); monitoring cadence referencing PGM-29 outputs; latency expectations post-PGM-31.03 | Dry-run drill: second operator (or scripted checklist) executes cold start → trade window → controlled stop → restart-with-position recovery successfully |
| 08 | Certification | Consolidated regression suites re-run; register update | All green; findings F-031/F-032/F-034–F-036/F-043–F-045 CLOSED |

## Risks / notes

- The dedup-ring change touches the transaction path — keep key semantics identical;
  the ring only widens the memory window (strictly fewer false duplicates; no new ones).
- Runbook must be treated as a living certified artifact: any program changing startup,
  gates, or recovery updates it in the same phase (add to each program's DoD).
