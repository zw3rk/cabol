# Fable5 assistance brief: bank-09 residual congruence and CEK boundary

**Prepared:** 2026-08-09

**Repository:** CABOL (`cabol`)

**Controller branch:** `audit/2026-06-17-findings`

**Controller HEAD observed when this brief was started:**
`fa9196b4e0e6387e4ccbda8cd595df6be71f0f59`

**Formal stack:** Lean 4.24.0, Blaster, PlutusCore UPLC/CEK,
CardanoLedgerApi V3

**Request:** architecture and proof-strategy help, not a claim of completion

## 1. Executive summary

We are trying to prove a small, exact observation-congruence theorem for one
bank-09 transaction arrangement. We are **not** trying to prove arbitrary
`ScriptContext` congruence, a new corpus closure, or full CEK correctness.

Several prerequisites are already solid:

- the product proposition is independently generated and kernel checked;
- a definitional product-at-pin composition bridge builds;
- the representative three-input/two-output observation premise is inhabited;
- a generic typed decision-DAG checker supports all nine observations,
  including two `Option Integer` values;
- a generic extractor has a separately committed, content-stable transitive
  root for its **synthetic qualification fixture** and rejects fully recomputed
  structural mutations, while product mode still rejects; and
- the explicit worklist removed the formerly observed exit-134 stack abort on
  the measured bank-09 `PreparedDeep` path, although that path still exceeds
  its wall-clock cap.

The missing connection is between the **untouched imported product `.prop`**
and a complete branch/terminal representation that the checker can consume.

The latest attempt found a sharper architectural obstruction. The exact
preserved bank-09 `.prop` body is rooted at:

```text
PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual
```

with remaining fuel `9776`. The specialized meta-level CEK worklist emits this
nonterminal residual helper as `.done`. Thus `.done` means “specialized
preparation stops here and returns residual syntax,” not necessarily “the CEK
has reached `State.Halt` or `State.Error`.” Instrumenting the worklist can
faithfully trace the computation prefix, but it cannot observe the later
branches and terminals inside the residual helper.

We need Fable5's help choosing and designing the smallest sound bridge past
this boundary. The main candidate is a **proof-carrying residual-helper
refinement**, possibly much smaller than a full symbolic CEK. A genuinely
reified symbolic residual/CEK semantics is the larger fallback. We want a
ranked recommendation, concrete Lean theorem shapes, and an implementation
sequence with falsifiable gates.

The live full-completion ledger names the ordering explicitly:

- `B-T0` (active): an origin-bound worklist-prefix artifact which terminates
  honestly at the typed helper suspension;
- `B-T1` (blocked on `B-T0`): proof-carrying helper refinement or genuinely
  reified symbolic residual semantics; and
- `B-C1` (blocked on `B-T1`): the actual checker/extractor/semantic connection
  and exact congruence result.

## 2. What bank-09 is

The fixture is:

```text
test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol
```

It models a twin-bank double-satisfaction defect. The representative exploit
shape contains:

- inputs: `[bank, bank, account]`;
- outputs: `[bank-and-attacker-payment, account]`.

The generated product proposition has fully qualified name:

```lean
CabolBlaster.Prepared.
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
```

and type:

```lean
CardanoLedgerApi.V3.ScriptContext →
  PlutusCore.UPLC.CekMachine.State
```

`isSuccessful` classifies the resulting CEK state. The exact product
PROCEDURE has ten ordered rejection gates over nine working observations. The
two balance gates also depend on the redeemer's expected-before and
expected-after values, so “nine observations” must not be mistaken for “nine
predicates.”

## 3. Exact theorem we want

The target is deliberately scoped to three free Integer parameters and the
one representative arrangement:

