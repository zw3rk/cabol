# Karda examples

Array-language fixtures for the **Karda** frontend (`cabol.karda` /
`src/karda/`). The **product surface is canonical array syntax** — immutable
bindings, typed projections, `+/` / `&/` reductions, and `require` guards.
Family FC ports use this route (see `examples/family/contracts/*/karda/`).

## Active examples

| File | Surface | Policy |
|------|---------|--------|
| `shared_signer.karda` | canonical | beneficiary signed |
| `shared_signer_count.karda` | canonical | 2-of-3 authorized signers |
| `vault_s3_cancel.karda` | canonical | custodian signed |
| `shared_valid_from.karda` | vector `VALID-LOWER` | validity lower bound |
| `shared_paid_to.karda` | vector `PAID-TO` | paid-to fold |

Vector-leg lines are used only where canonical array has no standalone
projection yet (`validity`/`paid_to` micro-policies). They lower through the
same `Surface.compile_auto` residual builders.

## Legacy archive

Multi-leg vector teaching samples (`array_showcase`, vault S3 composite, etc.)
live under `legacy/` and are not built by `make examples-karda`.

## Tabular dialect (retired)

`TABLE` / `ROW` / `SCHEMA` → `KARD-E1008`. CardaSQL is future work.
