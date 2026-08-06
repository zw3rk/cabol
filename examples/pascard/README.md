# PasCard examples

Minimal surface fixtures for the **PasCard** frontend
(`cabol.pascard` / `src/pascard/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + lower + `compile_from_cps` | **Live** — `make test-pascard` |
| Line-oriented surface (`.pascard`) | **Live** — `Parse.of_string` / `of_file` |
| Dedicated `pascard` CLI executable | **Not yet** — library + OUnit only |
| ScriptContext field access / real C01 | **Later** — see `lode/language-family/m3/PASCARD-C01-ROADMAP.md` |

Golden surface samples used by tests live under
`test/pascard/fixtures/` (`accept.pascard`, `reject.pascard`,
`require_eq_ok.pascard`). Copy or symlink them here when authoring
new examples.

## Surface sketch (v1)

```
# comment
program AcceptFixture
params ctx
accept
```

Body keywords (exactly one body line in v1): `accept`, `reject …`,
`require-true`, `require-false`, `if-true-accept`,
`require-eq <int> <int>`, `require-lt <int> <int>`,
`lovelace-leq <need> <have>`. Case-insensitive; `#` starts a comment.

## Compile (when CLI lands)

Once a public `pascard` executable is wired (expected shapes):

```bash
# Preferred: Makefile target (add when CLI exists)
make pascard FILE=examples/pascard/accept.pascard

# Or dune exec (illustrative public_name / path — adjust to dune)
dune exec pascard -- compile examples/pascard/accept.pascard -o accept.uplc
dune exec src/pascard/pascard_main.exe -- compile accept.pascard --stdout
```

Expected artifacts (aligned with CABOL): textual UPLC and, when enabled,
a sourcemap (e.g. `accept.uplc` + `accept.uplc.map`).

### Suggested CLI flags (not implemented)

| Flag | Intent |
|------|--------|
| `compile <file.pascard>` | Parse → lower → `compile_from_cps` |
| `-o PATH` / `--stdout` | Output destination |
| `--purpose spending` | Stamp `Backend_input.purpose` (default Spending) |
| `-O N` | Optimization level (backend config) |

## Compile today (no CLI)

Use the library and test harness:

```bash
# Full Gate 3 + C01 suite (includes fixtures under test/pascard/fixtures/)
make test-pascard

# Or:
dune build @test/pascard/runtest --force
```

Programmatic path (OCaml):

```ocaml
open Cabol_pascard

(* Source string → UPLC via Parse + Lower + compile_from_cps *)
let out = Pascard.compile_source "program Demo\nparams ctx\naccept\n" in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text
| None -> List.iter print_endline
    (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)

(* Or: Parse.of_file "test/pascard/fixtures/accept.pascard"
   then Pascard.compile_program *)
```

## Related docs

- `lode/language-family/m3/PASCARD-C01-ROADMAP.md` — C01 steps + post-surface needs
- `lode/language-family/m3/PASCARD-HAND-AST.md` — host IR / lowering
- `lode/language-family/m3/CONTINUE.md` — M3 handoff
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md` — backend contract
