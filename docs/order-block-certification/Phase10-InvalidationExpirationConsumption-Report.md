# Program 9, Phase 10 — Invalidation/Expiration/Consumption Audit

**Status: COMPLETE** (audit-only, per instruction — no production code modified; no unplanned
remediation phase inserted).
**Date: 2026-07-24**

## Scope note

This phase verifies terminal-state transitions, per the authoritative roadmap's Phase 10
objective: "Verify terminal-state transitions are correct and mutually exclusive," with acceptance
criterion "No zone is ever active and terminal simultaneously." REM-001 and REM-002 are carried
forward unchanged (§4); neither is addressed or remediated here.

## REM-002 evidence-scoping

This phase's test uses exactly one real candidate (via `Detect()`+`Confirm()`, which passes through
the REM-002-affected `ContainsDuplicateCandidate()`), purely as a starting `ACTIVE` block — the
fixed dataset reliably supplies at least one, so REM-002 does not obstruct this phase's evidence.
All five lifecycle scenarios themselves exercise `CFTSOrderBlockLifecycleEngine::Process()` directly
with controlled synthetic bars — a code path REM-002 does not touch at all.

## 1. Terminal-state / consumption call graph

```
ENUM_FTS_ORDER_BLOCK_STATE (terminal members): FULLY_MITIGATED, INVALIDATED, ARCHIVED, EXPIRED
SFTSOrderBlock.IsTerminal() = state in {those 4} OR (fully_mitigated || invalidated || archived || expired)
SFTSOrderBlock.IsTargetable() = valid && active && !fully_mitigated && !invalidated && !archived && !expired

Per-bar loop, in priority order (each branch ends its block's processing for this Process() call):
  1. Expiry      (age_bars > order_block_expiry_bars, if expire_old_blocks)
       -> ApplyExpiry(): state=EXPIRED, expired=true, active=false          [atomic, same statement block]
          NO archival call exists on this path, regardless of configuration.
  2. Invalidation (BarInvalidatesBlock(), if invalidate_on_boundary_break)
       -> ApplyInvalidation(): state=INVALIDATED, invalidated=true, active=false   [atomic]
          if(archive_invalidated_blocks [default true]):
             -> ApplyArchival(): state=ARCHIVED, archived=true, active=false      [atomic, chained
                same bar; invalidated stays true from the prior step]
  3. Touch / mitigation (Phase 08/09 territory)
       -> full mitigation (>= full_mitigation_percent):
            ApplyFullMitigation(): state=FULLY_MITIGATED, fully_mitigated=true, active=false [atomic]
            if(!preserve_mitigated_blocks [default true, i.e. archival is OFF by default]):
               -> ApplyArchival(): state=ARCHIVED, archived=true, active=false [atomic, chained same bar]

Every Apply*() terminal transition sets its terminal state/flag AND active=false in the exact same
statement block -- no intervening code path can observe one without the other.

Each of the three branches above ends in an unconditional `break` out of the per-bar loop, so at
most ONE terminal transition (plus its optional same-bar archival chain) is ever applied per
Process() call, even if a later bar in the same batch would also individually qualify.

Pre-loop guard (before any bar is evaluated):
  if(IsTerminalBlock(original_block)):
     skipped_terminal_block_count++; update.changed=false; NormalizeLifecycleUpdateTerminalState();
     -- the block's state/active/terminal flags are copied through completely unchanged, and no bar
     in the supplied batch is evaluated at all. This is what prevents a double transition across
     separate Process() calls (simulated Refresh() cycles) for an already-terminal block.
```

## 2. Findings

1. **Every terminal-transition function (`ApplyInvalidation()`, `ApplyExpiry()`,
   `ApplyFullMitigation()`, `ApplyArchival()`) sets its terminal state/flag and `active=false` in the
   same statement block — the two can never be observed out of sync.** Directly tested across all
   four transition types (invalidation, expiration, full mitigation without archival, full mitigation
   with archival): in every case the resulting block has `active==false` and `IsTerminal()==true`
   simultaneously, and `IsTargetable()==false`. **Correct by direct evidence.**
2. **Invalidation, under the shipped default (`archive_invalidated_blocks=true`), immediately chains
   an `ApplyArchival()` call on the same bar**: the final block has `invalidated=true` AND
   `archived=true` simultaneously, state=`ARCHIVED` — directly tested (2 events recorded:
   `INVALIDATED` then `ARCHIVED`, both on the triggering bar). **Correct by direct evidence.**
