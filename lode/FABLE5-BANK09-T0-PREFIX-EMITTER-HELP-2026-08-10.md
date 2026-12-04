# Fable5 assistance brief: make the bank-09 T0 prefix emitter real

**Date:** 2026-08-10

**Repository:** CABOL / Blaster formal-verification programme

**Controller branch:** `audit/2026-06-17-findings`

**Failed T0 lane base:**
`33c54e84b5a72a0fcd6998fb2d5d56b9fe227276`

**Failed T0 worktree:**
`/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r2`

**Classification:** implementation **FAIL**, not an architectural no-go

## 1. What we are asking Fable5 for

We need a concrete, compilable Lean 4.24 design for a small piece of
diagnostic infrastructure: an origin-bound, invocation-local structured
prefix emitter for CABOL's specialized CEK preparation worklist.

Please do not revisit the broad bank-09 proof strategy, propose a symbolic CEK
machine, or suggest that we parse a pretty-printed product term after the fact.
The immediate problem is narrower:

1. observe the real specialized worklist at `.next`, `.branch`, `.join`, and
   `.done`;
2. retain producer-site provenance before error reasons are erased;
3. thread observations through five nested evaluator calls without global
   state;
4. structurally encode the observed `Lean.Expr` values while their binder
   context is live;
5. prove by direct structural comparison that the returned expression, the
   value submitted to checked `addDecl`, and the installed declaration body
   are identical;
6. emit one deterministic, canonical prefix artifact and a distinct operational
   receipt atomically; and
7. leave the generated product expression unchanged.

We attempted this twice with `gpt-5.6-luna`. Both candidates passed their own
lightweight shell/Python tests but were rejected by independent manager and
Sol-xhigh source review. The second candidate was not remotely safe to compile:
it generated duplicate declarations, had obvious Lean type errors, used global
mutable observation state, discarded its structural payload while emitting
JSON, and produced bytes its own validator rejected.

We want Fable5 to give us the smallest correct architecture and, where
possible, compile-ready Lean definitions or closely specified code skeletons.
We especially need help identifying which responsibilities must live in Lean
and which may safely be delegated to an untrusted Python canonicalizer without
breaking origin binding.

## 2. Why T0 exists

CABOL compiles contracts to UPLC. Blaster imports a generated program into
Lean, specializes a pinned CEK evaluator, and creates a proposition-valued
definition used by later proofs.

For bank-09, specialization does not reach a terminal `Halt` or `Error` graph.
It honestly stops at one residual helper:

```text
cabolRunDataListOpResidual 9776 <exact stack> 2 <symbolic input list>
```

Operation `2` is `NullList`. This is a suspension boundary, not a machine
terminal. A previous trace design incorrectly required every `.done` leaf to
be `Halt` or `Error`; source inspection proved that requirement impossible for
the preserved product.

T0 is intended to record the prefix the real specializer actually executed
before it suspended. It must say, in effect:

```text
complete = false
stopKind = residual-helper
helper = cabolRunDataListOpResidual
remainingFuel = 9776
operation = structural Nat literal 2
newValidOrFalsifiedClaim = false
```

It must also retain the exact typed stack and list expressions, worklist
branches and joins, origin pins, and declaration-identity checks. It is
diagnostic infrastructure only. T0 does not prove the product theorem and does
not create a complete CEK trace.

The current programme order requires accepted T0 before the subsequent A-prime
staged residual-refinement proof lane. We therefore stopped A-prime when T0
failed source review. No Lean, Lake, preparation, or bank-09 replay was run
against either rejected candidate.

## 3. Claim boundary that must remain unchanged

Nothing in this assistance request changes the formal status:

- `productClosed = 24/24`;
- residual Universal Lift remains `6/7`;
- bank-09 Universal Lift remains `trusted-digest-only`;
- bank-09 free leaf remains `hard-deferred-by-proof`;
- Wave-9/H1 remains `DEFERRED`, not falsified;
- B-T0 is not accepted;
- B-T1 remains blocked on accepted B-T0 under the current programme order;
- B-C1 remains incomplete;
- symbolic CEK is not started; and
- the `.prop`/`.exec` bridge is absent.

An accepted T0 would still be only a diagnostic prefix. It would not change
those semantic counters by itself.

## 4. Exact preserved bank-09 anchor

The independently generated and preserved product declaration is:

