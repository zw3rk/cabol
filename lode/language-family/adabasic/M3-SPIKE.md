# AdaBasic M3 — Teaching Vertical Spike Note

> **Dispatch status:** Historical record only; not dispatchable. The branch
> below records the completed spike and must not be reused for new work.

**Status:** prototype / teaching vertical. **Not product.** Branch `family/adabasic-dev`.
**Tests:** `make test-adabasic` → 15 green (8 A1–A3 + 7 M3).

## What this spike proves

AdaBasic can build a *control-flow-shaped* validator (IF / SELECT CASE) on top of
the host-fold lowering path and compile it end-to-end to UPLC via the shared
`Cps_builder` → `Compile.compile_from_cps` pipeline under `No_fields`. No kernel
or backend changes were needed — M3 is entirely frontend (`src/adabasic/`).

## What works (M3, on top of A1–A3)

- **`If_then`** — Ada/AdaBasic-style IF with an explicit labelled record
  `{cond; then_s; else_s}`. Host-folds the condition; the committed branch
  lowers to Accept/Reject exactly like a `Require`. Fixture: `if_then_gate`.
- **`Evaluate`** — COBOL EVALUATE / Ada CASE (SELECT CASE): scrutinise one
  `expr`, dispatch on the first `WHEN` arm whose **literal** pattern equals the
  folded scrutinee, else `WHEN OTHER`. Matching is via the new `lit_equal`
  helper (value equality on Int/Bool/Enum literals; mixed types never match — no
  coercion). No PasCard equivalent exists.
- **C01-shaped fixture** — `c01_evaluate_status_gate`: `DIM n; DIM s AS Status;
  EVALUATE s WHEN Ok => IF n>0 THEN ACCEPT ELSE REJECT ... WHEN Pending => ...
  WHEN OTHER => ...`. Compiles end-to-end (`compile_program` → `artifacts = Some _`).
- **No-implicit-coercion** — `Basic_types.check_init` now emits `ABAS-COERCE: …`
  naming **both** the declared (TYPE/DIM) side and the provided literal side. A
  BOOL Dim fed an INT literal fails at `to_cps`; `compile_program` yields
  `artifacts = None` with a single `ADABASIC-E001` Error diagnostic.
- **explain** — extended for the new constructs: `IF true` / `IF false` and
  `EVALUATE → WHEN matched` / `EVALUATE → WHEN OTHER`, alongside the existing
  `REQUIRE ok/failed` lines.

## What is deliberately NOT here (not product)

- **Host-fold only.** Every condition/scrutinee must fold to a literal at host
  time. Non-foldable conditions raise an explicit error (`"… did not fold to
  literal"`). There is **no residual lowering** — no CPS `if_`, no `let_`, no
  prim op emission. Runtime/on-chain branching is out of scope for this spike.
- **No parser / no surface syntax.** Programs are built with the OCaml IR API
  (`Basic_ir.*` fixtures). There is no `IF`/`EVALUATE` text grammar yet.
- **No field access / no datum-redeemer destructuring.** Everything runs under
  `Backend_input.No_fields`; a `TSelect` would trip `BE-E010`.
- **No real script context binding.** Params are `["ctx"]` but the body never
  reads on-chain data — values come from `Dim` inits in the fixture.
- **Enum dispatch is structural.** `Evaluate` compares tag strings; there is no
  exhaustiveness check and no ord/position encoding.

## Distinctness from PasCard (anti-clone check)

| Concern        | PasCard                          | AdaBasic M3                            |
|----------------|----------------------------------|----------------------------------------|
| Branch stmt    | `If of expr * stmt * stmt` (tuple) | `If_then of {cond; then_s; else_s}` (record) |
| Multi-arm      | none                             | `Evaluate` (SELECT CASE / EVALUATE)    |
| Lowering       | residual CPS (`if_`/`let_`/prim) | host-fold only → Accept/Reject         |
| Coercion msg   | n/a                              | `ABAS-COERCE: …` (names both sides)    |

## Files touched (owned paths only)

- `src/adabasic/basic_ir.ml` — `If_then`, `Evaluate`, `lit_equal`, fold/explain
  cases, fixtures (`if_then_gate`, `c01_evaluate_status_gate`,
  `coerce_fail_int_into_bool`).
- `src/adabasic/basic_types.ml` — `surface_to_string`/`host_kind_to_string`,
  `ABAS-COERCE` messages in `check_init`.
- `test/adabasic/test_adabasic.ml` — 7 M3 tests.
- `lode/language-family/adabasic/M3-SPIKE.md` — this note.

## Suggested next step (if continued)

A real residual path: lower a non-foldable `Evaluate` scrutinee to nested
`Cps_builder.if_` (enum tag equality via `PEq` prim + identity continuation,
mirroring PasCard's `lower_residual_eq`). That would move AdaBasic from
"host-folded teaching fixture" toward a runtime-capable prototype — but it is
explicitly **out of scope for M3** and would need its own milestone.
