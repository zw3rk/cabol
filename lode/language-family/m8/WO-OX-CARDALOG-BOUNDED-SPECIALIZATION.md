# WORK ORDER — OX-H03: First generic finite checked-Horn retained slice

**Lane:** CardaLog (pane D)

**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-bounded-specialization-r1`
**Branch:** `family/cardalog-bounded-specialization-r1`
**ACL (write only):** `src/cardalog`, `test/cardalog`, `examples/cardalog`

**Task:** `OX-H03`

**Finding:** `OX-H03` / `OX-I02` / post-L4 `FL-W6-05`

**Dispatch state:** **FROZEN — do not dispatch before the corrected D123/L4
portfolio gate.**

**Decision state:** the user direction is resolved. No separate H03 approval is
required.

**Historical filename:** this order supersedes the former exact-template
“bounded specialization” order.

## Product decision

Implement the first **generic finite checked-Horn retained compiler slice**.
It must directly specialize a checked finite rule program to the existing
CardaLog CPS/backend route.

This is not an on-chain Datalog or Prolog engine. It is also not an
exact-template recognizer. Do not select exact source text, predicate names,
variable names, or one fixed query shape as the accepted language.

The first slice is deliberately smaller than full typed Datalog. It must be
honest about every excluded construct. Do not mark all of `FL-W6-05` complete
when this order lands. Derived Bag relations and bounded closure remain open.

## Preconditions and sequencing

1. Keep Wave 6 implementation frozen until the corrected D123/L4 portfolio
   gate permits it.
2. Land the approved H05 operator and typed-unification work before H03, so
   H03 consumes the final checked/planner representation.
3. Re-pin this order to the reviewed controller and CardaLog lane tips
   immediately before dispatch.
4. Reuse H11 structured compile ownership. Do not add another parser,
   checker, planner, artifact writer, or public-route owner.

Current-state anchors at dispatch drafting:

- `src/cardalog/cardalog_tooling.mli:59-63` exports only the existing
  `compile_public_structured` route;
- `src/cardalog/planner.mli:26-29` already exports `finite_bound` with
  arbitrary-precision `maximum : Z.t`;
- `src/cardalog/planner.mli:134-139` already exports the checked
  `plan ~bounds` seam;
- `src/cardalog/cardalog_tooling.ml:1878-1889` owns the current typed,
  narrowing, and line-route dispatch.

Recheck these anchors after re-pinning. Their current shape is the reason H03
adds one finite route instead of creating a second planner or replacing H11.

## Exact admitted source grammar

Use the installed `Syntax -> Checked -> Planner` pipeline. Admit arbitrary
predicate and variable names and multiple clauses, subject to all rules below.

- Atomic types: `Integer`, `String`, and declared `Named` atomic types.
- Terms: variables and atomic literals only. Refuse compound terms.
- Rules: positive relation goals; ground lower-stratum negation-as-failure;
  H05 typed atomic unification and ground disequality; H05 integer arithmetic
  comparisons; and the current exact aggregate forms:

  ```text
  count(Relation(...), Result)
  sum(Relation(...), Value, Result)
  ```

- Dependency graph: every strongly connected component is acyclic. Refuse all
  positive recursion and closure in this first slice.
- Goal order: use the planner-certified runnable schedule. Source goal order is
  not a template discriminator.
- Relation modes: source and derived Set relations; source Bag relations with
  occurrence multiplicity. Refuse every derived Bag relation in this slice.
- Query: exactly one source query, `?- entry().` The `entry/0` relation is Set
  and has `det` or `semidet` determinism.
- Validate the whole program, then lower the checked dependency closure of
  `entry/0`. Do not expose arbitrary result enumeration.

These rules define a generic, finite, non-recursive checked-Horn compiler
slice. A program that passes them must not be refused because its spelling or
rule layout differs from a fixture.

## Finite bounds

Bounds are additive external compile inputs in this first slice. Reuse
`Planner.plan ~bounds` and require exactly one nonnegative bound for every
declared relation.

Keep the current installed route unchanged:

```ocaml
val compile_public_structured :
  input_file:string ->
  output_file:string ->
  (compile_artifact, compile_failure) result
```

Add this installed route to `Cardalog_tooling`:

```ocaml
val compile_finite_structured :
  input_file:string ->
  output_file:string ->
  bounds:Planner.finite_bound list ->
  (compile_artifact, compile_failure) result
```

The explicit CLI route is:

```text
cardalog compile --finite \
  --source SOURCE \
  --bound predicate=N [--bound predicate=N ...] \
  --out PRETTY --compact-out COMPACT --map MAP \
  --fingerprint FINGERPRINT --blueprint BLUEPRINT \
  --family-diagnostic
