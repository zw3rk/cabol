# PasCard examples (v2 product surface)

> **Scope — recognizer, not a Pascal (LD-P1).** PasCard is a *closed-world
> recognizer* for a small Pascal-shaped Cardano contract surface, not a
> Pascal implementation. Only the exact v2 constructs shown in this
> directory are recognized; anything else — including mainstream Pascal
> features (bitwise integer operators, pointers, files, objects, general
> recursion) — is deliberately refused with a located diagnostic. There is
> no intent to grow toward general Pascal.

Minimal **v2 Pascal** fixtures for the PasCard frontend (`cabol.pascard` /
`src/pascard/`). These are the only files compiled by `make examples-pascard`.

## Status

| Piece | State |
|-------|--------|
| Menhir v2 Pascal surface | **Live** — implicit default on `pascard compile|check|parse` |
| FC01 claim / FC03 threshold / FC05 recovery vault | **Live** — canonical examples below |
| v1 line DSL, Wirth teaching, residual line-DSL | **Retired** — archived under `legacy/` (non-build) |

## v2 surface sketch

```pascal
program CanonicalClaimV2;
params Context
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.
```

Product examples must use `params Context`, `require Context.Tx.*` /
`Context.Validity.*` (or bounded-set thresholds / FC05 case arms). There is
**no** `--language-version` flag — v2 is the only CLI path.

### Canonical context bounds

Every source compiled by the shared canonical threshold or paid-walk compiler
uses the same fixed ledger bounds: at most eight signatories and eight outputs
for the lists it reads. This includes authored sources with symbolic keys, not
only the enrolled example files. Program names and filenames do not select a
different bound.

`CountUnique(Context.Tx.Signatories bounded 8 in Authorizers)` asserts the
canonical signatory bound. A positive `bounded 9` still parses, but canonical
compilation rejects it with `PASC-P5-E010` at the bound token. The authorizer
set's declared capacity is separate; a valid `max 4` set remains supported.

A canonical payment check reads the complete output list before it can
succeed. Eight valid outputs can succeed; nine reject even when the first
output already pays enough. A branch that does not read outputs, such as FC05
Cancel, does not reject merely because nine outputs exist.

These rules describe the shared canonical source compiler. Existing separate
source-free library and teaching helpers keep their own documented behavior.

## Product examples

| File | Shape |
|------|--------|
| `canonical_claim_v2.pascard` | FC01 vesting claim (signer + validity + paid-to) |
| `canonical_threshold_v2.pascard` | FC03 multisig threshold (`CountUnique` bounded set) |
| `canonical_recovery_vault.pascard` | FC05 Claim/Cancel case on `Context.Redeemer` |

## CLI

```bash
make pascard
dune exec -- pascard compile examples/pascard/canonical_claim_v2.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/canonical_threshold_v2.pascard
```

### Compile all product examples

```bash
make examples-pascard
make test-pascard-examples   # alias gate
```

## Legacy archive

Historical v1 line DSL, Wirth/teaching Pascal, and residual `require-tx-*`
samples live under [`legacy/`](legacy/README.md). They are **not** compiled
by the Makefile or the public CLI.

## Library path

```bash
make test-pascard
```

```ocaml
open Cabol_pascard

let out =
  Pascard.compile_file "examples/pascard/canonical_claim_v2.pascard"
in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text
| None ->
    List.iter print_endline
      (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)
```

## Related docs

- `examples/pascard/legacy/README.md` — retired surfaces
- `lode/language-family/SURFACE-RETIREMENT-POLICY.md`
- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
