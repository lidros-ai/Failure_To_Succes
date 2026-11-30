# MT5 automation on this PC

FTS is a native MQL5 Expert Advisor. Its integration engine composes market data, timeframe/indicator data, structure, liquidity, order blocks, fair value gaps, market context, confirmation, entries, risk, execution, positions, lifecycle, portfolio, recovery, analytics, optimization, and visualization. The root EA routes terminal events into this pipeline. Broker contracts are queried at runtime; changing broker does not require replacing risk or strategy defaults.

The original repository had a compiler wrapper and a compile-only test discovery runner. An automated runtime-test recipe existed in `docs/production-readiness-roadmap/HANDOFF.md`, but its temporary launch tools were not retained. MarketData already requests recent bars internally; it is not a standalone bulk-history downloader. The Optimization engine provides evaluation infrastructure, not a Windows scheduler or a replacement for Strategy Tester.

`Tools/Invoke-FTSAutomation.ps1` now supplies deployment, history requests, backtests, scenario tests, and runtime script-test wrappers. `Tools/FTS.Device.ps1` discovers the installation via MT5's `origin.txt`, avoiding old-PC paths. The compiler and test discovery runner use that discovery too. Compiler success requires a complete summary with zero errors and zero warnings; expected compiler-error fixtures require actual compiler errors, not just a failed launch.

Build reuse now requires a PASS manifest with matching source/dependency/compiler hashes and the current binary hash. Failed compilation invalidates the manifest even if an old `.ex5` remains. Dependencies include the root EA source used by the smoke wrapper. Commands acquire an exclusive workspace lock, so preparation/deployment and terminal runs cannot overlap through this launcher.

## Account and device

Use the saved MT5 session on **HFMarketsGlobal-Demo**, not Demo3. Log in and save the trading password inside MT5. No script requests, reads, or stores a password. The login number is stored only in ignored `.local/device.json` when supplied with `-Login`.

Start PowerShell in the project folder. These examples use the existing saved device profile:

```powershell
# Discover MT5, link Include to the workspace, synchronize and compile the root EA when needed.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Setup

# Request available bars for M1/M5/M15/H1/H4/D1/W1/MN1 from HFM.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode History -Symbol EURUSD -FromDate 2026-09-25 -ToDate 2026-10-24

# Also request real ticks, in daily chunks. Use short windows initially.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode History -Symbol EURUSD -FromDate 2026-10-19 -ToDate 2026-10-20 -DownloadTicks

# Full EA backtest: HFM symbol data, M15, real ticks, simulated USD 10,000, 1:1000 leverage.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Backtest -Symbol EURUSD -FromDate 2026-10-20 -ToDate 2026-10-21 -Model 4

# Bounded tooling check: include the unchanged production EA, stop after two closed M15 bars.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Backtest -Symbol EURUSD -FromDate 2026-10-20 -ToDate 2026-10-21 -Model 1 -SmokeBars 2

# Longer real-tick qualification check; allow 30 minutes on this PC.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Backtest -Symbol EURUSD -FromDate 2026-10-20 -ToDate 2026-10-21 -Model 4 -SmokeBars 8 -TimeoutSeconds 1800

# Verify the assertion/reporting framework end to end in the tester.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Scenario -Model 1

# Run an OnStart unit/integration/regression script through a generated tester EA.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Invoke-FTSAutomation.ps1 -Mode Test -TestPath Tests\Unit\ExecutionOutbox\FTS_Test_ExecutionOutbox_Phase02.mq5 -Model 1

# Compile regression suites, including the two intentional compiler-error fixtures.
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tests\Framework\Invoke-FTSTestRunner.ps1 -Category Regression -EvidenceDir .local\regression-compile
```

Close MT5 before History, Backtest, Scenario, or Test. Alternatively, add `-RestartTerminal` to request a graceful close. Resolve dialogs manually if it cannot close; processes are never force-killed. The automated terminal exits after a successful run. Reopen MT5 normally when finished.

Add `-PrepareOnly` to generate configurations without closing or launching MT5. Add `-Rebuild` to force compilation. Supply `-DataPath` if more than one MT5 installation exists. Use exact broker symbol names from Market Watch; History accepts comma-separated names, while a backtest uses one symbol. Dates are calendar boundaries in broker history time, with ToDate exclusive.

## Results and limits

Each invocation retains its configuration, input preset, and fresh journal entries under `.local/runs/<id>-<mode>`. History adds `history.csv`, recording symbol specifications, data counts, time coverage, errors, and a summary. Tester runs retain `report.htm` and available report PNGs; assertion runs also retain `assertions.txt`. Fresh runtime/qualification CSVs are copied from agent sandboxes before another test can reset them. Successful runs add `result.json`; failed production-EA qualification also records a FAIL result. Only log bytes added during that invocation are considered, so old PASS results cannot satisfy a new run.