```lean
theorem bank09_product_success_congruence_3x2
    (balBefore balAfter withdrawn : Integer)
    (hObs : bank09ObsEq
      (bank09Representative3x2Ctx balBefore balAfter withdrawn)
      (bank09_pin_of
        (bank09Representative3x2Ctx
          balBefore balAfter withdrawn))) :
    (isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09Representative3x2Ctx
            balBefore balAfter withdrawn)) ↔
     isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09_pin_of
            (bank09Representative3x2Ctx
              balBefore balAfter withdrawn))))
```

The observation boundary is exactly:

```lean
structure bank09ProgramObs where
  bankInputs : Integer
  bankOutputs : Integer
  accountInputs : Integer
  accountOutputs : Integer
  accountInputTokens : Integer
  accountOutputTokens : Integer
  accountInputBalance : Option Integer
  accountOutputBalance : Option Integer
  attackerPayments : Integer
```

and:

```lean
def bank09ObsEq (lhs rhs : ScriptContext) : Prop :=
  bank09ProgramObs.ofContext lhs = bank09ProgramObs.ofContext rhs
```

There is a closed non-vacuity witness:

```lean
theorem bank09_obs_eq_3x2_witness :
    bank09ObsEq
      (bank09Representative3x2Ctx 0 0 1)
      (bank09_pin_of
        (bank09Representative3x2Ctx 0 0 1)) := by
  rfl
```

The current heavy probe projects only `attackerPayments` from `hObs`, clears
the full equality, and calls Blaster:

```lean
have hPay := congrArg bank09ProgramObs.attackerPayments hObs
clear hObs
blaster (timeout: 120)
```

The proof-clean base and witness build. The final theorem does not close under
the bounded run. Earlier warm runs timed out at the sole final Lean job after
180 seconds. This is **DEFERRED**, neither Valid nor Falsified.

One question for Fable5 is whether projecting only `attackerPayments` reveals
the correct minimal cutpoint—because the other eight observations are
definitionally fixed by the representative/pin construction—or merely throws
away useful equality information before the residual is normalized.

## 4. Exact preserved product anchor

The preserved specialized Stage-0 anchor is immutable evidence rather than a
freshly regenerated substitute.

| Property | Value |
|---|---|
| declaration | `CabolBlaster.Prepared.applied_bank_09_twin_bank_double_satisfaction_defect.prop` |
| type | `ScriptContext → CekMachine.State` |
| expression tree size | 13,645 |
| approximate depth | 146 |
| body representation bytes | 4,456,457 |
| body representation SHA-256 | `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917` |
| `Prepared.olean` SHA-256 | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` |
| baseline axioms | `{propext, Classical.choice, Quot.sound}` |

Pinned dependency revisions:

| Dependency | Revision |
|---|---|
| PlutusCore | `0cc9b4604afc33eb3df9c1d44faeeadf63044869` |
| Blaster | `402f6d22c1fc42e6e26255faac77e15b2450e4ab` |
| CardanoLedgerApi | `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0` |
| Lean | `leanprover/lean4:v4.24.0` |

The preserved body is a lambda over `ctx` whose root application is
`cabolRunDataListOpResidual` with fuel `9776`. Literal inventory of the exact
body representation:

| Fully qualified head text | Occurrences |
|---|---:|
| `cabolRunDataListOpResidual` | 1 |
| `CekMachine.State.Halt` | 0 |
| `CekMachine.State.Error` | 0 |
| `CekMachine.State.Eval` | 0 |
| `CekMachine.State.Return` | 0 |

This does not say that the helper can never evaluate to Halt/Error. It says
the returned product body is residual syntax at the helper boundary, not a
materialized Halt/Error decision graph.

## 5. Relevant preparation architecture

The exact preparation call path is:

```text
generated #prep_uplc ... spendingInputs 10000
  -> PlutusCore.UPLC.PreProcess.preprocessImp
  -> cabolOptimizePrepWithSpecializedCek
  -> cabolOptimizePrepSpecialized
  -> cabolRunCek
  -> cabolRunCekStep and nested cabolRunCek calls
  -> checked declaration registration
