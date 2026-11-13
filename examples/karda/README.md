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

## Key hashes (FAM-2)

On the locked surface a payment key hash is a `0x` literal: `0x` followed
by exactly 56 hex characters (28 bytes), as in
`0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3`.
The literal checks as `PubKeyHash`. A quoted string is bytes, never a
key — even a 56-hex string, and even through a binding: a string in a
key slot (membership against the signatories or a declared `PubKeyHash`
list, equality with a declared `PubKeyHash` field) is a located
`KARD-E2825` / `KARD-E2823` refusal naming the `0x` spelling. A bare
backtick symbol is not a value (`KARD-E2801`); a short `0x` literal is
`KARD-E2801` at the literal. The same rule will cover the forward
surface when the retired routes land on it (FAM-1).

## Legacy archive

Multi-leg vector teaching samples (`array_showcase`, vault S3 composite, etc.)
live under `legacy/` and are not built by `make examples-karda`.

## Tabular dialect (retired)

`TABLE` / `ROW` / `SCHEMA` → `KARD-E1008`. CardaSQL is future work.
