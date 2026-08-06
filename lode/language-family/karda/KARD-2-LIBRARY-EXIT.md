# KARD-2 / S5 — library exit is **interim only** (not full complete)

**Date:** 2026-08-06  
**Status:** **interim** library path + **non-host residual progress** toward bulk  
**Not:** full KARD-2 / programme goal complete

## Full-goal bar (revoked silent library-only forever)

`GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4 **revokes** treating host-fold →
scalar `compile_decision` alone as KARD-2 full exit. Full complete still
requires costed/bounded bulk UPLC kernels (map/filter/group/reduce over
tables) and measurement — still open.

This document records the honest interim stack: library embedding spikes
**plus** a residual multi-step integer bulk-sum path under BE-009.

## Measurement attempt (bulk UPLC)

On-chain ArrayCore map/filter/group/reduce emission to UPLC is **not**
landed. Host `Array_core` still evaluates bulk ops off-chain for library
spikes. Residual progress below is a **bounded integer fold stand-in**
(N ≤ 8), not full list builtins over rows.

Without full UPLC bulk table kernels, **ledger-era cost envelopes cannot
be measured** for ArrayCore. S5 cost-miss / library fallback remains the
honest M3–M4 prototype floor; residual integer reduction is the next
rung, not the ceiling.

## Non-host residual path (shipped)

`Array_core.compile_bulk_sum_residual` / `bulk_sum_residual_program`:

- Host may prepare a fixed-length `int list` (e.g. `lovelace_amounts`).
- Emitted CPS **residual-reduces** via chained identity-cont `PAdd`, then
  residual `PLte threshold sum` under `TIf` → halt unit / `TError`.
- Compiles under `Backend_input.No_fields` via `Compile.compile_from_cps`.
- **Not** host `List.fold` then `compile_decision ~accept:bool` alone.

Tests (BE-009 `Eval_reference.evaluate_validator`):

- accept: `test_bulk_sum_residual_accept` — fixture 2+1 ADA residual-sum
  ≥ 3 ADA → unit; CPS body contains `PAdd` + `PLte`
- reject: `test_bulk_sum_residual_reject` — same amounts vs 4 ADA → Failure
- multi-step: `test_bulk_sum_residual_multi_step` — `[1;2;3;4]` sum ≥ 10 → unit

## Library embedding (still valid interim spikes)

`cabol.karda` exposes pure host ops (`Table`, `Array_core`) over
`Cabol_kernel.Value`. Product-track PasCard may call these as **OCaml host
helpers** in tests/fixtures (not as a second on-chain language) once a
cross-package API is approved by controller. Cross-FE Dune dependency is
still disallowed for FE packages by ACL; embedding is via shared kernel
Value + optional future `cabol.arraycore` extract.

### Spike test (M4 WO-KARDA-SLICE)

`make test-karda` exercises the embedding path: Array_core bulk ops
(filter → map → sum_lovelace) run off-chain to derive a scalar threshold
decision; only that scalar accept/reject residual is compiled via
`Array_core.compile_decision` — no bulk UPLC fold.

- accept: `test_library_embedding_accept` — 3.3 ADA ≥ 3 ADA threshold
- reject: `test_library_embedding_reject` — 2.2 ADA < 3 ADA threshold

### Second spike (M4 WO-PROGRAMME-KARDA) — group-pooled obligation

- accept: `test_library_group_pool_accept`
- reject: `test_library_group_pool_reject`

### Third spike — multi-asset conservation residual

- accept: `test_library_conservation_accept`
- reject: `test_library_conservation_reject`

### Fourth spike — reduce-derived obligation residual

- accept: `test_library_reduce_obligation_accept`
- reject: `test_library_reduce_obligation_reject`

## KARD-0 surface seed

Minimal pretty:

- `Array_core.string_of_table` / `string_of_row` / `string_of_decision`
- `Table.string_of_table` / `string_of_row` / `string_of_decision`
- tests: `test_array_pretty_table`, `test_table_pretty_seed`

Dedicated surface language grammar remains deferred.

## Decision (interim)

- Keep **Karda as prototype package** with host ArrayCore + residual
  multi-step integer bulk-sum path.
- Do **not** claim KARD-2 full CPS bulk MVP / goal complete until costed
  UPLC table kernels exist.
- Library exit remains **interim**; residual integer reduction is
  recorded progress toward bulk, not a silent re-narrow to library-only forever.
