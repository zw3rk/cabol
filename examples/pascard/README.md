# PasCard examples

Minimal surface fixtures for the **PasCard** frontend
(`cabol.pascard` / `src/pascard/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + lower + `compile_from_cps` | **Live** — `make test-pascard` |
| Line-oriented surface (`.pascard`) | **Live** — multi-line `Seq`, optional `purpose` / `redeemer`, `let` |
| Dedicated `pascard` CLI | **Live** — `make pascard` / `dune exec -- pascard …` / `make install` |
| `spending_view` on program | **Metadata only** — `with_default_spending_view`; not in CPS yet |
| `redeemer` host tag | **Metadata only** — `redeemer unit\|true\|false\|<int>\|opaque`; not Plutus Data |
| ScriptContext field access / real C01 | **Later** — see `lode/language-family/m3/PASCARD-C01-ROADMAP.md` |

Golden surface samples used by tests live under
`test/pascard/fixtures/`. This directory holds human-facing examples.

## Surface sketch

```
# comment
program AlwaysAccept
purpose spending
params ctx
require-eq 1 1
require-lt 0 1
accept
```

Headers (optional, any order after `program`): `params <id>…` (default
`ctx`), `purpose spending|minting|…` (default none → Spending at compile),
`redeemer unit|true|false|<int>|opaque` (host tag metadata; default none).

Body lines (one or more): `let <id> = <int>` wraps the rest as `Ast.Let`;
other lines right-fold into `Seq`: `accept`, `reject …`,
`require-true`, `require-false`, `if-true-accept`,
`require-eq <int> <int>`, `require-lt <int> <int>`,
`lovelace-leq <need> <have>`,
`require-value-leq <need_lovelace> <have_lovelace>` (simple form, empty assets).
Case-insensitive; `#` starts a comment.

## CLI

```bash
make pascard
# public_name pascard — also installed by `make install` (dune install)

dune exec -- pascard compile examples/pascard/always_accept.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/require_chain.pascard
```

### Compile all examples

```bash
make examples-pascard
# equivalent gate alias:
make test-pascard-examples
```

This builds the `pascard` CLI, then for each `examples/pascard/*.pascard`
runs `pascard compile … -o /tmp/pascard_ex_<name>.uplc` and prints `OK`.

## M3 vertical showcases

Two examples exercise the **M3 product vertical** end-to-end
(`No_fields`, no ScriptContext field access):

- **`vesting_refund.pascard`** — C01-shaped vesting/refund showcase:
  `redeemer unit` host metadata is injected as `Let redeemer_tag = 0`,
  so `require-eq redeemer_tag 0` residual-lowers to a CPS `PEq`
  (`equalsInteger` in the generated UPLC). The deadline
  (`require-lt 500 1000`) and lovelace sufficiency (`lovelace-leq 5 10`)
  checks are host-folded constants. The generated UPLC contains
  `ifThenElse` around the residual `equalsInteger` redeemer check.
- **`minting_policy_c06.pascard`** — non-Spending purpose showcase
  (C06-shaped minting policy): same require chain, but `purpose minting`
  is stamped on the compile path. The purpose reaches
  `Backend_input.purpose` via `Pascard.program_backend_input`, proving a
  non-Spending fixture compiles green under `No_fields`.

Both are covered by `make test-pascard`
(`test_vesting_refund_*`, `test_minting_policy_c06_*`,
`test_non_spending_purpose_reaches_backend_input`).

Also:

```bash
dune exec -- pascard version
dune exec -- pascard compile examples/pascard/reject.pascard
dune exec -- pascard parse examples/pascard/always_accept.pascard
```

## Library path

```bash
make test-pascard
```

```ocaml
open Cabol_pascard

let out = Pascard.compile_source "program Demo\nparams ctx\naccept\n" in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text
| None ->
    List.iter print_endline
      (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)

(* Optional host spending metadata (not in CPS yet): *)
let prog = Result.get_ok (Pascard.Parse.of_string "program X\naccept\n") in
let prog = Pascard.with_default_spending_view prog in
assert (Option.is_some (Pascard.program_spending_view prog))
```

## Related docs

- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
- `lode/language-family/m3/CONTINUE.md`
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md`
