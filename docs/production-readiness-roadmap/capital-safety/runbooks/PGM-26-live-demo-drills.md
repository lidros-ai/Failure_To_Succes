# PGM-26 Operator Live-Demo Runbook — Outbox Drills A/B + Cancel-Escalation Drill

**Audience:** operator at the chart · **Time:** ~30 min active (plus order-wait) ·
**Account:** DEMO, HEDGING mode (margin-gate requirement)
**Build:** current Experts\Failure_To_Success\Failure_To_Success (PGM-26 phases 01–06 live;
D-CAPDENS telemetry lines are expected noise in this build)

**Log surfaces:** Toolbox → `Experts` tab (EA lines, prefix `[Failure_To_Success]`) and
`Logs` tab (terminal journal). Files root: `MQL5\Files\`.

---

## Pre-flight (5 min)

1. Start terminal fresh on the demo hedging account. One chart only: **EURUSD M15**.
2. Enable **Algo Trading** toolbar button.
3. Attach `Experts\Failure_To_Success\Failure_To_Success` to the chart. Defaults OK.
4. In `Experts` tab confirm the sequence:
   - `[Failure_To_Success] Configure | ... success=true`
   - `[Failure_To_Success] Start | ... all mandatory safety gates opened`
   - NO `MARGIN-MODE REFUSAL`, NO `OUTBOX INCIDENT`.
5. Keep this window open: `MQL5\Files\Failure_To_Success\Outbox\` (create shortcut now).
   It must be EMPTY of `FTS_ExecOutbox_*.csv` records before any order places.

## Drill A — crash-window abort (stamps Phase 02)

6. Wait until an order actually places: Trade tab shows a LIMIT order AND `Experts` tab
   shows the placement/metrics line (`candidate_id=… entry=… volume=…`). Patience: the
   certified window placed within hours; any pending order qualifies for the drill.
7. Confirm the outbox folder NOW contains one unresolved record
   (`FTS_ExecOutbox_<id>.csv`, last field block `resolution` = UNRESOLVED) — evidence #1.
8. **Force-kill** the terminal: Task Manager → Details → `terminal64.exe` → End task.
   Do NOT detach the EA normally (that would run clean shutdown persistence).
9. Restart the terminal. The chart restores but the EA is NOT running.
10. Reattach the EA to EURUSD M15.
    **EXPECT FAIL-CLOSED ABORT:**
    - `Experts` log: `[Failure_To_Success] OUTBOX INCIDENT | Startup aborted: 1 unresolved
      execution-outbox intent(s) from a prior session (crash window)...`
    - Gates closed; EA start fails. Evidence #2 (screenshot / right-click log → export).

## Drill B — manual reconcile → clean start (+ Phase 01 formality)

11. In the terminal Trade tab, manually restore broker truth to "no live intent":
    cancel the resting pending order (right-click → Cancel) unless you deliberately
    want to keep it for continued trading (then instead let it fill/cancel naturally
    BEFORE clearing — the point is: no untracked live order may remain).
12. Close the EA/chart cleanly first (remove EA), then move ALL files from
    `MQL5\Files\Failure_To_Success\Outbox\` into a backup folder
    (`Outbox_Incident_<date>\` next to it). This is the manual reconciliation step
    until Phase 02.04 auto-adoption lands.
13. Reattach the EA.
    **EXPECT CLEAN START:**
    - No OUTBOX INCIDENT line; `Start | ... all mandatory safety gates opened`.
    - Same-trading-day restart additionally shows
      `[Failure_To_Success] Capital-state restored | day_baselines_restored=true | …`
      (Phase 01 formality — peaks/daily baselines survived the kill). Evidence #3.
    - Drawdown/peak figures on the dashboard match pre-kill values (not re-bootstrapped).

## Drill C — cancel-escalation (opportunistic, optional)

Natural candidate expiry (~96×M15 bars) makes exact timing impractical without a temp
input seam (deliberately deferred). Capture the drill IF convergence occurs:

14. While a standing pending order exists, sever connectivity (disable network adapter /
    unplug cable) around a candidate-expiry boundary (closed-bar refresh).
15. **EXPECT while offline:** after the expiry cycle,
    `[Failure_To_Success] CANCEL ESCALATION | ticket=<t> | attempts=N | retcode=<r> |
    reconciliation_required=true | projection_pinned=true | escalations=K`
    — possibly several throttled lines (60 s cadence), dashboard projection pinned.
16. Restore connectivity. **EXPECT recovery:** a later cycle's cancel succeeds
    (`already_resolved`/accepted) or Reconcile observes the order gone; projection clears;
    no duplicate order appears. If the reconciliation latch persists abnormally across
    healthy cycles, restart per Drill B steps 12–13 and file the log for triage.

If no natural convergence occurs during the session, record "not observed" — the
escalation contract is already unit-stamped 13/13; the drill remains a live bonus.

---

## Evidence checklist

| # | Artifact | Stamps |
|---|---|---|
| 1 | Unresolved outbox CSV listing (pre-kill) | PH02 drill A |
| 2 | OUTBOX INCIDENT log excerpt post-reattach | PH02 drill A |
| 3 | Clean-start log + `Capital-state restored` line | PH02 drill B + PH01 formality |
| 4 | (if occurred) CANCEL ESCALATION + recovery excerpts | PH06 |

Drop artifacts into `docs/production-readiness-roadmap/capital-safety/evidence/live-demo/<date>/`
and stamp the program file + register rows (F-002/F-005 → VERIFIED-with-live-evidence).
