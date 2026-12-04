# WORK ORDER: Karda R5 — disable the tabular dialect

**Issued:** 2026-08-14  
**Status:** implemented 2026-08-16 **in-controller under explicit user
authorization**, after ZCode/GLM returned HTTP 401 and the codex account hit
its usage limit. The technical clauses are met and gate-verified; the worker-law
clauses below (isolated GLM worktree, dispatcher evidence, served-model
identity, independent Luna reproduction, fresh Sol xhigh review) are **not
satisfied and not claimed**. Evidence:
`lode/critical-review/karda-no-table-r5-controller-2026-08-16/`.

**Authority:** user-approved breaking decision in
`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`  
**Scope:** Karda frontend only; no CardaSQL implementation; no optimization

## Result

Karda is an APL/K/q-inspired on-chain array language. Its public source and
tooling must no longer accept or advertise the old line-oriented tabular
dialect. A possible CardaSQL is a separate future language and package.

This is a public-language break approved by the user. It supersedes old
dual-parse compatibility requirements. Do not weaken the array language to
make this change.

## Worker law

Use a fresh isolated Karda worktree from a recorded controller base. One Luna
middle-manager must read the authoritative
`<controller-root>/.grok/skills/glm-lane/SKILL.md`, freeze this work order in
the lane, dispatch a qualified actual GLM frontend worker, inspect all model
and dispatcher evidence, and independently run every gate. The controller must
not edit Karda frontend paths. Dispatcher exit 0 is not acceptance. At most
two materially different repair attempts. Never push.

The accepted worker evidence must record both requested and provider-returned
model identities. A client request for GLM-5.2 does not prove the provider
served GLM-5.2. Do not silently accept provider-remapped GLM-5.3 without an
explicit governance decision.

## Read first

- project `CLAUDE.md` and the active complete-coverage goal;
- `lode/language-family/BACKLOG-CARDASQL.md`;
- `lode/critical-review/karda-no-table-r4-2026-08-14/`;
- `src/karda/{syntax,surface,karda,karda_main,array_core,array_ir,table}.{ml,mli}`
  where present, plus `src/karda/dune`;
- all `test/karda/` tests and all `examples/karda/` sources;
- live family FC00–FC07 Karda sources, status, parity manifest, docs, and Make
  discovery routes.

Historical Wave 7–15 evidence is immutable history. Do not rewrite it as if
the old decisions never occurred.

## Write ACL

Only these Karda lane paths may change:

- `src/karda/**`
- `test/karda/**`
- `examples/karda/**`
- `examples/family/contracts/*/karda/**`

Do not edit controller-owned family manifests, comparison HTML, Makefile, or
durable status in this lane. Report the exact follow-up edits they need.

## Required public boundary

The public `.karda` parser/compiler/CLI must reject:

- `TABLE`
- `ROW`
- `SCHEMA`
- table-form `THRESHOLD`
- table-form `CONSTRAINT`
- table-form `ASSERT`
- `SUM(column)` and equivalent tabular sum spellings

Reject at the first significant tabular token after ignoring blank lines and
comments. Do not use a substring scan that rejects strings or comments.

Use exactly one stable located diagnostic code:

`KARD-E1008`

The message must state that the tabular dialect is not Karda and that
CardaSQL is separate future work. The public CLI diagnostic must include the
actual source path, line, and column. Library and CLI paths must agree on the
code and message body.

`ASSERT <value> IN SIGNERS` is Karda vector syntax and must remain valid.
Canonical array-language `require[...]` programs must remain valid. A malformed
array program must retain its own located Karda syntax/type diagnostic rather
than being misclassified as CardaSQL migration input.

## Architecture constraints

1. Remove every public fallback from canonical/vector parsing into the old
   table parser. `Surface.compile_auto` must fail closed.
2. Remove the public `Karda.Table` API and stop building/exporting the host
   `Table` module. The old file may remain unbuilt as dormant migration
   material only if review confirms it is unreachable.
3. Do not expose a second public function that can parse or compile the old
   table program by direct library call. Add a narrow `.mli` or split a private
   legacy module if needed. Prove unreachability from the installed package.
