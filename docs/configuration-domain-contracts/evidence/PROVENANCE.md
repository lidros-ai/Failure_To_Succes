# Provenance note (added 2026-08-03, Amendment 7)

`Phase_RuntimeCertification_TestRun_Results.csv` in this folder has a timestamp anomaly: its own
disk write time (2026-08-02 22:38:45) is earlier than the test-execution timestamps recorded inside
it (2026-08-02 23:20:10 and 23:21:13). A file cannot be written before the data it contains exists.

This was investigated on 2026-08-03. Every row was found verbatim, at the same timestamps, in
`MQL5/Files/FTS_TestResults.csv` — the MT5 terminal's own authoritative, append-only output log for
every test script run in this project's history (outside the git tree, since MQL5 scripts write
there by default): `FTS_Test_CFTSConfiguration_Validation` 7/7 PASS at 23:20:10,
`FTS_Test_Domain_Validation` 11/11 PASS and `FTS_Test_EffectivePolicy_FailClosed` 7/7 PASS both at
23:21:13.

**Conclusion:** the test executions and results are genuine. The anomaly is in how this CSV copy was
filed into `docs/` by an earlier session, not in the underlying evidence. No correction to the CSV's
content was needed or made. See `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Amendment 7, for
the full investigation.
