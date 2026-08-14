# REPAIR ORDER — S-02 R4 Spending, attempt 2 of 2

You are the sole implementation worker. Do not dispatch, spawn, delegate,
supervise, poll, or wait for another worker. Work only in the existing fresh R4
lane. This is the final allowed Luna attempt.

Read `.luna-wo/WORK-ORDER-S02-R4-SPENDING.md` in full. Every architecture,
ACL, TDD, merge, mutation, size, command, stop, commit, and claim rule in that
order remains binding.

## Diagnosed local repair

Attempt 1 stopped before source implementation because this fresh worktree did
not contain the project's ignored `dune-project`. Dune 3.18 therefore rejected
the existing Menhir stanzas. This was a lane setup defect, not an S-02 source or
architecture result.

The manager has now installed the standard ignored project metadata at
`dune-project`, SHA-256:

`9a6558f53bc4714e3427d6df4a6b0e80cb635bf3013df665463ae07a56344526`

Do not edit, add, delete, stage, or commit this ignored file.

The manager independently reran the exact focused command. It now reaches the
shipped routes and fails as the intended RED:

- exit 1;
- 25 tests run;
- exactly one failure: `ScriptInfo Spending RED`;
- diagnostic at the first wrong-purpose case: `Success(unit)`;
- canonical routes and the other 24 tests remain green;
- baseline sizes remain 104011/49473/30799 for composed and direct pretty
  overhead 49773.

This satisfies Checkpoint A's shipped-route RED prerequisite. Preserve and
improve the current test-only diff as needed. It is not an accepted candidate.

## Required continuation

Implement the additive Spending finalizer guard from the original order now.
The source ACL remains exactly:

- `src/backend/residual_sc_fragment.ml`
- `test/backend/test_residual_sc_fragment.ml`

The source must use `spending_guard option`, the exact
`merge_spending_guards ~required_context ~local ~downstreams` law, one checked
context variable, and one binding/one reachable call per finalized route.
Foreign-context unary, decoded, and either dispatcher branch must return exact
`A4G-E-GUARD-CONTEXT` during construction. Same-context/different-provenance
must coalesce with exact local-then-stable-downstream priority.

Keep the original body as an unchanged AST subtree after the gate call. Use
real finalized-tree structural mutation controls. Enforce the unchanged diff
envelope and fixed size caps. Do not implement Minting or change any public API.

Do not stop again for the already-repaired `dune-project` issue. If a new hard
gate fails, stop at that first exact frontier. Do not rerun an unchanged
failure. Commit only after every original source-candidate command passes.

No push, deployment, cap increase, attribution trailer, or edit outside the
two tracked ACL paths.