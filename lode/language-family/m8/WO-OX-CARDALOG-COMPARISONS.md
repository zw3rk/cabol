# WORK ORDER — OX-H05: CardaLog Horn operators and typed atomic unification

**Lane:** CardaLog (pane D)

**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-comparisons-r1`
**Branch:** `family/cardalog-comparisons-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`

**Task:** `OX-H05`

**Finding:** `OX-H05` / post-L4 `FL-W6-05` dependency

**Dispatch state:** **FROZEN — do not dispatch before the corrected D123/L4
portfolio gate.**

**Approval gate:** `CL-H05-01` was approved on 2026-09-01. The corrected
D123/L4 portfolio gate still freezes dispatch.

## Objective

Install the Horn-family operator vocabulary as distinct typed operations:

- typed atomic unification: `=`;
- ground atomic disequality: `\=`;
- integer arithmetic comparisons: `=:=`, `=\=`, `<`, `>`, `=<`, `>=`;
- deprecated compatibility alias: `<=`, with its existing exact formatting.

Reject `<>`, `==`, `!=`, `/=`, `=>`, and word aliases. `=` is unification. It
must not be represented or implemented as an arithmetic comparison.

Current-state anchors at dispatch drafting:

- `src/cardalog/syntax.mli:72-84` exposes only `Greater_equal`/`Less_equal`
  and one optional comparison marker on `Syntax.goal`;
- `src/cardalog/checked.mli:70-88` carries the checked comparison and binding
  states but no unification marker;
- `src/cardalog/planner.mli:60-78` carries comparison evidence on a scheduled
  goal but no unification evidence;
- `src/cardalog/reference_types.ml:7-15` and `:42-51` carry comparison checks
  and observations but no unification result.

Recheck these anchors after re-pinning. These are installed or inferred public
surfaces, not private implementation details.

## Approval text

> **CL-H05-01 — Approve.** Expand the installed CardaLog typed Horn
> AST/checked/planner/reference API with typed atomic unification `=`, ground
> atomic disequality `\=`, and canonical integer comparisons `=:=`, `=\=`,
> `<`, `>`, `=<`, `>=`. Preserve existing `<=` acceptance and exact formatting
> as a deprecated compatibility alias. Reject `<>` and other aliases. Existing
> constructors remain, but exhaustive installed-client matches may require
> updates.

## Exact installed representation

Preserve existing comparison constructors and add the missing canonical ones:

```ocaml
type comparison_operator =
  | Greater_equal          (* existing >= *)
  | Less_equal             (* existing <= compatibility alias *)
  | Arithmetic_equal       (* =:= *)
  | Arithmetic_not_equal   (* =\= *)
  | Less_than              (* < *)
  | Greater_than           (* > *)
  | Less_equal_ancestor    (* =< *)

type unification_operator =
  | Unify
  | Not_unifiable

type unification = {
  left : term located;
  operator : unification_operator located;
  right : term located;
}
```

Add these exact fields and evidence shapes to the named interfaces.

`Syntax.goal`:

```ocaml
unification : unification located option;
```

`Checked`:

```ocaml
type unification = {
  source : Syntax.unification;
  span : Syntax.span;
  left : term;
  operator : Syntax.unification_operator;
  right : term;
}

(* in goal *)
unification : unification option;
```

`Planner`:

```ocaml
type unification_evidence = {
  unification_span : Syntax.span;
  left_span : Syntax.span;
  operator_span : Syntax.span;
  right_span : Syntax.span;
  operator : Syntax.unification_operator;
  left : Checked.term;
  right : Checked.term;
  left_type : Checked.typ;
  right_type : Checked.typ;
  binds : string option;
}

(* in scheduled_goal *)
unification_evidence : unification_evidence option;
```

`Reference_types` and `Reference_executor.t`:

```ocaml
type unification_check = {
  left : Fact_catalog.value;
  right : Fact_catalog.value;
  operator : Syntax.unification_operator;
  bound_variable : string option;
  goal_span : Syntax.span;
  unification_span : Syntax.span;
  source_index : int;
  passed : bool;
}

(* in goal_witness *)
unification_observation : unification_check option;