```text
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

Its type is:

```text
CardanoLedgerApi.V3.ScriptContext ->
  PlutusCore.UPLC.CekMachine.State
```

Frozen provenance:

| Item | Value |
|---|---|
| body tree size | 13,645 |
| approximate depth | 146 |
| body representation bytes | 4,456,457 |
| body SHA-256 | `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917` |
| preserved `Prepared.olean` SHA-256 | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` |
| root residual helper | `cabolRunDataListOpResidual` |
| root remaining fuel | `9776` |
| root operation | structural natural literal `2` |
| original requested CEK fuel | `10000` |
| frozen axiom ceiling | `{propext, Classical.choice, Quot.sound}` |

Pinned dependencies:

| Dependency | Revision |
|---|---|
| PlutusCore | `0cc9b4604afc33eb3df9c1d44faeeadf63044869` |
| Lean-blaster | `402f6d22c1fc42e6e26255faac77e15b2450e4ab` |
| CardanoLedgerApi | `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0` |
| Lean | `leanprover/lean4:v4.24.0` |

Instrumentation is expected to change the container bytes of a newly built
`Prepared.olean`; it is not required to reproduce the preserved olean digest.
It is required to preserve and independently recheck the installed `.prop`
body representation and digest. The new olean digest should be recorded as
new provenance, not compared as byte-identical to the uninstrumented olean.

## 5. Exact pinned CEK semantics relevant to the design

The pinned machine has:

```lean
inductive State where
  | Eval   : Stack -> Environment -> Term -> State
  | Return : Stack -> CekValue -> State
  | Error  : State
  | Halt   : CekValue -> State

def runSteps (semanticsVariant) (sigma : State) (n : Nat) : State :=
  match n, sigma with
  | _, State.Halt _ => sigma
  | _, State.Error  => sigma
  | 0, _            => State.Error
  | Nat.succ n, _   => runSteps semanticsVariant
                         (step semanticsVariant sigma) n
```

Zero fuel on a nonterminal state therefore returns `Error`. This matters later
for proof composition but is not a reason to label every specializer stop as a
machine `Error`.

The specialized preparation patch introduces:

```lean
inductive cabolCekAction where
  | done   (result : Expr)
  | next   (remaining : Nat) (state : Expr)
  | branch (condition : Expr)
      (onTrue onFalse : cabolCekAction)

inductive cabolCekWork where
  | run  (action : cabolCekAction)
  | join (condition : Expr)
```

The actual dispatcher is structurally:

```lean
partial def cabolRunCek
    (remaining : Nat) (state : Expr) : TermElabM Expr := do
  let mut work : List cabolCekWork := [.run (.next remaining state)]
  let mut results : List Expr := []
  while !work.isEmpty do
    match work with
    | [] => pure ()
    | item :: rest =>
      work := rest
      match item with
      | .run (.done result) =>
          results := result :: results
      | .run (.next nextRemaining nextState) =>
          let action <- cabolRunCekStep nextRemaining nextState
          work := .run action :: work
      | .run (.branch condition onTrue onFalse) =>
          work := .run onTrue :: .run onFalse :: .join condition :: work
      | .join condition =>
          match results with
          | onFalse :: onTrue :: remainingResults =>
              results := cabolMkStateIte condition onTrue onFalse ::
                remainingResults
          | _ => throwError "specialized CEK worklist join missing results"
  match results with
  | [result] => return result
  | _ => throwError "specialized CEK worklist finished with wrong result count"
```

Relevant source seams in `scripts/blaster_prep_cek.patch`:

| Seam | Approximate line |
|---|---:|
| `cabolCekAction` | 531 |
| `cabolCekWork` | 536 |
| unsupported fallback | 543 |
| selected Error helper | 550 |
| terminal/fuel dispatcher | 554 |
| `.next/.branch/.join/.done` worklist | 572 |
| exact DataList residual producer | 1358 |
| final specialized result | 1380 |

There are exactly five nested calls of the form
`cabolRunCek remaining ...` inside helper/case preparation. Existing patch
tests guard that count. An observer must not lose or flatten those child
prefixes.

## 6. The information-erasure trap

A key correction discovered by cleared-context Sol review is that final
`.done Expr` inspection cannot distinguish every stop category.

### 6.1 Selected Error and fuel exhaustion

The pinned helper erases its reason:

