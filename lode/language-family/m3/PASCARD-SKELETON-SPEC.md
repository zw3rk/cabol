# PasCard skeleton — Wave 4 minimal package spec

**Status:** Spec (not yet implemented). Unblocks Gate 3 of
`TMUX-CONTROLLER-LAYOUT.md`.  
**Authority:** `PROGRAMME-PLAN.md` §M3; this doc + `FE-HOWTO-compile_from_cps.md`.  
**Scope:** the smallest package that proves a *second frontend* can drive
`Compile.compile_from_cps` end-to-end and get `artifacts = Some _`. **No
parser, no real lowering** in this wave — only the rails and a smoke.

**Last updated:** 2026-08-06

---

## 0. What "done" means for Wave 4

1. A buildable library `cabol.pascard` that depends only on `cabol.backend`
   (+ `cabol.cps` transitively).
2. One OCaml entry point that assembles a `Backend_input.t` with
   `field_strategy = No_fields` from a `Cps_builder` fixture and calls
   `Compile.compile_from_cps`.
3. A dune-runnable smoke test asserting `artifacts = Some _`
   (BE-006 happy path) and that `uplc_text` is non-empty.
4. A documented write ACL so a future zcode TUI **pane B** can extend the
   package without touching substrate.

This is the **Gate 3** deliverable in `TMUX-CONTROLLER-LAYOUT.md`
("PasCard vertical smoke"). It is deliberately fixture-driven: real
`.pascard` parsing lands in a later wave.

---

## 1. Package definition

### 1.1 `dune-project`

No new opam package is required for the skeleton. `cabol.pascard` is a
public library name under the existing `cabol` opam package, exactly as
`cabol.kernel` and `cabol.blaster` already work (public_name format is
`<opam_pkg>.<lib>`, split on the first dot).

> **Optional (defer):** for stronger installation isolation, a separate
> `(package (name cabol.pascard) ...)` stanza can be added later. Not
> needed for Wave 4 and adds opam-file churn. Decide at packaging time.

### 1.2 New file `src/pascard/dune`

```lisp
(library
 (name cabol_pascard)
 (public_name cabol.pascard)
 (modules pascard lowering)
 (libraries cabol.backend cabol.cps))
```

`src/dune` uses `(include_subdirs no)`, so `src/pascard/dune` is
self-contained and does not disturb the existing flat `src/` libraries.
This is the same pattern as `src/kernel/dune`, `src/backend/dune`, etc.

`cabol.backend` already transitively exposes `cabol.cps` and
`cabol.common`, but listing `cabol.cps` explicitly keeps the
`Cps_ast` dependency visible at the package edge.

---

## 2. File tree (Wave 4)

```text
src/pascard/
├── dune           ← library stanza (§1.2)
├── pascard.ml     ← public facade: compile_source / compile_cps (§3)
└── lowering.ml    ← CPS builder glue; today: c00_accept fixture (§4)

test/pascard/
└── dune           ← runnable smoke (§5)
    smoke.ml
```

No `.mli` files in Wave 4 — the surface is tiny and unstable. Add
interfaces when the real parser lands and the API freezes.

---

## 3. `pascard.ml` — facade

The single public entry point. Today it has no source to parse, so it
delegates to `Lowering.halt_fixture` and packages the result. The
function name and signature are chosen to survive the arrival of a real
parser: `.pascard` source will later plug into `source_files` and a real
CPS body.

**Target shape (spec — not committed as code this wave):**

```ocaml
(* src/pascard/pascard.ml *)
module B = Cabol_backend

type compile_result = {
  artifacts   : B.Backend_artifacts.t option;
  diagnostics : B.Diagnostic.t list;
}

(* Wave 4: fixture-driven. Later: parse src, lower real CPS. *)
let compile_source
    ?(config = B.Backend_config.default ())
    ?source  (* future: .pascard text *)
    () : compile_result =
  let open Cabol_backend in
  let program = Lowering.halt_fixture () in
  let input : Backend_input.t = {
    program;
    source_files    = [];            (* empty until a parser exists *)
    field_strategy  = No_fields;     (* non-negotiable: ADR-039 *)
    language_id     = "pascard";
    language_version= "0.1";
    purpose         = Some "spending";
    source_map_locs = None;          (* CPS-span-only map for now *)
  } in
  let { Compile.artifacts; diagnostics } =
    Compile.compile_from_cps config input
  in
  { artifacts; diagnostics }
```

Notes:
- `Backend_config.default : unit -> t` (takes unit — call with `()`).
- `language_id = "pascard"` surfaces in backend diagnostics (BE-E010
  etc.) so errors are attributable to this frontend.
- `source_files = []` is legal; diagnostics/maps degrade gracefully.

---

## 4. `lowering.ml` — CPS builder glue

Wave 4 uses the `Cps_builder` fixture `c00_accept` (THalt unit,
`No_fields`-safe). This is the smallest program that exercises the whole
backend pipeline without any surface syntax. It is explicitly a
*fixture*, not "the lowering" — when parsing arrives this module gains a
real `lower : ast -> Cps_ast.program`.

**Target shape (spec):**

```ocaml
(* src/pascard/lowering.ml *)
module B = Cabol_backend

(* Fixture: always-accept validator. TSelect-free, safe under No_fields.
   Equivalent to B.c00_reject ~message:... for the negative smoke. *)
let halt_fixture () : Cabol_cps.Cps_ast.program =
  B.Cps_builder.c00_accept ()
```

