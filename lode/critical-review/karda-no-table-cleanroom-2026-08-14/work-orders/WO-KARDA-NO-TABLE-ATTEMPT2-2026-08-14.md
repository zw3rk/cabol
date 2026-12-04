# Karda P0/P1 clean-room: remove public TABLE dialect

Work only in `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814`
at base `fc27105c6a142557c0a1df69cfb6c391da856ca1`.

ACL: `src/karda/** test/karda/** examples/karda/** .glm-logs/** .glm-wo/**`.
No controller/root files. No CardaSQL. No generic Array_ir lowering. No push,
deployment, test weakening outside the approved table migration, or attribution
trailers. Hard timeout every command; full suite <=1200s. Commit only when
green.

The previous dispatch failed before producing output or edits. Start clean.

## TDD first

Add a focused shipped-library + real-CLI suite, run it RED, and preserve the
log before implementation. It must require the exact structured diagnostic:

`KARD-E1900`

`tabular syntax is not Karda; TABLE, ROW, SCHEMA, table constraints, and SUM(column) belong to possible future CardaSQL work`

The error retains caller path and exact one-based half-open offending span.

## Implementation shape

Use a low-blast-radius split:

1. Preserve the existing table parser/compiler only as a renamed/private
   legacy module. Do not expose or call its table `parse`/`compile` from a
   public route.
2. Make public `Surface` a narrow table-free located boundary over canonical
   `Syntax`/typed/FC lowering plus explicitly classified compatibility
   directives. It may keep `compile_auto` only if it is now table-free; add a
   structured result API and make CLI use it.
3. Reject before routing: statement-leading TABLE/ROW/SCHEMA/THRESHOLD;
   table-form CONSTRAINT; numeric/named/SUM table ASSERT; SUM(column), all
   case-insensitive with indentation and whitespace around parentheses.
   Implement lexical scanning, not substring checks. Ignore `%`/`#` comments,
   quoted strings and escapes. Do not reject identifier substrings.
4. Retain only SIGNER, SIGNER-COUNT, ASSERT "..." IN SIGNERS, VALID-LOWER,
   and PAID-TO as compatibility-only. Positively classify a complete directive
   source. Canonical parse/type/lowering errors and mixed sources never fall
   through to directives or legacy table parsing.
5. Remove Table and Array_core from `Karda` facade and installed
   `Cabol_karda` surface. Mark Table, Array_core, and the legacy table surface
   private in Dune. Existing useful implementation tests may name Dune-internal
   modules explicitly, but installed consumers must not compile them.

## Required behavior/tests

- Library and CLI reject mixed-case/indented/spaced TABLE, ROW, SCHEMA,
  THRESHOLD, CONSTRAINT/ASSERT SUM, and `SUM ( value )` with exact
  code/message/path/span.
- Comments and strings containing all words/forms pass the migration scanner;
  `row_count`/`schema_ok` are not tabular tokens.
- Compatibility directives still compile and are labeled compatibility-only.
- Malformed canonical syntax/type errors remain canonical, never KARD-E1900 or
  directive/table errors.
- CLI compile/eval/cost rejection creates no output/temp. Existing UPLC/map
  sentinels remain byte-identical.
- Add an actual staged `dune install --prefix <temp>` consumer check: new
  narrow surface compiles; Karda.Table, Karda.Array_core,
  Cabol_karda.Table/Array_core, and legacy table APIs fail to compile.
- Static dependency test: CLI/facade has no selectable legacy table route.

Move these exact current examples into an inventoried
`test/karda/deprecated_table_fixtures/` directory and test each as an expected
public library + CLI migration rejection:

`schema_constraint.karda table_empty.karda table_multi.karda table_reject.karda table_threshold.karda vault_host_fold.karda`

They are deprecated Karda fixtures, not CardaSQL tests. Update
`examples/karda/README.md` and retained example comments: no TABLE dual-parse
claims; remaining signer/value files are compatibility-only. Convert public
table positive tests to migration negatives. Preserve non-table canonical,
FC01/03/05, tooling, residual, and compatibility behavior.

## Gates

Run and log:

1. focused migration suite <=300s, including RED then GREEN;
2. installed API suite <=300s;
3. direct six-fixture CLI + missing/preexisting UPLC/map controls <=300s;
4. `timeout 1200 nix develop -c make test-karda`;
5. `timeout 600 nix develop -c make examples-karda`;
6. `git diff --check`, ACL, attribution, temp/process scans.

Handoff exact base/tip, commits, paths, commands/exits, RED evidence, installed
API evidence, residual private seams, dirt, and first blocker. Do not claim Sol
acceptance; controller owns final independent review.
