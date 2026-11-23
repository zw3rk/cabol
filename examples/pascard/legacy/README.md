# PasCard legacy surface archive

**Non-build, historical only.** These samples use the retired v1 line DSL,
Wirth/teaching Pascal, or residual line-DSL (`require-tx-*`) routes. They are
kept for audit and regression tests against internal parser/host paths only.

The **only supported product surface** is the locked `ep_*` surface in the
parent directory (`shared_*.pascard`, `canonical_threshold_v2.pascard`,
family ports under `examples/family/contracts/`):

- `uses PlutusV3;`, `plutus v3;`, `params ctx: PlutusV3.ScriptContext;`
- checked `as` casts, `SignedBy` / `StartsAtOrAfter` policy calls
- `PaymentKeyHash('hex')` key-hash constructor (no bare labels or strings)

The Menhir v2 / canonical v2 shapes this archive was written against are
retired as well (`PASC-SURFACE-RETIRED` on `compile`/`check`).

Do not compile these files with `pascard compile` — `make examples-pascard` and
the CLI exclude this directory by design.