```

The specialized evaluator's action type is:

```lean
inductive cabolCekAction where
  | done (result : Expr)
  | next (remaining : Nat) (state : Expr)
  | branch (condition : Expr) (onTrue onFalse : cabolCekAction)
```

It uses an explicit worklist and join frames:

```lean
inductive cabolCekWork where
  | run (action : cabolCekAction)
  | join (condition : Expr)
```

At the worklist dispatcher, `.branch` schedules both successors and a join;
the join reconstructs a conditional state expression. This removed the old
native-stack abort on the pinned dependency.

The critical unknown-Data-list branch is:

```lean
partial def cabolRunDataListOp
    (remaining : Nat) (stack xs : Expr) (op : String) :
    TermElabM cabolCekAction := do
  match (← cabolListViewOf xs) with
  | .cons h t => ...
  | .nil => ...
  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError ...
      return .done
        (cabolMkResidualOp ``cabolRunDataListOpResidual
          remaining stack opCode xs)
```

The returned helper is:

```lean
@[irreducible] def cabolRunDataListOpResidual
    (remaining : Nat)
    (stack : CekMachine.Stack)
    (op : Nat)
    (xs : List PlutusCore.Data.Data) : CekMachine.State :=
  match op, xs with
  | 0, x :: _ =>
      cabolContinueValue remaining stack
        (CekValue.CekValue.VCon (UPLC.Term.Const.Data x))
  | 1, _ :: rest =>
      cabolContinueValue remaining stack
        (CekValue.CekValue.VCon
          (UPLC.Term.Const.ConstDataList rest))
  | 2, [] =>
      cabolContinueValue remaining stack
        (CekValue.CekValue.VCon (UPLC.Term.Const.Bool true))
  | 2, _ :: _ =>
      cabolContinueValue remaining stack
        (CekValue.CekValue.VCon (UPLC.Term.Const.Bool false))
  | _, _ => CekMachine.State.Error
```

For the exact bank-09 root, `op = 2` (`NullList`). The list is the encoded
transaction-input list. Before representative specialization it depends on
`ctx`; at the three-input representative/pin it has a nonempty concrete spine
with free Integer payloads.

The faithful trace seam is the worklist dispatcher at `.next`, returned
`.branch`, `.done`, and `.join`. A collector there can record the real
specialized-worklist prefix and prove it returns the identical Lean `Expr`.
It cannot see the later match inside `cabolRunDataListOpResidual`, because the
helper is returned rather than executed by that worklist.

## 6. Why this blocks the structured trace route

Wave-11C required all of the following for the exact product trace:

- every reachable `.branch`, both successors, every join, and every outcome;
- every `.done` leaf to be exactly `State.Halt` or `State.Error`;
- residual-helper applications, `Eval`, `Return`, unsupported fallback, or
  fuel exhaustion to stop the result as DEFERRED;
- exact trace-on/trace-off equality of the returned product body; and
- a second clean generation with identical canonical content.

The current product reaches `.done (cabolRunDataListOpResidual ...)`. Therefore:

1. Instrumenting the current seam yields a genuine but incomplete
   **worklist-prefix trace**.
2. Treating the residual helper as Error or as a terminal would be false.
3. Parsing the helper body after the fact would be structural interpretation,
   not an observed CEK execution trace.
4. Driving the helper inside preparation changes the residualization
   architecture and may change the exact `.prop` body, so equality with the
   preserved body can no longer be justified merely by byte identity.
5. If we change the preparation result, we need an explicit kernel-checked
   refinement/equality bridge from the untouched imported anchor to the new
   representation.

This is why the latest goal stopped before implementation. A fresh Sol-xhigh
architecture review found the boundary, and the controller independently
reproduced the body head and occurrence counts. No Luna dispatch or Lean/Lake
command was justified after the fail-fast gate.

## 7. What is already available below this boundary

### 7.1 A durable generic helper lemma and a historical root reduction

The repository has this durable generic theorem:

```lean
@[simp] theorem cabolRunDataListOpResidual_null_cons
    (remaining : Nat) (stack : Stack)
    (x : Data) (xs : List Data) :
    cabolRunDataListOpResidual remaining stack 2 (x :: xs) =
      cabolContinueValue remaining stack
        (CekValue.VCon (Const.Bool false)) := by
  unfold cabolRunDataListOpResidual
  rfl
