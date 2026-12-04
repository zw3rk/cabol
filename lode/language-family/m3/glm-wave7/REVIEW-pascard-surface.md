# REVIEW — PasCard surface (`parse.ml` + `lower.ml`)

**Reviewer:** adversarial pass against live HEAD (`src/pascard/parse.ml`,
`src/pascard/lower.ml`, thin CLI in `pascard_main.ml`).
**Date:** 2026-08-06
**Wave:** glm-wave7
**Scope:** line-oriented surface → host IR → CPS lower only. Not dossier
Menhir target; not CABOL Class A driver.

**Verdict:** The surface is a deliberate **constant-fixture DSL** that proves
`Parse → Lower → compile_from_cps` end-to-end. That is fine for C01 Gate 3 /
product-track smoke, but several behaviours are **easy to misread as
on-chain checks**. High issues below are "would ship wrong intuition or silent
loss of user intent"; Medium are tooling/correctness gaps that block the next
syntax spike or real validators.

Authority for "what works today": the live modules. `SURFACE-GRAMMAR.md` is
**partially stale** (still describes single body line and no `purpose` line;
HEAD has multi-line `Seq` + `purpose` + `require-value-leq`).

---

## High

### H1. Host-fold-only conditions: surface looks like a check, UPLC is a constant

**Where:** `lower.ml` `fold_expr` / `desugar_require` / `desugar_lovelace_leq`
/ `desugar_value_leq`; surface keywords in `parse.ml` (`require-eq`,
`require-lt`, `lovelace-leq`, `require-value-leq`, `require-true` /
`require-false`).

Every comparison the surface can write is **integer/bool literals only**.
Lower folds them with host algebra / `Cabol_kernel.Value.leq` and emits either
`Accept` (THalt unit) or `Reject` (TError). There is **no residual UPLC
comparison** of runtime values.

```102:121:src/pascard/parse.ml
      | "lovelace-leq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"lovelace-leq" a,
                  parse_int ~ctx:"lovelace-leq" b )
              with
              | Ok need, Ok have ->
                  Ok
                    (Ast.RequireLovelaceLeq
                       {
                         need;
                         have;
                         message = "lovelace-insufficient";
                       })
```

```84:92:src/pascard/lower.ml
let desugar_lovelace_leq ~(need : int) ~(have : int) ~(message : string)
    (success : Ast.stmt) : Ast.stmt =
  ...
  if Value.leq need_v have_v then success else Ast.Reject message
```

**Impact:** A reader (or future FE author) can believe `lovelace-leq 5 10`
constrains the script's spent value. It does not. The compiled script is
always-accept or always-error. For Cardano this is a **semantic footgun**
once examples leave the smoke suite.

**Mitigation (product):** document "fixture / host-fold only" on every
surface keyword; rename later surface forms when real field access lands
(e.g. `require lovelace(own_input) >= …`) so constants and runtime checks
cannot share a keyword.

---

### H2. `purpose` and `spending_view` are metadata only — not enforced in CPS/UPLC

**Where:** `parse.ml` stamps `purpose` on the program; always sets
`spending_view = None`. `lower.ml` **never reads** `purpose` or
`spending_view`. Compile stamps purpose via `make_input` / `effective_purpose`
for backend input only; field strategy remains `No_fields`.

```247:254:src/pascard/parse.ml
                    | Ok body ->
                        Ok
                          {
                            Ast.name;
                            params;
                            body;
                            purpose;
                            spending_view = None;
                          }
```

**Impact:** `purpose minting` in a `.pascard` file changes **compile
metadata**, not script behaviour. Minting/spending/voting programs with the
same body lower to identical CPS. Combined with H1, the surface can claim a
purpose and still emit a pure unit-halt lambda.

**Mitigation:** keep purpose as stamp until ScriptContext wiring; reject or
warn at CLI when body cannot depend on purpose (optional); never document
`purpose` as "this script only runs as minting".

---