Run status is recorded as PREPARED, RUNNING, PASS, FAIL, or TIMEOUT. Failures after creating a run folder retain their reason in `result.json`. Agent logs are restricted to this terminal's data ID. Test results must name the expected subjects and contain positive, consistent assertion counts; an unrelated or empty PASS summary is insufficient. History results must include all requested symbols, eight timeframe rows per symbol, and every requested tick-day row. A PASS summary alone is insufficient.

History PASS means requests returned available data without an API error; it does not certify complete coverage or absence of gaps. Weekly/monthly requests include preceding context so short windows still contain a period opening. Real-tick requests may be empty on closed-market days. Broker retention, symbol-specific availability, and terminal bar limits constrain history. Strategy Tester also requests the data needed by its model.

The downloader retains the broker's symbol catalog, quote/specification diagnostics, and a latest-history probe when a requested M1 window is empty. Newly selected symbols get a bounded initial history wait instead of being declared unavailable after three seconds. Diagnostic text does not insert extra CSV separators. Multi-symbol tests need history for every symbol they use: the position-sizing suite uses EURUSD and USDJPY, even when its tester chart is EURUSD.

`-Model 1` (M1 OHLC) and `-Model 2` (open prices) are useful for tooling checks; they do not replace real-tick validation. Backtest PASS requires successful EA initialization, a report, and the production EA's own `qualified=true` result. It does not establish profitability or production certification. Read the report and journal for trade results. `-SmokeBars` uses a tester-only wrapper that includes the production source and calls `TesterStop()` after that many closed bars. Its first simulated tick establishes the bar baseline. The default (0) runs the ordinary EA through the full interval. Scenario/Test PASS additionally requires fresh standard assertion summaries, all passing.

The initial Monday-opening check on 2026-10-19 and the corrected midweek check on 2026-10-20 completed but failed EA qualification on stale confirmation/structure evidence. Short low-tick smoke windows may also fall below the default 100 qualified ticks. The completed tester report alone was insufficient. See [DEVICE_VALIDATION.md](DEVICE_VALIDATION.md) for the exact observations. The automation propagates qualification failure instead of treating report creation as strategy success. No freshness, risk, or qualification guard was relaxed.

Some existing tests require January 2020 history or real chart context; some deliberately behave differently under `MQL_TESTER`, and the assertion smoke script deliberately includes a failure. No configuration can turn these into universal passing tests. Review `Tests/README.md` and the handoff's environment-blocked suite list before a broad runtime sweep. The runtime wrapper supports self-contained OnStart suites with absolute includes; it rejects EA event handlers and compile-error fixtures.

No scheduled Windows tasks are installed. Runtime automation disables chart trading in its custom configuration, uses local tester agents, and disables remote/cloud agents. Full-EA backtests explicitly use tester-local persistence rather than the root input's shared Common folder default. History is a read-only demo-server utility. No production trading defaults or financial risk limits are changed.

Official references: [MT5 startup configuration](https://www.metatrader5.com/en/terminal/help/start_advanced/start), [CopyRates](https://www.mql5.com/en/docs/series/copyrates), [CopyTicksRange](https://www.mql5.com/en/docs/series/copyticksrange).

## Repeat the operational audit

From PowerShell in the workspace:

```powershell
# Replay retained device evidence and exercise real failed-build recovery in isolated workspace fixtures.
& .\Tests\Automation\Test-FTSAutomation.ps1 -CompileChecks

# Prepare required symbol history and run the operational matrix serially.
& .\Tests\Automation\Invoke-FTSOperationalAudit.ps1

# Rerun only affected cases after a correction; PowerShell array arguments work with direct invocation.
& .\Tests\Automation\Invoke-FTSOperationalAudit.ps1 -CaseName @('required_symbol_history','risk_position_sizing')
```

The operational matrix covers history/ticks, scenario reporting, configuration, confirmation freshness and mandatory gates, risk sizing/loss limits, execution approvals/request integrity/cancel escalation/outbox, and trade-plan persistence. Its last case deliberately fails one assertion and must produce a FAIL result and nonzero exit code. Audit success means every case had its expected outcome, including that negative check. It is not a full-strategy or all-suite runtime certificate. Summaries and individual run paths are saved under `.local/validation/operational-<timestamp>/`.

`Test-FTSAutomation.ps1` replays the retained 2026-10-25 device fixtures listed in `DEVICE_VALIDATION.md`; those ignored artifacts must exist on this PC. Its compiler checks use temporary source/target files under `.local/validation`, never the production strategy source.