```

Use the installed diagnostics for bound input:

- `CLOG-E2302`: missing relation bound;
- `CLOG-E2303`: negative, duplicate, or unknown relation bound;
- `CLOG-E2304`: source facts exceed the declared bound.

Check every runtime reserved-relation cardinality before semantic evaluation.
Check derived relation bounds while generating results. A sufficient prefix
must not hide an over-bound tail.

Inline source bounds such as `relation p ... max N.` are a separate ergonomic
follow-up. They change installed Syntax and Checked types and require explicit
approval. Do not add inline bounds in this order.

## Admission diagnostics

Use the existing `compile_failure` phases. Do not add a new public failure
variant. Add stable CardaLog diagnostics for retained-slice admission:

- `CLOG-E2820`: query is not the single `entry/0` Set `det`/`semidet` query;
- `CLOG-E2821`: positive recursion or closure is outside the first slice;
- `CLOG-E2822`: derived Bag relation is outside the first slice;
- `CLOG-E2823`: compound term or unsupported schema shape;
- `CLOG-E2824`: checked/planner/reference evidence mismatch;
- `CLOG-E2825`: generated artifact exceeds the retained ceiling.

Diagnostics must name the construct and source span where applicable. There
must be no fallback to exact-template compilation or to the enrolled route.

## Runtime ABI and reserved relations

The generated validator takes one canonical Plutus V3 `ScriptContext` Data
argument. It must:

- require the exact ScriptContext constructor tag and field count;
- require the exact TxInfo constructor tag and 16-field shape;
- accept only the real `Spending` purpose and reject all other five purposes;
- return Unit on success and Error on semantic failure;
- materialize only reserved relations used by the checked entry closure;
- preflight every used runtime relation against its external bound before any
  early success.

The first reserved-relation set is:

```text
tx_signatory
tx_validity_lower
tx_output
tx_redeemer_int
```

Do not require an unused reserved relation. Keep generic `tx_output` Set
semantics, including deduplication. H12 output walking has Bag/list sum
semantics and is not the generic `tx_output` relation.

## Artifacts, blueprint, and public routes

Compile the checked retained plan to one CPS root. Call the shared backend
exactly once. Publish the five outputs atomically and preserve exact CardaLog
source spans in the map.

Add these blueprint facts:

```json
{
  "compiler_route": "generic-finite-checked-horn",
  "entry_query": "entry/0",
  "finite_bounds": [
    {"predicate": "p", "maximum": "8"}
  ]
}
```

`compile_finite_structured` and `--finite` are additive. Do not change:

- `compile_public_structured`;
- the enrolled `cardalog compile --source` route;
- the default bounded-auth route;
- any enrolled compact bytes, native identity, or portfolio record.

Replacing a default public route is a separate breaking decision and requires
explicit approval.

## TDD and mutant matrix

Add a focused red-first test seam and keep the existing CardaLog suites green.
At minimum cover:

- renamed predicates and variables;
- reordered goals that have the same runnable planner schedule;
- multiple admitted non-template rule shapes;
- dropped and swapped goals and a changed literal;
- Count/Sum swaps;
- Set versus extensional Bag occurrence semantics;
- lower-stratum NAF present and absent;
- negative recursion and positive recursion refusals;
- every relation at bound `N` and `N+1`;
- a sufficient prefix followed by an over-bound tail;
- malformed ScriptContext/TxInfo/TxOut data;
- all five non-Spending purpose mutants;
- forged checked/planner/reference evidence;
- exact source-map coordinates;
- no output mutation on every failure;
- differential outcomes between the reference executor and the same compiled
  artifact.

The anti-template tests are product gates. A compiler that recognizes only
the shipped fixtures does not satisfy this order.

## Verification

Run bounded repository targets from the CardaLog lane:

```bash
timeout 600 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c dune build @install
```

Run the focused generic-finite executable directly once its exact test target
exists. Record exact commands and results. Do not claim a test that was not
run.

## Ownership and stop conditions

- Write only `src/cardalog/**`, `test/cardalog/**`, and
  `examples/cardalog/**` in the CardaLog worktree.
- Do not edit controller substrate or dossier files from the FE lane.
- Do not dispatch while Wave 6 is frozen.
- Stop if implementation requires inline bound syntax, a default-route
  replacement, recursive closure, derived Bag materialization, a new public
  failure variant, or a change to canonical V3 ABI policy. Return an evidence
  packet instead of widening scope.
