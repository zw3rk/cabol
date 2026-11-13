# PasCard examples (locked product surface)

> **Scope — recognizer, not a Pascal (LD-P1).** PasCard is a *closed-world
> recognizer* for a small Pascal-shaped Cardano contract surface, not a
> Pascal implementation. Only the exact locked constructs shown in this
> directory are recognized; anything else — including mainstream Pascal
> features (bitwise integer operators, pointers, files, objects, general
> recursion) — is deliberately refused with a located diagnostic. There is
> no intent to grow toward general Pascal.

Minimal **locked-surface** fixtures for the PasCard frontend
(`src/pascard/`). These are the only files compiled by `make examples-pascard`.

## Status

| Piece | State |
|-------|--------|
| Locked `ep_*` surface (`uses PlutusV3`, `plutus v3`, `params ctx`, checked `as` casts) | **Live** — the only compiling route on `pascard compile\|check\|parse` |
| Canonical v2, Menhir script-record/narrowing, nongoal | **Retired** — `compile`/`check` refuse with located 1:1 `PASC-SURFACE-RETIRED`, which names the locked form; no artifact |
| Legacy line DSL | **Retired** — refuses with `PASC-CLI-LEGACY-RETIRE`; archived under `legacy/` (non-build) |
| Family ports (FC00/FC01/FC03/FC05-cancel/FC07) + shared examples | **Live** — locked ports below |

## Locked surface sketch

```pascal
program SharedSigner;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash =
    PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3');

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(SignedBy(ctx.TxInfo, ben));
  accept
end.
```

Product examples use `uses PlutusV3`, `plutus v3`,
`params ctx: PlutusV3.ScriptContext`, one `const`/`type`/`var` section
set, and checked `as` casts. Key hashes are declared 28-byte values via
the `PaymentKeyHash('hex')` constructor (FAM-2); bare labels and plain
strings are refused in key slots. Datum records admit `PaymentKeyHash`
and `PosixTime` fields. The only policy calls are `SignedBy` and
`StartsAtOrAfter` (closed bound). There is **no** `--language-version`
flag — locked is the only CLI path.

## Product examples

| File | Shape |
|------|--------|
| `shared_signer.pascard` | Single-key gate (`SignedBy` const) |
| `shared_signer_count.pascard` | Fixed 2-of-3 as pairwise `SignedBy` and/or |
| `shared_valid_from.pascard` | Validity lower bound (`StartsAtOrAfter`) |
| `canonical_threshold_v2.pascard` | FC03 multisig threshold (same pairwise shape) |
| `../family/contracts/*/pascard/` | Family ports: FC00 accept-all, FC01 vesting (claim/port/refund), FC03 threshold, FC05 cancel, FC07 gift |

`canonical_claim_v2.pascard`, `canonical_recovery_vault.pascard` and
`shared_paid_to.pascard` (value checks: no value traversal on the locked
surface) and the FC02/FC04/FC05-vault+claim/FC06 ports (message, mint,
dispatch, hash checks: not on the locked surface) retire with
`PASC-SURFACE-RETIRED` until their recorded lane decisions land.

## CLI

```bash
make pascard
dune exec -- pascard compile examples/pascard/shared_signer.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/shared_signer.pascard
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
  Pascard.compile_file "examples/pascard/shared_signer.pascard"
in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text
| None ->
    List.iter print_endline
      (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)
```

## Related docs

- `examples/pascard/legacy/README.md` — retired surfaces (non-build archive)
- `lode/language-family/SURFACE-RETIREMENT-POLICY.md`
- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
