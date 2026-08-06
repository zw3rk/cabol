# PasCard examples

Minimal surface fixtures for the **PasCard** frontend
(`cabol.pascard` / `src/pascard/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + lower + `compile_from_cps` | **Live** — `make test-pascard` |
| Line-oriented surface (`.pascard`) | **Live** — multi-line `Seq`, optional `purpose` |
| Dedicated `pascard` CLI | **Live** — `make pascard` / `dune exec -- pascard …` |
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
`ctx`), `purpose spending|minting|…` (default none → Spending at compile).

Body lines (one or more, right-folded into `Seq`): `accept`, `reject …`,
`require-true`, `require-false`, `if-true-accept`,
`require-eq <int> <int>`, `require-lt <int> <int>`,
`lovelace-leq <need> <have>`. Case-insensitive; `#` starts a comment.

## CLI

```bash
make pascard

dune exec -- pascard version
dune exec -- pascard parse examples/pascard/always_accept.pascard
dune exec -- pascard compile examples/pascard/always_accept.pascard
dune exec -- pascard compile examples/pascard/require_chain.pascard -o /tmp/rc.uplc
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
```

## Related docs

- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
- `lode/language-family/m3/CONTINUE.md`
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md`
