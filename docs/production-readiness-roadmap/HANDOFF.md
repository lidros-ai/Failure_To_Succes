# SESSION HANDOFF — READ ME FIRST (updated 2026-08-25, start of session)

New session: read this file top-to-bottom (~2 min) plus the three linked docs' relevant
sections and you are fully oriented. Do NOT re-audit the codebase.

## You are here

Roadmap: `docs/production-readiness-roadmap/` (Generation 2; extends frozen institutional
roadmap PGM-01..25; chartered via Amendment 42 in `docs/institutional-roadmap/00-MASTER-ROADMAP.md`).

**Active program: PGM-26 Capital-Safety & Durability Hardening**
(`programs/PGM-26-capital-safety-durability-hardening.md` — phase table is the source of truth)

| Phase | Status |
|---|---|
| 00 design reads | ✅ COMPLETE (`capital-safety/design/PGM-26-phase00-design-notes.md`; §8 = binding operator decisions; §9 = implementation record) |
| 01 capital-state persistence | ✅ CERTIFIED (Core/FTS_CapitalStatePersistence.mqh + 5 Integration wiring points; unit 17 asserts; scenario 6/6×2; M15 regression PASS after root-causing the **FVG orphaned-transaction bind defect** — fixed in FairValueGap BindClosedBarCycle via rollback ceremony) |
| 02 execution outbox | ✅ wired+regression-verified; CERT stamp pending kill-restart drills A/B (**live-chart operator session**, see below). Contract Core/FTS_ExecutionOutboxContract.mqh; ENTRY+POSITION_ACTION sites fail-closed wired; CANCEL site deferred-with-rationale; startup orphan-scan fail-closed in CompleteStartupRecovery |
| 03 margin gate + resolution | ✅ **COMPLETE (2026-08-25)** — gate LIVE; journal wired; unit 12/12 + scenario 16/16 both via automated tester harness; INOUT structurally unresolvable (Leg X) / non-INOUT resolves+suppresses (Leg R) / flag halts engine (Leg H); netting-demo refusal = operator-optional formality |
| 04–06 | ✅ **04 RE-LANDED + UNIT-CERTIFIED, 05 COMPLETE, 06 IMPLEMENTED (2026-08-25, this session)** — see program file notes. **CRITICAL DISCOVERY:** the prior session's PH04 edits were found absent from the tree (suite compile failed 12 errors) — re-implemented to spec and re-certified (13/13). PH05 remainder landed (intent-bind attach_stop_loss refusal + `FTSValidateRequestProtectiveLevels` request-builder SL/TP equality; 21/21). PH06 escalation landed (cancel result flags + Integration counted throttled warning + Position `MarkReconciliationRequired` latch; projection pinned; 13/13). Final-tree consolidated sweep: 16 suites green except ExecutionOutbox 17/1 (= known F-047 debt). Evidence: `capital-safety/evidence/Phase040506_CompileAndIntegrity.csv` + `Phase040506_AutomatedTesterSweep.csv`. Both EA copies 0/0 SHA256-identical |

## Exact next actions (in order)

0. **PGM-27 STARTED (2026-08-25 evening)** — Phase 00/01 design docs committed under
   `store-lifecycle/design/`; D-CAPDENS temp instrumentation is CURRENTLY IN THE TREE
   (five `g_DCAPDENS_*` counters in MS/LQ/OB engines + per-sim-minute emission line in
   root EA; legacy tester Diagnostics print suppressed under MQL_TESTER for these runs;
   compiled 0/0 both copies). **REVERT-OBLIGATION:** after R1–R3 harvest, remove ALL
   D-CAPDENS code AND restore the unconditional Diagnostics print, recompile 0/0 both.
   **PGM-26 M15 REGRESSION VERDICT: PASS — byte-match confirmed 2026-08-25 ~23:27 wall**
   (`sell limit 1.51 EURUSD @ 1.19106 sl 1.19172 tp 1.19007`, candidate_id=1, risk=1.00%,
   R=1.50)    through the PH05 intent-bind + request-builder interlocks on the final tree;
   **   stamp written into program file 2026-08-26**. **F-047/F-048/F-010 ALL STAMPED GREEN
   (2026-08-26 morning)**: ExecutionOutbox 20/20, Entry DuplicateDetection 18/18,
   TradePlanPersistence AtomicWrite 17/17 — via automated harness. F-010 debugging
   yielded two durable lessons: (a) `!FileIsEnding` after pure writes is TRUE in tester
   (predicate inverted per-runtime — replaced with bytes+error check); (b) FileMove/
   FileCopy destinations are ALWAYS terminal-local (COMMON targets error 5004) — the
   CFTSCapitalStatePersistence direct-write fallback is the codebase precedent for
   COMMON stores; production TradePlanPersistence config keeps use_common_files=false.
   Suite fixture note: SFTSApprovedTradePlanInput has NO approved_plan_id field — derive
   record id from plan.approved_plan_id post-build. **R1-DENS COMPLETE + HARVESTED**
   (`store-lifecycle/evidence/Phase00_R1_Run.csv`): zero capacity refusals through the
   A22 cap-hit window — Blocker 6 reclassified latent-not-acute; Phase 01 defaults
   filled floor-based (2000-bar horizons, B=64) and READY FOR OPERATOR SIGN-OFF, then
   PGM-27 Phase 02 implementation. D-CAPDENS revert still owed before Phase 02 edits.
