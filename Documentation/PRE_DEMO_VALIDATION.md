# Pre-demo validation sequence — 2026-11-01

Work proceeds in this order. A failed stage remains visible and is corrected before claiming readiness.

| Stage | Acceptance evidence | Current state |
| --- | --- | --- |
| 1. Complete trade lifecycle | Tester-only buy and sell fills through production Risk and execution ownership; actual SL/TP, modification, partial/final close, lifecycle records, duplicate prevention | PASS: 71 assertions |
| 2. Recovery and fault handling | Restart/reconstruction, orphan/partial commit, rejection/retry, and duplicate protection tests; distinguish actual fresh-engine restart from same-instance replay | PASS: 12 cases / 454 assertions, including lifecycle cases |
| 3. Longer varied backtests | Real-tick baseline over separate periods; qualified runs, recorded trade count/drawdown/costs and coverage limits | Running first full-day baseline |
| 4. Rejection diagnostics | Current-cycle no-trade reasons with evidence age/provenance; no repeated stale actionable signal | Pending |
| 5. Strategy evaluation | Baseline and separate holdout periods; changes justified by measured outcomes without tuning on holdout data | Pending |

The complete lifecycle scenario uses a controlled Entry Candidate. It is integration evidence for the downstream production Risk, approved-plan ownership, Execution, Position and Lifecycle path, not proof that the strategy naturally generates that candidate. Simulated trades are restricted by MQL_TESTER guards; no chart/demo-account orders are authorized by this validation sequence.

The initial fixture correctly failed Risk because its reported minimum RR was 1.0 while its actual target was 2.0 and production requires at least 1.5. The fixture metadata was corrected; production limits were not reduced. Failed run artifacts remain under `.local/runs/`.

## Completed lifecycle and recovery evidence

`.local/validation/pre-demo-final.csv` lists the latest evidence for all 12 passing cases. The full matrix initially passed 11/12; pending cancellation ran before the forex session opened and correctly received MARKET_CLOSED. A tester-only EA wrapper now waits until 06:00 simulated broker time, and its targeted rerun passed. The original failed run is retained. The pending-order helper and entry point both refuse execution outside MQL_TESTER, and only the tester symbol is used.

The matrix covers controlled buy/sell lifecycles (71 assertions), fresh Recovery instances while actual simulated positions are open (91 assertions), position-action retries and validation, clean restart, position discovery, orphan restart, partial-commit restart, pending cancellation, orphan transaction handling, partial execution commit, lifecycle partial commit, and duplicate action replay. Total: 454 passing assertions. Fresh Recovery tests use an in-memory expected-position checkpoint and a newly constructed engine, not a full OS/MT5 process restart; injected and same-instance tests are not claimed as full-process restart proofs. The orphan transaction coordinator suite tests that component's contract and does not establish its production wiring.

The first genuine production fault found was position-action OrderCheck acceptance: a successful check returned true with retcode 0, but modifications/closures used the stricter OrderSend success-code classifier. Entry preflight already handled this correctly. Both preflight paths now share FTSExecutionOrderCheckAccepted; actual OrderSend acceptance remains strict. Five regressions cover successful zero, false zero, explicit rejection, false with a success-looking code, and refusal to treat zero as OrderSend success. The real simulated buy/sell lifecycle then passed all modifications and closes.

Reference: https://www.mql5.com/en/docs/trading/ordercheck (successful preflight example uses retcode 0; successful preflight is not a guarantee of successful order execution).

The new tester-input override accepts single InpName=value lines, records them in parameters.set, and rejects duplicate/protected keys, qualification overrides, and line breaks. Four negative checks passed. Tester-local persistence remains enforced. Build dependency keys now include included .mq5 fixtures as well as headers. Scenario source is retained alongside its run artifacts. Audit runners also handle an empty preparation stdout as a failed case rather than crashing on a null regex input.

A temporary disk-space failure interrupted preparation; no passing result was recorded. Generated .local evidence was reversibly NTFS-compressed, preserving all files and saving about 21 MB. The deployment manifest invalidated the failed build, and the subsequent full rebuild succeeded. No unrelated files were deleted.
## Longer-run defects found and repaired

The first full-day run (2026-10-20) qualified at 7/7 with 110,447 ticks and no routing failures, but no filled trades. The first five-day baseline (2026-10-19 through 2026-10-23) correctly failed: 565,983 ticks, 24 routing failures. RR-generated targets could round inward to 1.493827R or 1.490196R against the unchanged 1.5R minimum, causing Entry evaluation failures. RR targets now normalize outward on SYMBOL_TRADE_TICK_SIZE; structural targets retain their existing behavior. The production target and Risk calculators passed 74 assertions across buy/sell odd/even tick distances, grid alignment, bounded rounding adjustments, and the unchanged minimum RR.

The next five-day run reduced routing failures to five (566,002 ticks), all in scheduled Confirmation. Valid selected active FVG context could oppose the scored direction; the final result validator treated the mismatch as a malformed result instead of a current rejected decision. Its validation message was also not copied to the caller's error parameter. Scoring now appends a hard CONTEXT_CONTRADICTION rejection before final validation, preserves current context and permit handling, and propagates genuine validator errors. Regressions verify opposing valid FVG rejection, aligned actionable FVG, and invalid FVG failure with a retained diagnostic. Earlier failures remain preserved; they are not counted as qualification passes.

Confirmation journal lines now include confirmation ID, analysis cycle, generation, symbol/timeframe, score, typed rejection reason, and its message. A primary collection-policy rejection is printed instead of derivative missing-evidence reasons. Routine diagnostic output follows the health-report interval and emits changes in safety/failure counters immediately. Timer processing and qualification observations are unchanged. Long baselines explicitly use InpValidationWriteCsvReport=false to avoid per-event CSV flushing; qualification CSV, journal, report, and all checks remain enabled.

Tools/Export-FTSBacktestSummary.ps1 exports report metrics and de-duplicated rejection rows/reason counts. Zero-trade reports mark profit factor unassessed rather than interpreting zero profit or drawdown as evidence of strategy quality.
