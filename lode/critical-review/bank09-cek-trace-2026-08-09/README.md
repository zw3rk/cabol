# Bank-09 Wave-11C structured CEK trace — deferred at Stage 0

**Date:** 2026-08-09

**Classification:** **DEFERRED**

**Controller branch:** `audit/2026-06-17-findings`

**Goal base:** `2d8d375fd211a6c5d9fe610437c4f65f71f7c21f`

Wave-11C stopped at its read-only architecture gate. The exact preserved
bank-09 `.prop` does not contain a complete specialized-CEK branch/terminal
graph: preparation stops at a nonterminal residual helper which the current
worklist represents as `.done`. Under the goal's terminal-only completeness
rule, Stage 1 cannot lead to an accepted Stage-2 artifact. No implementation
worktree was created, Luna was not dispatched, and no Lean, Lake, preparation,
or generated-code command ran.

## Decisive pinned boundary

The preserved same-method body representation remains exactly 4,456,457 bytes
with SHA-256
`5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917`.
Its root is:

```text
Lean.Expr.lam `ctx ...
  (Lean.Expr.const
    `PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual [])
  ... remaining fuel 9776 ...
```

An independent literal inventory of those preserved bytes found:

| exact name | occurrences |
|---|---:|
| `cabolRunDataListOpResidual` | 1 |
| `CekMachine.State.Halt` | 0 |
| `CekMachine.State.Error` | 0 |
| `CekMachine.State.Eval` | 0 |
| `CekMachine.State.Return` | 0 |

The source cause is exact. For an unknown symbolic Data list,
`cabolRunDataListOp` returns:

```lean
return .done
  (cabolMkResidualOp ``cabolRunDataListOpResidual
    remaining stack opCode xs)
```

`cabolRunDataListOpResidual` is an irreducible runtime helper whose list cases
continue CEK evaluation or return Error. Consequently, `.done` is overloaded:
it means “stop specialized preparation with this residual expression,” not
necessarily “the CEK reached Halt or Error.” Wave-11C Stage 2.1 explicitly
requires every reachable `.done` leaf to be exactly Halt or Error and requires
a residual-helper leaf to be classified DEFERRED. The exact product reaches
that forbidden leaf at fuel 9776.

## Architecture review

A fresh Sol-xhigh read-only review froze the call path as:

```text
#prep_uplc ... spendingInputs 10000
  -> preprocessImp
  -> cabolOptimizePrepWithSpecializedCek
  -> cabolOptimizePrepSpecialized
  -> cabolRunCek
  -> cabolRunCekStep / nested cabolRunCek calls
```

The faithful local instrumentation seam is the `cabolRunCek` worklist
dispatcher at `.next`, returned `.branch`, `.done`, and `.join`. An
invocation-local collector threaded through every nested run could record the
real specialized-worklist prefix without changing the returned expression.
It could also compare that expression with the proposed checked `propDecl`
before `addDecl` and the installed `DefinitionVal.value` afterward.

That seam cannot observe later branches and terminals inside the residual
helper. Doing so requires driving or refining the helper; post-hoc parsing or
pretty-printing of its body is not an execution trace. A prefix emitter is
therefore useful diagnostic infrastructure, but it cannot close Wave-9
frontier 3 or support a product commitment under this goal.

Any future emitter must distinguish exact Halt, semantic Error, selected Error
with reason, fuel exhaustion, unsupported fallback, residual-helper suspension,
and supervision/emission failure. Its raw schema must remain separate from the
Wave-11B decision-DAG schema, encode Lean expressions as an exact structural
AST, use exact equality after hash-bucket lookup, and retain the current
log-only trace flag's meaning.

## Why Luna was not dispatched

The goal requires Stage-0 architecture PASS before creating the Stage-1
worktree or dispatching Luna. It also says to stop DEFERRED if no exact complete
observation seam exists without materially changing CEK execution. The pinned
residual-helper boundary proves that condition. Dispatching an implementer
after this finding would violate both gates, so the intended Luna workhorse was
correctly not invoked.

No resource-wrapper claim was used. The rejected Wave-10R wrapper remains
barred. Only lightweight read-only shell inspection ran in this goal.

## Smallest honest follow-on

First qualify an origin-bound specialized-worklist **prefix** emitter whose
bank-09 result explicitly ends at
`residual-helper: cabolRunDataListOpResidual` and records fuel 9776, the exact
stack, operation, and list expression while preserving the product body.
Classify that result as diagnostic, not frontier-3 acceptance.

Use the resulting structural evidence to choose a separate architecture:

1. prove and qualify an expansion/refinement bridge for the residual helper,
   accepting that exact body-byte identity must be replaced by an explicit
   kernel bridge; or
2. build a genuinely reified symbolic residual/CEK semantics.

Do not silently reuse the old deep-list mode, parse the helper post hoc and call
it an execution trace, extend the Wave-11A/B interface, or create a product
commitment in the prefix-emitter goal.

## Evidence integrity

The decisive artifacts were already preserved by Stage 0 of Wave 10 and were
not copied or regenerated:

| artifact | bytes | SHA-256 |
|---|---:|---|
| compressed body representation | 83,240 | `0bd5e50847afcc4b7ed2021adcfcc9d518a260600d336cce120597033902f629` |
| decompressed body representation | 4,456,457 | `5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917` |
| `Prepared.lean` | 1,090 | `5fd5623a2f7c4803cda4c432b156e25f66a2b81ae80fd02875e3c7ff70aa9e63` |
| `Prepared.olean` | 1,558,808 | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` |
| `lake-manifest.json` | 1,188 | `70832b9f56de67e116987903aa35d55a4031b390722160234f9451a8b12ec8aa` |
| `lean-toolchain` | 25 | `42779d67b81608af8a12aa4328d2ab47ca201925b3b2bd68369587b5340bb434` |

Pinned revisions remain PlutusCore
`0cc9b4604afc33eb3df9c1d44faeeadf63044869`, Blaster
`402f6d22c1fc42e6e26255faac77e15b2450e4ab`, CardanoLedgerApi
`577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`, and Lean 4.24.0.

## Verification

The controller independently reproduced the reviewer finding with read-only
`gzip -dc`, literal `grep -oF` counts, `wc -c`, and `shasum -a 256` against the
preserved body. Final lightweight checks were:

```text
timeout 120 make test-blaster-status                         exit 0; 24/24
timeout 300 make test-blaster-product-integrity-structural   exit 0
timeout 120 make test-blaster-axiom-allowlist                exit 0
jq -e . test/blaster_evidence/bank-09-wave11c-cek-trace.json exit 0
git diff --check                                             exit 0
```

The status generator changed timestamps only, so that churn was discarded as
required. No Stage-1 runner or Stage-2 generation check exists to run because
their prerequisite failed.

## Claim boundary

- Wave-11C structured CEK trace: `DEFERRED at Stage 0`
- decision-DAG compatibility: `not assessed`
- product commitment: `not created`
- production extraction: still rejects genuine-producer absence
- Wave-9: `DEFERRED`
- H1: `DEFERRED; not falsified`
- Lane C: `not-created`
- symbolic CEK implementation: `not-started`
- `.prop`/`.exec` bridge: `absent`
- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- free leaf: `hard-deferred-by-proof`
- `newValidOrFalsifiedClaim`: `false`

No push or deployment was performed.
