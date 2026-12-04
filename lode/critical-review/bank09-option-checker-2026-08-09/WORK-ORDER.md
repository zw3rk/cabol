# Work order — Blaster Wave-11A typed Option checker

## Objective and boundary

Qualify only the first ordered Wave-9 frontier: a proof-clean generic
decision-DAG checker whose public interface represents the exact bank-09
nine-observation boundary, with `accountInputBalance` and
`accountOutputBalance` as `Option Int`.

This is generic utility, not a bank-09 certificate, H1 result, symbolic CEK,
free-leaf result, UniversalLift result, or `.prop`/`.exec` bridge. The rejected
Wave-10R wrapper must not be copied, repaired, invoked, or treated as evidence.
No generated bank-09 product proof is permitted.

## Frozen lane

- Controller branch: `audit/2026-06-17-findings`
- Frozen base: `30f3ad49878d2a5fb465ba97fbf8c56b073127b1`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-w11-option-core`
- Branch: `blaster/harden-w11-option-core`
- Allowed implementation paths only:
  - `test/blaster_bank09_deep_pin/DecisionDagCore.lean`
  - `scripts/test_blaster_decision_dag_core.sh`

Preserve all controller and sibling-worktree dirt. Do not touch the Makefile,
status registry, product contracts, frontend packages, or language-family
paths in the implementation lane.

## Exact interface

The stable observation rows are:

1. `bankInputs : Int`
2. `bankOutputs : Int`
3. `accountInputs : Int`
4. `accountOutputs : Int`
5. `accountInputTokens : Int`
6. `accountOutputTokens : Int`
7. `accountInputBalance : Option Int`
8. `accountOutputBalance : Option Int`
9. `attackerPayments : Int`

The Lane-B vocabulary is exactly `integer`, `boolean`, `option-integer`, and
binary `option-int-eq`. Never encode `none` with a sentinel. Individually pin:

- `some 0 = some 0` to Success;
- `some 0 = some 1` to Error/Reject;
- `some 0 = none` to Error/Reject; and
- `none = none` to Success.

Integer operators must reject either Option operand. Option equality must
reject either Integer operand. Integer and Option values must each be rejected
as branch predicates.

## Positive and negative gates

The checked positive certificate must bind all nine observations, make every
one a transitive dependency of a root-reachable predicate, include both
Success and Error/Reject terminals, include shared DAG structure, evaluate
deterministically, and satisfy a kernel-checked checked/reference evaluator
agreement theorem.

Assert stable rejection categories for missing and unused observations,
decorative bindings, removed `attackerPayments`, swapped Integer/Option
observations, wrong Option operation types, bad predicates, stale identities,
dangling references, unreachable nodes, duplicate IDs, topology/cycle errors,
and binding/node ceilings. Dependency traversal must close under shared
references; retain a positive regression demonstrating that the old fuel bound
truncated the closure.

## Trust and TDD gates

- Materialize the exact historical source at
  `ba4a6387e313cb694982bc7aff661409a4bd401a` and prove that its real interface
  rejects the Option contract.
- Use transparent definitions and kernel-checked theorems only.
- Reject `sorry`, `admit`, new axioms, unsafe declarations, `native_decide`,
  native oracles, `blasterProven`, external solver acceptance, prohibited
  generated imports, and `addDeclWithoutChecking`.
- Parse `#print axioms` for every exported theorem. Each set must be a subset
  of `{propext, Classical.choice, Quot.sound}`.
- Use the repository timeout wrapper for every Lean/Lake invocation with a
  maximum internal wall clock of 120 seconds.
- Run the consolidated script serially twice under `timeout 300`; require
  deterministic semantic output.
- Run shell syntax, `git diff --check`, allowed-path, executable-mode,
  attribution, prohibited-proof, and theorem-accounting checks.

Luna is the implementation workhorse through a middle-manager. Permit at most
two dispatches, each under 1,800 seconds. Dispatcher success is not acceptance;
the manager must independently inspect, test, repair within scope if needed,
and obtain cleared-context review. Never push and never add attribution
trailers.

PASS closes only Wave-9 frontier 1. Any unclosed gate is `DEFERRED at
Wave-11A`, without changing Wave-9 or H1 classification.
