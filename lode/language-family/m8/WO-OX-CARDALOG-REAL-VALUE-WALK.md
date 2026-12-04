# WORK ORDER — OX-H12: Canonical Plutus V3 Value walk and ABI repair

**Lane:** CardaLog (pane D)

**Cwd / worktree:**
`/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h12-r1`

**Branch:** `family/cardalog-ox-h12-r1`

**Base:** controller `master` after the approval and task-identity commits;
the dispatcher must record the exact 40-hex base in its guard arguments.

**ACL (write only):** `src/cardalog`, `test/cardalog`

**Task:** `OX-H12`

**Finding:** `OX-H12`

**Dispatch state:** **APPROVED PRE-D123 REPAIR — `CL-H12-01` was approved on
2026-09-01; dispatch now and land before the corrected D123 retry.**

**Wave:** canonical/ABI repair; this is not Wave 6 language expansion.

## Objective

Correct the exported `Cabol_cardalog.Relcore` outputs-sum path. It must walk
canonical Plutus V3 `Value`, enforce the real one-argument V3 ABI and Spending
purpose, and require an explicit output bound.

Remove acceptance of the former teaching Value shape
`Constr 0 [I lovelace]`. Remove the unbounded live path. Preserve Bag/list sum
semantics for outputs and matching ADA entries.

Current-state anchors at dispatch drafting:

- `src/cardalog/relcore.ml:1823-1828` documents and starts the teaching
  `Constr 0 [I lovelace]` decoder;
- `src/cardalog/relcore.ml:1943-1965` defines the current unbounded exported
  compile path;
- `src/cardalog/relcore.ml:1976-1980` defines the current exported convenience
  evaluator and calls that unbounded path;
- `src/kernel/script_context.mli:109-170` owns the canonical V3
  ScriptContext, TxInfo, ScriptInfo purpose, and TxOut layout constants.

Recheck these anchors after re-pinning. The repair must consume the kernel
layout authority instead of preserving the local teaching decoder.

## Approval text

> **CL-H12-01 — Approve.** Correct the exported
> `Cabol_cardalog.Relcore` outputs-sum path to accept only canonical Plutus V3
> nested-Map Value, enforce exact ScriptContext/TxInfo/TxOut shape, enforce
> Spending at runtime, and require an explicit `max_outputs`. Preserve source
> compatibility by adding optional `?max_outputs`, but produce no artifact
> when it is omitted. Former teaching-Value acceptance and unbounded behavior
> are intentionally removed. Duplicate outputs and matching ADA entries retain
> bag/list sum semantics.

## Exact exported API

The current functions are exported through inferred `Relcore` interfaces:

```ocaml
val compile_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  name:string ->
  threshold:int ->
  unit ->
  Compile.compile_outcome

val eval_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  name:string ->
  threshold:int ->
  Sc_fixture.t ->
  output_lovelaces:int list ->
  Compile.compile_outcome * Eval_reference.t
```

Add one optional argument to each:

```ocaml
val compile_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  ?max_outputs:int ->
  name:string ->
  threshold:int ->
  unit ->
  Compile.compile_outcome

val eval_residual_sc_outputs_sum :
  ?config:Backend_config.t ->
  ?max_outputs:int ->
  name:string ->
  threshold:int ->
  Sc_fixture.t ->
  output_lovelaces:int list ->
  Compile.compile_outcome * Eval_reference.t
```

`max_outputs = None` must produce no artifact and return `CLOG-E2830`.
A negative bound must produce no artifact and return `CLOG-E2831`. Do not keep
an unbounded wrapper or another unbounded live path.

The optional form preserves OCaml call syntax for installed clients, but the
behavior without the new argument intentionally changes from artifact
production to a typed refusal. That behavior change and removal of teaching
acceptance require `CL-H12-01`.

## Canonical runtime behavior

The compiled validator takes one canonical Plutus V3 `ScriptContext` Data
argument. Enforce:

