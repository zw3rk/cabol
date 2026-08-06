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

## Decision

- Keep **Karda as prototype package** with host ArrayCore.
- Do **not** claim KARD-2 full CPS bulk MVP until costed UPLC kernels exist.
- Mark KARD-2 as **narrowed → library** for this goal's technical bar.
