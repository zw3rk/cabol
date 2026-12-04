# WORK ORDER — Wave-10 Stage 1A: proof-carrying named residual core

You are the implementation workhorse. Work only in:

- cwd: `/Users/angerman/Projects/zw3rk/cabol-w10-symcek-core`
- branch: `blaster/harden-w10-symbolic-cek-core`
- exact base: `8ef92f55464169db818ca57c8eb092d2bfcc4d4c`

Do not touch any other worktree. Never push. Never add `Co-authored-by:`, `Generated-by:`, `Assisted-by:`, or similar attribution. Preserve unrelated state. Make a focused commit only after all required checks pass; otherwise leave an honest inspectable diff and report the first frontier.

## Role and boundary

Implement Stage 1A only: a small generic Lean metaprogram fragment/module that factors the already-imported body of an exact named definition into named residual declarations and constructs a kernel-checked pointwise equality from the untouched imported LHS to the emitted named root. Add a separate synthetic baseline fixture, positive/negative structural and Lean checks, and a real descendant-aggregate RSS/process-group wrapper with synthetic tests.

Do **not** implement bank-09 integration, a CEK engine, CEK-state memoization, a path solver, observation congruence, universal lift, H2 soundness, docs/status/evidence updates, Makefile/compiler/FE changes, or changes to `scripts/blaster_prep_cek.patch`. The existing live bank-09 artifact at `/tmp/cabol-w10-stage0-bank09.6hJu2W/bank-09-twin-bank.blaster` is read-only dependency-interface reference only.

## Frozen architecture contract

- Future integration anchor (not owned here): `applied_bank_09_twin_bank_double_satisfaction_defect.prop : CardanoLedgerApi.V3.ScriptContext → PlutusCore.UPLC.CekMachine.State`, imported from `CabolBlaster.Prepared`.
- Its body is pre-existing imported data: treeSize 13645, depth 146, repr SHA256 prefix `5b9034…`.
- `BASELINE_AXIOMS` is exactly `{propext, Classical.choice, Quot.sound}`.
- The generic emitter receives an exact quoted `Lean.Name` for an already imported definition.
- Validate: declaration exists; is a safe ordinary definition with suitable provenance/type; no metavariables or loose bound variables in the value; reject unsupported declarations explicitly.
- Read `DefinitionVal.value` from the imported environment. The original declaration and its body remain untouched.
- Derive transparent named child definitions and a named root from that existing `Expr`, then submit a pointwise `Eq` theorem whose LHS refers to the untouched imported original name and RHS refers to the emitted root.
- Kernel acceptance of the generated theorem is the equality evidence. Never regenerate both sides. Never use `isDefEq`, logging, hash equality, tests, an evaluator equivalence, `native_decide`, `blasterProven`, or a new axiom as the proof.
- Hashes may choose candidate buckets only. Before sharing, compare exact structural payloads; forced same-hash/different-payload values must remain separate or be rejected safely.
- Prefer direct binder-aware factoring of actual `Expr`. Handle bound-variable scope correctly. Only factor closed subexpressions or explicitly abstract free local binders with a stable typed parameter list.
- Keep emitted definitions transparent/reducible enough that an explicit proof term such as pointwise `rfl`/kernel reduction can close.
- Determinism: harmless alpha renaming and topological reorder of discovery must yield the same stable emitted structure/naming where semantics are unchanged.

## Synthetic fixture (required)

Create a separate independently imported baseline Lean module. It must define a raw property over a context-like input containing:

- two distinct `Integer` observations;
- one `Option Integer` observation;
- at least two branch splits;
- a shared continuation after rejoin;
- both success and error `PlutusCore.UPLC.CekMachine.State` terminals.

The emitter/test module imports this baseline and, from the exact baseline declaration name, creates nontrivial named selector/branch/shared-continuation/root declarations plus a pointwise kernel equality theorem. Add a small semantic success-equivalence check. Ensure at least one theorem or generated dependency proves it actually consumes the named shared node rather than succeeding after dead-code emission.

