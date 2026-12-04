# Architecture response: bank-09 residual congruence after the CEK suspension

**Prepared:** 2026-08-10

**Responds to:** `lode/FABLE5-BANK09-CEK-HELP-2026-08-09.md`

**Scope:** architecture and proof strategy. This document records no new
bank-09 theorem, product commitment, Universal Lift result, free-leaf result,
or `.prop`/`.exec` bridge.

## 1. Diagnosis

The first residual helper is not the real semantic obstruction. On the
representative and pin sides, the immutable imported product root should reduce
from

```lean
cabolRunDataListOpResidual 9776 stack 2 (x :: xs)
```

to

```lean
cabolContinueValue 9776 stack (VCon (Const.Bool false))
```

using the existing kernel theorem
`cabolRunDataListOpResidual_null_cons`. The difficult object is the remaining
large, context-bearing CEK continuation. Earlier attempts either presented it
to Lean as one enormous declaration, manually peeled thousands of CEK steps,
or required a complete Halt/Error trace. All three proof surfaces are larger
than the exact congruence theorem needs.

The smallest promising route is a **proof-producing, named partial evaluator
for the reachable helper/continuation fragment**. It should derive transparent
cutpoints from the untouched imported `.prop`, execute only bounded concrete
CEK chunks using existing proved equations, preserve symbolic Boolean guards,
and have Lean check every state equality or success-equivalence. This is a
hybrid of helper refinement and post-hoc named factoring. It is materially
smaller than a symbolic CEK and materially stronger than ceremonial naming.

## 2. Current boundary

Nothing in this response changes the durable claims:

- `productClosed = 24/24` under the existing corpus claim;
- residual Universal Lift remains `6/7`;
- bank-09 Universal Lift remains `trusted-digest-only`;
- bank-09 free leaf remains `hard-deferred-by-proof`;
- Wave-9/H1 remains `DEFERRED`, not falsified;
- Lane C remains not created;
- a genuine complete product CEK trace remains absent;
- symbolic CEK remains not started; and
- `.prop`/`.exec` correspondence remains absent.

The current ordered ledger is also accurate:

- `B-T0` is active but worker-blocked;
- `B-T1` is programme-blocked on accepted B-T0 evidence; and
- `B-C1` is blocked on B-T1.

The existing B-T0 worktree is tracked-clean. Its three recorded Luna attempts
did not produce implementation work: one Copilot dispatch was rejected for
monthly quota, one Codex dispatch inspected the repository but produced no
response, patch, or commit, and a final Codex dispatch hit its usage limit.
This is an implementer-availability boundary, not evidence against the B-T0
design or the later proof architecture.

## 3. Ranked recommendation

### 3.1 For the exact 3x2 theorem

1. **Candidate F: A + D as staged proof-producing partial evaluation.**
   Factor the imported root and continuation into checked names, cross the
   NullList helper with the existing theorem, evaluate concrete CEK structure
   in small chunks, and retain checked symbolic branches. Derive a common
   ten-gate summary from the product residual; do not hand-author it as a
   premise.

2. **Candidate A: proof-carrying helper refinement.** This is necessary and
   sound, but the first helper equation is already the easy part. Without
   continuation staging, it merely exposes the same `runSteps` cliff.

3. **Candidate D: post-hoc named factoring.** This remains untested on the real
   anchor and is useful for making the root equation and intermediate
   cutpoints cheap. Naming alone does not reduce a 9,776-fuel continuation.

4. **Candidate E: source-gate predicate.** Its pure congruence theorem is
   straightforward. Its legitimacy depends entirely on deriving and proving
   the product-to-predicate bridge. A manually written truth table on both
   sides would be model theatre.

5. **Candidate B: resumable `terminal | suspend` worklist.** This is useful
   general infrastructure and the right conceptual repair for overloaded
   `.done`. It is more invasive than the exact theorem requires and needs an
   erasure/refinement theorem if it changes preparation.

6. **Candidate C: full symbolic CEK.** Reserve this for measured evidence that
   the reachable helper/builtin fragment cannot be handled compositionally.
   It is currently disproportionate.

For general infrastructure, semantic breadth is roughly `C > B > D > A > E`;
cost-adjusted near-term value is `B > D > A > C > E`. That general ranking
must not override the theorem-specific one.

### 3.2 The out-of-the-box formulation

Treat the continuation as a **certified residual zipper** rather than as a
term to normalize all at once. Each generated checkpoint records:

