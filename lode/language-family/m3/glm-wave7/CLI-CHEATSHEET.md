# PasCard CLI cheatsheet

Copy-paste commands for the **line-oriented** surface (`*.pascard`) → parse /
compile. Run from the **repo root**. Prefer the Nix-dev shell (`direnv` /
`nix develop`) so `dune` and OCaml match the flake.

**Binary:** `src/pascard/pascard_main.exe` (package name `pascard` via dune).

---

## Build

```bash
make pascard
# equivalent:
dune build src/pascard/pascard_main.exe
```

Optional convenience (same binary via dune install path):

```bash
dune exec -- pascard version
```

---

## Version / help

```bash
dune exec -- pascard version
dune exec -- pascard help
# or after make pascard:
_build/default/src/pascard/pascard_main.exe version
_build/default/src/pascard/pascard_main.exe help
```

---

## Parse (surface → host IR summary)

Prints `name`, `params`, `purpose`, and a body kind (`accept` / `reject` /
`seq` / `require` / …). Exit `0` on success, `1` + message on parse error.

```bash
# Examples
dune exec -- pascard parse examples/pascard/always_accept.pascard
dune exec -- pascard parse examples/pascard/require_chain.pascard
dune exec -- pascard parse examples/pascard/reject.pascard

# Test fixtures
dune exec -- pascard parse test/pascard/fixtures/accept.pascard
dune exec -- pascard parse test/pascard/fixtures/reject.pascard
dune exec -- pascard parse test/pascard/fixtures/reject_bare.pascard
dune exec -- pascard parse test/pascard/fixtures/purpose_minting.pascard
dune exec -- pascard parse test/pascard/fixtures/purpose_minting_params_first.pascard
dune exec -- pascard parse test/pascard/fixtures/lovelace_leq_ok.pascard
dune exec -- pascard parse test/pascard/fixtures/require_false.pascard
dune exec -- pascard parse test/pascard/fixtures/multi_require.pascard
dune exec -- pascard parse test/pascard/fixtures/require_chain.pascard
dune exec -- pascard parse test/pascard/fixtures/require_eq_ok.pascard
```

---

## Compile (surface → UPLC text)

UPLC goes to **stdout** unless `-o OUT.uplc` is given. Non-error diagnostics
go to **stderr**. Exit `0` when artifacts are produced without Error-severity
diagnostics.

```bash
# stdout
dune exec -- pascard compile examples/pascard/always_accept.pascard
dune exec -- pascard compile test/pascard/fixtures/accept.pascard

# write file
dune exec -- pascard compile examples/pascard/always_accept.pascard -o /tmp/accept.uplc
dune exec -- pascard compile test/pascard/fixtures/multi_require.pascard -o /tmp/multi.uplc
dune exec -- pascard compile test/pascard/fixtures/lovelace_leq_ok.pascard -o /tmp/lov.uplc
dune exec -- pascard compile test/pascard/fixtures/require_false.pascard -o /tmp/rf.uplc
dune exec -- pascard compile test/pascard/fixtures/reject_bare.pascard -o /tmp/rb.uplc
dune exec -- pascard compile test/pascard/fixtures/purpose_minting_params_first.pascard -o /tmp/mint.uplc
```

Direct binary (avoids nested `dune exec` lock under test runners):

```bash
make pascard
EXE=_build/default/src/pascard/pascard_main.exe
$EXE compile test/pascard/fixtures/accept.pascard -o /tmp/a.uplc
$EXE parse test/pascard/fixtures/multi_require.pascard
```

---

## Library / tests (no CLI)

```bash
make test-pascard
# equivalent:
dune build @test/pascard/runtest --force
```

```ocaml
open Cabol_pascard

let out = Pascard.compile_source "program Demo\nparams ctx\naccept\n"
(* or *)
let prog = Result.get_ok (Pascard.Parse.of_file "test/pascard/fixtures/accept.pascard")
let out = Pascard.compile_program prog
```

---

## Surface sketch (what parse accepts today)

```
# comment to EOL
program Name
purpose spending|minting|rewarding|certifying|voting|proposing   # optional
params ctx                                                       # optional; default ctx
require-eq 1 1
require-lt 0 1
lovelace-leq 5 10
require-value-leq 5 10   # simple lovelace-only form
require-true
require-false
if-true-accept
accept
reject optional free text
```

Headers (`params` / `purpose`) may appear in any order after `program`, each
at most once. Body lines right-fold into `Seq`. Keywords are case-insensitive.

---

## Related

- `examples/pascard/README.md` — human-facing examples
- `lode/language-family/m3/glm-wave7/SURFACE-GRAMMAR.md` — current vs target grammar
- `lode/language-family/m3/PASCARD-C01-ROADMAP.md` — C01 product track
- `Makefile` targets: `pascard`, `test-pascard`
