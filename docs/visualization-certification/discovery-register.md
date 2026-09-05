# Program 21 (Visualization) — Discovery Register

## D21-001 — Silent 63-character truncation of `OBJ_LABEL` chart-object text (platform behavior)

**Status: CONFIRMED, DOCUMENTED, DEFERRED (2026-08-02). Not remediated this session per explicit user
decision.**

**Found during**: Phase 05, dashboard accuracy audit.

**Description**: On the live MT5 terminal build used throughout this engagement, `OBJ_LABEL` chart
objects silently truncate their `OBJPROP_TEXT` value at 63 characters. `ObjectSetString(chart_id, name,
OBJPROP_TEXT, long_text)` reports `result=true, error=0` (success) even when `long_text` exceeds 63
characters; the value actually stored and returned by a subsequent `ObjectGetString()` is cut off mid-word
at exactly 63 characters, with no error, warning, or other signal.

**Evidence**: Confirmed by an isolated diagnostic script,
`Tests/Unit/Visualization/DashboardAccuracy/FTS_Diag_ObjLabelTextLength.mq5`, run for real against the
live terminal, with **zero** connection to `CFTSVisualizationEngine` or any other FTS code — a bare
`ObjectCreate`/`ObjectSetString`/`ObjectGetString` sequence on a fresh `OBJ_LABEL` object. Real-execution
log: `test_text length=79` → `ObjectSetString(...) result=true error=0` → `read_back length=63,
text="CONF CONFMARK_9F3 | ENTRY ENTRYMARK_7B1 | RISK RISKMARK_2C8 | E"` → `round_trip_matches=false`.

**Root cause classification**: MT5 terminal-build platform behavior, not a defect in
`Visualization/FTS_VisualizationEngine.mqh`'s own code. A grep of the full file for any text-truncation
logic found only the already-documented, unrelated 63-character *name* truncation in `BuildObjectName()`
(governed by `FTS_VISUALIZATION_MAX_NAME_LENGTH`) — nothing truncates object *text* content anywhere in
the production code.

**Practical risk**: no dashboard rendering code currently guards against this ceiling. The dashboard
footer's right-hand cell (`"CONF %s | ENTRY %s | RISK %s | EXEC %s"`, built from
`confirmation_status`/`entry_status`/`risk_status`/`execution_status`) typically stays under 63 characters
with realistic short status words, but is not guaranteed to. Any dashboard text field — footer, card
lines, future additions — that grows past 63 characters would be silently and invisibly cut off for the
trader, since the write call itself reports success.

**Disposition**: presented to the user via `AskUserQuestion` with two options — remediate now (add an
explicit length-safety/ellipsis guard before dashboard `ObjectSetString(OBJPROP_TEXT, ...)` calls, or
restructure susceptible composite lines) versus document and defer. **User selected "Document as
confirmed finding, defer the fix (Recommended)."** No production code change was made in Program 21.

**Carried forward for**: a future remediation pass, in this program or a subsequent one, should add an
explicit truncation-with-ellipsis (or length-validation-and-reject) guard to every dashboard
`ObjectSetString(..., OBJPROP_TEXT, ...)` call site, sized to the confirmed 63-character real-world
ceiling, so that any committed value too long to display is truncated *visibly and predictably* rather
than silently.