```

It lives in `scripts/cabol_residual_eq_lemmas.lean.fragment` and is exercised
by the durable product-path demo.

Earlier scratch residual engineering also demonstrated the important
root-specific reduction:

```lean
cabolRunDataListOpResidual fuel stack 2
  (txInfoInputsToListData pin.txInfoInputs)
= cabolContinueValue fuel stack
    (VCon (Bool false))
```

because the pinned input list is nonempty. Applying this and the
`cabolContinueValue` bridge changes the goal to a `runSteps default` problem
starting from a `State.Return ... (Bool false)` with fuel 9776.

That stronger pin-specific reduction is recorded as GREEN in `lode/GAPS.md`,
but we have not identified a current committed named theorem/olean containing
that exact full equation. Fable5 should therefore treat it as reproducible
historical scratch evidence and use the durable generic `null_cons` lemma as
the accepted starting artifact. Productizing the exact pin-list spine theorem
would be an early gate, not an already completed deliverable.

This is promising: the first residual-helper boundary is not semantically
mysterious. What remains is a large continuation stack. Existing experiments
peeled CEK/runSteps layers, but single-declaration multi-thousand-step rewrites
were too costly or overflowed before full closure. The explicit worklist fixed
native stack safety but not the proof/elaboration cost.

### 7.2 Definitional product-at-pin composition

`PreparedComposed.lean` defines:

```lean
applied_bank_09_composed.prop balBefore balAfter withdrawn base :=
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
    (bank09DeepPinnedCtx balBefore balAfter withdrawn base)