1. ~~Stamp Phase 03~~ DONE · ~~Phases 05–06~~ **DONE (2026-08-25)**: 05 COMPLETE, 06 IMPLEMENTED with final-tree consolidated sweep green (sole remaining suite fail = F-047 known test debt, queued).
2. **One operator live-demo session** stamps Phases 02 (+01 formality) AND the Phase 06 exhaustion drill: attach EA → order places → force-kill terminal64 → reattach ⇒ expect `OUTBOX INCIDENT` abort (drill A); clear per runbook → clean start (B); confirm `Capital-state restored | day_baselines_restored=…` log line; optionally force a cancel-exhaustion to observe `[Failure_To_Success] CANCEL ESCALATION` + reconciliation latch.
3. **Certified M15 regression verdict** — run is executing in background now; stamp PGM-26 PH04/05/06 regression row from its journal result (see action 0 harvest recipe).
4. Then Phase 07 certification consolidation (F-047/F-048 test-debt disposition, F-010 disposition, netting-demo formality if available) → PGM-27 (Blocker-6 capacity walls) per its program file; then resume PGM-25 Phases 02–08.

### Session-tooling notes (learned 2026-08-25, apply to future harness runs)

- Agent journal is append-only across runs: slice `FTS_TEST_RESULT` lines past a pre-run count or you will misattribute stale results.
- Tester ini window MUST be `FromDate=2026.08.19` / `ToDate=2026.08.21` for GOLD# — earlier dates abort ("some error after pass finished") with ZERO agent-journal entries.
- Invoke multi-suite harness batches from a `.ps1` file; `powershell -File` does not expand PowerShell array arguments.
- Trust-but-verify prior-session claims: verify claimed implementations exist at file level (grep for named fields/functions) before building on them.

## Hard rules (unchanged)

- Both EA copies byte-identical + compiled 0 errors / 0 warnings EVERY change
  (`Tests/Framework/Invoke-FTSCompileTest.ps1 -TargetPath <root.mq5>` on BOTH
  Include\ and Experts\ copies; SHA256 compare).
- Temp diagnostics `D-*`: add → run → revert, never commit.
- Fail-closed direction only. No AI runtime. Execution stays sole broker-write authority.
- Launch tester from real install path `C:\Program Files\MetaTrader 5\terminal64.exe`
  `/config:<ini>`; ini needs FromDate<ToDate (equal dates = silent reject).
- Tester agent sandboxes reset Files between runs; `[TesterInputs]` ignored — use Inputs tab/.set.
- M15 is THE timeframe (operator directive); M5 only legacy baseline.
- Evidence CSVs into `capital-safety/evidence/`; update AUDIT-FINDINGS-REGISTER statuses.

## Automated test-harness recipe (proven 2026-08-25; rebuild, don't commit)

To runtime-run any Tests/** script suite WITHOUT operator chart-attach:

1. Generate wrapper `Experts\Failure_To_Success\D-Auto_<SuiteName>.mq5`:
   suite source minus ALL `#property` lines, `void OnStart(` renamed to
   `void TestEntry(` (else MetaEditor classifies it SCRIPT and tester says
   "wrong program type"), then append EA glue:
   `int OnInit(){EventSetMillisecondTimer(200);return(INIT_SUCCEEDED);}`
   `void OnTimer(){EventKillTimer();TestEntry();ExpertRemove();}`
   `void OnTick(){}  void OnDeinit(const int reason){}`
2. Compile via `Tests/Framework/Invoke-FTSCompileTest.ps1` (writes .ex5 beside source).
3. Ini `[Tester]`: `Expert=Failure_To_Success\D-Auto_<SuiteName>` — BaseName only,
   NO `.mq5` extension (else tester looks for `<name>.mq5.ex5` and fails);
   `Symbol=GOLD#`, `Period=M15`, `Model=4`, `FromDate<ToDate` (equal=silent reject),
   `Visual=0`, `Optimization=0`, `ShutdownTerminal=1` (terminal exits after run).
4. Close any running terminal64 first (single-instance); launch real install path
   `C:\Program Files\MetaTrader 5\terminal64.exe /config:"<ini>"`; poll process exit;
   restore the plain terminal afterwards.
5. Parse results from `%APPDATA%\MetaQuotes\Tester\<TerminalID>\Agent-127.0.0.1-3000\logs\
   YYYYMMDD.log` for `FTS_TEST_RESULT subject=... result=... pass=.. fail=.. total=..`
   (UTF-16 BOM; file locked while running - open with FileShare ReadWrite).
   NOTE: agent logs are NOT under the terminal data folder's Tester\ dir.
6. Delete all D-Auto_* wrappers/ex5/inis afterwards (D-* never committed).

Known env-blocked suites (fail in tester, pass on chart attach): history-fixture
suites (OrderBlock etc., `history_copied=-1`), CapitalState roundtrip asserts
(MQL_TESTER suppression by design), simulated-clock expiry scenarios.

## Key anchors

- Findings register: `AUDIT-FINDINGS-REGISTER.md` (F-001 VERIFIED, F-002 wired,
  F-003 gate live, F-004 wired…)
- Root EA copies currently SHA256-identical, last verified 0/0 this session.
- Environment quirk history: Amendments 39–41 in master roadmap (tester "kills" were
  tooling false-negatives; long runs work when launched correctly).