- exact ScriptContext constructor tag and three-field shape;
- exact TxInfo constructor tag and 16-field shape;
- the actual `Spending` script-purpose constructor and two-field shape;
- rejection of `Minting`, `Certifying`, `Rewarding`, `Voting`, and
  `Proposing`;
- exact TxOut constructor tag and four-field shape;
- the complete output-list `max_outputs` preflight before semantic success.

Use `Cabol_kernel.Script_context.Layout` for the ScriptContext, TxInfo,
ScriptInfo.Spending, and TxOut tags and field indices. Do not copy ledger
integers into a private CardaLog layout table.

For each output, interpret Value only as:

```text
Map CurrencySymbol (Map TokenName Integer)
```

Use the empty byte string for both the ADA currency symbol and ADA token name.
Sum every matching quantity in every output. Duplicate matching map entries
and duplicate outputs contribute separately.

Detailed malformed-data policy:

- a well-formed Value with no ADA entry contributes zero;
- skip a non-ADA currency branch without decoding its inner value;
- inside the ADA currency branch, skip a nonempty token-name entry without
  decoding its quantity;
- reject a non-Map Value;
- reject the former teaching `Constr` value;
- reject an inspected non-bytes currency or token key;
- reject a non-Map ADA inner value;
- reject a non-Integer matching ADA quantity.

Every malformed inspected shape and every wrong purpose must evaluate to
`Failure`, never `Unsupported`, `nonUnit`, or a host exception. Keep generated
artifact size `O(1)` in `max_outputs`.

## Shared helper boundary

Add a private CardaLog CPS helper for canonical Value-to-ADA extraction so H03
can reuse the decoder later. Do not reuse the whole H12 outputs fold for the
generic `tx_output` relation:

- H12 has Bag/list sum semantics;
- H03 generic `tx_output` keeps Set/deduplication semantics.

## TDD and mutant matrix

Compile one artifact per test group and execute mutants against that same
artifact. At minimum cover:

- `[6; 4]` with threshold 10 accepts;
- `[2; 1]` with threshold 10 rejects;
- a mutated matching quantity changes the outcome;
- output count exactly `N` succeeds and `N+1` fails;
- a sufficient prefix followed by an over-bound tail fails;
- duplicate outputs and duplicate matching ADA entries both accumulate;
- unrelated assets do not affect the ADA sum;
- malformed values under skipped unrelated currency and token branches do not
  fail;
- every malformed inspected shape listed above fails exactly;
- each of the five non-Spending purpose mutants fails;
- the convenience evaluator passes `max_outputs` and matches the compiled
  artifact result;
- omitted and negative bounds produce no artifact with `CLOG-E2830` and
  `CLOG-E2831`;
- structural evidence shows both nested `unMapData` walks, required
  `unBData`/`unIData`, bytes equality, exact tag/arity checks, the full-list
  bound preflight, and the Spending gate.

Do not weaken existing tests to retain teaching or unbounded behavior.

## Product invariants

This repair must not change:

- the enrolled CardaLog public compile route;
- enrolled compact bytes or native identity;
- the bounded-auth default route;
- the language portfolio record.

After `CL-H12-01` approval, land and verify this repair before retrying the
corrected D123/L4 portfolio evidence. Do not classify it as Wave 6 work.

## Verification

```bash
timeout 600 nix develop -c dune build test/cardalog/test_cardalog.exe
timeout 600 nix develop -c dune exec test/cardalog/test_cardalog.exe
timeout 600 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c dune build @install
timeout 600 nix develop -c make test-family-portfolio
```

Record exact commands and results. Do not claim a test that was not run.

## Ownership and stop conditions

- Write only `src/cardalog/**`, `test/cardalog/**`, and
  `examples/cardalog/**` in the CardaLog worktree.
- Do not edit controller substrate or dossier files from the FE lane.
- `CL-H12-01` approval was recorded on 2026-09-01. Stop if a requested change
  exceeds its exact scope.
- Stop if canonical ledger evidence contradicts the selected V3 tags or field
  counts, or if the repair requires a public route, enrolled-byte, native
  identity, or portfolio-record change.
