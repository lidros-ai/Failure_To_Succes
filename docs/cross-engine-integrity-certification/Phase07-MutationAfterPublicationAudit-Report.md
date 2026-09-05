# Program 17, Phase 07 — Mutation-After-Publication Audit

**Status: COMPLETE (2026-08-01). Static code-path audit across the cluster's committed/persisted-record
mechanisms. The confirmed-LIVE persistence path (durable partial-commit recovery store) is immutable-by-
construction and correct. One discovery item found in a confirmed-reachable-but-dormant capability
(`CFTSTradePlanPersistenceRepository::Save()`, wrapped by `CFTSDurablePersistenceFoundation::SaveAndVerify()`):
nothing in that method prevents silently overwriting an already-`CLOSED`/`CANCELLED` (terminal) persisted
trade-plan record with different content. Zero live callers of this specific method exist anywhere in the
repository today, so there is no live-capital exposure — documented as a design gap in this dormant
capability, consistent with this program's own "correct if ever wired" framing, not remediated (per the
same governing decision, since no live path invokes it).**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 07: verify no committed/published transaction can
be mutated afterward. Acceptance criterion: "Static audit confirms immutability of published transaction
records." Certification requirement: N/A (audit) — no new test file required, matching Phase 05's own
precedent for audit-only phases.

## 1. Methodology

"Publication" in this cluster means different things for different record types — a gate-commit result, a
binding coordinator's durable record, an orphan incident, and a persisted trade-plan record are all
"committed" through different mechanisms. Each of the cluster's committed/persisted-record-holding
mechanisms was traced for its own mutation surface: can a caller reach back into an already-committed
record and silently change its content (as opposed to progressing it through a documented, validated state
transition)?

## 2. Findings by mechanism

### 2.1 Durable partial-commit recovery store (`CFTSDurablePartialCommitStore` in
`Core/FTS_PostExecutionRecoveryContract.mqh`) — **CONFIRMED LIVE**, immutable-by-construction

Confirmed via direct grep that `Integration/FTS_SystemIntegrationEngine.mqh` calls
`m_durable_persistence_foundation.Configure()`, `.ConfigurePartialCommitStore()`, `.SavePartialCommit()`,
`.DiscoverPartialCommits()`, and `.CompletePartialCommit()` — this is the one persistence capability in
the entire 26-file cluster confirmed to be genuinely exercised by the live system today. Read in full:

- **`SavePartialCommit()`** (the Foundation's own wrapper) always allocates a **fresh** `record_id` via
  `m_next_partial_commit_record_id++` before calling the store's `SaveAndVerify()` — the live call path
  structurally never asks the store to overwrite an existing record_id's file. (The low-level
  `CFTSDurablePartialCommitStore::SaveAndVerify()` method itself has no explicit "must not already exist"
  guard — `FileOpen()` is called with plain `FILE_WRITE`, which would truncate-and-overwrite if reused —
  but nothing in the actual, live call pattern ever reuses an ID, so this is correct-by-construction of the
  caller, not by an explicit guard in the storage primitive itself.)
- **`CompletePartialCommit()`** — the "publication" event for a recovered partial commit — loads the
  record, calls **`ArchiveCompletion()`**, and only then **`Remove()`**. `ArchiveCompletion()` opens its
  target file and immediately does `FileSeek(handle,0,SEEK_END)` before writing — a pure, unconditional
  append; no code path anywhere in this file (or the rest of the repository) ever re-opens
  `Completed.csv` for anything but this same append-only write. Once archived, `Remove()` deletes the
  original working-state file and strips its ID from the index.
- **`Discover()`** explicitly skips any record with `completed==true`
  (`if(record.completed) continue;`) — and since `Remove()` deletes the completed record's own working
  file immediately after archiving, there is no live path back to a completed record for further mutation
  even if that skip check were ever bypassed.

**Conclusion for this mechanism: correct.** A completed/published partial-commit record cannot be mutated
after publication — the archive is append-only, the working copy is deleted on completion, and discovery
filters out anything already completed.

### 2.2 Full trade-plan record persistence (`CFTSTradePlanPersistenceRepository::Save()` in
`Core/FTS_TradePlanPersistence.mqh`, wrapped by `CFTSDurablePersistenceFoundation::SaveAndVerify()`) —
reachable class, but this specific capability has **zero live callers**

Phase 01 confirmed the `Repository` class itself is live (reachable in two hops: `DurablePersistenceFoundation`
→ `m_repository`). This phase's own repository-wide grep for `SaveAndVerify(` found exactly two
*definitions* (one on `CFTSDurablePersistenceFoundation`, a different one on `CFTSDurablePartialCommitStore`)
and confirmed the *Foundation's* own `SaveAndVerify()` — the only path that reaches
`Repository::Save()`/`Load()` — has **no caller anywhere in the repository**, live or otherwise. This is a
finer-grained result than Phase 01's own file/class-level reachability trace: the enclosing classes are
instantiated live, but this specific read/write capability for full `SFTSPersistedTradePlanRecord`s is
never exercised by the live system as it stands today — only the sibling partial-commit-store capability
(Section 2.1) is actually wired up and called.

