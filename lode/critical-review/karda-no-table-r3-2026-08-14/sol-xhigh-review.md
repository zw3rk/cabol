## Cleared-context architecture review: Karda no-table R3

Verdict: **READY for a fresh clean-room R3 lane.**

Public Karda should remain APL/K/q/kdb-inspired. The SQL-like dialect must leave the public language now. A future CardaSQL can own that design independently.

The rejected R2 worktree must remain forensic evidence only. Do not repair, copy, cherry-pick, or continue its 848-line insertion / 3,991-line deletion diff.

### Binding language boundary

Reject these retired source forms with `KARD-E1900`:

- Statement-leading `TABLE`
- Statement-leading `ROW`
- Statement-leading `SCHEMA`
- Statement-leading `THRESHOLD`
- Statement-leading `CONSTRAINT`
- Statement-leading `ASSERT`, except the exact compatibility directive below
- `SUM(column)`, including mixed case and arbitrary spacing

Retain:

- Native K-style vectors, membership, reductions, maps, filters, scans, groups, and joins
- `+/ votes` and similar K-style reductions
- Canonical bindings such as `TABLE:` or `sum:`
- Existing compatibility directives:
  - `SIGNER`
  - `SIGNER-COUNT`
  - exact quoted `ASSERT "..." IN SIGNERS`
  - `VALID-LOWER`
  - `PAID-TO`

These compatibility directives must remain labelled as compatibility syntax. They are not evidence of native K lowering.

## Smallest sound implementation

Do not delete or rewrite the old table implementation. Make it dormant and unreachable through every supported public route.

1. Add a small private `Tabular_boundary` module.

   It owns token-aware retired-syntax detection and exact source spans. It must not compile, interpret, or transform Karda.

2. Add `surface.mli`.

   Export only the supported Karda surface:

   - structured `KARD-E1900` rejection
   - compatibility directive support
   - canonical-route support
   - `compile_auto`
   - documented public guards and bounds

   Do not export the old raw table APIs:

   - `parse`
   - `compile`
   - `pretty`
   - `row_sum`
   - `eval_summary`
   - old table AST types

3. Change only the bottom-level `compile_auto` routing logic:

   - Run the retired-table guard first.
   - If the input is an exact compatibility candidate, parse only that route.
   - Otherwise parse canonical Karda.
   - Do not fall back to the old table parser.
   - Preserve canonical parse, type, and lowering errors.

4. Make `Table` and `Tabular_boundary` private Dune modules.

5. Remove `Table` from the public `Karda` facade.

6. Keep `Array_core` public.

   It contains genuine K-like array operations. Do not repeat R2’s broad API deletion. Table-named internal residual builders do not by themselves expose SQL source syntax.

7. Route all source-reading CLI operations through the same guard:

   - `compile`
   - `eval`
   - `cost`
   - `plan`
   - `audit`

   Remove `eval`’s direct use of the raw table parser and evaluator.

This proves dormant-code unreachability through typed and runtime boundaries. It does not claim the old source files are physically absent.

Use this exact documentation wording:

> Dune may stage source, object, or private CMI artifacts internally. The retired table modules and raw parser APIs are not usable through Karda’s installed public typed API.

Do not claim they are “not installed.”

## Token and span law

Use a small lexer, not regular expressions or substring matching.

The lexer must:

- Distinguish words, strings, parentheses, colons, and comments.
- Track one-based, half-open byte columns.
- Stop at `%` or `#` outside a string, even after source tokens.
- Support escaped quotes.
- Match retired words case-insensitively.
- Require whole-token matches.
- Exempt a statement-leading retired word followed immediately by `:`.
- Exempt `ASSERT` only for the exact token sequence:
  `ASSERT`, string literal, `IN`, `SIGNERS`, end-of-line/comment.
- Reject `SUM`, `(`, identifier, `)` through the closing parenthesis.
- Never truncate identifiers or extend a span because of padding.

Required exact spans:

