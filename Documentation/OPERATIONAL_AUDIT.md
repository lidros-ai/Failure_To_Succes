# Operational audit — 2026-10-25

Current follow-up result: **15/15 operational cases behaved as expected, with 247 passing runtime assertions and zero failed assertions in the positive suites**. The separate intentional-failure fixture correctly failed. All 25 new policy-rejection assertions passed. All 20 automation checks, including real compiler-cache failure recovery, passed again. The final deployed EA compiled with **0 errors and 0 warnings**.

The completed eight-bar HFM real-tick run passed **7/7 runtime qualification criteria**, with **1,003 ticks, 9 processed bars, and 0 routing failures**. Its launcher hit the explicitly selected 900-second timeout shortly before completion; the original TIMEOUT remains retained separately from the verified completion PASS. See the correction and evidence details below. This run had no trade transactions, so unattended trading readiness remains false.

The fresh matrix is `.local/validation/operational-20261025-170404/`; the latest aggregate is `.local/validation/operational-final.json`. Earlier failed backtests and the pre-correction aggregate remain retained.

## Initial audit evidence

The initial audit below records the supporting operational workflows before the integration correction. The latest result for each of 14 cases has its expected outcome. The passing runtime suites recorded **222 assertions, zero failed assertions**. A separate deliberate failure fixture correctly returned FAIL and a nonzero exit code; it is not included in the 222 passing assertions.

| Runtime suite | Passing assertions |
| --- | ---: |
| Configuration validation | 7 |
| Confirmation freshness | 9 |
| Mandatory confirmation gates | 38 |
| EURUSD/USDJPY position sizing | 56 |
| Exposure/loss limits | 31 |
| Execution approval interlocks | 6 |
| Execution request integrity | 21 |
| Cancel escalation | 13 |
| Execution outbox | 20 |
| Trade-plan persistence | 17 |
| Native scenario reporting | 4 |
| **Total** | **222** |

The other operational cases verified the required EURUSD/USDJPY history, real-tick downloading, and deliberate assertion failure reporting. The prior complete compile sweep had 118/118 expected outcomes, including two intentional compiler-error fixtures. The root EA was rebuilt during this audit with 0 errors and 0 warnings; the six regression compile fixtures were also rerun after stricter complete-summary checking and all behaved as expected.

## Operational corrections

- Build manifests now verify source/dependency/compiler and binary hashes. A failed rebuild invalidates the manifest, preventing reuse of an old `.ex5`. Changing the root EA also invalidates the smoke wrapper's cache.
- An exclusive workspace lock prevents this launcher's preparation, deployment, and runtime commands from overlapping.
- Runtime failures and timeouts retain structured status and reasons. Preparation and running states are also recorded.
- Assertion results must belong to expected subjects and have positive, consistent counts. Unrelated, empty, malformed, and contradictory PASS summaries are rejected.
- History validation requires every requested symbol, all eight timeframe records, and each requested tick day; a summary alone cannot satisfy it.
- Agent log capture is restricted to the selected terminal ID, with only newly appended bytes considered.
- Multi-symbol history preparation was added before the sizing test. The first run lacked usable USDJPY data and failed; after preparation, the same unmodified sizing suite passed 56 assertions. The downloader now allows a longer bounded first-load wait and retains symbol/quote/latest-history diagnostics.
- History diagnostic fields no longer introduce extra CSV columns. UTF-8 test source is read explicitly, and generated wrappers fail initialization if timer creation fails.

Twenty automation checks passed, including real compilation, a failed rebuild with an old binary present, retry after that failure, repaired source, changed dependencies, and a modified binary. Evidence replay also verified rejection of wrong-suite assertions, inconsistent/empty counts, missing timeframes/tick days, duplicate data, and summary-only history.

## Evidence and limits

`.local/validation/operational-final.csv` contains the latest case results and their original run paths. It combines the full matrix with targeted reruns after corrections; the earlier failed runs remain retained. The final targeted history/sizing audit is `.local/validation/operational-20261025-161922/`.

Other evidence:

- `.local/validation/automation-checks.json` and `cache-183c090b379b45dcacc2a958d0315ad1/`: 20 automation checks and real compiler fixtures.
- `.local/validation/regression-audit.txt`: regression compiler recheck.
- `.local/runs/20261025-161924-f22c353c-History/`: successful two-symbol history and broker catalog/specifications.
- `.local/runs/20261025-162032-6092b9f9-Test/`: final 56-assertion sizing result.
- `.local/runs/20261025-162221-96628415-Backtest/`: final HFM real-tick main-EA smoke run, HTML report, runtime CSVs, and explicit FAIL qualification result.