```lean
def cabolSelectedError
    (_remaining : Nat) (_reason : String) (_context : Expr) :
    TermElabM cabolCekAction := do
  return .done cabolMkStateError
```

The zero-fuel path calls that helper. By the time the dispatcher sees
`.done State.Error`, the selected reason and fuel-exhaustion provenance are
gone. These categories must be tagged at their producer sites.

Several other call sites directly produce `.done cabolMkStateError`; a design
must say whether each is a semantic error, selected error, or another explicit
producer category. It cannot infer the answer from the final `Expr` alone.

### 6.2 Unsupported fallback

The pinned unsupported path throws before its later dead code:

```lean
def cabolUnsupportedFallback ... := do
  logInfo ...
  throwError "unsupported specialized CEK state ..."
  -- Unreachable generic-optimizer fallback follows.
```

It therefore cannot honestly create a `.done` event. It must record a
separate failure at the throwing producer/dispatcher boundary.

### 6.3 Supervision and emission

Serialization, filesystem, and post-`addDecl` failures occur outside the CEK
worklist. They must be represented by a distinct operational failure receipt,
never by a fabricated CEK stop.

The clean classification rule appears to be:

- inspect `.done Expr` structurally for Halt-shaped, Error-shaped, and
  recognized residual-helper results;
- retain producer-site provenance for selected Error and fuel exhaustion;
- retain throwing-site provenance for unsupported fallback;
- represent serialization/emission failure only in a separate receipt; and
- never manufacture worklist events that did not occur.

Please confirm or improve this rule.

## 7. Declaration installation seam

The pinned `preprocessImp` constructs its declarations inside
`withoutModifyingEnv`, then installs them:

```lean
let (propDecl, execDecl, structDef, structDescr, structInst) <-
  withoutModifyingEnv $ runTermElabM fun _ => do
    ...
    let e <- cabolOptimizePrepWithSpecializedCek ...
    let t <- inferType e
    let propDef := createDefinition propName t e
    ...
    return (propDef, execDef, structDef, structDescr, structInst)

modifyEnv (addNoncomputable · propDecl.definitionVal!.name)
liftCoreM <| addDecl propDecl
...
```

The intended three-way comparison is:

1. the exact specialized expression returned as `e`;
2. `propDecl.definitionVal!.value`, the exact value successfully submitted to
   checked `addDecl`; and
3. the installed `DefinitionVal.value` fetched from the environment after
   `addDecl` succeeds.

Lean does not expose a separate transformed “post-check expression.” The
checked expression means the declaration value accepted by `addDecl`.

For the function-valued bank-09 declaration, the comparison must be made at a
consistent binder boundary. The failed repair captured a pre-wrapper body in
one place and compared it to the final lambda-valued declaration, which could
never pass. We need Fable5 to specify exactly where the observed prefix and
returned expression should be paired with the final `e` so the three values
have identical shape and type.

## 8. Required artifact properties

The raw artifact is a new schema, intentionally separate from the existing
Wave-11 decision-DAG schemas. It should include at least:

- schema version and `worklist-prefix` kind;
- producer/overlay version;
- exact origin block: preparation mode, generated declaration FQN and type,
  pins, source/body anchors, and patch/overlay identities;
- requested and remaining fuel;
- binder table;
- structural expression table with exact types at cutpoints;
- `.next`, `.branch`, `.join`, and classified `.done` events;
- branch polarity, guarded successors, join reconstruction, and transition
  counts;
- explicit `complete=false` and exact residual-helper classification;
- unsupported/fuel/emission inventories;
- exact returned/checked/installed identities and comparison results; and
- `newValidOrFalsifiedClaim=false`.

The structural expression representation must support the reachable forms:

- sorts and explicit universe levels;
- constants with level arguments;
- applications;
- natural, string, and name literals as applicable;
- projections;
- lambdas, foralls, and lets;
- bound variables by de Bruijn position; and
- exact inferred types where the schema promises typed cutpoints.

It must reject:

- metavariables;
- loose bound variables;
- free variables not present in the live binder/local context mapping;
- unresolved universe metavariables;
- unsupported forms;
- dangling, cyclic, unreachable, or noncanonical graph nodes; and
- hash collisions not resolved by exact structural recheck.

Hashes may be lookup buckets. They may not be the structural representation.

