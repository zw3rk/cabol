# KARD-2 / S5 — library exit is **interim only** (not full complete)

**Date:** 2026-08-06 (W4)  
**Status:** **interim** library path + **residual multi-step bulk sum DONE**
at the residual Eval_reference bar (see `AUDIT-PREVIEW.md` freeze)  
**Not:** full on-chain ArrayCore table kernels / programme four-language complete

## Full-goal bar vs residual bar

`GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4 **revokes** treating host-fold →
scalar `compile_decision` alone as KARD-2 full exit. Full complete still
requires costed/bounded bulk UPLC kernels (map/filter/group/reduce over
tables) and measurement — still **open** as a **residual kernel gap**.

W4 residual bar (claimed in `AUDIT-PREVIEW.md`):

- Host may prepare a bounded `int list` (e.g. `lovelace_amounts`,
  `group_pool_amounts`, `join_amounts`, `matrix_row_sums`).
- Emitted CPS residual-reduces via chained identity-cont `PAdd`, then
  residual `PLte threshold sum` under `TIf` → halt unit / `TError`.
- Observed under BE-009 `Eval_reference.evaluate_validator` (accept + reject).
- Cost note: roughly linear `uplc_text` growth in N (text-length, not
  ledger-era units); test-backed by `test_residual_cost_size_grows`.

Library embedding spikes remain valid interim host composition evidence;
they are **not** a silent re-narrow to library-only forever.

## Measurement attempt (bulk UPLC)

On-chain ArrayCore map/filter/group/reduce emission to UPLC is **not**
landed. Host `Array_core` still evaluates bulk ops off-chain for library
spikes. Residual progress is a **bounded integer fold stand-in**
(N ≤ 8), not full list builtins over rows.

Without full UPLC bulk table kernels, **ledger-era cost envelopes cannot
be measured** for ArrayCore. Residual integer reduction is the next rung,
not the ceiling.

## Non-host residual path (shipped — residual bar)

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
- cost: `test_residual_cost_size_grows` — uplc_text grows with N; shared
  builder for group/join/matrix

Group / join / matrix reuse the same residual builder (KARD-3/4/5).

## Library embedding (still valid interim spikes)

`cabol.karda` exposes pure host ops (`Table`, `Array_core`) over
`Cabol_kernel.Value`. Product-track PasCard may call these as **OCaml host
helpers** in tests/fixtures (not as a second on-chain language) once a
cross-package API is approved by controller. Cross-FE Dune dependency is
still disallowed for FE packages by ACL; embedding is via shared kernel
Value + optional future `cabol.arraycore` extract.

### Spike tests

`make test-karda` exercises the embedding path: Array_core bulk ops
run off-chain to derive a scalar threshold decision; only that scalar
accept/reject residual is compiled via `Array_core.compile_decision`.

- `test_library_embedding_accept` / `_reject`
- `test_library_group_pool_accept` / `_reject`
- `test_library_conservation_accept` / `_reject`
- `test_library_reduce_obligation_accept` / `_reject`

## KARD-0 / KARD-1 surface (W4 done)

- Pretty: `Array_core.string_of_table` / `string_of_row` / `string_of_decision`
  (+ Table mirrors); tests `test_array_pretty_table`, `test_table_pretty_seed`
- Keyed lookup: `lookup` / `lookup_all` / `lookup_lovelace`; `test_keyed_lookup`
- Mint residual: `test_conservation_lovelace_minted` (Eval_reference Failure)
- Payout residual: `test_payout_residual_accept` / `_reject` (lookup + group)

Dedicated surface language grammar remains deferred.

## Decision (interim)

- Keep **Karda as prototype package** with host ArrayCore + residual
  multi-step integer bulk-sum path (W4 residual bar **done**).
- Do **not** claim full CPS bulk MVP / four-language goal complete until
  costed UPLC table kernels exist.
- Library exit remains **interim**; residual integer reduction is the
  KARD-2 bar for now — document residual kernel gap, **do not** re-narrow
  the library path as the only forever outcome.

## FULL-COMPLETION ESCALATION (2026-08-06)

`GOAL-FOUR-LANGUAGES-COMPLETE.md` **revokes** library exit as full DoD.
Residual integer-fold bulk is progress, **not** full ArrayCore on-chain
map/filter/group/reduce UPLC with ledger cost measurement.

**Status for full goal:** KARD-2…5 remain **partial** until costed bulk
UPLC lands. Do not re-label library interim as done.
