# Provenance note (added 2026-08-03, Amendment 7)

`Phase_RuntimeCertification_TestRun_Results.csv` in this folder has a timestamp anomaly: its own
disk write time (2026-08-02 22:38:45) is earlier than the test-execution timestamp recorded inside it
(2026-08-02 23:21:13). A file cannot be written before the data it contains exists.

This was investigated on 2026-08-03. Every row was found verbatim, at the same timestamp, in
`MQL5/Files/FTS_TestResults.csv` — the MT5 terminal's own authoritative, append-only output log for
every test script run in this project's history (outside the git tree, since MQL5 scripts write
there by default): `FTS_Test_MarketDataEngine_Lifecycle` 12/12 PASS and
`FTS_Test_PreviousPeriodLevels_PartialAvailability` 6/6 PASS, both at 23:21:13.

**Conclusion:** the test executions and results are genuine. The anomaly is in how this CSV copy was
filed into `docs/` by an earlier session, not in the underlying evidence. No correction to the CSV's
content was needed or made. See `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Amendment 7, for
the full investigation.