Canonical bytes must not depend on timestamps, PIDs, elapsed time, absolute
temporary paths, source locations, pretty-printer output, pointer identity,
encounter-order IDs, or binder names. Alpha-renaming and harmless declaration
ordering should not change them.

Operational metadata belongs in a separate receipt.

## 9. Filesystem and failure contract

The manager supplies a fresh repository-confined output root. The writer must:

- reject absolute escape, `..`, symlink traversal, directories, missing
  parents, pre-existing final targets, and unsafe reuse;
- reserve or create targets exclusively so same-target concurrent invocations
  cannot both succeed;
- use a unique exclusive temporary file, flush it, then atomically rename;
- bind the receipt to the artifact's full content digest and byte length;
- ensure a receipt failure cannot leave an apparently accepted artifact;
- leave no partial artifact after an injected post-open failure; and
- emit only a valid, distinct failure receipt when that can itself be done
  safely.

The failed candidates conflated these responsibilities and got most of them
wrong. We are open to a two-phase design in which Lean emits a private
structural payload and a repository-owned Python checker canonicalizes and
atomically publishes it, but only if the producer/checker boundary remains
origin-bound and no execution event is inferred from logs or from the final
product expression.

## 10. Process used for the failed retry

The T0 lane used a fresh isolated worktree from controller base
`33c54e84...`. The exact seven-path implementation ACL was:

1. `Makefile`
2. `scripts/run_blaster_manifest.sh`
3. `scripts/test_blaster_manifest_runner.sh`
4. `scripts/blaster_cek_prefix_overlay.py`
5. `scripts/validate_blaster_cek_prefix_trace.py`
6. `scripts/test_blaster_cek_prefix_trace.sh`
7. `scripts/run_blaster_bank09_prefix_trace.sh`

The implementation workhorse was `gpt-5.6-luna`, mode `impl`, effort `high`,
through a middle-manager. The preferred Copilot adapter was quota-blocked. Two
authorized Codex/Luna attempts ran to dispatcher exit 0. Dispatcher exit 0 was
not treated as acceptance.

No Lean, Lake, preparation, generated-code, or bank-09 replay command was
allowed before source-level design acceptance. This prevented the broken
generated Lean from consuming the two-command heavyweight replay budget.

The final rejected worktree was left isolated and uncommitted. Nothing was
integrated into the controller.

## 11. First Luna attempt: validator without a producer

The first candidate added:

- a substantial Python artifact validator;
- path and canonical-JSON tests;
- a runner expecting an artifact and receipt; and
- `reprStr`/`logInfo` hooks at the real worklist seam.

It explicitly said a later materializer would parse those diagnostic lines.
No code wrote the canonical artifact the runner expected. It also lacked:

- structural expression encoding;
- producer-site reason provenance;
- nested-run prefix merging;
- returned/checked/installed declaration comparison; and
- a runtime connection between its hand-authored JSON fixtures and the actual
  specialized evaluator.

This was rejected as theatrical. Pretty strings and log parsing cannot become
the execution trust boundary.

## 12. Second Luna attempt: observed API with invalid generated Lean

The repair work order explicitly required:

```lean
partial def cabolRunCekObserved
    (remaining : Nat) (state : Expr) :
    TermElabM (Expr × Prefix) := ...

partial def cabolRunCek
    (remaining : Nat) (state : Expr) : TermElabM Expr :=
  return (← cabolRunCekObserved remaining state).1
```

It also required all five nested calls to merge child prefixes, live binder-safe
structural serialization, producer-site tags, exact declaration comparison,
and direct artifact emission.

The resulting source looked superficially closer, but independent manager and
Sol-xhigh reviews found the following blocking defects.

### 12.1 The generated Lean could not elaborate

- The overlay renamed the original `cabolRunCek` definition to
  `cabolRunCekObservedCore`, then inserted another definition with exactly the
  same name.
- It inserted calls to observation helpers before the helper declarations,
  without a mutual block or forward declarations.
- It mechanically replaced the five `Expr`-returning nested calls with calls
  returning `(Expr × Prefix)` without destructuring or projecting `.1` at
  consumers that still required `Expr`.
- It attempted to encode `.branch` children as `cabolPrefixExpr`, but passed
  the `cabolCekAction` children themselves.
- Its serializer accepted `binders : Array Expr`, shadowed an original binder
  type with an encoded `PrefixExpr`, then attempted `binders.push encodedType`.
