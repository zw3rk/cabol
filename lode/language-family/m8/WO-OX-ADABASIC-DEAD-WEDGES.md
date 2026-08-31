# WORK ORDER — OX-B07 / OX-F03 AdaBasic dead teaching wedges

**Lane:** AdaBasic  
**Fresh worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic-dead-wedges-r2`  
**Branch:** `family/adabasic-dead-wedges-r2`  
**Base:** controller `master` at dispatch time  
**ACL (write only):** `src/adabasic`, `test/adabasic`, `examples/adabasic`  
**Decision authority:** `lode/language-family/SURFACE-RETIREMENT-POLICY.md`
D-A, approved 2026-08-27

## Goal

Close OX-B07 and OX-F03. Re-home useful semantic tests, then remove the three
product-dead installed teaching wedges:

- `Basic_signer_residual`;
- `Basic_signer_envelope`;
- `Basic_vesting_residual`.

Remove their facade exports, Dune module entries, implementation/interface
files, and direct tests only after equivalent live-route coverage exists.

`Basic_signer_runtime` is not one of these dead wedges. Current FC01, FC03,
FC05, FC06, context, and canonical CLI modules use it. Keep it as a private
implementation module. The broad parenthetical in the retirement-policy table
does not authorize deleting live functionality.

## Required TDD boundary

1. First add or migrate tests so each useful behavior formerly proved only
   through a dead module is proved through the current canonical checked or
   residual route:
   - signer membership and Boolean composition through checked BasicCore and
     the current FC03 route;
   - FC01 beneficiary/deadline behavior through `Basic_fc01_residual`;
   - artifact evaluation and measurement through the current shared
     measurement/contract-install route;
   - membership `LET`/`IF` behavior through the current syntax/check/lowering
     path.
2. Add an installed-package boundary that proves the three retired module
   names are not importable while the supported facade still compiles and
   runs. The negative must inspect the actual compiler exit and diagnostic;
   it must not pass because the package or compiler is missing.
3. Commit that coherent boundary as RED if it fails because the retired
   modules remain installed. Do not manufacture a semantic product failure.
4. Remove the three wedges and make the new boundary green. Preserve every
   supported facade module not named above.

## Required inventory

Before editing, classify every direct use of the three modules in
`src/adabasic`, `test/adabasic`, and `examples/adabasic`. For every removed
test, record the exact live replacement test. Do not silently discard unique
positive, negative, map, determinism, cost-parser, or malformed-input
coverage.

At the dispatch base, known direct consumers include:

- `test_a4c_signer_residual.ml`;
- `test_a4d_boolean_fc03.ml`;
- `test_a4e_signer_envelope.ml`;
- `test_a4f_fc01_vesting.ml`;
- `test_a4h_fc01_live.ml`;
- `test_membership_expression.ml`.

This list is a starting point, not an authority. Recompute it before and after
the change. The final source inventory must contain no reference to the three
retired module names except deliberate historical/negative test strings.

## Compatibility boundary

This is an intentional installed-API removal authorized by D-A for these
three dead teaching modules. Do not use it to remove or rename any other
installed API. In particular preserve:

- `Basic_fc01_residual`, `Basic_fc03_residual`, `Basic_fc05_residual`, and
  `Basic_context_residual`;
- canonical parser, checker, formatter, CLI, and contract-install APIs;
- `Basic_signer_runtime` as a private module;
- existing output, map, fingerprint, diagnostics, and retained verdicts for
  supported routes.

Do not add compatibility aliases for the retired modules. Retirement means
the names cease to be installed and callable.

## Commits

- One trailer-free RED boundary commit when the installed negative is first
  introduced.
- One trailer-free GREEN implementation commit for coverage migration and
  removal.
- A reviewed follow-up only if independent review finds a real issue.
- Never add `Co-authored-by`, sign-off, generated-by, review, or other agent
  trailers. Never use `git commit --trailer`. Do not push.

## Required gates

Batch under one bounded Nix invocation where practical:

```sh
timeout 1200 nix develop -c bash -lc '
  dune build @install &&
  make test-adabasic &&
  make examples-adabasic &&
  make test-family-native-identity &&
  make test-family-portfolio
'
git diff --check <base>..HEAD
git status --short --branch
```

Also run the exact new installed positive/negative boundary directly and
report its count. Compare the bounded full-lane result with the exact base;
do not attribute pre-existing protected expectation failures to this lane.

## Fixed handoff

Return:

- base, RED, GREEN, and head SHA plus final tree;
- exact ACL diff and deleted-file list;
- before/after public API inventory;
- old direct test → live replacement-test mapping;
- focused, installed, full lane, examples, native, and portfolio gates;
- exact-base failure comparison;
- `git diff --check`, trailer scan, and clean status;
- remaining blockers.

Do not request cleared review until the complete work order is green.

## Non-goals

- canonical command/default retirement (OX-F04);
- mandatory `END IF` (OX-F05);
- source-truth or protected golden updates;
- Wave 6 modules/imports, query syntax, or language expansion;
- edits outside the AdaBasic ACL.
