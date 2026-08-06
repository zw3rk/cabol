# KARD-2 / S5 — cost miss → Karda-as-library (permitted outcome)

**Date:** 2026-08-06  
**Status:** **narrowed** technical path for ambitious goal (not product FE)

## Measurement attempt

On-chain ArrayCore map/filter/group/reduce emission to UPLC is **not**
landed. Host `Array_core` evaluates bulk ops off-chain; compile path remains
accept/reject decision after host proof (see `make test-karda`).

Without full UPLC bulk emission, **ledger-era cost envelopes cannot be
measured** for ArrayCore kernels. Therefore S5 cost-miss / library fallback
is the honest M3–M4 prototype outcome for this residual drive.

## Library embedding (spike)

`cabol.karda` exposes pure host ops (`Table`, `Array_core`) over
`Cabol_kernel.Value`. Product-track PasCard may call these as **OCaml host
helpers** in tests/fixtures (not as a second on-chain language) once a
cross-package API is approved by controller. Cross-FE Dune dependency is
still disallowed for FE packages by ACL; embedding is via shared kernel
Value + optional future `cabol.arraycore` extract.

### Spike test (M4 WO-KARDA-SLICE)

`make test-karda` now exercises the embedding path end-to-end: Array_core
bulk ops (filter → map → sum_lovelace) run off-chain to derive a scalar
threshold decision; only that scalar accept/reject residual is compiled
via `Array_core.compile_decision` — no bulk UPLC fold is emitted.

- accept: `test_library_embedding_accept` — 3.3 ADA ≥ 3 ADA threshold
- reject: `test_library_embedding_reject` — 2.2 ADA < 3 ADA threshold

Names recorded here as required by the WORK ORDER (document working spike
with a test name).

### Second spike (M4 WO-PROGRAMME-KARDA) — group-pooled obligation

A second, distinct embedding composition: `group_by` pools rows by key,
`sum_values` aggregates each pool's full multi-asset `Value.t`, and
`obligation_covered` asks whether ANY single pool covers the required
obligation. Only the resulting scalar `bool` is compiled via
`compile_decision`; both accept/reject residuals are observed under
BE-009 `Eval_reference` (unit + Failure).

- accept: `test_library_group_pool_accept` — pool "A" (2 ADA + 5 tokens)
  covers the 2 ADA + 3 token obligation
- reject: `test_library_group_pool_reject` — every pool short, no cover

## Decision

- Keep **Karda as prototype package** with host ArrayCore.
- Do **not** claim KARD-2 full CPS bulk MVP until costed UPLC kernels exist.
- Mark KARD-2 as **narrowed → library** for this goal's technical bar.