- It built its free-variable lookup table from local-declaration types rather
  than from the actual local fvar expressions/IDs.
- Its derived equality and hashing instances were incomplete for the custom
  recursive level/expression types.

No Lean compile was needed to establish these source-level contradictions.

### 12.2 The live emitter discarded the payload

Although it created many structures, the live canonicalizer rendered every
event as exactly:

```json
{"kind":"producer"}
```

It emitted only a schema/version field, that lossy event array, and two
booleans. It omitted the origin, pins, binder table, expression graph,
cutpoints, successors, joins, classifications, inventories, and equality
block required by its own validator.

The manager extracted the exact live writer shape and supplied it to the
validator. The validator correctly rejected it. Therefore the runner could
never accept the writer's output, even if the generated Lean had compiled.

The candidate also hard-coded product origins and fuel values instead of
deriving and checking them from the active declaration/run.

### 12.3 Observation state was global

The repair introduced:

```lean
initialize cabolPrefixScopes :
  IO.Ref (List (IO.Ref cabolPrefixCollector)) ← IO.mkRef []
```

It tried to simulate dynamically scoped nested collectors through this
process-global stack. This violated invocation-locality and was unsafe under
overlapping preparations.

### 12.4 Failure paths were not honest

- Unsupported fallback recorded into the global in-memory scope and threw;
  no distinct failure receipt was emitted.
- The failure receipt ignored its message and wrote zero bytes.
- If artifact publication succeeded but receipt publication failed, the
  artifact remained in place.
- The receipt did not bind the artifact's full digest.

### 12.5 Atomic writing was unsafe

The generated writer performed an existence check followed by non-exclusive
opens of one fixed `.tmp` path, leaked/reopened that handle, and allowed
same-target races. This did not meet the create-exclusive/atomic contract.

### 12.6 Tests did not exercise the producer

The shell suite:

- hand-authored a validator fixture that the live emitter could not produce;
- tested the Python validator's separate writer rather than the generated Lean
  writer;
- explicitly did not compile the generated Lean; and
- implemented several “mutation controls” as substring presence/absence or
  string replacement checks.

The green lightweight tests therefore did not establish type correctness,
runtime connectivity, structural serialization, or mutation rejection.

## 13. Exact lightweight results

The final repair passed:

```text
bash -n scripts/test_blaster_cek_prefix_trace.sh                    exit 0
bash -n scripts/run_blaster_bank09_prefix_trace.sh                 exit 0
python3 -m py_compile scripts/blaster_cek_prefix_overlay.py        exit 0
python3 -m py_compile scripts/validate_blaster_cek_prefix_trace.py exit 0
timeout 120 make test-blaster-bank09-prefix-trace                  exit 0; 0.269s
timeout 120 make test-blaster-prep-cek-patch                       exit 0
timeout 120 make test-blaster-manifest-runner                      exit 0; 10.481s
git diff --check                                                   exit 0
```

The exact writer-shape/validator control also passed as a negative test: the
validator rejected the live writer's schema.

These are useful process facts, not acceptance evidence.

## 14. Architecture that independent review considered viable

The cleared-context architecture review did **not** find T0 impossible. It
recommended a pure observational return value:

```lean
partial def cabolRunCekObserved
    (remaining : Nat) (state : Expr) :
    TermElabM (Expr × Prefix) := ...

partial def cabolRunCek
    (remaining : Nat) (state : Expr) : TermElabM Expr :=
  return (← cabolRunCekObserved remaining state).1
```

The observed dispatcher should build the exact same `results` stack and exact
`cabolMkStateIte` values while separately accumulating typed prefix data. Each
nested observed call should return its child prefix explicitly; its caller
should merge that prefix in a specified deterministic order.

This seems right at a high level. The unresolved difficulty is making it
small, compilable, and binder-safe without rewriting large parts of the pinned
specializer.

We would like Fable5 to decide whether the clean implementation should instead
be one of these variants:

### Variant A: pair-returning evaluator throughout

Change every relevant internal helper from `TermElabM cabolCekAction` or
`TermElabM Expr` to return an observation alongside its semantic result.
This is the most purely functional design but may have a large overlay surface.

### Variant B: explicit invocation-local collector parameter

Allocate one collector in `preprocessImp` and thread it explicitly through
`cabolRunCek`, `cabolRunCekStep`, and the helper family. The semantic result is
still returned normally. This avoids global state but mutates an invocation-
local `IO.Ref`/`StateRef`; it may be much smaller than pair-returning every
helper. We need to know whether this is acceptably invocation-local and how to
make nested ordering deterministic.

