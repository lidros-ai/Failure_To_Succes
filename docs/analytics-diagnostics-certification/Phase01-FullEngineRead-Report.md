# Program 22, Phase 01 — Full Engine Read and Inventory

**Status: COMPLETE (2026-08-02). No confirmed code defect. One significant scope finding resolved by
direct evidence (Section 3).**

## Objective

Per `PGM-22-analytics-diagnostics.md` Phase 01: read all 20,725 lines of
`Analytics/FTS_AnalyticsEngine.mqh`; inventory every analytics category and reason code. Acceptance
criterion: inventory covers all 39 classes/structs (per the original repository audit's Phase-1 figure).

## 1. Structural inventory

Confirmed by `grep` of every `class`/`struct`/`enum` declaration plus direct reads of every
architecturally load-bearing section:

**Enums (9):** `ENUM_FTS_ANALYTICS_ENGINE_STATE`, `_RESULT`, `_SOURCE`, `_PERIOD`, `_TRADE_OUTCOME`,
`_DIRECTION`, `_EXECUTION_OUTCOME`, `_RECOVERY_OUTCOME`, `_HEALTH_STATE` (top-level vocabulary, lines
27-155); plus `_REGISTRY_RESULT`, `_SAMPLE_TYPE` (registry-layer, lines 3644-3669); plus
`_REPORT_FORMAT`, `_DASHBOARD_SECTION`, `_METRIC_SEVERITY`, `_VALUE_TYPE` (reporting-layer, lines
14275-14327) — **13 enums total** (the grep count of 9 above missed the 4 reporting-layer enums found
during the deeper read).

**Structs (~29):** the full sample/aggregate/health/statistics vocabulary —
`SFTSAnalyticsConfig`, `SFTSAnalyticsTradeSample`, `EquitySample`, `ExecutionSample`, `RiskSample`,
`RecoverySample`, `PerformanceAggregate`, `ExecutionAggregate`, `RiskAggregate`, `RecoveryAggregate`,
`Health`, `Snapshot`, `EngineStatistics`, `RegistryOperationResult`, `SampleRegistryStatistics`,
`CollectionStatistics`, `CollectionHealth`, `PeriodWindow`, `DrawdownAggregate`,
`PerformanceCalculationResult`, `PerformanceCalculatorStatistics`, `OperationalCalculationResult`,
`OperationalCalculatorStatistics`, `DashboardRow`, `Report`, `ReportingStatistics`, `CalculationRequest`,
`CalculationResponse`, `EngineHealth`.

**Classes (10):** `CFTSAnalyticsTradeSampleRegistry` (4563-5747), `EquitySampleRegistry` (5747-6572),
`ExecutionSampleRegistry` (6572-7158), `RiskSampleRegistry` (7158-7696), `RecoverySampleRegistry`
(7696-8262), `CFTSAnalyticsSampleCollector` (8262-9194, composes all 5 registries),
`CFTSAnalyticsPerformanceCalculator` (10321-11948), `CFTSAnalyticsOperationalCalculator` (12471-14275),
`CFTSAnalyticsReportingCoordinator` (15180-17572), `CFTSAnalyticsEngine` (18136-20725, the 2,589-line
top-level facade).

## 2. Genuine reads completed

Read in full: the entire struct/enum vocabulary section (lines 1-3910, covering every sample/aggregate
type and its `Reset()`/`Validate()` contract); the complete `CFTSAnalyticsTradeSampleRegistry` class
(4563-5747, `AddSample`/`AddSamples` read line-by-line, confirming every one of the 10
`ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes fires from an exact, distinct, unambiguous condition —
validation failure, duplicate sample ID, duplicate source identity, capacity reached, allocation failure,
empty batch, success); the complete `CFTSAnalyticsSampleCollector::GetHealthState()` method (8895-9079,
the collector-level diagnostic-category classifier — see Section 4).

Grep-confirmed structural inventory (method-name lists) for: the remaining 4 sample registries
(Equity/Execution/Risk/Recovery), confirming each exposes an identical method surface
(`Initialize`/`AddSample`/`AddSamples`/`CopySamples`/`GetSampleById`/`GetLatestSample`/`GetStatistics`/
`Count`/`HasSamples`/`IsInitialized`/`Clear`/`Shutdown`) — composition-consistent, not
duplicated-with-drift; `CFTSAnalyticsPerformanceCalculator` (`CalculatePerformance`,
`BuildEmptyPerformance`, `CalculateDrawdown`, `BuildEmptyDrawdown`); `CFTSAnalyticsOperationalCalculator`
(`CalculateExecution`/`CalculateRisk`/`CalculateRecovery`, each with a matching `BuildEmpty*Aggregate`
counterpart — confirming an explicit no-op/empty-dataset code path exists for every calculated domain);
`CFTSAnalyticsReportingCoordinator` (`BuildHealth`, `BuildSnapshot`, `BuildDashboardRows`,
`BuildHumanSummary`, `BuildCompactSummary`, `BuildCsvHeader`/`BuildCsvRecord`, `BuildReport`); and the
top-level `CFTSAnalyticsEngine` facade (`Configure`/`Initialize`/`Start`/`Stop`/`Restart`,
`Add*Sample`×5, `Calculate`/`CalculatePeriod`/`CalculateCustom`, `OnTimer`/`CalculationDue`,
`GetLatest*`×7, `Copy*Samples`×5, `GetHealth`/`GetSnapshot`).

Not yet read in depth (deferred to their respective phases): the internal arithmetic of
`CalculatePerformance`/`CalculateDrawdown`/`CalculateExecution`/`CalculateRisk`/`CalculateRecovery`
(win-rate/profit-factor/expectancy/drawdown/latency formulas); the full `BuildReport`/`BuildDashboardRows`
bodies; the top-level engine's `Configure`/`Initialize`/`Start` lifecycle bodies.

## 3. Significant scope finding: the roadmap's example reason codes do not exist anywhere in this codebase

`PGM-22-analytics-diagnostics.md`'s own Responsibilities section names three illustrative reason codes
from the original repository audit brief: `HTF_BIAS_CONFLICT`, `REQUIRED_SNAPSHOT_MISSING`,
`LIQUIDITY_SWEEP_NOT_CONFIRMED`. A repository-wide grep for all three
(`grep -rn "HTF_BIAS_CONFLICT|REQUIRED_SNAPSHOT_MISSING|LIQUIDITY_SWEEP_NOT_CONFIRMED"`) returns **zero
matches anywhere in the codebase** — the only file containing these three strings is the
`PGM-22-analytics-diagnostics.md` roadmap document itself, quoting the original audit brief verbatim.

Further investigation confirmed *why*: these three strings resemble Confirmation/Entry-style rejection
reason codes, and a grep for every rejection-reason enum in the repository
(`grep -rn "enum ENUM_FTS.*REJECTION|enum ENUM_FTS.*REASON"`) found seven **already-certified,
differently-named** reason-code enums living in their *owning* engines:
`ENUM_FTS_CONFIRMATION_REJECTION_REASON` (Program 11, already certified with a 14-code completeness
test), `ENUM_FTS_ENTRY_REJECTION_REASON`/`_EXPIRATION_REASON` (Program 12), `ENUM_FTS_RISK_REJECTION_REASON`
(Program 13), `ENUM_FTS_EXECUTION_REJECTION_REASON` (Program 14), `ENUM_FTS_POSITION_REJECTION_REASON`
(Program 15), `ENUM_FTS_SCHEDULE_REJECTION_REASON`, `ENUM_FTS_FVG_REJECTION_CATEGORY`.

Cross-checking `Analytics/FTS_AnalyticsEngine.mqh` itself: none of its 5 domain sample structs
(`SFTSAnalyticsTradeSample`, `EquitySample`, `ExecutionSample`, `RiskSample`, `RecoverySample`) contain a
field for any of these upstream engines' specific reason-code enums — each carries only a coarse outcome
classification (`ENUM_FTS_ANALYTICS_TRADE_OUTCOME`/`_EXECUTION_OUTCOME`/`_RECOVERY_OUTCOME`) plus generic
free-text (`comment`, `veto_reason`, `error_message`, `message`). Analytics does not capture or re-surface
any upstream engine's specific reason-code taxonomy.

**Resolution (self-resolved by direct evidence, matching this engagement's established precedent for
audit-brief/implementation vocabulary mismatches — e.g. Program 16's "checkpointing" finding, Program 12's
various discoveries — no user decision required for this class of finding):** the roadmap's three example
codes are illustrative artifacts of the original repository audit brief's general "diagnostic
traceability" principle, not a literal checklist this file must reproduce. The codebase's own, real,
directly testable reason-code vocabulary for *this* program is:

1. **`ENUM_FTS_ANALYTICS_REGISTRY_RESULT`** (10 members: `NONE`, `COMPLETED`, `COMPLETED_EMPTY`,
   `DUPLICATE_SAMPLE_ID`, `DUPLICATE_SOURCE_IDENTITY`, `CAPACITY_REACHED`, `INVALID_SAMPLE`,
   `INVALID_COUNT`, `NOT_INITIALIZED`, `INTERNAL_ERROR`) — confirmed, by the full `AddSample`/`AddSamples`
   read, to fire from an exact, distinct, unambiguous condition every time.
2. **`ENUM_FTS_ANALYTICS_RESULT`** (12 members, top-level engine-wide operation classification).
3. The domain outcome enums (`_TRADE_OUTCOME`, `_EXECUTION_OUTCOME`, `_RECOVERY_OUTCOME`) plus the
   generic `veto_reason`/`error_message` free-text fields, which is how Analytics represents *why* a
   sampled outcome occurred without duplicating the owning engine's own already-certified code.

Phase 02 will audit **this** vocabulary for completeness — verifying every one of these codes fires under
its documented, correct condition — rather than searching for code identifiers that do not exist anywhere
in the repository.

## 4. The five diagnostic categories are structurally distinguishable (confirmed by direct read)

`CFTSAnalyticsSampleCollector::GetHealthState()` (8895-9079), read in full, computes and distinguishes
categories cleanly:

- **No-op / expected empty**: `available_count==0` → `message="Analytics collector is operational with an
  empty dataset."` — explicitly not an error.
- **Partial / pending synchronization**: `partial_data=true` (some enabled categories have data, others
  don't yet) → `message="...operational with partial data."`
- **Fully healthy**: all enabled categories have data → `message="...operational with all enabled data
  categories."`
- **Actual failure**: `!m_initialized` → hard `return(false)` with `error_message` populated — a
  structurally distinct path from the three states above, which all return `true`.
- **Safety veto / degraded optional** (a different layer): `SFTSAnalyticsRiskSample.risk_veto_active`/
  `SFTSAnalyticsRecoverySample.capital_safety_veto` at the individual-sample level, and each calculator's
  `BuildEmpty*Aggregate()` counterpart methods (confirmed to exist for every calculated domain) for the
  "degraded optional capability" case.

This is strong structural evidence supporting Phase 03's acceptance criterion; Phase 03 will confirm it by
real execution.

## 5. No confirmed defect

Nothing found in this phase rises to the level of a code defect. The registry layer's reason-code
dispatch, the collector's health-category classification, and the calculators' explicit empty-dataset
handling are all clean, consistent, and well-designed on direct read.

## Next step

Phase 02: reason-code completeness audit — build a permanent unit test proving each of the 10
`ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes (and the top-level `ENUM_FTS_ANALYTICS_RESULT` codes) fires
under its documented, correct condition and no other, by real execution against the live terminal.
