# Provenance note (added 2026-08-03, Amendment 7)

`Phase_RuntimeCertification_TestRun_Results.csv` in this folder has a timestamp anomaly: its own
disk write time (2026-08-02 22:38:44) is earlier than the test-execution timestamps recorded inside
it (2026-08-02 23:18:16 and 23:31:09). A file cannot be written before the data it contains exists.

This was investigated on 2026-08-03. Every row in this CSV was found verbatim, at the same
timestamps, in `MQL5/Files/FTS_TestResults.csv` — the MT5 terminal's own authoritative, append-only
output log for every test script run in this project's history (outside the git tree, since MQL5
scripts write there by default). That log independently shows the same real narrative: a first run
at 23:17-23:18 with real failures (stale test fixtures), fixed, then a clean re-run at 23:31 with
20/20 assertions passing across the 3 permanent tests (`FTS_Test_PublishCommittedContextEvent_Idempotency`
5/5, `FTS_Test_FVG_CommitThenPublish_Sequencing` 10/10, `FTS_Test_MarketContext_ConfigureInitializeStart`
5/5) — matching this program's certification claim exactly.

**Conclusion:** the test executions and results are genuine. The anomaly is in how this CSV copy was
filed into `docs/` by an earlier session, not in the underlying evidence. No correction to the CSV's
content was needed or made. See `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Amendment 7, for
the full investigation.
