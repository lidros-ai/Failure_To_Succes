# HFM device validation — 2026-10-25

Configuration and automation were exercised against the saved **HFMarketsGlobal-Demo** session on this Windows PC. The terminal confirmed demo hedging mode, 1:1000 leverage, and EURUSD availability. Credentials remain in MT5; no passwords are stored in the project.

A subsequent [operational audit](OPERATIONAL_AUDIT.md) expanded runtime coverage to 222 passing assertions across configuration, risk, confirmation, execution, persistence, and scenario reporting; added verified build-cache/error-reporting checks; and corrected secondary-symbol history preparation. Its results supplement the initial checks below.

| Check | Observed result |
| --- | --- |
| Root EA | Existing deployed binary retained; source/include paths resolve on this PC. |
| Complete compile sweep | 118/118 expected outcomes: 78 Unit, 7 Integration, 27 Scenario, 6 Regression. Includes two intentional compiler-error fixtures. Every positive compilation had 0 errors and 0 warnings. This is compile evidence, not 118 runtime passes. |
| Runtime unit wrapper | Execution-outbox suite: 20 assertions passed, 0 failed. |
| Native scenario runner | Assertion/reporting scenario template: 4 assertions passed, 0 failed. |
| Month of EURUSD bars | 2026-09-25 through 2026-10-24, end exclusive: available M1/M5/M15/H1/H4/D1/W1/MN1 data returned successfully. |
| Real ticks and short-window bars | 2026-10-19 through 2026-10-20: 107,650 ticks returned, with all eight bar requests passing after weekly/monthly containing-period handling was added. |
| Production-EA tester execution | Initialized, processed simulated events, stopped at the bounded smoke limit, and produced HTML reports and runtime CSVs. **EA runtime qualification failed**, as detailed below. |

## Remaining strategy qualification findings

The Monday-opening run (`20261025-153229-c63fd8b8-Backtest`) rejected stale required confirmation timeframe evidence across the weekend. Its first smoke-wrapper implementation also counted the initial pre-tick history jump. The wrapper was corrected to establish its baseline on the first simulated tick. The original run's result was corrected to FAIL after inspecting the qualification CSV; report creation alone was not sufficient evidence of strategy success.

The corrected midweek run (`20261025-154149-60510649-Backtest`, 2026-10-20, EURUSD M15, M1 OHLC, two closed bars) also failed qualification. The journal reports:

> Structure evidence is stale. source_contract=COMMITTED_STRUCTURE_EVENT event_id=64 cycle=1 generation=1 confirmation_bar_time=2026.10.19 18:45 reference_time=2026.10.20 00:30 Age=23 maximum=20.

Final qualification was `qualified=false`, score 42.86, 3/7 criteria passed, 53 qualified ticks, 0 successfully routed closed bars, and 3 routing failures. The short window also did not meet the default minimum of 100 qualified ticks. Trading remained gated. These observations do not establish a broker installation problem or justify changing strategy freshness limits.

The automation now requires the EA's own `qualified=true` result for Backtest PASS. A completed report with failed qualification is retained and returns failure. The stale-evidence rejection needs a separate strategy/runtime investigation before claiming trading readiness. No freshness, risk, or qualification threshold was relaxed, and no trading-engine source was changed during device setup.

## Retained local evidence

Generated evidence is intentionally ignored by Git and contains device/account context:

- `.local/validation/test-compile.txt` and `.local/all-compile/`: complete compile sweep.
- `.local/runs/20261025-152425-00194c87-Test/`: runtime unit assertion summaries and HTML report.
- `.local/runs/20261025-154402-b7a97c38-Scenario/`: final scenario assertion summary, preset, runtime CSV, and HTML report.
- `.local/runs/20261025-152839-83e9ad52-History/`: month-of-bars report.
- `.local/runs/20261025-154058-a1ea65cc-History/`: final successful bar/tick report.
- `.local/runs/20261025-154149-60510649-Backtest/`: corrected smoke report, fresh journal, runtime/qualification CSVs, and FAIL result.

Use [AUTOMATION.md](AUTOMATION.md) for commands and limitations. Full-period profitability, real-tick strategy qualification, and all-suite runtime correctness have not been established by this setup work.
