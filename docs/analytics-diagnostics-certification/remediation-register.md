# Program 22 (Analytics & Diagnostics) — Remediation Register

Mirrors the structure and vocabulary of `docs/order-block-certification/remediation-register.md`
(Program 9's own register). Every defect confirmed during Program 22's audit sequence is tracked here
from first discovery through resolution; entries are never deleted, only updated.

---

## REM-P22-001 — Three of ten `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes declared but never assigned

**Status: RESOLVED (2026-08-02).**

**Discovered:** Program 22 Phase 02 (reason-code completeness audit, 2026-08-02), while tracing every
one of the 10 `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` members to its assignment site(s) across the entire
20,725-line `Analytics/FTS_AnalyticsEngine.mqh`, per Phase 01's conclusion that this enum is Analytics'
real, directly-testable reason-code vocabulary (the roadmap's own illustrative example codes —
`HTF_BIAS_CONFLICT` etc. — do not exist anywhere in the codebase; see
`docs/analytics-diagnostics-certification/Phase01-FullEngineRead-Report.md`, Section 3).

Grep confirmed three codes were declared (line 3653 area), had a `ToString()` case (line ~4227), and
were included in `FTSValidateAnalyticsRegistryOperationResult()`'s own bounds check
(`[FTS_ANALYTICS_REGISTRY_RESULT_NONE+1.._INTERNAL_ERROR]`), yet were **never actually assigned** to any
`SFTSAnalyticsRegistryOperationResult.result` field anywhere in the file:

1. **`FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED`** — every one of the 5 sample registries'
   `AddSample()`/`AddSamples()` `!m_initialized` rejection branches left `.result` at the generic `NONE`
   default instead.
2. **`FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR`** — every allocation-failure branch (13+ occurrences
   across `InsertIntoArray()`/`InsertChronologically()`/`ArrayResize()`/candidate-array-swap failures in
   all 5 registries) left `.result` at `NONE`.
3. **`FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT`** — discovered mid-remediation via the identical grep
   technique. Every registry's `AddSamples()` `sample_count < 0 || sample_count > ArraySize(samples)`
   guard left `.result` at `NONE`.

**Severity:** Medium — undermines Program 22's own founding purpose (diagnostic-traceability
completeness). Not a crash or incorrect trading behavior; the operation still correctly returns
`false` and `error_message` is still populated with a human-readable string in every affected branch,
but any caller that switches on `.result` (rather than reading `.error_message` text) could not
distinguish "not initialized," "internal allocation failure," or "invalid batch count" from the
catch-all `NONE`/default state — three real, distinct, meaningfully-different rejection reasons were
structurally indistinguishable from each other and from "no operation attempted yet."

**Evidentiary basis:** Confirmed by direct, precise code trace (repository-wide grep of the enum
member names against every assignment site in the file, cross-referenced against every rejection
branch's surrounding logic).

**User decision (2026-08-02):** "Remediate now" — explicit authorization for immediate production-code
fix, given this is exactly the class of gap the program exists to certify against. The third code
(`INVALID_COUNT`), found mid-remediation, was disclosed to the user in-turn and fixed under the same
authorization as the identical defect class, not treated as a separate scope expansion requiring a new
decision.

**Fix:** all three codes now assigned at their correct, already-distinct rejection branch, across all 5
sample registries (`CFTSAnalyticsTradeSampleRegistry`, `EquitySampleRegistry`, `ExecutionSampleRegistry`,
`RiskSampleRegistry`, `RecoverySampleRegistry`) — 25 total edit sites. Each fix populates, at minimum:
`operation_result.operation_id`, `.sample_type`, `.result`, `.requested_count`, `.rejected_count`,
`.registry_count`, `.operation_time`, `.valid = true`, and `.error_message`, matching the existing
per-registry pattern for every other already-working result code (Trade/Equity compute a shared
`operation_id` local up front where available at that point in the method; Execution/Risk/Recovery
compute `m_next_operation_id++` inline per-branch, since those three registries never had a shared local
to begin with).

**Regression evidence:** engine recompiles clean (0 errors, 0 warnings) after all 25 edits. A new
permanent test, `Tests/Unit/Analytics/FTS_Test_Analytics_ReasonCodeCompleteness_Phase02.mq5`, directly
proves the fix by real execution: for all 5 registries, calling `AddSample()` before `Initialize()` now
reports `NOT_INITIALIZED` (not `NONE`); for all 5 registries, calling `AddSamples()` with a negative
`sample_count` now reports `INVALID_COUNT` (not `NONE`). The remaining reachable codes
(`COMPLETED`, `COMPLETED_EMPTY`, `DUPLICATE_SAMPLE_ID`, `DUPLICATE_SOURCE_IDENTITY`, `CAPACITY_REACHED`,
`INVALID_SAMPLE`) are swept against the Trade registry as the representative case (Phase 01 confirmed
all 5 registries share an identical `AddSample`/`AddSamples` contract). **27/27 assertions pass on real
execution**
(`docs/analytics-diagnostics-certification/evidence/Phase02_ReasonCodeCompleteness_TestRun_Results.csv`).

`INTERNAL_ERROR` is confirmed fixed **by code trace only** — every allocation-failure branch that
previously left `.result` at `NONE` now assigns `INTERNAL_ERROR` — but is not independently exercised by
this test via real execution, since genuinely forcing `ArrayResize()`/`InsertIntoArray()` to fail would
require artificial memory exhaustion, infeasible within a single script execution. This limitation is
honestly recorded, matching this engagement's established evidentiary standard for real-but-infeasible
scenarios (e.g. REM-P13-002's cross-restart persistence gap).

---

## Change log

- 2026-08-02: REM-P22-001 opened during Phase 02 investigation (2 codes), expanded mid-remediation to 3
  codes upon discovering `INVALID_COUNT` shared the identical dead-code pattern, remediated across all 5
  registries, and closed within the same session with a new permanent regression test passing 27/27 on
  real execution.