- the exact input state and remaining fuel;
- an exact output state or checked symbolic branch;
- a theorem equating the relevant `runSteps` computations, or equating only
  their `isSuccessful` classifications where whole-state equality is
  unnecessary;
- the helper/frame/builtin equation used; and
- a strict progress fact: fuel decreases or a recorded suspension is
  discharged.

The generator is untrusted. Its output is accepted only when ordinary safe
Lean declarations and their theorems kernel-check. This is partial-evaluation
correctness by composition, not a second evaluator trusted alongside the
product.

## 4. B-T0 ordering

There are two different answers.

**Programme answer:** B-T0 comes first. The durable ledger explicitly blocks
B-T1 on independently accepted origin-bound prefix evidence. Do not bypass
the Luna worker block by implementing B-T1 in the controller.

**Logical answer:** B-T0 is not a proof premise. A trace, JSON artifact, and
hash cannot establish product semantics. The imported declaration and kernel
helper equations are sufficient to state a refinement theorem. B-T0 supplies
authoritative suspension provenance and a reachable-fragment inventory; it
must remain untrusted diagnostic evidence.

If the programme later permits a proof-only feasibility spike before B-T0 is
implemented, limit it to the observation-decomposition and exact root/helper
equations described below. Such a spike cannot advance B-T1, H1, or Lane C.

## 5. Smallest two-sided theorem ladder

The names below are illustrative. Every RHS definition representing product
syntax must be derived from the imported `DefinitionVal.value`; the generator
must never manufacture both sides of an equality.

```lean
abbrev bank09Rep (b0 b1 w : Integer) : ScriptContext :=
  bank09Representative3x2Ctx b0 b1 w

abbrev bank09Pin (b0 b1 w : Integer) : ScriptContext :=
  bank09_pin_of (bank09Rep b0 b1 w)
```

### 5.1 Prove the observation boundary before touching CEK

First prove the eight apparently fixed component equations individually, then
the decomposition:

```lean
theorem bank09_rep_input_balance :
    (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)).accountInputBalance =
      some b0 := by ...

theorem bank09_pin_input_balance :
    (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)).accountInputBalance =
      some b0 := by ...

theorem bank09_rep_output_balance :
    (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)).accountOutputBalance =
      some b1 := by ...

theorem bank09_pin_output_balance :
    (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)).accountOutputBalance =
      some b1 := by ...
```

These exact equations, rather than a generic type check, establish the balance
specialization on both contexts. Then prove:

```lean
theorem bank09_rep_pin_obs_iff_attacker
    (b0 b1 w : Integer) :
    bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w) ↔
      (bank09ProgramObs.ofContext
          (bank09Rep b0 b1 w)).attackerPayments =
      (bank09ProgramObs.ofContext
          (bank09Pin b0 b1 w)).attackerPayments := by
  ...
```

Static inspection strongly indicates this statement is true: the first eight
observations are fixed by representative/pin construction, while the
representative treats the 1,000-lovelace bank continuation as the attacker
payment and the pin creates a dedicated attacker output. Do not promote that
inspection to a fact until the small theorem builds under a short cap.

If the attacker-only equivalence fails under the cap, classify this
decomposition sub-gate DEFERRED, retain the entire `hObs`, and continue to the
independent root-factoring gate. It is a proof-context optimization, not a
semantic prerequisite. Even if it passes, prefer transporting the final
summary with the full equality instead of clearing `hObs` before a heavy
tactic.

### 5.2 Expose the imported root exactly once

```lean
noncomputable def Bank09Root.stack (ctx : ScriptContext) : Stack := ...
noncomputable def Bank09Root.inputs (ctx : ScriptContext) : List Data := ...

theorem bank09_product_root (ctx : ScriptContext) :
    CabolBlaster.Prepared.
        applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx =
      cabolRunDataListOpResidual 9776
        (Bank09Root.stack ctx) 2 (Bank09Root.inputs ctx) := by
  rfl
```

The definitions on the RHS must be exact projections/factors of the imported
body. Validate the source FQN, owning module, safety, levels, type, and absence
of metavariables or loose bound variables before emission.

### 5.3 Establish exact nonempty spines independently