(* in Reference_executor.t *)
unification_checks : unification_check list;
```

`binds`/`bound_variable` is `Some name` only for `=` with exactly one unbound
variable and one ground operand. It is `None` for ground-ground `=` and every
`\=`. A goal carries at most one aggregate, comparison, or unification marker.

Carry the distinct unification goal and marker through:

- `Syntax.goal`;
- `Checked.goal`;
- `Planner.scheduled_goal`;
- planner schedule evidence and reference execution evidence.

Do not encode unification in `comparison_operator`. Update the inferred public
interfaces for `Planner_schedule`, `Reference_types`, and
`Reference_executor`. Existing constructors remain available, but installed
clients with exhaustive matches can require source updates. That is why
`CL-H05-01` is required.

## Checked semantics

- Both sides of `=` and `\=` must have the same checked atomic type.
- Supported atomic types are `Integer`, `String`, and the same declared
  `Named` type.
- `=` succeeds for equal ground values. It can bind one unbound variable to a
  ground atomic value. Refuse two distinct unbound variables at the scheduled
  point.
- `\=` requires both sides to be ground and succeeds only when they differ.
- `=:=`, `=\=`, `<`, `>`, `=<`, `>=`, and compatibility `<=` require two
  ground `Integer` operands.
- Compound terms, cyclic terms, and negated unification goals remain outside
  this slice.

The planner must certify binding and groundness before execution. The
reference executor must reject forged evidence instead of re-planning it.

## Parsing and exact printing

Use longest-token-first lexing so `=:=`, `=\=`, `\=`, `=<`, `>=`, and `<=`
cannot be split into shorter tokens. Preserve each accepted source lexeme in
the located operator evidence.

- Existing `<=` parses and prints as `<=`.
- Canonical `=<` parses and prints as `=<`.
- Do not silently canonicalize one spelling to the other in exact rendering.

## Diagnostics

Keep existing parse and runtime-evidence diagnostics. Add stable checked and
planner diagnostics:

- `CLOG-E2027`: unification operands have different atomic types;
- `CLOG-E2028`: compound or cyclic unification is unsupported;
- `CLOG-E2029`: negated unification goal is unsupported;
- `CLOG-E2030`: two distinct variables are unbound at scheduled unification;
- `CLOG-E2031`: disequality operands are not ground;
- `CLOG-E2421`: inconsistent planner unification marker.

Keep `CLOG-E2617` for forged runtime/planner evidence. Diagnostics must retain
the exact offending operator span.

## TDD matrix

Add red tests before implementation. Cover:

- all nine accepted exact spellings: `=`, `\=`, `=:=`, `=\=`, `<`, `>`, `=<`,
  `>=`, and the installed `<=` spelling in representative positions;
- longest-token lexer boundaries and exact spans;
- parse/pretty/parse stability, including distinct `=<` and `<=` output;
- huge `Z.t`, negative, zero, and equality-boundary integer cases;
- ground-ground equality and inequality;
- one-variable binding followed by a dependent goal;
- two-unbound, type-mismatch, nonground-disequality, compound, cyclic, and
  negated-unification refusals;
- every rejected alias: `<>`, `==`, `!=`, `/=`, `=>`, and words;
- forged checked/planner/reference evidence;
- the existing `>=` and `<=` tests without changing their expected spelling;
- installed-client compilation for all changed public interfaces.

## Sequencing and route discipline

Land this work before H03 after the Wave 6 freeze lifts. H03 must consume this
checked/planner representation rather than inventing a private comparison or
unification language.

This order is an additive installed API expansion. Do not change the enrolled
public compile route, bounded-auth route, compact bytes, native identity, or
portfolio record.

## Verification

```bash
timeout 600 nix develop -c dune exec test/cardalog/test_comparison_goal.exe
timeout 600 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c dune build @install
timeout 600 nix develop -c make test-family-portfolio
```

Record exact commands and results. Do not claim a test that was not run.

## Ownership and stop conditions

- Write only `src/cardalog/**`, `test/cardalog/**`, and
  `examples/cardalog/**` in the CardaLog worktree.
- Do not edit controller substrate or dossier files from the FE lane.
- `CL-H05-01` approval was recorded on 2026-09-01. Stop if a requested change
  exceeds its exact scope.
- Stop if the work requires removing `<=`, changing an existing constructor,
  accepting compound/cyclic unification, replacing a public route, or changing
  canonical V3 ABI policy.
