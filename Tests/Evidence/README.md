# FTS Test Evidence Retention Convention

Program 2, Phase 11. This is where certification evidence is retained so a later reviewer — a human,
or a future program's own certification step — can independently open and verify a claim, rather than
trusting a narrative summary.

## Directory convention

```
Tests/Evidence/
  README.md                                  This document.
  <YYYYMMDD-HHMMSS>_<program>_<phase>/       One folder per certification run.
    *.log                                     Retained MetaEditor compile logs (UTF-16, as produced).
```

Each evidence folder is named with the run's timestamp, the program it was produced for (e.g.
`Program02`, `Program03`), and the phase or certification step it corresponds to (e.g. `Phase06`,
`Certification`). Compile logs inside are further prefixed with their own capture timestamp and source
file name by `Tests/Framework/Invoke-FTSCompileTest.ps1`'s `-EvidenceDir` parameter, so multiple runs
never overwrite each other's evidence.

## What gets retained

- **Compile logs** — the raw MetaEditor CLI log for every file compiled during a certification run,
  copied here by `Invoke-FTSCompileTest.ps1 -EvidenceDir <path>` (used directly, or via
  `Invoke-FTSTestRunner.ps1 -EvidenceDir <path>` for a whole category).
- **Test run summaries** — the `FTS_TEST_RUN_DISCOVERY`/`FTS_COMPILE_TEST`/`FTS_TEST_RUN_SUMMARY` lines
  a runner invocation printed, saved alongside the logs for that run (a reviewer should be able to see
  both the aggregate verdict and the exact per-file evidence it was computed from).
- **Regression comparisons** — once runtime execution is available (Phase 09's outstanding item), a
  scenario or regression run's actual output diff against a prior baseline.

## Reference format later programs must use to cite evidence

When a later program's own documentation (its `progress.md`-equivalent, or its `PGM-NN-*.md` phase
table) claims a phase is compile-verified or certified, it must cite the specific evidence folder and
file, e.g.:

> Compile-verified: see `Tests/Evidence/20260722-153000_Program03_Phase04/20260722-153012-FTS_Test_ConfigValidation.log`

A claim of "compile-clean" or "tests pass" with no evidence citation is not acceptable certification
evidence under this project's own standard (see `docs/institutional-roadmap/00-MASTER-ROADMAP.md`'s
"Certification Requirements" section, Amendment 1).

## What this is not

This is not a build-artifact cache and not a place for `.ex5` binaries — only logs and result summaries
that constitute *evidence a specific run happened and what it showed*. Compiled binaries live wherever
MetaEditor puts them by default; they are not certification evidence on their own (a stale `.ex5` proves
nothing about the current source).