```

and proves the equality to the product-at-pin expression with `delta` and
`Eq.refl`. This is a clean naming/composition bridge, but it does not further
residualize the product body.

### 7.3 Proof-clean representative and observation witness

`ObsCongruenceProbeBase.lean` contains no generated product theorem import.
Its definitions and `bank09_obs_eq_3x2_witness` build. Thus the premise is not
vacuous and the representative/pin mapping is usable independently of the
heavy theorem.

### 7.4 Typed decision-DAG checker

Wave-11A qualified a generic Lean checker with:

- seven `Integer` observations;
- two `Option Integer` observations;
- exact operations `int-add`, `int-sub`, `bool-and`, `bool-or`, `int-eq`,
  `int-lt`, and `option-int-eq`;
- all-nine transitive root dependency;
- exact Option controls: some/same, some/different, some/none, none/none;
- collision-safe exact structural rechecks;
- semantic and type mutation negatives; and
- authoritative per-theorem axiom accounting within
  `{propext, Classical.choice, Quot.sound}`.

This is a generic checker only. It is not connected to the product body.

### 7.5 Content-stable committed-root extractor

Wave-11B qualified a generic untrusted extractor. It canonicalizes the full
transitive typed decision DAG and compares it with a separate commitment.
Terminal and edge swaps with all local identities recomputed still
canonicalize, then fail only at the fixed commitment. Hashes are lookup/evidence
metadata, not the trust boundary.

The accepted commitment is intentionally a **synthetic fixture**. Production
mode still rejects with:

```text
genuine normalized CEK residual trace producer/artifact unavailable
```

The synthetic commitment must not be relabeled or overwritten as a bank-09
product commitment.

## 8. Other routes tried and their exact outcomes

These are separate boundaries. None should be conflated with the latest
residual-helper obstruction.

| Route | What happened | Honest status |
|---|---|---|
| Direct exact 3x2 theorem | Base/witness build; final theorem times out under bounded Blaster run | DEFERRED, not falsified |
| Ordinary product preparation | Historical optimizer path has a super-linear fuel cliff | Superseded for product prep by specialized CEK |
| Specialized product prep | Fuel-10000 `Prepared` builds quickly and reproducibly | PASS for product anchor |
| Single-prep product-at-pin composition | `PreparedComposed` builds; equality is definitional | PASS-SCOPED naming/bridge only |
| Deep second preparation for free leaf | Worklist avoids exit 134, but fuel-10000 `PreparedDeep` times out at 900s | hard-deferred-by-proof |
| Lower-fuel deep prep | Fuel ≤2000 builds, but the proof tuned to fuel 10000 fails at fuel 2000 | measured mismatch; no free-leaf claim |
| UniversalLift rebuild | Reaches `PinSpecModel` Valid, then final `UniversalLift` closure times out even at 2400s | rebuildable residual UL remains 6/7 |
| Wave-9 initial checker/extractor | Option types and root commitment were unsound/incomplete | repaired by Wave-11A/B |
| Proof-carrying named-root prototype | Synthetic prerequisite failed wrapper, equality, dependency, determinism, provenance, and axiom gates before bank-09 | hypothesis untested; no accepted code |
| Wave-10R wrapper retry | Pre-first-observation supervision failure leaked root plus escaped descendants | wrapper rejected; barred from resource claims |
| Wave-11C structured trace | Architecture review found `.done residual-helper`, making terminal-only completeness impossible | DEFERRED at Stage 0 |

## 9. What is not actually stuck

The broader corpus reports `productClosed = 24/24` under its existing
anti-fake-close registry. That does **not** mean this exact theorem, free-leaf
result, or live bank-09 UniversalLift rebuild is finished.

Current claim boundary:

- product corpus: `24/24 unchanged`;
- residual UniversalLift rebuild: `6/7`;
- bank-09 UniversalLift rebuild: `trusted-digest-only`;
- bank-09 free leaf: `hard-deferred-by-proof`;
- Wave-9 exact congruence: `DEFERRED`;
- H1: `DEFERRED; not falsified`;
- Lane C semantic connection: `not-created`;
- genuine product structured CEK trace: `absent`;
- symbolic CEK engine: `not-started`;
- `.prop`/`.exec` soundness bridge: `absent`.

The immediate problem is not product compilation and not generic checker
engineering. It is the proof-carrying semantic/refinement bridge past the
first residual-helper suspension.

## 10. Candidate architectures for Fable5 to assess

### Candidate A — proof-carrying residual-helper refinement

This appears to be the smallest plausible route.

The idea is to keep the untouched imported `.prop` on the left and prove
specific refinement equations for the residual helper and continuation. For
the representative/pin fragment, start with the already known `op = 2`,
nonempty-list theorem, then factor or stage the continuation into named,
checked definitions.

Possible theorem ladder:

```lean
theorem bank09_root_nullList_nonempty
    (balBefore balAfter withdrawn : Integer) :
    cabolRunDataListOpResidual 9776
      (bank09RootStack balBefore balAfter withdrawn)
      2
      (bank09RootInputs balBefore balAfter withdrawn)
    = cabolContinueValue 9776
        (bank09RootStack balBefore balAfter withdrawn)
        (VCon (Bool false)) := by
  ...
```

then:

```lean
theorem bank09_continue_false_refines_named
    (...) :
    cabolContinueValue 9776 stack (VCon (Bool false))
      = Bank09ResidualNamed.root ... := by
  ...
```

and finally:

```lean
theorem bank09_product_prop_at_representative_eq_named ... :
  applied_bank_09_twin_bank_double_satisfaction_defect.prop representative
    = Bank09ResidualNamed.rootRepresentative ... := by
  ...
```

That equality is necessary but not sufficient. The target compares the
representative and the pin. The ladder must also include the pin side:

```lean
theorem bank09_product_prop_at_pin_eq_named ... :
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
      (bank09_pin_of representative)
    = Bank09ResidualNamed.rootPin ... := by
  ...
