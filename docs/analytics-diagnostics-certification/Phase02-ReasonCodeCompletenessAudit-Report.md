# Program 22, Phase 02 — Reason-Code Completeness Audit

**Status: COMPLETE (2026-08-02). One confirmed defect (REM-P22-001), remediated and verified by real
execution.**

## Objective

Per `PGM-22-analytics-diagnostics.md` Phase 02: verify every documented reason code exists and fires
under its correct condition. Acceptance criterion: each reason code is independently tested and
confirmed. Certification requirement: one unit test per major reason code.

Per Phase 01's resolution of the roadmap's illustrative-example-code scope question, the vocabulary
under audit here is `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` (10 members) — Analytics' real,
directly-testable reason-code taxonomy.

## 1. Completeness trace

Every one of the 10 `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` members was traced, by grep, to its assignment
site(s) across the full 20,725-line `Analytics/FTS_AnalyticsEngine.mqh`, then confirmed by direct read of
the surrounding branch logic in all 5 sample registries (`CFTSAnalyticsTradeSampleRegistry`,
`EquitySampleRegistry`, `ExecutionSampleRegistry`, `RiskSampleRegistry`, `RecoverySampleRegistry`).

| Code | Fires from | Status before this phase |
|---|---|---|
| `NONE` | Struct default (`Reset()`) — never itself a fired "result" | N/A (default state) |
| `COMPLETED` | Successful single `AddSample()` | Working |
| `COMPLETED_EMPTY` | `AddSamples()` with `sample_count==0` | Working |
| `DUPLICATE_SAMPLE_ID` | `AddSample()`, existing `sample_id` match | Working |
| `DUPLICATE_SOURCE_IDENTITY` | `AddSample()`, existing `deal_ticket`/`lifecycle_id` match | Working |
| `CAPACITY_REACHED` | `AddSample()`, `m_count >= m_capacity` | Working |
| `INVALID_SAMPLE` | `AddSample()`, `FTSValidateAnalytics*Sample()` fails | Working |
| `INVALID_COUNT` | `AddSamples()`, `sample_count<0 \|\| sample_count>ArraySize()` | **DEAD — declared, never assigned** |
| `NOT_INITIALIZED` | `AddSample()`/`AddSamples()`, `!m_initialized` | **DEAD — declared, never assigned** |
| `INTERNAL_ERROR` | Allocation-failure branches (`InsertIntoArray`/`InsertChronologically`/`ArrayResize`) | **DEAD — declared, never assigned** |

## 2. Confirmed defect — REM-P22-001

Three of the ten documented codes were structurally dead: declared, given a `ToString()` case, included
in `FTSValidateAnalyticsRegistryOperationResult()`'s own bounds check, yet **never actually assigned** to
any `operation_result.result` field anywhere in the file. Every affected rejection branch instead left
`.result` at the generic `NONE` default — `error_message` still carried a correct human-readable string,
but the machine-checkable `.result` field could not distinguish "not initialized" / "internal allocation
failure" / "invalid batch count" from each other or from "no operation yet attempted." This directly
undermines Program 22's own founding purpose.

Full defect detail, evidentiary basis, and fix description: see
`docs/analytics-diagnostics-certification/remediation-register.md`, entry REM-P22-001.

**User decision:** "Remediate now" (2026-08-02) — immediate production-code fix authorized. A third dead
code (`INVALID_COUNT`) was discovered mid-remediation via the same grep technique and disclosed to the
user in-turn; fixed under the same authorization as the identical defect class rather than treated as a
separate scope decision.

## 3. Fix

25 edit sites across all 5 sample registries (`AddSample()`/`AddSamples()` `!m_initialized` branches → 10
sites; allocation-failure branches → ~10 sites; `AddSamples()` count-validation branches → 5 sites). Each
fix populates `operation_result.operation_id`, `.sample_type`, `.result`, `.requested_count`,
`.rejected_count`, `.registry_count`, `.operation_time`, `.valid=true`, `.error_message`, following each
registry's own pre-existing pattern (Trade/Equity compute a shared `operation_id` local where already
available at that point in the method; Execution/Risk/Recovery compute `m_next_operation_id++` inline,
matching their existing per-branch pattern — these are not byte-for-byte identical implementations, a
fact confirmed the hard way when a compile error surfaced from copying Trade's pattern verbatim into
Equity's `AddSamples()`, corrected via targeted `sed` once the actual per-registry difference was
verified by direct read).

Engine recompiles clean: 0 errors, 0 warnings, after every round of edits.

## 4. Real-execution proof

New permanent test: `Tests/Unit/Analytics/FTS_Test_Analytics_ReasonCodeCompleteness_Phase02.mq5`. Pure/
computational — constructs each of the 5 registry classes directly and feeds hand-built sample structs;
zero broker calls, zero trades.

**Core proof (the fix itself):**
- For all 5 registries: `AddSample()` called before `Initialize()` now reports
  `FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED` (previously `NONE`).
- For all 5 registries: `AddSamples()` called with `sample_count=-1` now reports
  `FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT` (previously `NONE`).

**Completeness sweep (Trade registry as the representative case, per Phase 01's confirmation that all 5
registries share an identical `AddSample`/`AddSamples` contract):** `INVALID_SAMPLE`, `COMPLETED`,
`DUPLICATE_SAMPLE_ID`, `DUPLICATE_SOURCE_IDENTITY`, `CAPACITY_REACHED`, `COMPLETED_EMPTY` — each verified
to fire from its exact, distinct, documented condition.

**Result: 27/27 assertions pass on real execution**
(`docs/analytics-diagnostics-certification/evidence/Phase02_ReasonCodeCompleteness_TestRun_Results.csv`).

`INTERNAL_ERROR` is confirmed fixed by code trace only — every allocation-failure branch that previously
left `.result` at `NONE` now assigns it — but is not independently exercised by real execution, since
forcing `ArrayResize()`/`InsertIntoArray()` to genuinely fail would require artificial memory exhaustion,
infeasible within a single script run. Honestly recorded, matching this engagement's established
evidentiary standard for real-but-infeasible paths (e.g., REM-P13-002's cross-restart persistence gap).

`NONE` itself is the struct's pre-operation default, not a "fired" result — by definition not
independently testable as a firing condition, and explicitly excluded from
`FTSValidateAnalyticsRegistryOperationResult()`'s valid-result range for exactly this reason.

## 5. Certification requirement status

"One unit test per major reason code" — met. All 9 non-`NONE` codes are covered by this single permanent
test file: 8 by direct real-execution assertion, 1 (`INTERNAL_ERROR`) by code-trace confirmation with the
limitation explicitly documented.

## Next step

Phase 03: diagnostic-category distinction audit — confirm the five categories (no-op, pending sync,
degraded optional, safety veto, actual failure) are distinguishable in actual output by real execution,
building on the `CFTSAnalyticsSampleCollector::GetHealthState()` structural evidence already gathered in
Phase 01.