| Source | Span |
|---|---:|
| `SUM(val)` | `1..9` |
| `SUM ( val )` | `1..12` |
| `SUM(extraordinarily_long_column)` | `1..33` |
| `foo SUM(amount) bar` | `5..16` |
| `total: sum(values) + 1` | `8..19` |
| `sum(x9_z)` | `1..10` |
| `CONSTRAINT ...` | keyword `1..11` |

The first retired construct in source order wins.

## Examples

Move these six public SQL-like examples, preserving their exact bytes:

- `schema_constraint`
- `table_empty`
- `table_multi`
- `table_reject`
- `table_threshold`
- `vault_host_fold`

Move them under `test/karda/deprecated_table_fixtures/`. Record their old paths, byte counts, SHA-256 values, and expected `KARD-E1900` spans.

Add a genuine Karda showcase:

```k
authorized: ["alice"; "bob"; "carol"]
signed: authorized in tx.signatories
votes: int' signed
count: +/ votes
enough: count >= 2
require["at least two authorized signers"] enough
```

Its known source SHA-256 is:

```text
ac144515b33efa77a0fe1d3ecbe87442268c0954e8d4e5875269fc2545647651
```

Compile it through the public CLI and installed library. Compare its UPLC and source-map output with a baseline captured from the unchanged FC03 route.

Also add a malformed K-style mate. It must produce a canonical located error, not `KARD-E1900` and not a table fallback.

## Previous tests that were invalid

Do not carry these R2 tests forward:

- Padded `SUM ( val )` expected `1..13`; the correct span is `1..12`.
- Long-column `SUM` truncated the span to four identifier characters.
- `CONSTRAINT IS` reported only `1..7`; `CONSTRAINT` is `1..11`.
- Fixture diagnostics derived expected output by calling the checker under test.
- Source-substring route guards treated comments and prose as semantic evidence.
- The first installed-API probe contained `pen Cabol_karda`; all resulting negatives were meaningless.
- Scanner-only acceptance was reported as successful compilation.
- CLI tests checked diagnostic substrings instead of exact exit, stdout, stderr, and span.
- The planned installed-boundary script was documented but never committed.
- The README documented a nonexistent `--flagship fc01` option.
- Broad deletion of `Array_core` APIs incorrectly removed genuine K functionality.
- Source string replacement was used as a mutation control. That is not a semantic mutation test.

## Required TDD and acceptance

Start with a real red black-box test against current Karda:

- Submit one retired table fixture through the shipped CLI.
- Expect exact `KARD-E1900`.
- Expect exit 1.
- Expect no output artifact.

The current compiler accepts the table program, so this is a meaningful red test.

Then add:

- Structured unit tests for all retired keywords.
- Mixed-case and indentation cases.
- Exact long and padded `SUM` spans.
- Strings, comments, escaped quotes, and identifier-substring controls.
- `TABLE:`, `ROW:`, `SCHEMA:`, `ASSERT:`, and `sum:` canonical binding controls.
- Exact compatibility directive positives.
- Malformed compatibility negatives.
- Canonical malformed-source classification.
- All six migrated fixtures with literal expected diagnostics.
- Exact CLI checks for compile/eval/cost/plan/audit.
- Absent-output, existing-sentinel, and no-temp-file checks.
- Public library structured-exception checks.
- FC03 output parity.

### Installed API gate

Add a durable `test/karda/test_installed_table_boundary.sh` and run it through Dune/Make.

It must:

- Use `mktemp` and exact cleanup.
- Run `dune build @install`.
- Install into a temporary prefix.
- Extend `OCAMLPATH`; never replace existing Nix-store entries.
- Prove `ocamlfind query cabol.karda` resolves inside the temporary prefix.
- Compile and run bytecode and native external consumers.
- Exercise:
  - public KARD-E1900 seam
  - canonical Karda
  - at least one genuine `Array_core` K API

These separate external consumer programs must fail with target-specific errors:

