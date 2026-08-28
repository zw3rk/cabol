# WORK ORDER — PasCard / implement required subrange types

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard`
**Branch:** `family/pascard-dev`
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`
**Test target:** `make test-pascard`
**Base tip:** `f1153f91`

## Goal

Implement the PasCard subrange type required by
`dossier/07-PASCARD-LANGUAGE-PLAN.md` PASC-1. A declaration such as
`type Threshold = 1..16;` must be a nominal integer type whose public decoder
accepts values inside the inclusive range and fails closed outside it. Carry
the declaration and every generated bounds guard through the located public
compile and Source Map v3 routes. This WO starts only after
`WO-OX-PASCARD-MENHIR-CONFLICT.md` has made a clean `make test-pascard`
baseline green; that infrastructure failure is not the feature red.

## Acceptance (must all hold)

1. Start with shipped-route red tests for this exact Wirth path:
   `type Deadline = 1..16;`, a `VestingDatum` record whose `deadline` field has
   type `Deadline`, and `params Context: ScriptContext of VestingDatum`. Compile
   the fixture through `Pascard.compile_file`, `pascard check`, and
   `pascard compile FILE -o ARTIFACT --source-map`, then evaluate the same
   retained library artifact through
   `Cabol_backend.Eval_reference.evaluate_validator_with_data` on real V3
   ScriptContext Data. The v1 implementation must preserve the input path into
   parsing, lowering, diagnostics, and the map without changing the public
   `compile_file` signature. Do not substitute the line-oriented teaching
   route or a synthetic filename.
2. Use the same compiled artifact for lower-bound `1`, upper-bound `16`,
   below-lower `0`, and above-upper `17` datum values. The in-range contexts
   reach the intended policy verdict; both out-of-range values reject before
   policy use. None may crash, wrap, truncate, or use a host-only evaluator.
3. Reject an empty/reversed range and a value of the wrong runtime Data shape
   with stable PasCard codes and exact source locations. Keep arbitrary-
   precision `Z.t` semantics, including at least one bound outside machine-int
   range.
4. Preserve subrange identity in the shipped typed declaration/AST
   representation, schema locks, and Wirth formatting/round-trip output. A
   plain Integer with the same value is not silently the same nominal schema.
5. Lower range checks through the shipped CPS/backend path. Pin useful Source
   Map v3 locations for the declaration/use and the generated bounds guard.
6. Pin the emitted map from the `Pascard.compile_file` outcome and require
   useful locations for the declaration, typed datum field/use, and generated
   bounds guard. Do not accept a synthetic filename or zero/unavailable map.
7. Preserve existing enum, record, variant, bounded-collection, v1/v2, and
   recovery-vault behavior. Do not weaken a golden or existing diagnostic.
8. Keep installed `Host_codec.field_value` and `VInt of int` source-compatible.
   Do not change or remove that constructor to gain large-integer support.
   Decode subranges directly from UPLC Data using `Z.t`, or add a separate
   additive Z-safe seam. Stop for approval before any installed API break.
9. Tests call the named shipped compile/evaluate/source-map entry points. Do
   not reproduce parsing, decoding, or range checking in test code.
10. `timeout 1200 make test-pascard` is green. Commit when green.

## Non-goals

- Pointers, file types, objects, exceptions, or full ISO Pascal
- Unbounded collections or unrestricted recursion
- Default-v2 migration
- Changes to shared kernel/backend/substrate code
- Marking the full PasCard programme complete
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the initial red command, green command/output, commit hash, changed
paths, exact new/used diagnostic codes, and one-line notes for any honest
residual or blocker.