Reading `Repository::Save()` itself: it is keyed by `approved_plan_id` (one file per plan), gated by
`m_config.allow_overwrite` — which **defaults to `true`** (`SFTSTradePlanPersistenceConfig::Reset()`,
line 953) — and when `true`, `Save()` performs **no check of any kind against the previously-persisted
record's own state** before overwriting it. `SFTSPersistedTradePlanRecord::state` has two terminal values,
`FTS_PERSISTED_PLAN_STATE_CLOSED` and `FTS_PERSISTED_PLAN_STATE_CANCELLED` — but nothing in `Save()`,
`SaveAndVerify()`, or `VerifyFingerprint()` (which validates the *incoming* record's own internal
consistency, not consistency against what is already on disk) loads the existing record first to check
whether it has already reached one of those terminal states. A second `Save()` call for the same
`approved_plan_id`, supplying different field values, would silently succeed and overwrite a
previously-`CLOSED` record's content — including its own historical `close_time`, `closing_deal_ticket`,
and `total_closed_volume` — with whatever the caller supplies.

**Conclusion for this mechanism: a genuine design gap, but not a live defect.** Since zero call sites exist
anywhere in the repository for the method that would trigger this, there is no path by which live capital
is exposed to it today. Per this program's own governing "audit anyway, as future-facing" decision (the
same standard already applied to the 16 wholly-unreachable files), this is recorded as a discovery item
rather than remediated: fixing it would require a design decision (should `Save()` refuse to overwrite a
terminal-state record outright? should there be a separate, explicit "amend" operation with its own
audit trail?) that is out of scope for a documentation-only audit phase, and there is no live caller to
regression-test a fix against. If this capability is ever wired into the live system, `Save()` should load
the existing record (if any) first and reject the write when its `state` is already `CLOSED` or
`CANCELLED`, unless the caller is explicitly performing a documented reconciliation/correction operation.

### 2.3 Orphan incident records (`CFTSOrphanTransactionHandlingCoordinator`, Phase 06) — cited, not
re-derived

Phase 06 (this program's own immediately preceding phase) already confirmed by direct read and by 41
real-execution assertions that `RegisterResolution()` mutates only the incident's resolution-state fields
(`unresolved`, `resolution`, `resolved_time`, `resolution_message`, and the authority-blocked/
reconciliation-required flags) — every identity and fact field set at creation time
(`incident_id`, `transaction_sequence`, `deal_ticket`, `position_ticket`, `orphan_class`, `detected_time`,
`fingerprint`) is never touched again. This is a documented, validated state transition (resolve-once,
guarded by `ALREADY_RESOLVED` rejection on a second attempt), not an open mutation surface.

### 2.4 Gate-commit coordinator family (Phase 02) and binding coordinator family (Phase 03) — cited, not
re-derived

Phase 02's 21 real assertions and direct read of `Reject()`/`BuildResult()` confirmed every gate-commit
coordinator re-validates every upstream layer fresh on each `Commit*()` call rather than trusting or
silently touching a previously-stored snapshot; a later `Commit*()` call is itself a new, independently
re-validated authorization, not a mutation of the prior commit's own record. Phase 03's 18 real assertions
and direct read of `BreakEvenStateBindingCoordinator::PartialCommit()` confirmed the shared dedup registry
across all four binding coordinators is append-only (`dedup-registry-append`, never rewritten in place).

## 3. Conclusion

One discovery item recorded (Section 2.2): `CFTSTradePlanPersistenceRepository::Save()` would allow a
previously-`CLOSED`/`CANCELLED` trade-plan record to be silently overwritten if this capability were ever
wired into the live call chain, since it performs no check against the existing record's own terminal
state and `allow_overwrite` defaults to `true`. This is not a live defect — the method has zero callers
anywhere in the repository today, confirmed by exhaustive grep — and is recorded, not remediated, per this
program's own established "future-facing" framing for capabilities the live system does not currently
exercise. Every other committed/persisted-record mechanism examined (the genuinely-live durable
partial-commit store, orphan incidents, gate-commit results, and binding-coordinator dedup records) is
immutable-by-construction or exposes only documented, validated state-transition mutation, matching this
phase's acceptance criterion.

## Next step

Phase 08: cross-file idempotency audit — verify re-running the same closed-bar/transaction cycle never
double-applies across the whole cluster. Certification requirement: "Regression comparison."