`Cps_builder.c00_accept ()` already supplies name `"C00-ACCEPT"`,
param `["ctx"]`, and a `THalt unit` body — exactly the shape
`FE-HOWTO` §2 recommends for backend smoke fixtures.

**Why not hand-build a `B.halt`?** `c00_accept` is the blessed fixture
(see `FE-HOWTO` §2 "Fixtures for backend tests"). Using it keeps the
skeleton aligned with the documented contract and survives any future
fixture refactors.

---

## 5. Smoke test

A dune `runtest` executable that asserts the BE-006 happy path. It must
be runnable via `dune runtest` with no external process (no `pluc`).

**`test/pascard/dune`:**

```lisp
(test
 (name smoke)
 (libraries cabol.pascard))
```

**`test/pascard/smoke.ml` (target shape):**

```ocaml
let () =
  let { Pascard.artifacts; diagnostics } = Pascard.compile_source () in
  (* BE-006: Some _ ⟺ no Error diagnostics. *)
  match artifacts with
  | None ->
    Printf.eprintf "FAIL: pascard smoke expected artifacts, got None\n";
    List.iter (fun d -> Printf.eprintf "  %s\n" (Cabol_backend.Diagnostic.to_string d (* or existing show *))) diagnostics;
    exit 1
  | Some a ->
    assert (String.length a.Cabol_backend.Backend_artifacts.uplc_text > 0);
    print_endline "OK: pascard skeleton -> compile_from_cps -> artifacts = Some _"
```

(The exact `Diagnostic` pretty-printer name is whatever
`cabol.backend` exposes; pin it to the real function when implementing —
do not invent one.)

**Acceptance (Gate 3):**

```bash
dune build  @pascard       # or: dune build src/pascard
dune runtest               # smoke.ml prints OK, exit 0
```

A companion negative smoke (`c00_reject`-driven, asserting `artifacts =
Some _` still — reject is a *validator* decision, not a compile failure)
may be added, but is **not** required for Gate 3. Rejecting at the UPLC
level still compiles successfully; `artifacts = None` only happens on a
*compile* error.

---

## 6. Write ACL — for zcode TUI pane B

This is the contract pane B (PasCard product track) works under once the
5-pane layout goes live. Mirrors `TMUX-CONTROLLER-LAYOUT.md` §"Per-pane
write ACL".

| Resource | Pane B may write | Others |
|----------|------------------|--------|
| `src/pascard/**` | ✅ all (dune, pascard.ml, lowering.ml, future parser) | controller after review only |
| `test/pascard/**` | ✅ all (smoke, unit, golden) | controller after review only |
| `lode/language-family/m3/pascard/**` or `.../pascard-notes/*` | ✅ own notes | — |
| `src/backend/**`, `src/kernel/**` | ❌ never | backend/kernel owners (Grok) |
| `src/cps/**`, `src/uplc/**`, `src/common/**` | ❌ never | substrate owners |
| goldens repo-wide, `Blaster`, `Midnight` | ❌ never | — |
| `dune-project`, root `dune` | ⚠️ via controller only | controller |

**If pane B needs a backend/kernel change:** file a slice request (see
`m2/GLM-QUEUE.md`) — do not edit substrate directly. The
`field_strategy = No_fields` / `Cps_builder` boundary is exactly the
seam designed to make this unnecessary for normal FE work.

**Dependency rule:** `cabol.pascard` may depend on `cabol.backend`,
`cabol.cps`, `cabol.common`. It must **not** depend on `cabol.parser`
(CABOL's own surface) — PasCard is a peer frontend, not a layer on top
of CABOL parsing.

---

## 7. Out of scope (later waves)

- Real `.pascard` lexer/parser (`unit ... interface ... implementation`).
- Real AST→CPS lowering (records, variants, `accept`/`reject`).
- Source-map loc tables (start with `source_map_locs = None`;
  `FE-HOWTO` §1 shows how to add them without changing the call shape).
- Typed script purpose (Gate 2: kernel wire-up; today `purpose` is free-form).
- A `pascard` CLI executable (the facade is library-only for now; a
  `pascard compile foo.pascard` binary is a later wave).
- Separate opam package `cabol.pascard` (defer; §1.1).

---

## 8. Open questions (non-blocking for Gate 3)

1. **CLI vs library-only:** is a `pascard` binary wanted in Wave 4, or
   is the dune test sufficient? Spec assumes test-only (smallest).
2. **Negative smoke:** include `c00_reject` variant now or next wave?
   Recommend next wave to keep Gate 3 minimal.
3. **`Diagnostic` printer:** confirm the exact backend-exposed
   pretty-printer at implementation time; spec intentionally leaves it.

---

## 9. Related

- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md` — operational
  companion; the API this skeleton drives.
- `lode/language-family/m1/M1-BRIEF.md` / `BACKEND-CONTRACT.md` — effect
  boundary, BE-006, BE-E010 invariants relied on here.
- `lode/language-family/m3/TMUX-CONTROLLER-LAYOUT.md` — Gate 3 this
  unblocks; pane-B ACL source (§6).
- `lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md` — the
  eventual language design this skeleton is the first stake of.
