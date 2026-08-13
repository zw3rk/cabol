# WORK ORDER: S-Z arbitrary-precision CPS integer literal

Date: 2026-08-13

Base: `1c557560e462cc3ae864a8ccde5e15546fe5a77e`

Branch: `substrate/cps-arbitrary-integer-20260813`

Worktree: `/Users/angerman/Projects/zw3rk/cabol-cps-arbitrary-integer-20260813`

## Objective

Add one controller-owned, additive arbitrary-precision CPS integer literal.
Retain `VInt of int` and its exact existing output. Add `VInteger of Z.t`,
`Cps_builder.integer`, exact CPS printing, and exact textual UPLC lowering.
This is substrate only. It does not complete CardaLog P0 and does not promote a
sample-parity cell.

## Frozen architecture

- Keep `VInt of int` unchanged for compatibility.
- Add `VInteger of Z.t`; do not encode a large value as arithmetic chunks.
- Add `Cps_builder.integer : span -> Z.t -> Cps_ast.term`.
- Lower `VInteger z` directly to `Constant (Integer z)`.
- Print it with `Z.to_string`.
- Never use `Z.to_int`, `int_of_string`, a shell, or an external process on
  this path.
- Optimizers may preserve `VInteger` unchanged. Do not add broad mixed-literal
  constant folding unless a test proves it is required for exact carriage.
- Preserve the controller's ignored `dune-project` only as a byte-identical
  local test fixture. Do not force-add or edit it.

## Frozen ACL

Product and test writes are limited to:

- `src/cps/cps_ast.ml`
- `src/cps/cps_ast.mli`
- `src/cps/cps_pp.ml`
- `src/cps/dune`
- `src/backend/cps_builder.ml`
- `src/backend/cps_builder.mli`
- `src/uplc/codegen_textual.ml`
- `test/backend/test_backend.ml`
- this work order
- `.manager-sz/` raw manager evidence (uncommitted)

Compilation can prove that another controller-owned exhaustive consumer needs
one minimal case. If so, stop and report the exact path before expanding the
ACL. Never write `src/{pascard,adabasic,cardalog,karda}`, their tests or
examples, Blaster paths, generated status, or sample-parity registries.

## TDD and acceptance

Write the focused red tests before the implementation. They must prove:

1. `Z.of_string "922337203685477580812345678901234567890"` reaches textual
   UPLC with the identical decimal digits.
2. `Z.of_string "-922337203685477580912345678901234567890"` reaches textual
   UPLC with the identical decimal digits.
3. `Cps_pp.pp_value` prints both values exactly.
4. `Cps_builder.integer` constructs `TValue (VInteger z)` without narrowing.
5. the normal CPS optimizer/fixpoint preserves an arbitrary-precision literal
   exactly.
6. an existing `VInt` fixture has a frozen exact pre-change UPLC byte string
   and stays byte-identical after this change.
7. two compilations of the large literal are deterministic.

Tests must use numeric values outside both `max_int` and `min_int`; do not
derive expected output from the implementation under test. Inspect all
`Cps_ast.value` matches in the repository. Selective `VInt` optimizer patterns
need not accept `VInteger`, but all exhaustive consumers must.

## Bounded commands

Use the copied ignored environment fixture. Run commands with live output and
hard limits. Start with:

```sh
timeout 300 dune build test/backend/test_backend.exe
timeout 300 dune exec test/backend/test_backend.exe
timeout 600 make test-backend
timeout 900 dune build @install
```

Then run the smallest relevant controller and language regressions. The manager
will independently run the full required matrix after implementation. Do not
run unbounded Lean/Lake, PluC, or external tooling.

## Quality and claim boundary

- No test weakening, `Obj.magic`, unsafe escape, hand-rolled bigint, or hidden
  narrowing.
- Keep the diff small, formatted, and documented.
- Do not commit. The manager will review, test, and commit only an accepted
  candidate.
- No push, no deployment, and no attribution trailers.
- A green result establishes only the S-Z CPS transport prerequisite. Fresh
  Sol xhigh review is still required before integration or CardaLog C-P0a.
