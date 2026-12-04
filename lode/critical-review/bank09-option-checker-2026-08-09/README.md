# Bank-09 Wave-11A typed Option checker — scoped pass

**Date:** 2026-08-09

**Classification:** **PASS-SCOPED**

**Controller branch:** `audit/2026-06-17-findings`

Wave-11A closes the first ordered Wave-9 frontier: the generic decision-DAG
checker now has a proof-clean, independently reviewed representation of the
exact nine-observation interface, including both balance observations as
`Option Integer`.

## Accepted implementation

The implementation was developed in the isolated
`blaster/harden-w11-option-core` lane from frozen base
`30f3ad49878d2a5fb465ba97fbf8c56b073127b1`. Reviewed lane commits
`3f3a076921dd432d46ea68810e55343e32c7ee6a` and
`98ce55794139e5aadb3ee22a39974120ff72a2bd` were integrated as controller
commits `bcd85e86` and `20856a85` after ancestry and path-overlap checks.

Accepted paths:

- `scripts/test_blaster_decision_dag_core.sh`
- `test/blaster_bank09_deep_pin/DecisionDagCore.lean`

The checker pins the exact seven Integer plus two Option-Integer row schema,
the Lane-B strings `integer`, `boolean`, `option-integer`, and
`option-int-eq`, and binary Option equality. Its positive fixture makes all
nine observations transitive dependencies of the root, uses shared DAG
structure, and retains the regression proving the old fuel bound truncated a
shared-binding closure.

Negative controls cover missing, unused, decorative, removed, ill-typed,
stale-identity, dangling-reference, unreachable, duplicate, topology, and
ceiling cases. Both operand directions are checked for mixed Integer/Option
operations, and Integer and Option predicate failures are asserted separately.

## TDD and review

The runner materializes the exact historical source from
`ba4a6387e313cb694982bc7aff661409a4bd401a` and demonstrates that the real old
interface rejects `Constant.optionInteger` and `BindingExpr.optionIntEq`.

The first cleared-context review found seven false-pass or trust weaknesses;
all were repaired before the core commit. A final Sol-xhigh review then found
one more real false-pass: merely counting two successes and two failures would
also accept inverted Option equality. The corrective commit labels and asserts
each production `checkCertificate → evaluateChecked` case independently:

- `some 0 / some 0 → Success`
- `some 0 / some 1 → Error/Reject`
- `some 0 / none → Error/Reject`
- `none / none → Success`

Sol-xhigh accepted the repaired diff. The inverted-output control is rejected.

## Bounded verification

The manager ran the final consolidated runner serially with an outer
300-second cap and a 120-second cap on every internal Lean/Lake invocation.
Fresh repaired runs exited 0 in 45 and 46 seconds. Their filtered semantic
outputs were byte-identical: 1,335 bytes, SHA-256
`72f25c6f3b7fa0dd71720df2010003fc53f24942316aec58f1ef17602a8c33dc`.

All 33 exported theorems have an individually parsed axiom result. Only
`checked_evaluator_agrees` and `tableNode_matches_referenceNode` use
`{propext, Quot.sound}`; the other 31 use no axioms. This is within the frozen
allowlist `{propext, Classical.choice, Quot.sound}`. Prohibited proof, import,
background-process, attribution, syntax, mode, allowed-path, and diff checks
passed.

The preferred Copilot Luna dispatch was quota-blocked (exit 1). The Codex Luna
fallback reached its 1,800-second outer cap (exit 124) and produced no final
response. Its overlapping or unbounded probes were rejected as evidence; the
middle-manager reviewed and repaired the candidate under the frozen work order.
No third Luna dispatch was used.

## Claim boundary and next frontier

This is a scoped generic checker result. It does **not** establish complete
Wave-9 A+B acceptance, Lane C, a bank-09 certificate, H1, a structured CEK
trace, symbolic CEK, `.prop`/`.exec` correspondence, free-leaf Halt, or
UniversalLift 7/7.

Wave-9 and H1 remain **DEFERRED, not falsified**. The next ordered item is
frontier 2: qualify the content-stable transitive committed-root extractor and
an exact locally recomputed swap control. Frontier 3 remains the genuine
normalized structured CEK residual trace.

Claim counters remain:

- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- `freeLeaf`: `hard-deferred-by-proof`
- `symbolicCekEngine`: `not-started`
- `.prop`/`.exec` bridge: `absent`
- `newValidOrFalsifiedClaim`: `false`

No push or deployment was performed.
