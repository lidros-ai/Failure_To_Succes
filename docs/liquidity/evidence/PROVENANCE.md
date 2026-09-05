# Provenance note (added 2026-08-03, Amendment 7)

`Phase_RuntimeCertification_TestRun_Results.csv` in this folder has a timestamp anomaly: its own
disk write time (2026-08-02 22:38:45) is earlier than the test-execution timestamp recorded inside it
(2026-08-02 23:32:19). A file cannot be written before the data it contains exists.

This was investigated on 2026-08-03. The real narrative was found verbatim in
`MQL5/Files/FTS_TestResults.csv` — the MT5 terminal's own authoritative, append-only output log for
every test script run in this project's history (outside the git tree, since MQL5 scripts write
there by default): `FTS_Test_Liquidity_Validation` genuinely FAILED (6 pass/1 fail) on a first run at
23:22:17 — the same stale-test-fixture pattern found in Program 5's Market Structure test — then
PASSED clean (7/7) on a re-run at 23:32:19, which is the result this evidence file reports.

**Conclusion:** the test executions and results are genuine. The anomaly is in how this CSV copy was
filed into `docs/` by an earlier session, not in the underlying evidence. No correction to the CSV's
content was needed or made. See `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Amendment 7, for
the full investigation.
