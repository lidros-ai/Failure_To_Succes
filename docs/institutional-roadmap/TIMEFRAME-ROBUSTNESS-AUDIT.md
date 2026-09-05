# Timeframe-Robustness Audit

**Date:** 2026-08-11
**Trigger:** The strategy is designed for **M15**, but all prior certification (Programs 1–25, Amendments 1–34) ran on **M5**. A points-based parameter set tuned/observed on one timeframe does not automatically hold on another. This audit systematically classifies **every live engine parameter** by its timeframe-sensitivity, assesses M15 suitability, and proposes timeframe-robust forms. **No code has been changed** — this is the audit-first deliverable; implementation follows approval.

**Governing discipline:** AUDIT FIRST. PROVE OWNERSHIP. DESIGN SECOND. IMPLEMENT ONLY AFTER APPROVAL.

---

## 0. Executive summary

> **ROOT CAUSE PROVEN (2026-08-12, Phase 0 diagnostic).** The M15 no-trade blocker is the **entry-distance cap** (`Entry.MAX_DISTANCE_POINTS` = 250, operator input `InpEntryMaximumDistancePoints`). A read-only diagnostic capturing the swallowed `local_error` from `m_entry_engine.Evaluate()` showed every actionable M15 confirmation is rejected with *"Entry distance NNN points exceeds maximum 250"* — observed distances **640.5 and 976.5 points**, i.e. **2.6×–3.9× the cap**. The rejection is an `ENTRY_TOO_FAR` early-return *inside* the entry engine, before a candidate is built, and is **never printed at default log verbosity** (it lives only in `local_error` → `result.message`). That is why earlier passes over the clean log saw "0 distance rejections" and wrongly exonerated the cap. **This vindicates the original timeframe-robustness concern:** the M5-tuned 250-point cap is far too tight for M15, whose setups are legitimately much wider. Fix = make the entry-distance cap timeframe-relative (§4). The two earlier hypotheses recorded below (staleness; entry-routing wiring) were both **wrong** and are retained only as investigation history.
>
> **Superseded correction (2026-08-11).** An earlier draft asserted M15 was blocked by *structure-evidence starvation* ("Age=198 maximum=20"); re-reading the log disproved that (no "Age=198" exists; 54 cycles committed cleanly). A subsequent pass concluded the gap was an *entry-routing/scheduling wiring bug* (entry engine "never invoked"); the Phase 0 diagnostic disproved that too — `ProcessConfirmation` **does** reach `m_entry_engine.Evaluate()` (`D-M15PROC REACHING`), which then rejects on distance. Both are kept below as history; the proven cause is the entry-distance cap above.

**What is confirmed by the M15 log:**
- **M15 produces 0 trades, and it is *not* the entry-distance cap or points tolerances.** There were **0 entry-distance rejections** and **no entry candidates were generated at all** — the points-based parameters never got a chance to bite.
- **The decisive gap is at/after the entry stage, on already-committed cycles.** 54 cycles passed the whole analysis pipeline (`trend=2`, `confirmation_permit`/`entry_permit` available, `FVG End-to-End Provenance = PASS`) yet yielded no candidate. Whatever prevents a trade sits at the confirmation-score gate or the entry-candidate gate, **not** at structure freshness.
- **FairValueGapBind failures ("Partial FVG provenance overwrite for the bound cycle is forbidden") are not the blocker.** They occur on M5 too (42/30/11 cycles across three M5 runs) and are recoverable — M5 still places its certified trade. On M15 they failed 86 cycles but are the same recoverable class.
- **The precise reason committed M15 cycles produce no candidate is NOT YET DETERMINED.** Default log verbosity does not emit the confirmation score or the entry-candidate decision. Pinning it down requires a **targeted diagnostic run** (tagged Prints at the confirmation-score gate and the entry-candidate gate; run M15; grep; revert) — see §3.

**What remains valid regardless** (the parameter-classification half of this audit, unaffected by the M15 diagnosis):
- **Points-based parameters** (price tolerances, buffers, distance cap) are **absolute-price, timeframe-locked** and do not auto-scale. On M15 (per-bar range ~3× M5) they are proportionally far tighter. They are a genuine TF-robustness liability and a plausible contributor to weak/absent M15 confirmation evidence — but this is now a **hypothesis to test**, not a proven blocker.
- **Ratio/score parameters** (ATR ratios, body ratios, thresholds, weights, RR) are **timeframe-agnostic**. The codebase already has the right pattern: `OrderBlock.MIN_DISPLACEMENT_ATR_RATIO`.