```lean
theorem bank09_rep_inputs_cons (b0 b1 w : Integer) :
    Bank09Root.inputs (bank09Rep b0 b1 w) =
      Bank09Root.repHead b0 b1 w :: Bank09Root.repTail b0 b1 w := by
  ...

theorem bank09_pin_inputs_cons (b0 b1 w : Integer) :
    Bank09Root.inputs (bank09Pin b0 b1 w) =
      Bank09Root.pinHead b0 b1 w :: Bank09Root.pinTail b0 b1 w := by
  ...
```

### 5.4 Cross the residual helper on both product sides

```lean
theorem bank09_rep_root_continue (b0 b1 w : Integer) :
    product.prop (bank09Rep b0 b1 w) =
      cabolContinueValue 9776
        (Bank09Root.stack (bank09Rep b0 b1 w))
        (CekValue.VCon (Const.Bool false)) := by
  rw [bank09_product_root, bank09_rep_inputs_cons,
      cabolRunDataListOpResidual_null_cons]

theorem bank09_pin_root_continue (b0 b1 w : Integer) :
    product.prop (bank09Pin b0 b1 w) =
      cabolContinueValue 9776
        (Bank09Root.stack (bank09Pin b0 b1 w))
        (CekValue.VCon (Const.Bool false)) := by
  rw [bank09_product_root, bank09_pin_inputs_cons,
      cabolRunDataListOpResidual_null_cons]
```

Here `product.prop` abbreviates only the exact imported, origin-qualified FQN.
It must not introduce a local replacement.

### 5.5 Derive a shared product summary

The partial evaluator should derive a transparent summary that preserves both
`Option Integer` observations, the redeemer's expected-before/after values,
and all ten ordered rejection gates:

```lean
def Bank09Summary.accept
    (expectedBefore expectedAfter : Integer)
    (obs : bank09ProgramObs) : Prop := ...
```

The hard bridge theorems are:

```lean
theorem bank09_rep_continue_success_iff
    (b0 b1 w : Integer) :
    isSuccessful
      (cabolContinueValue 9776
        (Bank09Root.stack (bank09Rep b0 b1 w))
        (CekValue.VCon (Const.Bool false))) ↔
    Bank09Summary.accept b0 b1
      (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)) := by
  -- checked chain of named continuation cutpoints
  ...

theorem bank09_pin_continue_success_iff
    (b0 b1 w : Integer) :
    isSuccessful
      (cabolContinueValue 9776
        (Bank09Root.stack (bank09Pin b0 b1 w))
        (CekValue.VCon (Const.Bool false))) ↔
    Bank09Summary.accept b0 b1
      (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)) := by
  -- independently tied to the pin side
  ...
```

The summary congruence is then intentionally small:

```lean
theorem bank09_summary_congr
    (b0 b1 w : Integer)
    (hObs : bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w)) :
    Bank09Summary.accept b0 b1
        (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)) ↔
    Bank09Summary.accept b0 b1
        (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)) := by
  unfold bank09ObsEq at hObs
  rw [hObs]
```

### 5.6 Close only by rewriting both imported sides

```lean
theorem bank09_product_success_congruence_3x2
    (b0 b1 w : Integer)
    (hObs : bank09ObsEq (bank09Rep b0 b1 w) (bank09Pin b0 b1 w)) :
    isSuccessful (product.prop (bank09Rep b0 b1 w)) ↔
    isSuccessful (product.prop (bank09Pin b0 b1 w)) := by
  rw [bank09_rep_root_continue, bank09_pin_root_continue,
      bank09_rep_continue_success_iff,
      bank09_pin_continue_success_iff]
  exact bank09_summary_congr b0 b1 w hObs
```

This structure makes the origin bridge, CEK refinement, and use of `hObs`
separate and auditable.

## 6. Bounded experiment and route falsifiers

Run the proof experiment only after the accepted programme prerequisite.

### Gate 0: proof-clean observation seam

- Prove the eight fixed component equations, including exact
  `some expectedBefore` / `some expectedAfter` equations on both contexts.
- Attempt the attacker-only decomposition under a two-command, 120-seconds-per-
  command, 200-seconds-cumulative cap.
- If the decomposition does not close, mark this sub-gate DEFERRED, retain full
  `hObs`, and continue to root factoring; it is not a root-proof prerequisite.

### Gate 1: root factoring

- Emit only `Bank09Root.stack`, `Bank09Root.inputs`, and
  `bank09_product_root`.
- At most four heavyweight invocations, 180 seconds each and 600 seconds
  cumulative.
- Pass only with a fresh kernel equality against the imported FQN.
- Stop if the emitter shadows or recreates the LHS, derives both sides, or the
  equality fails after one diagnosed revision.