### H3. `Seq (Accept, _)` and `Seq (Reject, _)` silently drop the right-hand side

**Where:** `lower.ml` `lower_stmt` on `Seq`:

```177:181:src/pascard/lower.ml
      | Ast.Accept -> lower_stmt env sp Ast.Accept (* ignore b *)
      | Ast.Reject m -> lower_stmt env sp (Ast.Reject m)
      | Ast.If _ | Ast.Seq _ | Ast.Let _ ->
          Error
            "PasCard lower: Seq left must be Require*|Accept|Reject for now"
```

Parse freely right-folds **any** body lines into `Seq`. If a user writes:

```
accept
require-eq 1 2
```

or

```
reject early
accept
```

the trailing lines are **parsed, then discarded at lower** with no warning.
Require-left seq is intentional (desugar-to-If); Accept/Reject-left is
short-circuit without diagnostic.

**Impact:** Silent dead code — violates "compilation errors must be easy to
understand" for a case that is not an error today. Easy to hit once multi-line
bodies are the default.

**Mitigation:** either error on `Seq(Accept|Reject, non-trivial)` or emit a
Warning diagnostic; tests for both shapes.

---

### H4. Parse errors have no source location

**Where:** entire `parse.ml` — errors are plain strings (`"PasCard parse:
…"`), no line/column, no span on AST nodes.

**Impact:** Directly conflicts with project memory #5 (high-quality errors
pointing at the exact location) and dossier "source primary span". Fine for
5-line fixtures; hostile once multi-require programs grow.

**Mitigation:** thread physical line numbers through `logical_lines` →
`parse_body_line` / header errors before Menhir; even a `line N:` prefix is
a large UX win.

---

### H5. Tokenization is space-only; `#` comments punch holes in messages

**Where:**

```10:15:src/pascard/parse.ml
let tokens (s : string) : string list =
  s |> String.split_on_char ' '
  ...
```

```3:6:src/pascard/parse.ml
let strip_comment (line : string) : string =
  match String.index_opt line '#' with
  | None -> line
  | Some i -> String.sub line 0 i
```

- Tabs / other whitespace do **not** split → a tab-separated `require-eq`
  line is one unknown keyword blob or a bad integer token.
- `reject need #tag more` becomes message `"need"`; rest is comment. Free-text
  reject messages cannot contain `#`.

**Impact:** Surprising parse failures and truncated reject strings; harder to
diagnose without locations (H4).

**Mitigation:** split on all ASCII whitespace; document `#` comment rule on
`reject`; later quoted strings for messages.

---

## Medium

### M1. `int` host type for lovelace / amounts (overflow / range)

`parse_int` uses `int_of_string_opt` → OCaml `int`. Lower then does
`Z.of_int need` for `Value` / lovelace. Values above platform `max_int`, or
full Cardano lovelace ranges as decimal strings, **fail parse or truncate
semantics** relative to `Z.t` elsewhere in the kernel.

**Mitigation:** parse amounts as `Z.t` (or string → `Z`) on the surface once
real value checks land; keep `int` only for tiny smoke fixtures if needed.

---

### M2. Multi-asset `RequireValueLeq` is IR-complete, surface is lovelace-only

`Ast.RequireValueLeq` carries `need_assets` / `have_assets`. Surface
`require-value-leq` always sets both asset lists to `[]`
(`parse.ml` ~122–144). Host AST fixtures exercise assets; `.pascard` files
cannot.

**Impact:** False sense that "value-leq" is multi-asset ready on the product
surface. Naming collides with the full IR form.

---

### M3. Residual `Var` / `Let` / general `If` unreachable from surface

`fold_expr` and `desugar_require` reject non-constant `Eq`/`Lt`/`Le` and
`Require` on `Var`. Surface never emits `Let`/`Var`/`If` except
`if-true-accept` (constant true). So Gate 3 "param ctx mentioned" paths are
**host-AST only** — surface programs always ignore `params` after binding
them on the CPS program wrapper (unused `ctx` warnings from the UPLC
backend are normal).

