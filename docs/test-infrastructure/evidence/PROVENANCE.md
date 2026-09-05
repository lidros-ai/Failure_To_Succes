# Provenance note (added 2026-08-03, Amendment 7)

`Phase_RuntimeCertification_TestRun_Results.csv` in this folder has a timestamp anomaly: its own
disk write time (2026-08-02 22:38:45) is earlier than the test-execution timestamps recorded inside
it (2026-08-02 23:18:16 through 23:31:09). A file cannot be written before the data it contains
exists.

This was investigated on 2026-08-03. Spot-checked rows from this CSV — including
`FTS_Test_Assert_Smoke`'s intentional `deliberate_failure_demonstration` FAIL (4 pass/1 fail, by
design) and `FTS_Test_EngineIsolated_Pattern`'s real fail-then-fix-then-pass sequence (FAIL at
23:18:16/23:19:18, PASS 7/7 at 23:31:09) — were found verbatim, at the same timestamps, in
`MQL5/Files/FTS_TestResults.csv`, the MT5 terminal's own authoritative, append-only output log for
every test script run in this project's history (outside the git tree, since MQL5 scripts write
there by default). The `FTS_TestResults.csv` "SUMMARY row at 2026.08.03 04:42:40" separately cited
in `docs/institutional-roadmap/programs/PGM-02-test-infrastructure.md` was also independently
confirmed present at that exact timestamp in the same authoritative log.

**Conclusion:** the test executions and results are genuine. The anomaly is in how this CSV copy was
filed into `docs/` by an earlier session, not in the underlying evidence. No correction to the CSV's
content was needed or made. See `docs/institutional-roadmap/00-MASTER-ROADMAP.md`, Amendment 7, for
the full investigation.
