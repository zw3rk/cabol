# Lane DEMO — REPORT: first loop family WITH ledger effects

**Date:** 2026-10-03 · **Status:** TERMINAL — fail-closed with exact
blockers (compiler-side; WO STOP conditions met). No source-only
shape promotes. Phases 2–3 not reached (require Ready).

## Terminal state

**Fail-closed with exact blockers.** Ten compile probes (9 authored
variants + the pre-existing golden as control) across INTEGER-map,
DATA-map, literal/variable/funcall-adjacent values, numeric/octet/
subscript keys, looped and unlooped shapes: zero promote. Three
independent compiler-side blockers, any one fatal:

1. **Front-end pincer (TYPE004/TYPE001 vs MIDNIGHT-TYPE-002).**
   `src/validation/type_checker.ml` classifies every MAP-OF
   destination Alphanumeric (no PIC/usage it recognizes), so every
   numeric-valued map write — variable OR literal, any key type —
   dies with `TYPE004`/`TYPE001` before artifacts exist. The
   Midnight backend simultaneously REQUIRES Uint values
   (`MIDNIGHT-TYPE-002`, backend-precise). Empty intersection via
   CLI. Pre-existing (the `map_insert_abi` golden itself fails;
   unit tests pass only by bypassing the checker).
2. **Repeated map-inserts share one output wire.**
   4 unrolled `wire.map-insert`s → single `wire-0006` →
   `official-duplicate-output-wire` (v3; key-independent —
   repetition-induced, absent in the single-insert v5).
3. **DATA-map values never lower.** `v5` (single insert, no loop):
   `textReady: True` but irReady false on
   `official-irsource-data-boundary-semantics-not-lowered` +
   `official-irsource-map-insert-value-type-unsupported` — blocks
   the only front-end-passing value type.

Plus: OCCURS working tables silently dropped in compact emission
(v4b — `SLOT(1..4)` writes vanish, `slot[idx]` indexes a scalar;
direct route fails closed downstream with zero candidate
circuits); OCTET-VECTOR + OCCURS is ungrammatical (parser
`zk_storage_clause` hardcodes `occurs = None`).

Still true after this lane: **no loop family with ledger effects
exists** (`CURRENT-LIMITATIONS.md` §9(a) stands), so no on-chain
loop-call demo is possible on any route. Nothing was submitted
anywhere; preprod untouched (not authorized).

## Compiler change that would be needed (proposal, NOT implemented)

Ordered by critical path for an INTEGER-map loop demo
(BALANCES-style, the WO's target shape):

1. **`src/validation/type_checker.ml` — type MAP-OF destinations
   by declared value type** (or exempt map-subscript MOVE/ADD from
   the PIC-based check). The backend's `MIDNIGHT-TYPE-002` /
   `MIDNIGHT-MAP-001` checks are authoritative and precise; the
   front-end check as written contradicts them. Suggested shape:
   in `classify_data_desc`, resolve `map_of.value_type`
   (INTEGER→Numeric, DATA→RawData) for the destination operand;
   keep the key operand unchecked (backend owns key typing, proven
   precise by v2's per-iteration MAP-001s). Regression guard: the
   `map_insert_abi` golden + the two unit-test sources in
   EVIDENCE §1 (lit/add rows) must exit the front-end cleanly via
   CLI. (Front-end file, outside codex's glue list — but WO
   forbids all src/ edits this lane; future controller WO.)
2. **Backend plan/emit (codex-owned) — per-generation output wires
   for `wire.map-insert`** (followup1-D1 analog: assignments got
   `<name>@v<N>`; map-inserts need the same per-generation
   identity so unrolled repeats don't share `wire-0006`). The
   duplicate-KEY policy (`reject-duplicate-normalized-map-output-keys-v1`)
   stays the guard for same-key repeats — it is key-sensitive,
   unlike the wire check. Verify post-fix with v3 (invariant key
   → expect the KEY policy, not the wire error) and a
   distinct-keys variant.
3. **Backend IrSource — lower DATA-map values** (or formally
   restrict maps to INTEGER values and document). Needed only if
   DATA maps stay in scope; with #1 fixed the WO's INTEGER shape
   unblocks without it.
4. **Compact emission — OCCURS working tables: support or loud
   refusal.** v4b's silent drop (pre-assignments vanish) is a
   compact-route miscompile footprint; direct fails closed, but
   the emitted `.compact` is wrong. Minimum: a loud diagnostic
   when OCCURS tables are encountered (parser already accepts
   `PIC X(n) OCCURS m`).
5. **(Optional) Parser — allow OCCURS on `zk_storage_clause`**
   (OCTET-VECTOR tables) once the backend can lower them; today
   correctly rejected, but only by grammar accident — keep the
   rejection loud either way.

Re-verify sequence post-fix: v1 (INTEGER loop) → expect Ready
modulo gate; then distinct-literal-keys variant → duplicate-key
policy must stay silent; then WO Phases 2–3.

## Disposition notes

- `examples/` untouched (v1 moved to scratch per the Phase 0
  commitment — it fails pre-gate, tools-independent). Zero
  existing files modified anywhere (acceptance-critical; verify
  with `git status`).
- All probe contracts + per-variant compile trees in
  `SCRATCH/midnight-ledger-loop-2026-10-03/`; verbatim verdicts in
  `EVIDENCE.md` §1.

## Files

- `EVIDENCE.md` — §0 gate finding + amendment, §1 ten-probe
  matrix with verbatim errors, pins.
- `status.json` — machine-readable terminal state.