**Impact:** `params ctx` looks like a context parameter; it is an unused
lambda binder for all parsed programs today.

---

### M4. `Seq` left restriction is asymmetric and under-tested from surface

Lower errors on `Seq(If|Seq|Let, _)`. Surface cannot build `If` left except
via a future keyword; multi-line `if-true-accept` + `accept` **will** hit
this error. No fixture currently locks that diagnostic from `.pascard`.

**Mitigation:** add a fixture that expects lower/compile Error for
`if-true-accept` followed by another line (or change desugar rules).

---

### M5. O(n²) statement accumulation in `of_string`

```236:241:src/pascard/parse.ml
                  |> List.fold_left
                       (fun acc r ->
                         match (acc, r) with
                         | Error m, _ | _, Error m -> Error m
                         | Ok xs, Ok s -> Ok (xs @ [ s ]))
```

`xs @ [s]` per line. Irrelevant for smoke size; fix with `List.rev` accumulator
before Menhir anyway.

---

### M6. Duplicate / ordering edge cases for headers

Headers: each of `params` / `purpose` at most once; any order; first
non-header starts body. A body keyword misspelled as a header is just an
unknown body keyword later — good. But:

- `params` with zero args → `["ctx"]` (same as omitted). Fine, but
  undocumented in CLI help.
- Purpose token must be exact inverse of `purpose_of_string` (no CIP-57
  aliases like `spend` / `mint`) — tested; keep that way.
- Program name is not validated (spaces impossible via tokens; empty rejected
  only after trim of a single token).

---

### M7. CLI does not surface lower-fold intent or purpose stamp

`pascard parse` prints body kind `seq` / `require-lovelace-leq` but not
whether lower will host-fold to accept/reject, nor effective purpose after
defaulting. `pascard compile` writes UPLC and backend warnings only.

**Mitigation:** optional `pascard lower FILE` or parse flag showing
folded outcome + `effective_purpose` for teaching the constant-fold model
(H1/H2).

---

### M8. Stale wave7 grammar doc vs live parser

`SURFACE-GRAMMAR.md` §1.2 still claims optional single `params` as second
line only, exactly one body statement, and no purpose line. HEAD
`parse.ml` implements multi-body `chain_body`, header loop for `purpose` /
`params`, and `require-value-leq`. **Risk:** agents following the doc will
re-implement features that already exist or write wrong fixtures.

**Mitigation:** refresh §1.2–1.4 against `parse.ml` (or mark "superseded by
CLI-CHEATSHEET + parse.mli").

---

## Low (noted, not blocking)

- Case-insensitive keywords; identifiers not normalized — consistent with
  sketch.
- `if-true-accept` is a pure If-shape exercise; odd as a user-facing verb.
- Reject message default `"reject"` vs custom free text — fine.
- No sourcemap from surface spans (none exist) into `uplc.map`.

---

## What is solid

- Multi-line `Seq` right-fold + Require\* left desugar is coherent for the
  fixture DSL.
- Purpose header parse reuses `Script_context.purpose_of_string` (no alias
  trap).
- Lovelace/value leq host-fold is consistent with kernel `Value.leq`.
- CLI is small and predictable (`compile` / `parse` / `version`).
- Fixture suite + `make test-pascard` covers accept/reject/purpose/require
  chains and the five additional fixtures (reject bare, purpose minting
  params-first, lovelace-leq ok, require-false, multi-require).

---

## Suggested fix order

1. **H3** — diagnose dead tail after Accept/Reject in `Seq` (cheap, high
   trust).
2. **H4** — line numbers on parse errors.
3. **H1/H2** — documentation + CLI wording so host-fold/metadata are
   unmistakable (no code rename required yet).
4. **M8** — refresh `SURFACE-GRAMMAR.md`.
5. Defer **H5/M1/M2** to the Menhir / real-value surface spike.
