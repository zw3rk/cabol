# WORK ORDER — PasCard OX-E10 / canonical-v2 nominal subranges

**Lane:** `pascard`
**Isolated worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10`
**Branch:** `family/pascard-ox-e10`
**Controller base:** `5c14beb62ef9`
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`
**Primary gate:** `timeout 1200 nix develop -c make test-pascard`

## Goal

Close OX-E10 and the PasCard part of FL-W6-01/02. Implement the nominal
integer subranges required by `dossier/07-PASCARD-LANGUAGE-PLAN.md` PASC-1.
The public-default v2 route must accept a declaration such as
`type Deadline = 1..16;`, preserve `Deadline` as a distinct declared type,
and reject an out-of-range value while decoding public Plutus `Data` before
the value reaches its policy use.

This is not the retired v1-only feature described by the old work order.
Exercise the current public default through `Pascard.compile_file`, `pascard
check`, and `pascard compile` without a surface-version flag. The current
default recognizes typed script-record programs through the Menhir record
path before lowering them with `Script_record`; that is an enrolled v2 route
and is the smallest compatible seam for a typed datum field. Do not add a
second contract recognizer or teach the small `Canonical_v2` flagship
recognizer an untyped magic `Datum.deadline` range.

## Required source and semantics

Start with a source equivalent to:

```pascal
program BoundedVesting;
plutus v3
purpose spending
type Deadline = 1..16;
type VestingDatum record deadline:Deadline
params Context: ScriptContext of VestingDatum
redeemer _
begin
  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);
  accept
end.
```

The exact datum ABI remains the declared record's ordered `Constr 0 [...]`
layout. `Deadline` is Integer-backed but is not an alias erased at parse or
schema time. Its public decoder must perform both inclusive checks
`lower <= value` and `value <= upper` immediately after the field is decoded
as an integer. A singleton range such as `7..7` is valid. A declaration with
`lower > upper` is invalid.

Compile one artifact, then evaluate that same retained artifact with real
Plutus V3 Spending `ScriptContext` Data. With a validity lower bound that
does not otherwise reject, datum values `1` and `16` must accept; `0` and
`17` must reject. Wrong constructor, arity, or field shape must also reject.
None may crash, wrap, truncate, or depend on a host-only evaluator.

## TDD and acceptance

All items are mandatory.

1. Add focused public-route tests first and record the initial red command
   and failure. Tests must call shipped parse/check/compile/evaluate/map
   entry points; they must not reimplement the parser, decoder, or bounds
   check.
2. Parse signed bounds as `Z.t`, including a range with at least one bound
   outside the machine `int` range. Do not call `Z.to_int` for a subrange
   bound or decoded value.
3. Preserve nominal identity in a shipped typed declaration. Prefer an
   additive constructor on the existing PasCard type declaration plus
   additive lowerer operands/metadata. Existing public record fields,
   constructors, function signatures, and `Host_codec.field_value` including
   `VInt of int` must remain source-compatible. Use a separate Z-safe runtime
   path. Stop and report before any installed API break.
4. Resolve record field types through the complete declaration table.
   Forward references may follow the existing record-type policy, but must
   be deterministic. Reject duplicate type declarations, unknown nominal
   field types, invalid base/use types, and reversed bounds with stable
   PasCard codes and exact filename/half-open spans. Do not report a parser
   error for a typing failure.
5. Carry the declaration, record-field use, and generated lower/upper guard
   through typed lowering. The generated UPLC guard must run at the public
   Data decoder boundary, before `StartsAtOrAfter` uses the value. Both
   bounds are inclusive.
6. Format and reparse the declaration without erasing its name or bounds.
   The semantic/schema fingerprint for a `Deadline` field must differ from
   an otherwise identical plain `Integer` field and must change when either
   bound changes. Do not silently treat a plain Integer as `Deadline`.
7. Emit a real Source Map v3 document from both `Pascard.compile_file` and
   CLI `pascard compile FILE -o ARTIFACT --source-map`. Use the actual input
   path. Pin decoded, in-bounds mappings for the subrange declaration, typed
   record-field use, and generated decoder guard. Synthetic filenames,
   unavailable coordinates, or zero-only maps do not satisfy this item.
8. `pascard check FILE` must perform static parse/type checks without
   compiling. It accepts the valid declaration and rejects malformed or
   reversed declarations with the same machine code and primary span as the
   library check seam. Failing check/compile commands write no artifact or
   map and preserve no partial output.
9. Add adversarial tests: rename the type and record field without changing
   semantics; mutate either bound and observe changed decoder behavior;
   prove comments, filename, and program name do not select semantics.
10. Preserve existing enum, record, variant, scalar PKH, bounded-set,
    recovery-vault, purpose, and OX-E11 behavior. Do not weaken or rewrite an
    existing assertion or golden to make the feature pass. New focused
    expectations are allowed.
11. Run the focused tests, installed findlib client if the public AST changes
    additively, and `timeout 1200 nix develop -c make test-pascard`.
12. Do not commit. Hand the clean reviewed diff back to the controller with
    commands and exact outcomes, changed paths, diagnostic codes, retained
    artifact/map evidence, and any honest residual limitation.

## Implementation constraints

- Keep the compiler source-authoritative. No matching on program names,
  filenames, comments, exact fixture text, or literal values.
- Lower through the existing PasCard typed/script-record and shared backend
  fragment path. No parallel handwritten UPLC generator and no host
  prevalidation substituted for an on-chain guard.
- Fail closed and atomically. No exception text parsing, fallback after an
  owned error, placeholder artifacts, or partial output.
- Preserve the existing source-order and map provenance rules.
- Do not edit outside the lane ACL.
- Do not add attribution trailers.

## Non-goals

- Pointers, file types, objects, exceptions, or full ISO Pascal
- Binary floating point
- Unbounded collections, unrestricted loops, or unrestricted recursion
- General functions/procedures (tracked separately by FL-W6-02)
- Shared kernel/backend changes in this lane
- Claiming that PasCard or PASC-1 is otherwise complete

## Handoff

Return the initial red evidence, final green evidence, diff summary, exact
diagnostic and source-map locations, one retained artifact's four boundary
evaluations, installed-API compatibility result, and any blocker. The
controller reviews and creates the commit after independent GPT-5.6-sol
xhigh review.