4. Keep `Array_core` and `Array_ir`. They own array/vector and residual bulk
   machinery. Do not delete or rename them because some historical functions
   contain `table` or `row` in an internal data-model name.
5. Remove the CLI's legacy table eval summary. `compile`, `eval`, and `cost`
   must all use the same fail-closed source boundary.
6. No filename, comment, example path, hidden fixture flag, or exact-policy
   selector may decide the language route.
7. Do not implement CardaSQL, SQL parsing, compatibility mode, a warning-only
   path, or an environment flag that restores the dialect.

Prefer less code. If the old parser can be isolated and left unbuilt, do that
instead of mechanically deleting reusable array substrate.

## TDD gates

Write the negative and positive tests before or with the change.

### R5-T1 migration rejection

For every disabled form, test public library and CLI rejection with:

- exact `KARD-E1008`;
- actual path and first-token span;
- non-zero CLI exit;
- empty stdout where the CLI contract requires stdout purity;
- no UPLC, source map, receipt, or partial output after failure.

Include whitespace/comments before the token, mixed case if keywords are
case-insensitive, tabular text inside a comment/string as a non-trigger, and a
mixed vector+table source that rejects at the actual first offending token.

### R5-T2 array syntax stays green

At minimum keep live:

- canonical FC01, FC03, and FC05 routes;
- signer membership and signer-count vectors;
- paid-to and validity-lower vector legs;
- multi-leg vector composition;
- a nontrivial checked-in K/APL-style array showcase;
- the malformed mate for that showcase with a located non-migration error;
- serial/parallel deterministic compilation already covered by Karda tests.

The nontrivial showcase must traverse public source parser, typed/array IR,
lowering, shared backend, and evaluation. Direct AST construction is not a
public-route substitute.

### R5-T3 public API and package

- A consumer compile test must fail if it tries `Karda.Table`.
- Installed/public module inspection must find no callable old table parser or
  compiler.
- `Array_core` consumer tests remain green.
- No current top-level Karda example uses a disabled token.

Do not treat historical evidence files as current examples for this scan.

### R5-T4 former positives become authorized negatives

Convert only tests whose required behavior was acceptance of the disabled
surface. Preserve their inputs as migration controls. Do not weaken unrelated
semantic, array-core, source-map, output-safety, or diagnostic tests.

Classify former top-level tabular examples as deprecated evidence or replace
them with native Karda programs. The current TABLE-shaped FC00 source must be
removed from accepted coverage and replaced only when a real normal-route
array-language FC00 exists; a placeholder or renamed rejected file is not L1.
Do not silently keep `.karda` files that the public CLI now rejects in the
current examples discovery set.

## Required commands

Use project Make targets under Nix and a 1,200-second outer timeout. Add a
self-documenting Karda target only inside the lane ACL if a durable focused
gate is missing.

At minimum run and record:

```text
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make examples-karda
timeout 1200 nix develop -c make test-language-native-identity
timeout 1200 nix develop -c make test-language-sample-parity-audit
git diff --check
```

Also run focused public CLI failure tests and a clean-worktree rebuild. If a
target name differs at live HEAD, use the smallest current equivalent and
record the substitution. Never rerun an unchanged failure without diagnosis.

## Acceptance

R5 is accepted only if:

- every disabled form is unreachable and rejects with the exact located
  migration diagnostic;
- all Karda array/canonical routes and `Array_core` pass;
- a real nontrivial array-language showcase passes through the public route;
- no current Karda example or public doc claim in the lane advertises the old
  dialect;
- former positive tests are now discriminating migration negatives;
- no CardaSQL code exists;
- all changes are inside ACL and committed in focused commits;
- the manager independently reproduces all results;
- a fresh Sol xhigh reviewer accepts the complete diff as true to APL/K/q
  form and confirms that no hidden tabular library route remains.

If the package cannot hide the legacy parser without a wider API change, stop
with the exact symbol/module graph and a small decision packet. Do not retain a
hidden public escape hatch and call the syntax disabled.

## Manager report

Report base/tip/ancestry, requested and served model, dispatcher evidence,
attempts, changed paths, commits, exact commands/caps/exits, diagnostic samples,
public module inspection, current example inventory, residual dirt, and first
unclosed gate. Confirm no push.
