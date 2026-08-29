# WORK ORDER — OX-F05 AdaBasic mandatory `END IF`

**Lane:** AdaBasic  
**Fresh worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic-ox-f05`  
**Branch:** `family/adabasic-ox-f05`  
**Base:** controller `master` at dispatch time  
**ACL (write only):** `src/adabasic`, `test/adabasic`, `examples/adabasic`  
**Decision authority:** `lode/language-family/SURFACE-RETIREMENT-POLICY.md`
D-A, approved 2026-08-27

## Goal

Close OX-F05. Every accepted canonical AdaBasic `IF` must end with a located
`END IF`. The parser must not accept the current one-line form merely because
the `THEN` statement shares the header line.

## Required behavior

1. Add a focused regression that first proves the current bug: an inline
   conditional such as `IF TRUE THEN ACCEPT` parses without `END IF`.
2. After the fix, reject every omitted terminator with the existing located
   syntax-error family and a message that explicitly names `END IF`.
3. Preserve a concise inline body only if it is followed by a real `END IF`;
   otherwise retire the inline form completely. Do not introduce a second
   terminator spelling or accept `END IF` hidden in comments or strings.
4. Keep the existing structured multi-line form green. Preserve nested `IF`,
   `IF` inside `FOR`/`SELECT`, comments, case-insensitive keywords, and exact
   source spans.
5. Make the canonical formatter emit `END IF` for every `If` AST it can print.
   `parse -> format -> parse` must be stable and must not recreate the retired
   unterminated form.
6. Update `examples/adabasic/README.md` so it no longer teaches optional
   `[END IF]`. Update only examples or legacy notes that falsely claim the
   omitted form remains accepted.

## TDD and commits

- Make a trailer-free **red** commit containing the failing focused
  characterization/acceptance tests.
- Make one trailer-free **green** commit for the parser, formatter, and narrow
  documentation/example migration.
- The D-A approval explicitly permits updating tests whose sole purpose was to
  require the now-retired optional form. Do not weaken unrelated tests.

## Required negatives

- inline `IF ... THEN <statement>` at EOF without `END IF`;
- the same form followed by another statement, proving that statement cannot
  be consumed as an implicit terminator;
- `END IF` text inside an apostrophe/`REM` comment;
- misspelled or misplaced terminator;
- nested inner or outer missing terminator, with the diagnostic at the first
  actionable location.

## Required positives

- the existing multi-line `IF ... ELSE ... END IF` form;
- the chosen canonical representation of a concise/single-branch conditional,
  if that form is retained;
- nested structured conditionals;
- mixed-case `EnD If`;
- formatter round-trip and idempotence.

## Gates

Run with wall-clock bounds:

```sh
timeout 300 nix develop -c dune exec test/adabasic/test_adabasic.exe -- -only-test '*IF*'
timeout 1200 nix develop -c make test-adabasic
```

Also run any more precise focused target added by the change. Report exact
commands and outcomes. Leave the worktree clean.

## Non-goals

- Canonical command namespace retirement (OX-F04)
- Dead installed teaching-module deletion (OX-B07/OX-F03)
- New control-flow constructs or mutable variables
- Frontend edits outside the AdaBasic ACL
