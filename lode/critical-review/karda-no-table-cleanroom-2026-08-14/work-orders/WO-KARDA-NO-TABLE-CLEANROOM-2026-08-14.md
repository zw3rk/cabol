# WORK ORDER — Karda public TABLE removal, clean-room P0/P1

**Lane:** Karda
**Worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814`
**Branch:** `family/karda-no-table-20260814`
**Base:** `fc27105c6a142557c0a1df69cfb6c391da856ca1`
**Write ACL:** `src/karda/**`, `test/karda/**`, `examples/karda/**`, `.glm-logs/**`, `.glm-wo/**`
**Suite cap:** 1,200 seconds; focused commands 300 seconds unless noted

## Mission

Implement the user-approved breaking removal of the deprecated line-oriented
TABLE dialect from Karda's public language and installed API. Karda is now a
restrained APL/K/q-inspired array language. TABLE syntax belongs only to
possible future CardaSQL work. Do not implement CardaSQL and do not implement
generic Array_ir lowering in this lane.

This is a fresh clean-room lane. Do not read, copy, cherry-pick, or modify the
rejected dirty `/Users/angerman/Projects/zw3rk/cabol-karda` worktree. Work only
from this clean base and this work order.

## Hard process rules

1. TDD: write the public migration, no-artifact, and API-visibility tests first;
   run a focused command and preserve the expected RED result before editing
   implementation.
2. Do not edit outside the ACL. Do not alter the root Makefile or controller
   documentation.
3. Do not weaken or rebaseline non-tabular behavior. The breaking decision
   authorizes converting/removing only positive tabular public tests/examples.
4. Do not commit until all acceptance gates are green. Make focused commits;
   no Co-authored-by, Generated-by, Assisted-by, or similar trailers.
5. Never push or deploy. Leave complete command logs and an honest residual.

## Frozen migration diagnostic

All deprecated tabular constructs rejected through the public located library
route and CLI must use exactly:

- code: `KARD-E1900`
- message: `tabular syntax is not Karda; TABLE, ROW, SCHEMA, table constraints, and SUM(column) belong to possible future CardaSQL work`

The structured error must retain the caller-supplied source path and an exact
one-based, half-open span for the offending keyword/form. The rendered CLI
diagnostic must contain that same code, path, span, and exact message.

## A. Public route and lexical boundary

Replace the mixed public route with a narrow table-free interface. The public
library must expose a located canonical parser and public compiler route. It
may retain a `Karda.Surface` name if that module is now table-free, but it must
not expose the old raw table `program`, `parse`, `pretty`, `compile`, or a mixed
fallback that can reach them. Prefer a small explicit result/error API over
`Invalid_argument` for the new located boundary.

Before canonical parsing or compatibility classification, reject these
case-insensitively when they are real source tokens/forms:

- statement-leading `TABLE`, `ROW`, `SCHEMA`, and `THRESHOLD`;
- table-form `CONSTRAINT`;
- table-form `ASSERT` (numeric/named threshold or SUM form);
- `SUM(column)`, including whitespace between `SUM`, `(`, the column, and `)`.

Cover leading indentation and mixed-case/spaced variants. Detection must be a
real lexical scan/classification, not substring search. It must ignore tokens
inside `%`/`#` comments and string literals, including escapes. It must not
reject canonical identifiers merely because they contain a keyword substring.

Retain the current signer/value directives only as an explicitly classified
compatibility route: `SIGNER`, `SIGNER-COUNT`, `ASSERT "…" IN SIGNERS`,
`VALID-LOWER`, and `PAID-TO`. These remain compilable but are not native Karda
and must be documented/tested as compatibility-only. A malformed canonical
program or canonical type/lowering failure must stay on the canonical path and
must never fall through to compatibility directives or the dormant table
parser. An ambiguous/mixed source must fail closed.

The CLI must call only the new table-free public boundary. No public compile,
eval, or cost command may reach the old table parser/compiler.

## B. No-output and sentinel controls

For every public CLI operation that can publish UPLC or a source map:

- tabular input exits nonzero with `KARD-E1900`;
- an absent destination remains absent;
- a pre-existing UPLC sentinel remains byte-identical;
- a pre-existing map sentinel remains byte-identical;
- no temporary or sibling artifact survives failure.

Test public library rejection independently from CLI rejection. Tests must
assert structured code/path/span/message, not only substring output.

## C. Installed public API removal

Remove `Table` and `Array_core` from `Karda`'s public facade and from the
installed public module surface. Remove/hide the old mixed/table `Surface` API.
Mark dormant implementation modules private where needed. Dormant source may
remain for migration history and internal dependencies, but external consumers
must not be able to compile references to:

- `Karda.Table` / `Cabol_karda.Table`;
- `Karda.Array_core` / `Cabol_karda.Array_core`;
- the legacy table parser/compiler or its AST.

Add a positive external-consumer compile check for the new narrow public
surface and negative compile checks for each forbidden API. Inspect an actual
staged `dune install --prefix <fresh-temp>` (or an equivalently strong installed
package surface), not only `karda.mli` text. Add static dependency checks that
the CLI/facade cannot select the dormant table route.

Existing implementation tests for still-used private helpers may use an
explicit internal test seam if necessary. Such a seam must not be installed or
re-exported and must not be described as a public Karda capability.

## D. Tests and deprecated fixtures

Convert former public tabular positives to migration negatives. Do not weaken
unrelated canonical/array, FC01/FC03/FC05, reference, residual, tooling, or
compatibility tests.

Move these six current table examples out of `examples/karda/*.karda` discovery
into an inventoried directory under `test/karda/`:

- `schema_constraint.karda`
- `table_empty.karda`
- `table_multi.karda`
- `table_reject.karda`
- `table_threshold.karda`
- `vault_host_fold.karda`

Preserve their provenance in an inventory README. They are deprecated Karda
table fixtures, not CardaSQL tests. Exercise every moved fixture as an expected
`KARD-E1900` rejection through the shipped public library and CLI. Current
`examples/karda` discovery must contain no TABLE dialect source. Update
`examples/karda/README.md` and stale comments in retained examples so they do
not claim TABLE/SCHEMA dual parsing; label directive examples
compatibility-only.

Required lexical controls include at least:

- indented and mixed-case TABLE/ROW/SCHEMA/THRESHOLD;
- mixed-case/spaced CONSTRAINT/ASSERT SUM forms;
- `SUM ( value )`;
- all deprecated fixtures;
- comments and strings containing every forbidden word/form (accepted past the
  migration scanner, then handled by their real canonical semantics);
- identifier substrings such as `row_count` or `schema_ok` not classified as
  tabular;
- retained `ASSERT "owner" IN SIGNERS` and other directives still compile;
- malformed canonical syntax and typed failures retain canonical diagnostics
  and do not receive `KARD-E1900` or directive/table errors.

No string-replacement mutation or hard-coded fake parser in tests. Drive the
shipped public API and executable.

## E. Documentation and honesty within ACL

Rewrite `src/karda/karda.ml`, `src/karda/karda.mli`, module docs, CLI help, and
`examples/karda/README.md` so the installed identity is table-free. State that
retained directives are compatibility-only. Do not claim Array_ir generic
lowering, CardaSQL, or native coverage that this lane does not implement.

## Required verification

Run each with a hard timeout and preserve exact output/exit:

1. focused new public migration/API suite, `timeout 300 ...`;
2. staged-install positive/negative public API check, `timeout 300 ...`;
3. `timeout 1200 nix develop -c make test-karda`;
4. `timeout 600 nix develop -c make examples-karda`;
5. a direct CLI matrix over every moved fixture and output/map sentinels;
6. `git diff --check`;
7. ACL path check and attribution scan;
8. process/temp-output scan after failure tests.

Baseline at this clean base: after adding the ignored controller
`dune-project` workspace marker, `make test-karda` exits 0 and
`make examples-karda` exits 0. The first pre-marker command failed before Dune
found a project; that was environment setup, not a Karda failure.

## Acceptance and handoff

PASS requires every required check green, a full diff review, no public route
to the dormant table implementation, and focused commits on this branch. Do
not self-claim independent Sol acceptance. Final cleared-context Sol xhigh
review belongs to the controller.

Report: base/tip; commits; exact changed paths; tests with caps/exits; RED
evidence; installed API evidence; remaining compatibility/private seams;
untracked dirt; and the first exact blocker if any gate fails.
