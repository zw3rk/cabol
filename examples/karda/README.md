# Karda examples

Array-language fixtures for the **Karda** frontend (`cabol.karda` /
`src/karda/`). The **product surface is canonical array syntax** — immutable
bindings, typed projections, `+/` / `&/` reductions, and `require` guards.
Family FC ports and shared examples use this route (see
`examples/family/contracts/*/karda/` and `examples/karda/shared_*.karda`).

## Active examples

| File | Surface | Policy |
|------|---------|--------|
| `shared_signer.karda` | canonical | beneficiary signed |
| `shared_signer_count.karda` | canonical | 2-of-3 authorized signers |
| `shared_valid_from.karda` | canonical | validity lower bound |
| `shared_paid_to.karda` | canonical | paid-to fold |
| `vault_s3_cancel.karda` | canonical | custodian signed |

Grammar-first dispatch: `Surface.compile_auto` tries m8 narrowing and the
script-argument header before canonical `Syntax.parse` and vector legs.

## Legacy archive

Multi-leg vector teaching samples (`array_showcase`, vault S3 composite, etc.)
live under `legacy/` and are not built by `make examples-karda`.

## Tabular dialect (retired)

`TABLE` / `ROW` / `SCHEMA` → `KARD-E1008`. CardaSQL is future work.