**Corrected recommended sequencing:** (1) **Diagnose first** — a targeted M15 diagnostic to find why committed cycles produce no entry candidate (confirmation score below threshold? entry gate? evidence quality?). (2) Only then choose the fix — which may be points→ATR (§4), a confirmation/entry parameter, or the evidence-age coupling — guided by the diagnostic, not assumed. (3) Implement, re-baseline M15, prove M5 byte-identical. Details in §5.

---

## 1. Timeframe-sensitivity classes

| Class | Meaning | Behavior across TF | Action posture |
|---|---|---|---|
| **P — Points (absolute price)** | Distance/tolerance in price points | **TF-locked.** Same absolute price width regardless of TF; proportionally too tight on higher TFs. | Convert to ATR-relative (or per-TF table). |
| **B — Bars (time count)** | Lookbacks, ages, expiries, pivot strengths in bars | **TF-relative in wall-clock**, but the *cadence relationship between* bar-params can be miscalibrated. | Audit relationships; some need re-tuning, not conversion. |
| **R — Ratio / score / percent** | ATR ratios, body ratios, thresholds, weights, RR | **TF-agnostic.** Dimensionless. | No change. |
| **C — Count / threshold** | Touch counts, contradiction counts, retry counts | **TF-agnostic** (structural, not temporal). | No change. |

---

## 2. Full parameter inventory, classified

Values are the live `FTS_DEFAULT_*` engine defaults captured in this session's parameter sweep.

### 2.1 MarketStructure

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `INTERNAL_PIVOT_STRENGTH` | 5 | B | Internal pivots (fast). Fine relatively; interacts with the blocker only weakly. |
| `SWING_STRENGTH` | 50 | B | **BLOCKER (half of the pair).** 50 confirming bars = slow external-structure cadence on M15. See §3. |

### 2.2 Liquidity

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `HISTORY_BARS` | 1500 | B | Lookback depth. TF-relative; acceptable (more calendar coverage on M15, benign). |
| `EQUAL_LEVEL_TOLERANCE_POINTS` | 3 | **P** | Too tight on M15 — equal-level clustering needs a wider absolute band as bar range grows. |
| `SWEEP_TOLERANCE_POINTS` | 2 | **P** | Too tight on M15 — sweep detection band. |
| `CLOSE_REJECTION_POINTS` | 1 | **P** | Too tight on M15 — rejection-close band. |
| `POOL_ZONE_HALF_WIDTH_POINTS` | 2 | **P** | Too tight on M15 — pool zone half-width. |
| `POOL_EXPIRY_BARS` | 500 | B | TF-relative; acceptable. |
| `MIN_EQUAL_LEVEL_TOUCHES` | 2 | C | TF-agnostic. No change. |