Failure here is evidence that ordinary post-hoc naming is not buying a useful
proof surface. It is `DEFERRED`, not falsification of the target theorem.

### Gate 2: two-sided helper crossing

- Prove both nonempty-spine equations and both `root_continue` theorems.
- Mutate a spine to `[]`; the false-result theorem must fail or select the
  `Bool true` branch.
- Mutate a reachable stack term while the imported LHS and target remain
  fixed; kernel equality must fail.
- Stop if either side cannot cross the helper independently.
- At most four heavyweight invocations, 180 seconds each and 600 seconds
  cumulative.

### Gate 3: continuation pilot

- No new full symbolic CEK.
- At most 1,024 proven CEK fuel decrement on any root-to-leaf path, separately
  for each side. A shared prefix is charged once per side; after a symbolic
  branch, each successor path has its own 1,024 ceiling.
- At most 32 named checkpoints.
- At most 16 symbolic branch nodes.
- At most 4 MiB generated Lean source.
- At most six heavyweight invocations, 240 seconds each and 1,200 seconds
  cumulative.
- Every checkpoint must reduce remaining CEK fuel or discharge a recorded
  helper suspension.

A scoped pilot pass requires the original residual-helper occurrence to be
eliminated, positive checked fuel decrease on both sides, and a named real
bank-09 observation/gate boundary on both representative and pin sides.
Expression size and depth must be recorded but need not decrease. It does not
close B-T1.

Stop `DEFERRED` on the first unsupported helper/builtin, cap crossing,
superlinear branch duplication, checkpoint failure after one diagnosed
revision, or 1,024 steps without a stable gate boundary.

Measured route selection follows from that first frontier:

- repeated ordinary helper suspensions favour a small resumable residual
  semantics (Candidate B);
- guarded branch explosion before early gates is evidence for a reified
  symbolic tree (Candidate C);
- kernel elaboration of even tiny named equalities failing under the cap means
  naming alone is not useful; and
- a summary authored from source before the product bridge is an immediate
  rejection, not progress.

The P0-P3 ledger has an overall ceiling of 16 heavyweight charges and 2,600
seconds cumulative elapsed time. Every Lean, Lake, preparation, proof, or
generated-code invocation is one charge, including invocations hidden in a
script and malformed requests. Stage ceilings and the overall ceiling both
apply; reaching either stops the experiment. Do not bundle commands to evade
the count.

Do not expand pilot caps in place. A pass justifies a separately reviewed
completion lane based on measured counts.

## 7. Trust and axiom boundary

- The partial evaluator, extractor, trace, JSON, hashes, canonicalizer, and
  dispatcher output are untrusted.
- They may generate Lean definitions and theorem declarations. Lean's kernel
  must check every equality and success-equivalence.
- Use only safe checked declarations; never `addDeclWithoutChecking`.
- Inspect the source through `getConstInfoDefn`; prove its owning module with
  `findModuleOf?`; reject current-module/shadowed sources, unsafe declarations,
  bad level instantiation, metavariables, and loose variables.
- Hashes are lookup buckets and provenance only. Recheck exact normalized
  structure on every hit.
- Collect axioms for every named state, root equality, bridge theorem, summary
  theorem, checked-DAG theorem, and final theorem.
- Require every axiom set to be a subset of
  `{propext, Classical.choice, Quot.sound}`.
- Reject `sorry`, `admit`, new axioms, unsafe proof escapes,
  `native_decide`, native reduction oracles, new `blasterProven` acceptance,
  generated full/source hypotheses, and external solver acceptance.
- Use hard wall-clock limits. The rejected Darwin descendant wrapper remains
  barred from aggregate-RSS compliance claims.

The critical trust fact is the composition of small kernel theorems. Neither
body hashes nor a committed DAG can replace it.

## 8. Existing artifacts to reuse unchanged

Reuse these as inputs, not as claims beyond their accepted scope:

- the preserved Stage-0 `Prepared.lean`, `Prepared.olean`, body representation,
  provenance trace, manifest, and pinned revisions;
- `cabolRunDataListOpResidual_null_cons` and
  `cabolContinueValue_eq`;
- the proved `runSteps` successor, frame, eight-step `IfThenElse`, data/list,
  pair, integer, force, and `ifBound` cutpoint lemmas;
- the proof-clean representative/pin definitions and closed observation
  witness;
- the generic typed decision-DAG checker, including exact `Option Integer`
  handling;