- `Cabol_karda.Table`
- `Cabol_karda.Karda.Table`
- `Cabol_karda.Surface.parse`
- `Cabol_karda.Surface.compile`
- `Cabol_karda.Surface.pretty`
- `Cabol_karda.Surface.eval_summary`
- private `Tabular_boundary`

A timeout is not a successful negative. Installed negatives have no evidential value until the positive external consumers compile, link, and run in the same environment.

## Paste-ready GLM work order

```markdown
# WORK ORDER — Karda no-table R3 clean-room implementation

Decision: public Karda is APL/K/q/kdb-inspired only. SQL-like TABLE syntax is
retired now. A future CardaSQL is a separate language.

Process:
- Fresh worktree from controller BASE recorded at dispatch.
- Suggested worktree:
  /Users/angerman/Projects/zw3rk/cabol-karda-no-table-r3-20260814
- Suggested branch:
  family/karda-no-table-r3-20260814
- The rejected r2 worktree is forensic-only. Do not copy, repair, cherry-pick,
  or reuse its implementation.
- No push. No attribution trailers.
- Preserve unrelated work.
- TDD: meaningful red, green, refactor.
- Every long command has a hard timeout.

ACL:
- src/karda/**
- test/karda/**
- examples/karda/**
- .glm-wo/**
- .glm-logs/**

Do not edit Makefile, controller files, lode status, or other language families.

PUBLIC LANGUAGE BOUNDARY

Reject with structured KARD-E1900:
- statement-leading TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT
- statement-leading ASSERT except exact quoted
  ASSERT "..." IN SIGNERS compatibility syntax
- SUM(column), including mixed case and arbitrary spacing

Retain:
- K arrays/vectors, membership, map/filter/reduce/scan/group/join
- K reductions such as +/ votes
- canonical identifier bindings such as TABLE: and sum:
- SIGNER, SIGNER-COUNT, exact quoted ASSERT ... IN SIGNERS,
  VALID-LOWER, and PAID-TO compatibility directives

IMPLEMENTATION

1. Write the black-box CLI table rejection test first. Run it before code and
   preserve the genuine RED result.

2. Add a small private Tabular_boundary module with a token-aware scanner.
   No regex and no substring matching. Track one-based half-open byte spans.
   Strings support escapes. % and # start comments anywhere outside strings.
   Match whole words only. A retired word followed by : is a canonical binding,
   not SQL syntax. The ASSERT exemption must match exactly:
   ASSERT, string, IN, SIGNERS, end/comment.

3. SUM call spans run from S through the closing parenthesis. Required:
   SUM(val) -> 1..9
   SUM ( val ) -> 1..12
   SUM(extraordinarily_long_column) -> 1..33
   foo SUM(amount) bar -> 5..16
   total: sum(values) + 1 -> 8..19
   sum(x9_z) -> 1..10
   CONSTRAINT -> 1..11
   No identifier cap and no padding adjustment.

4. Add surface.mli. Export the supported canonical/compiler route,
   compatibility route, and structured KARD-E1900 seam. Do not export the raw
   table program types or Surface.parse/compile/pretty/row_sum/eval_summary.

5. In Surface.compile_auto, check the retired syntax first. Then route exact
   compatibility candidates only to compatibility parsing. Route everything
   else to canonical Syntax parsing. Remove the raw table-parser fallback.

6. Make Table and Tabular_boundary private Dune modules. Remove Table from the
   public Karda facade. Keep Array_core public and preserve its genuine K array
   APIs. Do not perform R2’s broad API deletion.

7. Route compile, eval, cost, plan, and audit through the same retired-syntax
   guard. Remove eval’s raw table parse/eval path. Reject before opening or
   modifying any output file.

8. Leave the old table implementation physically present but dormant. Prove
   unreachability through the public mli, private Dune modules, facade removal,
   compile_auto routing, CLI tests, and installed external-consumer tests.
   Documentation must say private artifacts can be staged by Dune but are not
   usable through Karda’s installed public typed API. Do not say “not installed.”

EXAMPLES

Move, preserving exact bytes, the six public table examples:
schema_constraint, table_empty, table_multi, table_reject, table_threshold,
vault_host_fold
to test/karda/deprecated_table_fixtures/. Record old path, bytes, SHA-256,
retired status, and literal expected path/span.

Add this genuine K showcase:
authorized: ["alice"; "bob"; "carol"]
signed: authorized in tx.signatories
votes: int' signed
count: +/ votes
enough: count >= 2
require["at least two authorized signers"] enough

Expected source SHA-256:
ac144515b33efa77a0fe1d3ecbe87442268c0954e8d4e5875269fc2545647651

Capture the unchanged-base FC03 UPLC/map baseline before implementation. The
post-change public CLI/library output must match it. Add a malformed K mate that
fails with a canonical located diagnostic, never KARD-E1900/table fallback.

TESTS

- exact keyword, mixed-case, indentation, comments, strings, escaped quotes
- row_count/summary and other substring controls
- TABLE:/ROW:/SCHEMA:/ASSERT:/sum: binding controls
- exact compatibility positives and malformed negatives
- exact SUM long/padded spans
- six migrated fixtures with literal expected diagnostics
- compile/eval/cost/plan/audit exact exit/stdout/stderr
- absent output remains absent
- sentinel output remains byte-identical
- no temp siblings remain
- structured library exception
- FC03 K artifact parity
- full retained non-table suite

Add durable test/karda/test_installed_table_boundary.sh:
- mktemp + trap
- dune build @install and temporary-prefix install
- extend existing OCAMLPATH
- prove ocamlfind resolves cabol.karda in prefix
- positive bytecode and native external consumers compile/link/run
- exercise Surface boundary, canonical compilation, and Array_core
- separate compile negatives for Table, Karda.Table, Surface.parse,
  Surface.compile, Surface.pretty, Surface.eval_summary, Tabular_boundary
- require nonzero and non-timeout status plus target-specific diagnostic

MUTATION GATES

Each must be independently discriminated:
- bypass first guard
- long-name four-character span cap
- padded-SUM extra end column
- substring or comment scanning
- loose/unquoted ASSERT exemption
- over-tight ASSERT rejection
- restored raw table fallback
- re-exported Table/raw Surface/private scanner
- output opened before rejection
- plan/audit bypass
- altered FC03 route

String replacement or source grep alone is not an accepted mutation test.

COMMAND BUDGET

Baseline:
  timeout 1200 nix develop -c make test-karda
  timeout 600 nix develop -c make examples-karda

Focused red/green and scanner tests:
  timeout 300 <focused target>

Installed API:
  timeout 300 <installed-boundary target>

Fixture/CLI matrix:
  timeout 300 <matrix target>

Final:
  timeout 1200 nix develop -c make test-karda
  timeout 600 nix develop -c make examples-karda
  git diff --check
  ACL audit
  attribution/prohibited-pattern scan
  git status --short

No unchanged failed-command retries.

STOP AND REPORT, DO NOT WEAKEN, IF:
- any ACL breach is required
- raw Surface APIs must be re-exported to preserve a non-table client
- exact token spans cannot pass after two materially different attempts
- positive installed consumers cannot compile/link/run
- a generic Array_core K API must be hidden
- canonical or compatibility output changes unexpectedly
- table rejection requires changing product defaults outside Karda
- any output is modified before rejection
- full retained non-table tests fail
- GLM returns no reviewable diff

Make focused local commits only after independent test acceptance. Never push.
```

The Luna subagent should act only as the middle-manager: create the fresh worktree, write the bounded order, dispatch GLM under the repository’s `glm-lane` protocol, inspect all output and metadata, run the tests independently, and accept or reject the resulting commits. Luna must not implement the frontend itself.

No files were changed, no commit was made, and nothing was pushed during this review.
