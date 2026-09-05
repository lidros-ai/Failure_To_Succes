# Program 15, Phase 02 — Break-Even Trigger Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` (44 assertions), proves the
acceptance criterion directly: a constructed "moved N points but no other condition met" scenario does
not trigger break-even. 44/44 pass on real `terminal64.exe` execution. No confirmed defect. Discovery
Item 1 from Phase 01 is resolved with concrete evidence and carried forward as a configuration-scope
finding for the program's final certification record, not a code defect.**

## Objective

Per `PGM-15-position-management.md` Phase 02: verify break-even requires the full documented condition
set, not a bare points threshold. Acceptance criterion: "A constructed 'moved N points but no other
condition met' scenario does not trigger break-even."

## 1. Resolving "the repository audit brief" citation

Before auditing, I searched for the external "repository audit brief" that PGM-15's own Responsibilities
section cites as the source of the five-criteria list (TP1 achieved, confirmed favorable structure
break, minimum achieved R, sufficient remaining distance, spread/commission allowance). No such document
exists anywhere in the repository — the citation is self-referential to PGM-15's own scoping prose, and
the five criteria are not specified as all-mandatory, one-of-several, or illustrative-only anywhere. The
Phase table's own acceptance criterion is narrower and directly testable ("moved N points... does not
trigger"), so that is what this phase proves formally; the broader "is a single RR threshold philosophically
sufficient" question is addressed as a documented, evidence-backed finding rather than a pass/fail defect
determination, consistent with how this engagement has always treated open design questions with no
external specification to check against.

## 2. Code-path confirmation (static trace, Phase 01 read)

`CFTSBreakEvenEngine::Evaluate()`'s only numeric gate is
`current_rr + EPSILON < break_even_trigger_risk_reward` → `FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED`.
`current_rr` comes from `FTSPositionCurrentRiskReward()`, which is favorable price movement **normalized
by the position's own immutable initial risk distance** — not raw points. There is no code path anywhere
in this function that triggers on points-moved alone; a large points move with an RR below the configured
threshold is provably rejected by the same single gate. This is confirmed empirically, not just by trace,
in Section 3.

## 3. New test: `Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5`

`CFTSBreakEvenEngine::Evaluate()` is pure and side-effect-free (`SFTSManagedPosition` in,
intent/rejection out, no broker calls), so this test constructs managed positions entirely by hand — no
real symbol, broker position, or live tick required, and no real-transaction risk whatsoever. 44
assertions:

- **Core acceptance criterion** (4 assertions): a position that moved 500 points favorably but whose RR
  (0.5) is below the configured trigger (1.0) is correctly rejected `BREAK_EVEN_NOT_TRIGGERED`, both BUY
  and SELL directions, plus a zero-movement baseline. This directly proves the Phase 02 acceptance
  criterion — "moved N points but no other condition met does not trigger break-even" — since 500 points
  is a large, concrete, non-trivial move and the engine still refuses to trigger.
- **Positive trigger cases** (2 assertions + field checks): RR exactly at threshold (1.0) and above (2.0)
  correctly trigger, both directions, with correct intent fields (`action_type`, `reduces_exposure=false`,
  `improves_protection=true`, `duplicate_checked`, `executable`, `valid`).
- **Discovery Item 1 evidence** (2 assertions): with the project's own default `break_even_offset_points=0`,
  the computed break-even stop equals the raw entry price exactly (`intent.requested_stop_loss == entry_price`,
  tolerance 1e-9), confirmed both directions. This is the concrete, programmatic evidence for Phase 01's
  discovery item: the default configuration provides zero price-based cushion beyond the RR gate itself —
  see Section 4.
- **Nonzero offset math** (4 assertions): with `break_even_offset_points=20`, the stop is correctly
  `entry + 20*point` for BUY and `entry - 20*point` for SELL.
- **Hard-veto and soft-reject gates** (well-covered, 26 assertions total): already-applied blocks
  retrigger even at RR=2.0; reconciliation-required hard-vetoes; inactive/closed position hard-vetoes;
  symbol mismatch hard-vetoes; stop-worsens-protection soft-rejects when a trailing stop has already moved
  further than break-even would (both directions); invalid (non-positive) point hard-vetoes. Each
  assertion checks both the boolean trigger outcome and the specific `ENUM_FTS_POSITION_REJECTION_REASON`
  and `hard_veto` flag returned.

## 4. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. Staged to
`MQL5/Scripts/Failure_To_Success/`; the automated `terminal64.exe /config` launch again failed to
trigger (same instability as every phase this session); the user manually attached the compiled script
to a chart. Result, polled from `MQL5/Files/FTS_TestResults.csv`: **44/44 assertions pass, 0 failures,
first run.** Evidence archived at
`docs/position-management-certification/evidence/Phase02_BreakEvenTrigger_TestRun_Results.csv`.

## 5. Discovery Item 1 — final disposition

**Resolved as a documented configuration-scope finding, not a code defect.** The current design uses a
risk-reward multiple rather than raw points — already a substantive improvement over the literal "moved N
points" pattern the project's own scoping prose warns against, since RR is normalized by the position's
own risk distance rather than being a fixed, instrument-blind points count. However, the project's
default configuration (`break_even_offset_points=0`) means the computed break-even stop lands at exactly
the entry price with zero price-based buffer. On any account that charges a separate per-lot commission
(common on ECN/RAW-spread account types), a position closed at that exact stop level realizes a net loss
equal to the round-trip commission, even though the raw price-based P&L at that exit is precisely zero —
"break-even" in the pure price sense does not guarantee "break-even" in net account-equity terms on such
accounts. This is not a logic defect: the `break_even_offset_points` knob exists specifically to provide
this cushion, is fully functional (proven correct both directions in Section 3), and is available to any
integrator to configure non-zero. It is a **default-value product decision**, not a bug, and is recorded
here as a carry-forward recommendation for Program 15's final certification report: consider whether the
project's own default configuration should set a non-zero `break_even_offset_points` (or otherwise
document that operators on commission-charging accounts must configure one) before this program reaches
its own certification sign-off.

## 6. Conclusion

No confirmed defect. The acceptance criterion is proven true by direct test: break-even never triggers on
points movement alone, only on the RR-normalized gate. The five-criteria "audit brief" language traces to
no external specification and is resolved as an open design question rather than a defect, with concrete
evidence gathered for the program's own final documentation.

## Next step

Phase 03: trailing-stop calculation audit — verify trailing calculation is numerically correct against
hand-calculated values for known price paths.
