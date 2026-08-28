# PasCard legacy surface archive

**Non-build, historical only.** These samples use the retired v1 line DSL,
Wirth/teaching Pascal, or residual line-DSL (`require-tx-*`) routes. They are
kept for audit and regression tests against internal parser/host paths only.

The **only supported product surface** is Menhir v2 Pascal in the parent
directory (`canonical_*_v2.pascard`, `canonical_recovery_vault.pascard`):

- `params Context`
- `require Context.Tx.*` / `Context.Validity.*` / bounded-set thresholds
- FC01 claim, FC03 threshold, or FC05 recovery-vault case shapes

Do not compile these files with `pascard compile` — `make examples-pascard` and
the CLI exclude this directory by design.