### Variant C: writer/state monad around the specialized evaluator

Introduce a small `ReaderT/StateT`-style local monad carrying binder context,
event state, and failure provenance. This may express the design cleanly but
could create a broad change to every `TermElabM` helper and interact awkwardly
with Lean elaborator state.

### Variant D: semantic result plus producer callback

Pass an explicit observer record/callback through the evaluator. The no-op
observer preserves normal behavior; the T0 observer receives typed events.
This could minimize semantic changes, but callbacks must not hide global state
or reorder nested events.

Please rank these or provide a better alternative.

## 15. The producer/checker split we are willing to use

We do not require the complex Python validator to become trusted. We want the
usual untrusted-producer / checked-consumer split:

- the real Lean specializer emits exact structured observations from live
  events;
- a repository-owned validator checks schema, origin, graph closure,
  canonical ordering, mutations, and body identities;
- hashes and JSON are evidence/transport, not semantic proof; and
- any incorrect observation or serialization must fail closed.

We need advice on the minimum data Lean itself must emit.

One potentially simpler boundary is:

1. Lean builds an in-memory typed `Prefix` with full structural expressions.
2. Lean serializes it to a simple unambiguous binary/S-expression form whose
   grammar is structurally one-to-one, rather than hand-implementing canonical
   JSON.
3. Python parses that form, rechecks exact graph structure and origin fields,
   assigns content-stable IDs, and atomically publishes canonical JSON.
4. Python never infers worklist events from logs or from the final `.prop`.

Would this retain origin binding? If yes, what exact digest/handshake should
connect the live Lean payload, final JSON, and receipt? If no, what must Lean
publish directly?

## 16. Questions for Fable5

Please answer these specifically.

1. What is the smallest compilable Lean 4.24 API for threading a structured
   prefix through this worklist and its five nested calls without global state?

2. Should observation be pair-returning, an explicit invocation-local mutable
   collector parameter, a custom state monad, a callback, or something else?
   Show the critical function signatures.

3. How should `.branch` events represent their two `cabolCekAction` children
   without confusing actions with `Expr` states? Should actions themselves get
   stable local identities, or should the event record only condition plus the
   subsequently observed child transitions?

4. Exactly where should selected Error, fuel exhaustion, semantic Error,
   unsupported fallback, and emission failure be tagged? Give a type-safe
   event/failure sum type that cannot conflate them.

5. What is the correct binder-safe algorithm for serializing open Lean
   expressions during `Meta.lambdaTelescope`? In particular, how should we map
   local fvars to binder positions while also handling bvars inside nested
   lambdas/foralls/lets?

6. Should the structural representation be a recursive tree first and then an
   exact interning pass, or a live DAG builder? How do we use hash buckets while
   guaranteeing collision-safe exact structural equality?

7. How should exact inferred types be recorded without causing recursive
   type-of-type expansion or making serialization nonterminating?

8. At what exact point in `preprocessImp` should the observed result be paired
   with final lambda wrapping so that returned, `propDecl.value`, and installed
   `DefinitionVal.value` have identical structure and type?

9. Can the canonical JSON step be moved to Python if Lean emits a complete,
   unambiguous structural payload directly from the live evaluator? If so,
   specify the minimum payload format and binding between raw payload, final
   artifact, declaration body, and receipt.

10. What is the smallest race-safe publication protocol available in the
    pinned Lean/IO environment? Is it better for Lean to write only a unique
    private payload and let Python perform exclusive reservation plus atomic
    publication?

11. What synthetic fixture should be compiled first to prove the architecture
    before bank-09? Please give a minimal fixture with a nested run, a branch,
    a join, a selected Error, a residual-helper suspension, and one open binder.

12. Which tests must actually compile/run generated Lean, and which checks may
    remain lightweight Python/schema tests? Propose a bounded red/green test
    ladder that cannot be satisfied by comments or disconnected fixtures.

13. Are any current T0 requirements stronger than necessary for honest origin
    binding? If so, identify the exact requirement, explain why, and give a
    kernel- or structure-checked replacement. Do not merely recommend dropping
    provenance or exactness.

14. Please provide stop conditions that distinguish an architecture failure
    from an overlay-generation bug or ordinary Lean elaboration error.