```

and a checked semantic congruence theorem which genuinely consumes the
observation premise:

```lean
theorem bank09_named_success_congruence
    (hObs : bank09ObsEq representative (bank09_pin_of representative)) :
    (isSuccessful (Bank09ResidualNamed.rootRepresentative ...) ↔
     isSuccessful (Bank09ResidualNamed.rootPin ...)) := by
  ...
```

The exact target should then follow only by rewriting both imported product
sides through their checked equalities and applying this `hObs`-dependent
lemma. A mandatory negative must delete `hObs` and show that the congruence
theorem no longer builds.

The RHS must be derived from the imported LHS, not hand-authored from the
desired theorem. Every factoring/refinement step needs a kernel equality and a
strict structural progress measure. The question is whether helper-specific
equations plus named continuation cutpoints can avoid monolithic unfolding.

### Candidate B — a resumable/suspending specialized worklist

Refine the action type to distinguish:

```lean
| terminal (result : Expr)       -- exact Halt/Error
| suspend (kind : ResidualKind) (payload : Expr)
```

rather than overloading `.done`. Prove that resuming a recognized suspension
refines the returned residual helper. This would make the trace honest and
could incrementally cover the reachable helper family.

This is smaller than a general symbolic CEK if the reachable bank-09 fragment
has a small number of residual helpers. It is larger than Candidate A because
it changes the evaluator architecture. We need advice on whether the
refinement theorem can be made compositional and whether it can preserve or
replace the exact-body anchor responsibly.

### Candidate C — genuinely reified symbolic residual/CEK semantics

Build typed symbolic expressions, values, environments, frames, stacks, and
states, with a pure total step function returning a branch tree:

```lean
inductive SymTree (α : Type) where
  | leaf : α → SymTree α
  | ite : SymExpr .bool → SymTree α → SymTree α → SymTree α
```

and prove:

```lean
theorem symStep_sound (rho : Valuation) (s : SymState) :
  concretizeTree rho (symStep s) =
    CekMachine.step defaultVariant (concretizeState rho s)

theorem symRun_sound (fuel : Nat) (rho : Valuation) (s : SymState) :
  concretizeTree rho (symRun fuel s) =
    CekMachine.runSteps defaultVariant (concretizeState rho s) fuel
```

Only after these should worklists, sharing, hash-consing, path conditions, or
memoization be added with refinement proofs. This is semantically clean but a
large project. It additionally needs a bridge from symbolic `ScriptContext`
inputs through UPLC conversion to the exact imported `.prop`/CEK initial state.

We want Fable5 to say whether bank-09 genuinely needs this machinery or
whether the residual-helper fragment makes it unnecessary.

### Candidate D — proof-carrying post-hoc named factoring

Inspect the imported `DefinitionVal.value`, derive a transparent named RHS,
and prove:

```lean
theorem actual_product_prop_eq_named_root (ctx : ScriptContext) :
  importedProduct.prop ctx = Bank09Named.root ctx := rfl