3. **Expiry is never followed by archival, under any configuration** — no `ApplyArchival()` call
   exists on the expiry code path at all. Directly tested: an expired block has `archived==false`
   regardless of `archive_invalidated_blocks`/`preserve_mitigated_blocks` settings (neither config
   flag is even read on this path). **Correct by direct evidence, but see finding #6 (asymmetry).**
4. **Full mitigation's archival is config-gated by `preserve_mitigated_blocks`** (inverted sense:
   `true` = do NOT archive, the shipped default; `false` = archive immediately on the same bar).
   Both branches directly tested: default config leaves a fully-mitigated block at
   state=`FULLY_MITIGATED`, `archived=false`; `preserve_mitigated_blocks=false` produces
   state=`ARCHIVED` with `fully_mitigated=true` AND `archived=true` simultaneously. **Correct by
   direct evidence.**
5. **The per-bar loop's unconditional `break` after any terminal transition guarantees at most one
   terminal transition per `Process()` call**, even when a later bar in the same batch would also
   individually qualify. Directly tested: a 2-bar batch where BOTH bars independently breach the
   invalidation level produced exactly 1 invalidation event, not 2 (only the older, first-processed
   bar's transition was ever applied). **Correct by direct evidence.**
6. **Terminal-state handling across the three "exit" paths is asymmetric**: invalidation is archived
   by default, full mitigation is preserved (not archived) by default, and expiration is *never*
   archived under any configuration. This is not a violation of the phase's acceptance criterion
   (every terminal state independently satisfies `active==false`), but it is a genuine inconsistency
   in how the three terminal categories are treated with respect to the fourth terminal state
   (`ARCHIVED`) that a maintainer might not expect. **Architecture Concern** (not a defect against
   any documented contract — no specification requires symmetric archival treatment — but worth
   flagging for design review).
7. **The pre-loop `IsTerminalBlock()` skip prevents any double-transition across separate `Process()`
   calls (simulated Refresh() cycles)**: re-running `Process()` with an already-`ARCHIVED` block as
   input produced zero new events, `skipped_terminal_block_count==1`, and the block's
   state/active/`invalidated`/`archived` flags were returned completely unchanged. **Correct by
   direct evidence.**
8. **The coordinator-level `consumed` boolean flag and the `SFTSCommittedOrderBlockEvent`
   staging/EventBus publication pipeline were not exercised by this phase.** This is a distinct,
   higher-level component (part of the same class of coordinator-level queue/commit machinery
   structurally adjacent to REM-001's location) that Program 9's established testing pattern treats
   as infeasible to wire live in this environment; only the terminal-state transitions inside
   `CFTSOrderBlockLifecycleEngine::Process()` itself — which is what actually determines
   `active`/`IsTerminal()` — were directly tested. **Requires Targeted Validation** for the
   higher-level "consumed" tag and its EventBus publication specifically.
9. REM-001 and REM-002 — unaffected by terminal-state findings; both carried forward unchanged (§4).

No new confirmed defects were found in invalidation/expiration/consumption (archival) lifecycle
handling. The phase's acceptance criterion ("No zone is ever active and terminal simultaneously") is
met by direct evidence across all four terminal-state transition paths and across both same-call and
cross-cycle scenarios.

## 3. Runtime evidence

New permanent test:
[`Tests/Unit/OrderBlock/FTS_Test_OrderBlock_InvalidationExpirationConsumption_Phase10.mq5`](../../Tests/Unit/OrderBlock/FTS_Test_OrderBlock_InvalidationExpirationConsumption_Phase10.mq5).
Compiled clean (0 errors, 0 warnings) at both its permanent location and executable copy. Executed
for real in the MT5 terminal (real EURUSD H4 data used only to obtain one real confirmed candidate;
all five lifecycle scenarios use controlled synthetic bars for precise invalidation/expiry/mitigation
placement). Full output archived at
`docs/order-block-certification/evidence/Phase10_InvalidationExpirationConsumption_TestRun_Results.csv`.

**Final result: 68/68 assertions pass, 0 failures, on the first real run** (no fixes required).

| Scenario | Result |
|---|---|
| A: invalidation + default archival cascade; single-terminal-per-call guarantee (2 qualifying bars, 1 invalidation event) | PASS |
| B: expiry (small configured `order_block_expiry_bars`), zero archival regardless of config | PASS |
| C: full mitigation, default `preserve_mitigated_blocks=true` — no archival | PASS |
| D: full mitigation, `preserve_mitigated_blocks=false` — immediate archival, `fully_mitigated` + `archived` both true | PASS |
| E: re-`Process()` an already-`ARCHIVED` block — zero new events, state/flags unchanged | PASS |
| Every scenario: `!(final_block.active && final_block.IsTerminal())` | PASS (all 5) |

### Directly tested vs. static-trace vs. untested

**Directly tested:** all four terminal-transition functions' atomic pairing of terminal state/flag
with `active=false`; the default archival cascade after invalidation; the absence of archival after
expiry under any configuration; both branches of full-mitigation's config-gated archival; the
single-terminal-per-call guarantee under a multi-bar batch; the pre-loop skip of already-terminal
blocks across simulated cycles; the literal mutual-exclusivity acceptance criterion, asserted
directly via `SFTSOrderBlock.IsTerminal()`/`.active`/`.IsTargetable()` on every scenario's final block.

**Static code-trace conclusions:** `WICK_THROUGH`/`BODY_THROUGH` `invalidation_mode` variants (read
directly from `BarInvalidatesBlock()`/`ResolveInvalidationPrice()`, unambiguous, only the shipped
default `CLOSE_THROUGH` exercised here); the Expiry-before-Invalidation-before-Touch priority
ordering (already directly confirmed in Phase 08, relied upon but not re-proven here).

**Untested assumptions:** the coordinator-level `consumed` flag and
`SFTSCommittedOrderBlockEvent`/EventBus publication pipeline (finding #8); real multi-week price
paths with many real invalidating/expiring bars rather than a small controlled synthetic set.

## 4. Carried-forward defect and coverage-gap status (unchanged by this phase)

- **REM-001** (confirmation/queue liquidity-gating inconsistency) — **confirmed, unresolved.**
  Unaffected by terminal-state findings.
- **REM-002** (scope-blind candidate/persistent-block deduplication) — **confirmed certification
  blocker** for `ContainsDuplicateCandidate()` (directly validated by runtime testing, Phase 06);
  `FindPersistentBlockIndex()` remains **implicated by the same identity design but not
  independently exercised** — not re-classified here. This phase's own use of `Detect()`/`Confirm()`
  to obtain a starting block passes through the REM-002-affected path, but only one surviving
  candidate was needed and reliably obtained, so no evidence gap resulted.
- **Phase 05's second displacement-rejection call-site coverage gap** — **Requires Targeted
  Validation**, carried forward unchanged. Unrelated to this phase; not touched.
- **Phase 09's WICK/CLOSE `mitigation_mode` coverage gap** — **Requires Targeted Validation**,
  carried forward unchanged. Unrelated to this phase; not touched.
- **New this phase:** the coordinator-level `consumed` flag / `SFTSCommittedOrderBlockEvent`
  staging+EventBus pipeline — **Requires Targeted Validation** (finding #8). The `WICK_THROUGH`/
  `BODY_THROUGH` `invalidation_mode` formulas remain **Requires Targeted Validation** by static
  trace only (not independently exercised end-to-end, consistent with the same treatment given to
  non-default modes in Phases 07 and 09).
- **New this phase, Architecture Concern (not blocking):** asymmetric archival treatment across the
  three non-`ARCHIVED` terminal states (finding #6) — recorded here for design-review visibility, not
  as a remediation-register entry, since it violates no documented contract.

`docs/order-block-certification/remediation-register.md` is unchanged by this phase — no new
entries, no status changes to REM-001 or REM-002.

## 5. Phase 10 certification recommendation

**Recommend: Phase 10 ACCEPTED as COMPLETE.** No new confirmed defects. The acceptance criterion
("No zone is ever active and terminal simultaneously") is met by direct evidence across all four
terminal-state transition paths (invalidation, expiration, full mitigation without archival, full
mitigation with archival), the single-terminal-per-call guarantee, and the cross-cycle
already-terminal skip.

**Certification requirement met:** "Unit test passes" — 68/68 assertions pass on real execution,
permanent test file added.

**No production code was modified in this phase. No unplanned remediation phase was inserted.**
REM-001 and REM-002 remain open, tracked in the remediation register, unaffected by this phase's
findings.

---

## Artifacts produced

- This report.
- `Tests/Unit/OrderBlock/FTS_Test_OrderBlock_InvalidationExpirationConsumption_Phase10.mq5` (new
  permanent test).
- `docs/order-block-certification/evidence/Phase10_InvalidationExpirationConsumption_TestRun_Results.csv`.

## Next step

Awaiting approval to begin Phase 11 (Duplicate/overlap resolution audit). Per instruction, stopping
here.