The pre-correction real-tick check used EURUSD M15, 2026-10-20, Model 4, and a two-closed-bar limit. It completed its report but returned `qualified=false`, score 42.86, 3/7 criteria passed, 78 qualified ticks, 0 successfully qualified closed bars, and 3 routing failures. Structure event 64 was still rejected at age 23 against maximum 20. The short run also remained below the 100-qualified-tick requirement. Extending the run would not erase the recorded routing failures, so the run was not repeated merely to obtain a positive score. No thresholds were lowered.

**Full-EA qualification is separate from these operational results.** Existing short main-EA runs rejected stale confirmation/structure evidence and failed qualification. The freshness test verifies that rejecting evidence beyond 20 bars is intentional; that does not establish that the complete integration handles every no-trade condition correctly. No strategy freshness/risk/qualification threshold was relaxed to produce passing results.

The pre-correction source trace identified the integration concern addressed below: `CFTSConfirmationEngine::CollectStructure` returns false when required structure evidence cannot be built, including stale evidence. The closed-bar coordinator propagates a false `EvaluateScheduled` return through its Confirmation failure path, and the root records a routing failure. The guard's rejection is tested and correct; whether a particular absence/staleness condition should instead be represented as a normal no-trade outcome needs an explicit outcome contract and regression coverage. It should not be resolved by matching error-message text, accepting stale evidence, or disabling qualification checks.

The pre-correction summary is retained as `.local/validation/operational-pre-policy.json`; it records operational PASS separately from main-EA qualification FAIL and sets unattended-trading readiness to false. See [DEVICE_VALIDATION.md](DEVICE_VALIDATION.md) for the initial main-EA findings and [AUTOMATION.md](AUTOMATION.md) for repeatable commands. The audit does not clear the full system for unattended trading or establish all-suite runtime correctness.

## Stale-evidence integration correction

The follow-up correction gives the collector a typed policy-rejection reason. Valid but expired committed structure evidence, missing required structure/liquidity events, and missing/stale required timeframe alignment can complete a current rejected confirmation. Malformed contracts, invalid provenance, dependency failures, and invalid current context continue to fail evaluation.

For a policy rejection, the engine resets all scoring evidence and supplied flags, attaches the current bound context, and uses the ordinary scoring, result commit, scheduler permit consumption, and downstream entry path. The explicit rejection is a hard veto, so another component's high score cannot authorize an entry. A new rejected result replaces any previous actionable result. No freshness limit, scoring threshold, financial risk limit, or qualification criterion was relaxed.

`FTS_Test_Confirmation_PolicyRejection.mq5` covers fresh actionable evidence, score-independent stale rejection, empty-evidence rejection with current context, new result identity, no reused structure, missing-component policy reasons, and genuine malformed-input/internal-error failures. The existing mandatory-gate suite shares extracted fixture builders; its test body is unchanged. The operational audit now includes this new regression case.
The follow-up HFM real-tick run (`.local/runs/20261025-164627-e73fbea8-Backtest/`) completed eight closed M15 bars through 2026-10-20 02:00. The EA reported **qualified=true, score 100.00, 7/7 criteria, 1,003 ticks, 9 processed bars, 7,200 timers, and 0 routing failures**. Current confirmation/context provenance passed, rejected decisions required no entry permit, and no trade transactions occurred. This verifies the no-trade integration path; trade fills, position management with open positions, and profitability remain outside this run's coverage.

The launcher's explicitly requested 900-second watchdog expired shortly before MT5 finished (tester runtime 15:27). Its original `result.json` remains TIMEOUT. After the tester completed and the terminal exited, the final HTML report and runtime CSVs were collected; `completion-journal.log` contains only this run's timestamp range from this terminal's tester journal, and `completion-result.json` records the separate completed qualification PASS. The final CSV independently records FINAL/PASS with the same counts. An initial OrderBlock ATR-not-ready startup cycle was retried before initialization and remains visible in the journal; the run is not described as having no diagnostic failures of any kind.

The timeout also exposed an attempt to copy an exclusively held live CSV before reporting timeout. The launcher now records timeout immediately after saving fresh logs and before copying runtime CSVs. The documented eight-bar command uses the existing 1,800-second default explicitly. No timeout is converted into a launcher PASS.

The final follow-up matrix passed 15/15 expected outcomes with 247 positive assertions. Its policy-rejection suite passed 25/25; risk, execution, persistence, history, and intentional failure reporting were all rerun after the correction. See the current summary at the top of this document.