### 2.3 OrderBlock

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `HISTORY_BARS` | 1500 | B | TF-relative; acceptable. |
| `ORIGIN_SEARCH_BARS` | 12 | B | Origin-candle search window. TF-relative; acceptable (note: this window's breadth was the mechanism behind VIS-UP-001, now fixed). |
| `MIN_DISPLACEMENT_POINTS` | 5 | **P** | Absolute floor on displacement — too tight on M15. **But** paired with an ATR ratio (below), so its impact is bounded. |
| `MIN_DISPLACEMENT_ATR_RATIO` | 1.0 | **R** | **Reference pattern.** ATR-relative displacement — already TF-robust. Model the conversions on this. |
| `MIN_BODY_RATIO` | 0.50 | R | TF-agnostic. No change. |
| `MAX_ORIGIN_BODY_RATIO` | 0.85 | R | TF-agnostic. No change. |
| `ZONE_PADDING_POINTS` | 1 | **P** | Absolute zone padding — proportionally negligible on M15; should scale. |
| `INVALIDATION_BUFFER_POINTS` | 1 | **P** | Absolute invalidation buffer — too tight on M15 (invalidation triggers on noise). |
| `PARTIAL_MITIGATION_PERCENT` | 50 | R | TF-agnostic. No change. |
| `FULL_MITIGATION_PERCENT` | 100 | R | TF-agnostic. No change. |
| `EXPIRY_BARS` | 500 | B | TF-relative; acceptable. |
| `MIN_ORDER_BLOCK_SCORE` | 30 | R | TF-agnostic. No change. |

### 2.4 Confirmation

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `CONFIRMATION_THRESHOLD` | 60 | R | TF-agnostic. No change. |
| `HIGH / VERY_HIGH / INSTITUTIONAL` | 75 / 85 / 95 | R | TF-agnostic. No change. |
| `STRUCTURE_WEIGHT` | 35 | R | TF-agnostic. No change. |
| `LIQUIDITY_WEIGHT` | 25 | R | TF-agnostic. No change. |
| `ORDER_BLOCK_WEIGHT` | 25 | R | TF-agnostic. No change. |
| `TIMEFRAME_WEIGHT` | 15 | R | TF-agnostic. No change. |
| `CONTRADICTION_PENALTY` | 20 | R | TF-agnostic. No change. |
| `NEUTRALITY_TOLERANCE` | 5 | R | TF-agnostic. No change. |
| `MIN_DIRECTIONAL_ADVANTAGE` | 10 | R | TF-agnostic. No change. |
| `MAX_EVIDENCE_AGE_BARS` | 20 | B | **BLOCKER (other half of the pair).** Evidence expires faster than external structure forms. See §3. |
| `MAX_TIMEFRAME_CONTRADICTIONS` | 1 | C | TF-agnostic. No change. |

### 2.5 Entry

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `MINIMUM_CONFIRMATION_SCORE` | 60 | R | TF-agnostic. No change. |
| `MINIMUM_QUALITY_SCORE` | 60 | R | TF-agnostic. No change. |
| `MINIMUM_RISK_REWARD` | 1.50 | R | TF-agnostic. No change. |
| `TARGET_1/2/3_RR` | 1.5 / 2.5 / 4.0 | R | TF-agnostic. No change. |
| `STOP_BUFFER_POINTS` | 10 | **P** | Absolute SL buffer — too tight on M15 (stops sit inside noise). Should be ATR-relative. |
| `MAX_DISTANCE_POINTS` | 250 | **P** | Entry-distance cap (`InpEntryMaximumDistancePoints`). Absolute — proportionally small on M15 where setups are wider. Should be ATR-relative. |
| `EXPIRATION_BARS` | 5 | B | Pending-order lifetime. TF-relative; acceptable (5 M15 bars = 75 min). |
| `DUPLICATE_LOOKBACK_BARS` | 20 | B | TF-relative; acceptable. |

### 2.6 Execution

| Parameter | Default | Class | M15 assessment |
|---|---|---|---|
| `DEVIATION_POINTS` | 20 | P (broker) | Slippage tolerance — a *broker/liquidity* quantity, not a strategy-geometry one. TF-independent in intent; leave as-is. |
| `RETRY_COUNT` | 2 | C | No change. |
| `RETRY_DELAY_MS` | 250 | (time-ms) | No change. |
| `TIMEOUT_MS` | 5000 | (time-ms) | No change. |

### 2.7 Not found in sweep
`FairValueGap` and `MarketContext` exposed no `FTS_DEFAULT_*` constants in the sweep. FVG geometry is derived from bar structure (inherently TF-relative); MarketContext is a projection consumer. Neither introduces a points-based TF hazard. (To be reconfirmed if either later exposes absolute-price tolerances.)

---

## 3. The actual M15 failure profile (corrected — cause not yet fully diagnosed)

### 3.1 What the raw M15 log actually shows (2026.02.02–02.05, EURUSD, agent log)
Per-cycle outcomes over the M15 run:

| Outcome | Cycles | Notes |
|---|---|---|
| **COMMITTED** (full pipeline incl. confirmation passed) | **54** | `trend=2` on all; `confirmation_permit`/`entry_permit` available; `FVG End-to-End Provenance = PASS`. **Still 0 candidates / 0 trades.** |
| FAILED @ `FairValueGapBind` | 86 | "Partial FVG provenance overwrite for the bound cycle is forbidden." **Also occurs on M5** (42/30/11 across three M5 runs), where the certified trade still places → recoverable, not the blocker. |
| FAILED @ `Confirmation` | 86 | 80 = "Structure evidence is stale" + 6 = "Scheduled Confirmation evaluation failed without diagnostic detail". |
| FAILED @ `OrderBlock` | 1 | isolated. |

- **0 entry candidates generated; 0 entry-distance rejections.** The entry-distance cap and points tolerances never engaged.
- New structure DID form during the window: committed `latest_event` progressed 75 → 83 → 85 → 86 → 87 at cycles 100/112/180/222. Structure was **not** "frozen for 98 cycles" in a way that starved the whole run.
- **No** "Age=198 maximum=20" string exists in the log (the earlier summary's figure was unsubstantiated).

### 3.2 What this rules in and out
- **Ruled OUT as the M15 no-trade cause:** the entry-distance cap; points tolerances (never reached); FairValueGapBind (recoverable, also on M5); structure staleness *as the decisive gate* (54 cycles got past it and still didn't trade).
- **Ruled IN (location):** the decisive gap is at the **confirmation-score gate or the entry-candidate gate**, on the 54 already-committed cycles. A committed cycle with `trend=2` means the pipeline completed, but the log at default verbosity does **not** reveal whether the confirmation *score* cleared the actionable threshold (60), nor why no entry candidate was created.
- **Still real, but secondary:** the 80 staleness rejections. Fixing them would convert some failed cycles to committed — but committed cycles already fail to trade, so this alone cannot be expected to produce M15 trades.

### 3.3 Required next step: targeted M15 diagnostic (before any parameter change)
Add tagged `PrintFormat` diagnostics (added → run → grep → revert, per project discipline) at:
1. **Confirmation score gate** — emit the computed confirmation score, direction, and per-component (structure/liquidity/OB/timeframe) contributions on each committed M15 cycle. Determines whether scores clear 60 or fall short, and which component is starving the score.
2. **Entry-candidate gate** — emit why a candidate is / isn't generated on cycles where confirmation is actionable (missing OB/FVG evidence? RR below 1.5? quality below 60? distance? duplicate-lookback?).

Only after this diagnostic identifies the real gate should a fix be selected. Likely candidates, in order of current suspicion:
- **(A) Points→ATR (§4)** — if the diagnostic shows liquidity/OB evidence is weak or absent on M15 because absolute-price tolerances are proportionally too tight. This is the strongest a-priori TF-robustness hypothesis.
- **(B) Confirmation/entry threshold or evidence-requirement** — if committed cycles score just below actionable, or an evidence requirement (e.g. require_order_block) can't be met on M15.
- **(C) Evidence-age coupling** — only if the diagnostic actually shows staleness gating actionable cycles (not supported by current data as the primary cause).

**Every fix must still be proven to preserve the certified M5 trade** (SELL LIMIT 1.19106, candidate_id=1, entry 1.19106 / sl 1.19172 / tp1 1.19007 / 1.51 lots / risk 1.00 / R 1.50).

---

## 4. Points → ATR conversion (priority #2)

Once candidates flow on M15, the absolute-price tolerances and buffers (class **P**) determine whether M15 setups survive detection and pass the distance cap. The codebase's own `MIN_DISPLACEMENT_ATR_RATIO` shows the intended pattern: express the quantity as an ATR multiple measured on the runtime timeframe, so it scales automatically.

Proposed conversions (magnitudes to be calibrated during implementation, not asserted here):

| Parameter | Current (points) | Proposed form |
|---|---|---|
| `Liquidity.EQUAL_LEVEL_TOLERANCE_POINTS` | 3 | `k × ATR(runtime TF)` |
| `Liquidity.SWEEP_TOLERANCE_POINTS` | 2 | `k × ATR` |
| `Liquidity.CLOSE_REJECTION_POINTS` | 1 | `k × ATR` |
| `Liquidity.POOL_ZONE_HALF_WIDTH_POINTS` | 2 | `k × ATR` |
| `OrderBlock.MIN_DISPLACEMENT_POINTS` | 5 | keep as absolute floor; ATR ratio already governs (already TF-robust) |
| `OrderBlock.ZONE_PADDING_POINTS` | 1 | `k × ATR` |
| `OrderBlock.INVALIDATION_BUFFER_POINTS` | 1 | `k × ATR` |
| `Entry.STOP_BUFFER_POINTS` | 10 | `k × ATR` |
| `Entry.MAX_DISTANCE_POINTS` (`InpEntryMaximumDistancePoints`) | 250 | `k × ATR`, or retain the operator points input as an absolute ceiling with an ATR-derived default |

**Design constraints carried from prior work:**
- Engines are `#include`d **before** the input block and cannot read `Inp*` directly — any ATR-derived value must flow through `SFTSSystemIntegrationConfig` → `Configure()`, exactly as the existing points values do.
- The entry-distance operator input (`InpEntryMaximumDistancePoints`, Amendment 31) must remain meaningful. Preferred: keep it as an absolute ceiling, and let an ATR-derived default populate/scale it, so the operator retains an explicit cap while M15/M5 both get sane defaults.
- ATR must be measured on the **runtime timeframe** (`FTSRootResolveTimeframe()` = chart TF), so a single build behaves correctly on both M5 and M15.

---

## 5. Corrected implementation program

**Phase 0 — DIAGNOSE (must come first; read-only, no parameter change):**
1. Add tagged confirmation-score + entry-candidate-gate diagnostics (§3.3), compile both EA copies 0/0 byte-identical, run the M15 3-day window, grep, **revert the diagnostics**.
2. Deliverable: the actual gate that stops M15 (score short of 60 + which component; or entry gate: evidence/RR/quality/distance/duplicate). This selects the real fix.

**Phase A — Targeted fix (only after Phase 0 identifies the gate):**
3. Implement the fix the diagnostic points to — most likely **points→ATR (§4)** if liquidity/OB evidence is starved; possibly a confirmation/entry parameter; the evidence-age coupling **only if** the diagnostic shows staleness gating actionable cycles.
4. Compile both EA copies 0/0, byte-identical.
5. Re-run M15 → prove candidates now form / the identified gate clears.
6. Re-run the M5 baseline → prove the certified SELL LIMIT (candidate_id=1, 1.19106, sl 1.19172, tp1 1.19007, 1.51 lots, risk 1.00, R 1.50) is **byte-identical**.

**Phase B — Broader points→ATR conversion (if not already done in A):**
7. Convert remaining class-P tolerances/buffers/cap to ATR-relative via the config struct; calibrate `k` per group so M5 reproduces its current effective absolute widths (M5 preserved by construction, M15 scales automatically). Compile 0/0; re-verify M5 and M15.

**Phase C — M15 re-baseline:**
8. Full M15 multi-day run; record candidates, confirmations, trades, lifecycle — the original Program 25 Phase 02 goal, on the correct timeframe.

**Discipline for every step:** diagnostics = authority; visualization = read-only projection (unchanged). Every fix followed by: compile 0/0 → rerun → prove intended change → **prove M5 baseline unchanged**. No new trading behavior invented.

---

## 6. What this audit does NOT change
- No confirmation thresholds, weights, RR targets, body ratios, or scores (all class R — TF-agnostic) **unless Phase 0 shows one is the gate**.
- No structure *definition* unless a diagnostic explicitly justifies it.
- No visualization behavior (certified in Amendment 33; read-only).
- No execution/broker parameters (deviation/retry/timeout are broker-domain, not strategy geometry).

---

## 7. Open decisions for the user
1. **Proceed with Phase 0 diagnostic?** [recommended] — read-only tagged Prints on M15 to find the real gate before touching any parameter. This replaces the earlier (now-retracted) "couple evidence-age first" plan, whose premise did not survive verification.
2. **Entry-distance cap form (when we reach points→ATR):** keep `InpEntryMaximumDistancePoints` as an absolute operator ceiling with an ATR-derived default [recommended], or replace it with a pure ATR multiple.
3. **Calibration anchor:** confirm `k` values should be chosen so the **M5 baseline is reproduced exactly** (making M5 preservation structural), with M15 scaling as the free outcome.

---

## 8. Phase 0 result + entry-distance-cap implementation (2026-08-12)

**Proven root cause:** the entry-distance cap. A read-only `D-M15EVAL` diagnostic (added → run → revert) captured the swallowed `local_error` from `m_entry_engine.Evaluate()`: every actionable M15 confirmation is rejected `ENTRY_TOO_FAR` — *"Entry distance NNN points exceeds maximum 250"* — with observed distances **640.5** and **976.5** points. Confirmation is healthy on M15 (SELLs up to score 94.5); the pipeline reaches `Evaluate()`; the fixed 250-point cap rejects there.

**Implemented (ATR-relative cap):** effective cap = `maximum_entry_distance_atr_multiple × ATR(runtime TF)`, falling back to the fixed `maximum_entry_distance_points` when ATR is unavailable (warm-up / invalid handle).
- `Entry/FTS_EntryEngine.mqh`: `FTS_DEFAULT_ENTRY_MAX_DISTANCE_ATR_MULTIPLE` (4.0) + `FTS_DEFAULT_ENTRY_DISTANCE_ATR_PERIOD` (14); config fields `maximum_entry_distance_atr_multiple` / `entry_distance_atr_period`; free helpers `FTSEntryResolveAtrPoints()` (iATR shift-1, points) and `FTSEntryEffectiveMaxDistancePoints()`; used at all three cap sites — the gate (price calculator), `ScoreLocation` normalization (quality), and the expiration check.
- `Config/FTS_Configuration.mqh`: `SFTSSignalPolicyConfig.maximum_entry_distance_atr_multiple` (default 4.0) + validation (≥0).
- `Integration/FTS_SystemIntegrationEngine.mqh`: threads the multiple into the entry config (alongside the existing points override).
- `Failure_To_Success.mq5` (both copies): input `InpEntryMaximumDistanceAtrMultiple = 4.0` → `signal_policy_input`. `InpEntryMaximumDistancePoints` retained as the ATR-unavailable fallback.

**Calibration finding (data, `D-ATRCAP` diagnostic):** M15 ATR(14) ≈ **86–93 points**. So on M15 the entry distance is **~7–11× ATR** (640 pts ≈ 7.5×, 976 pts ≈ 10.5×) — because the price→order-block distance scales with *swing size*, which grows faster than single-bar ATR from M5→M15. Consequence: **no single `k` both holds M5 at ~250 (k≈4) and admits M15's setups (k≈7.5–10.5).** Since M15 is the primary trading timeframe (H4/H1 top-down) and M5 was only a regression baseline, the resolution is a larger `k`, accepting a looser M5 cap. **`k` calibration pending the full M15 setup-distance distribution** (full 3-day run in progress with `D-ATRCAP`).

**Calibration finalized: k = 11** (from the empirical distribution — 12 setups, median k_need ≈ 10.1, range 3.6–10.5). `D-ATRCAP` reverted; defaults set to 11.0 in all three plumbing points; both EA copies compile 0/0, `.mq5` byte-identical.

**M15 VALIDATION (EURUSD M15, 2026.02.02–, k=11):** M15 went from **0 trades (pre-fix)** to placing pending orders. Captured within the run:
- `SELL LIMIT 1.92 @ 1.18463` (sl 1.18515 / tp 1.18385) — the close setup that also fired at k=4.
- `SELL LIMIT 1.51 @ 1.19106` (sl 1.19172 / tp 1.19007) — a farther setup admitted only by the wider k=11 cap. Its geometry is **identical to the certified M5 trade**, i.e. the same institutional order block is detected on both M5 and M15 (cross-timeframe consistency).
- `transactions=4`; neither order filled within the observed window (price moved away — same pending-order behavior as the M5 baseline). The run was stopped early (~Feb 3 22:56) but the "M15 now trades" result is established.

**Still to do:** (a) optional full clean M15 run for the complete 3-day trade tally; (b) M5 regression run to document the expected delta (k=11 loosens the M5 cap from 250 to ~680, so M5 keeps the certified 1.19106 trade but may gain additional trades — M5 is a regression baseline, not byte-identical under this change); (c) roadmap Amendment 35; (d) the remaining class-P conversions (stop buffer, OB padding/invalidation, liquidity tolerances) per §4 — those are *detection* tolerances whose ATR conversion inherently shifts M5 detection, so they carry a documented regression check rather than a byte-identical guarantee.
