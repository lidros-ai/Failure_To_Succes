# Program 15, Phase 04 — Partial-Close/TP-Ladder Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` (42 assertions), proves the
acceptance criterion: partial-close volumes match hand-calculated values, across sequential-ordering,
normalization, and remainder-forcing edge cases. 42/42 pass on real `terminal64.exe` execution
(second attempt — see Section 3 for two test-authoring corrections made along the way). No confirmed
defect. One minor discovery item: a defensive `PARTIAL_EXIT_ALREADY_APPLIED` check appears unreachable
given `ResolveEligibleIndex()`'s own filtering.**

## Objective

Per `PGM-15-position-management.md` Phase 04: verify partial-close percentages and TP-ladder logic are
correct. Acceptance criterion: "Partial-close volumes match hand-calculated values."

## 1. Code-path confirmation (static trace, Phase 01 read)

`CFTSPartialExitEngine::Evaluate()` selects the first sequential, not-yet-applied, enabled level whose
`current_rr` meets its own configured trigger — `ResolveEligibleIndex()` explicitly refuses to skip an
earlier unmet enabled level even if a later level's own threshold is also satisfied. Close volume is
`initial_volume * close_percent / 100`, floored to the broker's volume step; if the remainder after
close would fall below `volume_minimum` **and** no later level is still enabled, the engine forces a
full close of the entire remaining position instead of leaving an unbrokerable dust amount.

## 2. New test: `Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5`

`CFTSPartialExitEngine::Evaluate()` is pure and side-effect-free like the break-even and trailing
engines, so this test again constructs managed positions entirely by hand. 42 assertions:

- **Sequential-ordering acceptance criterion** (7 assertions): a position at RR=5.0 (satisfying all
  three default ladder levels simultaneously) with level 0 not yet applied triggers **only level 0**
  — never skips ahead — with `requested_close_volume` matching the hand-calculated `1.00*40/100=0.40`
  exactly.
- **Ladder progression** (6 assertions): with level 0 already applied, RR=2.0 correctly selects level 1
  (`0.30` hand-calculated); with levels 0+1 applied, RR=3.0 correctly selects level 2, whose close
  volume exactly equals the true remaining volume (`0.30`), producing `FULL_CLOSE` rather than
  `PARTIAL_CLOSE` since it exhausts the position.
- **Exhaustion and below-threshold rejection** (5 assertions): all levels already applied correctly
  rejects with no eligible level; RR below level 0's own trigger correctly rejects with the observed RR
  reported.
- **Floor-to-step normalization** (2 assertions): a deliberately non-round `initial_volume=0.33` at
  40% produces a raw close of `0.132`, hand-verified to floor to exactly `0.13` at a `0.01` volume step.
- **Forced full close on genuine normalization dust** (5 assertions, corrected — see Section 3): level 0
  (85%) already applied, level 2 (15%, the final enabled level) evaluated with a `0.02` volume step so
  its normalized raw close (`0.14`, floored from `0.15`) would leave a real `0.01` remainder below
  `volume_minimum` — the engine correctly forces a full close of the true `0.15` remainder instead.
- **Remainder shortfall correctly rejected when NOT the final level** (2 assertions): the identical
  shortfall condition on a level that still has a later enabled level does **not** force a close —
  it rejects `REMAINING_VOLUME_TOO_SMALL`, confirming the forcing behavior is deliberately scoped to
  ladder-terminal levels only.
- **`allow_full_close=false` blocks a would-be full close** (2 assertions): a single 100% level with
  full-close disabled correctly rejects `INVALID_ACTION` rather than silently ignoring the permission.
- **Disabled engine and hard-veto gates** (13 assertions): disabled engine, reconciliation-required,
  inactive position, symbol mismatch, and invalid broker volume constraints (`volume_minimum<=0`) each
  reject with the correct reason code, mirroring Phases 02/03's gate coverage.

## 3. Two test-authoring corrections made during real execution

Two intermediate real-execution runs surfaced config-construction mistakes in the test itself, not in
production code — both are recorded here for transparency since they are part of this phase's real
evidence trail:

1. **First attempt**: constructing a single enabled ladder level at 95% failed
   `CFTSPartialExitEngine::Initialize()` with "Enabled partial-exit risk-reward triggers must be
   strictly increasing" — actually the wrong error surfaced first: "Enabled partial-exit percentages
   must total exactly 100" wasn't hit because the real failure was a config-sum violation (95% ≠ 100%
   for the only enabled level). Corrected to a two-enabled-level (85%/15%) design that sums to exactly
   100%, using volume-step normalization (not a percentage-sum artifact) to create the genuine dust
   remainder the branch is meant to handle — a more realistic reproduction of the actual code path.
2. **Second attempt**: the corrected two-level config used identical `trigger_risk_reward=1.0` for both
   enabled levels, violating the validator's "strictly increasing" rule across enabled levels in index
   order. Corrected to `1.2` for the second level with a matching RR in the constructed position.

Both corrections were caught by the production config validator itself doing its job correctly — no
production code was touched in either case.

## 4. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings (all three attempts).
Staged to `MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again
failed to trigger; the user manually attached the compiled script to a chart three times (twice to
surface and confirm the two config-authoring corrections above, once for the final clean run). Final
result, polled from `MQL5/Files/FTS_TestResults.csv`: **42/42 assertions pass, 0 failures.** Evidence
archived at `docs/position-management-certification/evidence/Phase04_PartialExitLadder_TestRun_Results.csv`
(final successful run).

## 5. Discovery item — likely-unreachable defensive check

`CFTSPartialExitEngine::Evaluate()` checks
`position.partial_exits[eligible_index].applied || state==APPLIED || state==COMPLETED` immediately
after receiving `eligible_index` from `ResolveEligibleIndex()`, rejecting with
`PARTIAL_EXIT_ALREADY_APPLIED` if true. But `ResolveEligibleIndex()` itself already `continue`s past
any level matching exactly this condition before it can be returned as eligible — so this downstream
check can never actually fire for an index `ResolveEligibleIndex()` returns. This is defensive/dead
code, not a functional defect (it does not block or alter correct behavior), and is recorded here as a
minor code-hygiene note for the program's final certification report rather than something requiring a
fix.

## 6. Conclusion

No confirmed defect. Partial-close volumes match hand-calculated values exactly across sequential
ladder progression, floor-to-step normalization, and remainder-forcing edge cases, with the
forcing-vs-rejecting distinction correctly scoped to ladder-terminal levels only.

## Next step

Phase 05: management-during-lockout audit — trace Integration's own runtime coordinator to determine
whether existing positions continue to be managed when new-entry trading authority is closed
(Discovery Item 2 from Phase 01).