15. If you believe T0 should no longer block the A-prime theorem lane, explain
    the formal reason and what weaker accepted prerequisite would preserve the
    programme's anti-theatre guarantees. Otherwise confirm the ordering.

## 17. Requested response format

Please structure the response as:

1. **Diagnosis** — the central mistake in both implementations.
2. **Recommended architecture** — one primary design and ranked alternatives.
3. **Compile-ready core types and signatures** — Lean 4.24 code where possible.
4. **Worklist and nested-call threading** — precise control/data flow.
5. **Binder-safe expression representation** — precise algorithm and types.
6. **Declaration identity seam** — returned/checked/installed comparison.
7. **Producer/checker and publication boundary** — Lean versus Python.
8. **Minimal synthetic fixture** — first compilable test.
9. **Bounded implementation plan** — red/green stages and hard stop conditions.
10. **Trust/claim analysis** — what the result would and would not establish.
11. **Answers to the fifteen questions** — mapped explicitly.
12. **Paste-ready repair work order** — suitable for a fresh Luna lane.

Where the repository's exact APIs must be inspected before asserting code,
mark that as a verification step rather than inventing an API. We prefer a
small design that compiles over an ambitious schema that exists only in
comments.

## 18. Non-negotiable trust and process constraints

- No post-hoc parser of pretty output or generated product source called an
  execution trace.
- No `reprStr`, `toString`, source location, pointer, or hash as expression
  identity.
- No process-global mutable observer state.
- No fabricated `.done` event for a thrown failure.
- No change to the returned product expression.
- No unchecked declaration installation or unsafe proof escape.
- No `sorry`, `admit`, new axioms, `native_decide`, or external solver/model as
  proof.
- No weakening of product hypotheses or Isolation-A.
- No `.prop = .exec` assumption.
- No claim that a prefix is a complete CEK trace.
- No resource-compliance claim using the rejected Wave-10R wrapper.
- Every eventual Lean/Lake/preparation command must have a hard timeout.
- The exact bank-09 replay remains capped at two heavyweight commands, 300
  seconds each, and must not begin before source/design acceptance.
- No push, deployment, or attribution trailers.

## 19. Most useful repository files

Primary architecture and failure evidence:

- `scripts/blaster_prep_cek.patch`
- `scripts/run_blaster_manifest.sh`
- `scripts/test_blaster_prep_cek_patch.sh`
- `lode/critical-review/bank09-cek-trace-2026-08-09/README.md`
- `lode/FABLE5-BANK09-CEK-HELP-2026-08-09.md`
- `lode/FABLE5-BANK09-CEK-RESPONSE-2026-08-10.md`
- `lode/WORK-ORDER-BANK09-BT1-RESIDUAL-PILOT-2026-08-10.md`

Exact preserved anchor:

- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/Prepared.lean`
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/Prepared.olean`
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/Prepared.trace`
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/bank09-prop-body.repr.gz`
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/manifest.json`
- `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/lake-manifest.json`

Proof-side context that must remain blocked until T0 acceptance:

- `test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean`
- `test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean`
- `test/blaster_bank09_deep_pin/PinnedConversion.lean`
- `test/blaster_bank09_deep_pin/PreparedComposed.lean`
- `scripts/cabol_residual_eq_lemmas.lean.fragment`
- `scripts/cabol_cek_runsteps_succ.lean.fragment`

Rejected implementation, for forensic inspection only:

- worktree `/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r2`
- `/tmp/WO-B-T0-BANK09-PREFIX-EMITTER-R2-20260810.md`
- `/tmp/WO-B-T0-BANK09-PREFIX-EMITTER-R2-REPAIR-20260810.md`

The rejected worktree must not be copied or integrated as product code.

## 20. Bottom line

The bank-09 semantic route is not newly falsified. We failed earlier, at a
diagnostic infrastructure prerequisite. The real specialized worklist seam is
available, and independent architecture review believes an observational
prefix can be collected without changing the product expression. What we do
not yet have is a small, compilable implementation that preserves binder and
producer provenance and emits something its own validator can accept.

Please help us replace the ambitious, disconnected overlay with the minimum
correct origin-bound design. The most valuable answer is not another broad CEK
proposal; it is a precise Lean 4.24 implementation skeleton and a bounded first
fixture that makes theatrical success impossible.