- the synthetic content-stable committed-root extractor qualification; and
- the existing B-T0 work order and clean isolated lane when Luna capacity is
  available.

Do not reuse the rejected Wave-10R wrapper, failed named-root implementation,
synthetic commitment as a product commitment, historical scratch theorem as a
landed fact, or a prior `blasterProven` result as a new acceptance shortcut.

## 9. Requirements to replace, not weaken

Several earlier gates are stronger than the exact theorem needs:

| Earlier requirement | Kernel-checked replacement |
|---|---|
| Complete Halt/Error execution trace | Product-derived `isSuccessful` equivalence |
| Whole-state equality at every semantic boundary | State equality where cheap; checked success-equivalence where sufficient |
| Byte-identical refined RHS | Equality/refinement theorem from the untouched imported anchor |
| Every observation remains a live specialized dependency | Live dependency or a checked component-specialization equation |
| Deleting `hObs` makes a tactic fail | Explicit transport through `hObs` plus a concrete kernel counterexample to unconditional congruence |

The likely countercontrol is `balBefore = 0`, `balAfter = 0`, and
`withdrawn = 1001`: the representative's 1,000-lovelace bank output should
fail the attacker threshold while the pin's dedicated output should pass.
This is only a hypothesis until proved through the product-derived bridge.

Byte identity remains mandatory for B-T0 because its promise is
non-interfering observation of the original preparation result. It is not the
right semantic gate for a deliberately refined B-T1 RHS.

## 10. Checked decision-DAG connection

The minimum trustworthy connection is not “JSON hash equals commitment.” It
has this semantic shape:

```lean
theorem bank09_product_success_iff_checked
    (before after withdrawn : Integer)
    (ctx : ScriptContext) :
    isSuccessful (product.prop ctx) ↔
      evaluateChecked
          (bank09CheckedCertificate before after)
          (bank09ObservationEnvironment ctx) =
        some Verdict.success
```

It should factor through the product-derived `Bank09Summary.accept`.
`expectedBefore` and `expectedAfter` remain explicit typed parameters even
though the working observation record has nine fields.

A serialized DAG is accepted only after Lean:

1. materializes it as a typed `Certificate` value;
2. computes and proves `checkCertificate cert = .ok checked`;
3. proves `evaluateChecked checked` agrees with the product-derived summary;
4. composes that result with both imported-product bridge theorems; and
5. collects the resulting axioms.

The fixed commitment and canonical hash remain excellent provenance and
mutation controls. They are not the semantic trust boundary.

## 11. Symbolic CEK decision gate

A symbolic CEK is still overkill unless the bounded continuation pilot shows
one of these first blockers:

- symbolic branch growth exceeds the fixed node cap before useful gate
  cutpoints;
- the same symbolic CEK states recur and ordinary named factoring cannot share
  them safely; or
- the reachable helper family requires a uniform semantics whose individual
  refinement lemmas are demonstrably non-compositional.

If that happens, the first implementation must remain a pure reified tree
semantics with `SymTy`, typed `SymExpr`, `Valuation`, `SymValue`, `SymEnv`,
`SymFrame`, `SymStack`, `SymState`, and `SymTree`, followed by
`symStep_sound` and fuel-inductive `symRun_sound`. Path pruning, memoization,
hash-consing, and worklists come later with separate refinement theorems.

Even a correct symbolic CEK does not establish `.prop = .exec`. That bridge
still requires ScriptContext conversion, pinned program/initial-state
correspondence, every reachable builtin and residual helper, and a final result
connection to the independently imported product declaration.

## 12. Recommended execution packet

The paste-ready work order is maintained separately at:

```text
lode/WORK-ORDER-BANK09-BT1-RESIDUAL-PILOT-2026-08-10.md
```

It is intentionally gated on independent B-T0 acceptance and requires Luna as
the implementation workhorse through a reviewing middle-manager. The
controller must not implement the lane merely because Luna quota is currently
exhausted.

## Bottom line

Do not build a new symbolic CEK yet. Finish the honest B-T0 prefix emitter,
then run one tightly bounded two-sided proof-producing residual-refinement
pilot. The first accepted theorem should not be the final congruence theorem;
it should be the exact imported product root reduced through the NullList
helper on both representative and pin sides. The first meaningful pilot
success is a checked named continuation cutpoint at a real bank-09 gate. Only
measured failure there can justify the larger symbolic architecture.