```

or by small checked refinement equations where `rfl` is impossible.

A previous prototype did not test this hypothesis on bank-09 because its
synthetic prerequisite and resource wrapper failed first. Direct factoring is
therefore **untested**, not disproved. The concern is that the root residual
helper may simply move the same monolithic continuation under a name unless
factoring is paired with helper refinement.

### Candidate E — direct proof from source gates and observation equality

The exact source has ten rejection gates over the nine observations. One
could try to prove a source-level decision predicate invariant under
`bank09ObsEq`, then separately prove the imported product `.prop` equivalent
to that predicate on the representative fragment.

The first half should be conceptually simple; the second half is exactly where
we lack a non-theatrical product connection. We must not define the same
invented predicate on both sides or use the generated full/source hypotheses
as an assumption. We want to know if a compact, independently derived
procedure predicate plus a kernel connection at the residual-helper boundary
is feasible.

## 11. Questions for Fable5

Please answer these as concretely as possible.

1. **What is the smallest sound next architecture?** Rank Candidates A–E, or
   propose a better one. Separate “likely to close the exact 3x2 theorem” from
   “useful general infrastructure.”

2. **Can the existing `cabolRunDataListOpResidual ... op=2` nonempty-list
   equation be turned into a compositional refinement boundary?** If yes,
   provide exact Lean theorem shapes and the order in which they should be
   proved.

3. **How should `.done` be modeled?** Is an explicit `terminal | suspend`
   distinction sufficient, and what refinement invariant should relate a
   suspension to the residual expression returned by preparation?

4. **Can we keep the untouched product `.prop` as the theorem LHS while using
   a different residualized RHS?** Describe the kernel bridge required if the
   RHS is no longer byte-identical to the preserved body.

5. **Is the exact 4.45 MB body actually the wrong proof surface?** Suggest a
   principled cutpoint that remains definitionally or propositionally tied to
   the imported declaration without unfolding the entire continuation at
   once.

6. **Why does the exact probe project only `attackerPayments`?** Determine
   whether the other eight observation equalities are definitional for this
   representative/pin pair. Should the proof retain all of `hObs`, extract a
   different minimal subset, or prove a separate decomposition lemma?

7. **Can the ten source rejection gates be recovered from the residual helper
   and continuation without a full CEK engine?** If so, propose the fragment
   inventory and proof obligations.

8. **Would direct named-expression factoring materially help?** Identify
   which repeated subterms or continuation boundaries should be factored and
   what structural progress measure prevents ceremonial naming.

9. **What would falsify each proposed route quickly?** Give bounded red/green
   experiments that distinguish architecture failure from implementation or
   tactic failure.

10. **How should a future decision-DAG connection be proved?** The generic
    checker/extractor are already qualified, but normalization is untrusted.
    What minimal Lean theorem should connect raw residual semantics, a checked
    DAG, and `isSuccessful` without trusting JSON or a hash?

11. **Is a symbolic CEK overkill here?** If not, define the smallest reachable
    fragment and the first two soundness theorems. Explicitly list the
    ScriptContext→UPLC→initial-state bridge obligations.

12. **Is there an out-of-the-box alternative?** We are especially interested
    in proof by logical relations, partial evaluation correctness,
    normalization-by-evaluation, staged reflection, or a bisimulation at the
    residual-helper layer.

## 12. Requested form of Fable5's response

Please provide:

1. a one-paragraph diagnosis;
2. a ranked architecture recommendation with reasons;
3. the smallest proposed theorem ladder in Lean-like syntax;
4. a bounded implementation plan with explicit stop conditions;
5. the trust boundary and axiom story;
6. which existing artifacts can be reused unchanged;
7. which current requirement, if any, is unnecessarily strong and what
   kernel-checked replacement would preserve honesty; and
8. a paste-ready work order for the recommended next experiment.

Do not call a timeout falsification. Do not assume `.prop = .exec`. Do not
recommend unbounded Lean/Lake runs, `sorry`, new axioms, native oracles,
external solver acceptance, or a hand-authored model on both sides of the
target.

## 13. Non-negotiable trust and process constraints

- The imported product `.prop` must remain independently generated and
  origin-qualified.
- No Isolation-A or arrangement weakening.
- No generated full/source hypotheses as premises of the exact target.
- No empty residual, pure-ACCEPT close, model-leaf alias, or invented evaluator
  used on both sides.
- No `sorry`, `admit`, new axiom, unsafe declaration, `native_decide`, native
  oracle, `blasterProven` as a new acceptance shortcut, or
  `addDeclWithoutChecking`.
- JSON, hashes, traces, SMT models, and external CEK results are untrusted
  evidence, not Lean proofs.
- Exact structural equality must be rechecked after any hash lookup.
- Mutation negatives must hold the imported anchor and target fixed.
- The accepted axiom ceiling is
  `{propext, Classical.choice, Quot.sound}`.
- Every Lean/Lake/preparation command must have a hard wall-clock timeout.
- The rejected Wave-10R aggregate descendant-RSS wrapper may not be reused for
  a resource-compliance claim.
- No push or deployment.

## 14. Most useful files

Start with these:

```text
lode/FABLE5-BANK09-CEK-HELP-2026-08-09.md
lode/critical-review/bank09-cek-trace-2026-08-09/README.md
lode/critical-review/bank09-option-checker-2026-08-09/README.md
lode/critical-review/bank09-committed-root-2026-08-09/README.md
lode/critical-review/bank09-congruence-certificate-2026-08-08/README.md
lode/critical-review/bank09-freeleaf-2026-08-08/README.md
lode/critical-review/bank09-ul-2026-08-08/README.md
lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md
lode/critical-review/bank09-symbolic-cek-retry-2026-08-09/README.md
```

Core sources:

```text
scripts/blaster_prep_cek.patch
scripts/run_blaster_manifest.sh
scripts/extract_blaster_bank09_certificate.py
test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean
test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean
test/blaster_bank09_deep_pin/PinnedConversion.lean
test/blaster_bank09_deep_pin/PreparedComposed.lean
test/blaster_bank09_deep_pin/DecisionDagCore.lean
test/blaster_bank09_deep_pin/DecisionDagCommittedRoot.json
```

Preserved exact anchor:

```text
lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/
  Prepared.lean
  Prepared.olean
  Prepared.trace
  bank09-prop-body.repr.gz
  lake-manifest.json
  manifest.json
  lean-toolchain