If fixture code must be materialized only into a generated Blaster project, keep canonical source as small repo fragments/templates and inject it narrowly and idempotently. Do not commit generated `.lake`, `.olean`, or prepared fixture directories.

## Mandatory negatives

Each semantic negative must keep the imported original LHS and equality theorem statement fixed and fail for the intended kernel reason, not because of a missing import/name or malformed syntax:

1. reverse a branch;
2. swap the two same-typed selectors;
3. mutate `some x` to `none`;
4. delete or replace one reachable dependency;
5. mutate a reachable node while retaining its name/hash metadata;
6. swap success and error terminals.

Also force one same-hash/different-payload collision and prove the emitter safely separates or rejects it. A harmless alpha rename and a harmless topological discovery reorder must remain deterministic.

Provide automated tests that assert each negative fails for a kernel type/equality mismatch and reject false positives. Do not weaken/change the fixed statement per mutation.

## Axiom and safety gate

Use `Lean.collectAxioms` (or `#print axioms` parsed without truncation) as authoritative. For every exported named node/root/equality theorem, verify the axiom set is a subset of exactly:

`{propext, Classical.choice, Quot.sound}`

Reject/report any `sorryAx`, `blasterProven`, `native_decide`, `unsafe`, new `axiom`, or prohibited-import dependency. Add static guards for these conditions where useful. No `sorry` in committed fixture/emitter source.

## Resource-law implementation comes first

Before **any** prep/Lake/Lean command, implement and pass a standalone wrapper/self-test that:

- launches the target in a private process group/session;
- continuously discovers the complete descendant closure (not only direct children);
- sums aggregate RSS for all live descendants plus the group leader;
- detects and reports escaped descendants, and includes/kills them safely;
- enforces wall time and RSS simultaneously;
- on breach performs TERM then KILL of the exact private group and any verified escaped descendants;
- records structured evidence: command, limit, max RSS, crossing RSS, relevant PIDs, outcome/status;
- has distinct exit statuses for success, command failure, timeout, RSS breach, wrapper/internal failure;
- leaves no killed group descendants alive.

Synthetic wrapper tests required before Lean:

- harmless parent + child under a high cap passes and both are counted;
- parent + child under a deliberately low cap breaches, both are counted, and the entire group is gone after wrapper exit.

Use standard library / available system facilities; do not add environment dependencies. Make it portable enough for this macOS workspace. Tests must not accidentally target an existing process group.

Only after that self-test passes may you run Stage-1A prep/Lake/Lean. Each such heavyweight command must go through the new wrapper with:

- wall cap `180s`;
- aggregate descendant RSS cap `1 GiB`;
- command written to a run ledger before launch.

Hard aggregate limits for this lane: at most **6** heavyweight prep/Lake/Lean commands and at most **900s** aggregate wall time. No full `CabolBlaster.Theorems`; compile/check only the narrow synthetic modules. Warm pinned dependencies are allowed, but stale `CabolBlaster` oleans are not acceptable evidence. Record fresh rebuild proof.

## Implementation quality

- Inspect existing runner/patcher conventions before choosing filenames.
- Keep files small, direct, deterministic, and idempotent.
- Add positive and negative tests before/with implementation.
- Never modify existing tests to conceal a failure.
- Avoid speculative claims: distinguish syntactic residual factoring from CEK semantic soundness.
- Do not silently fall back from required kernel proof to an internal comparison.
- Use `apply_patch` for edits.

## Verification and report

Run the smallest applicable non-heavy unit/structural tests freely, then the bounded wrapper self-test, then no more than six recorded bounded narrow prep/Lake/Lean commands. Report:

- exact changed paths;
- exact commit(s), if any;
- every test command, cap, exit code, and outcome;
- authoritative axiom sets for all exported generated declarations/theorems;
- heavyweight command count and aggregate elapsed time;
- first failing frontier if not fully PASS;
- residual dirty paths.

PASS is allowed only if every positive, every semantic negative, collision behavior, determinism check, axiom gate, fresh narrow Lean build, and resource wrapper test independently passes. Otherwise report PARTIAL/FAIL honestly and do not manufacture a close.