```

Machine receipts:

```text
test/blaster_evidence/bank-09-wave9-congruence-certificate.json
test/blaster_evidence/bank-09-wave11-option-checker.json
test/blaster_evidence/bank-09-wave11b-committed-root.json
test/blaster_evidence/bank-09-wave11c-cek-trace.json
test/blaster_evidence/bank-09-freeleaf-wave7-trampoline.json
```

## 15. Minimal reproduction and inspection commands

These are read-only/lightweight except where a bounded target is explicitly
shown.

```bash
# Exact preserved body bytes and digest.
gzip -dc \
  lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/\
bank09-prop-body.repr.gz | wc -c

gzip -dc \
  lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/\
bank09-prop-body.repr.gz | shasum -a 256

# Root prefix only.
gzip -dc \
  lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0/\
bank09-prop-body.repr.gz | sed -n '1,18p'

# Source boundary.
rg -n \
  'cabolRunDataListOpResidual|inductive cabolCekAction|partial def cabolRunCek' \
  scripts/blaster_prep_cek.patch

# Proof-clean base and bounded heavy probe harness.
timeout 300 make test-blaster-bank09-congruence-probe

# Generic checker and extractor qualification suites.
timeout 300 scripts/test_blaster_decision_dag_core.sh
timeout 120 scripts/test_extract_blaster_bank09_certificate.sh

# Registry/integrity controls.
timeout 120 make test-blaster-status
timeout 300 make test-blaster-product-integrity-structural
timeout 120 make test-blaster-axiom-allowlist
```

Do not rerun generated `Theorems`, `PreparedDeep`, or `UniversalLift` merely to
reproduce their established timeouts. Reopen those only with a materially new
cutpoint or profiling hypothesis.

## 16. Bottom line

We have reached a clean semantic boundary, not an unexplained “Lean is slow”
state:

```text
untouched product .prop
  = residual helper at fuel 9776
  = known NullList operation over symbolic/representative input list
  -> large CEK continuation not yet factored or refined
```

The first helper equation is known. The generic checked DAG machinery is
ready. What is missing is a small, kernel-checked bridge that turns this
residual-helper suspension into a tractable named or reified semantic object
without pretending that a trace, hash, model, or hand-authored predicate is
the product proof.

That is the point at which we need Fable5's help.
