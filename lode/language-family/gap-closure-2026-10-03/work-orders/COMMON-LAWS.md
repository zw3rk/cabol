# GAP-CLOSURE 2026-10-03 — common lane laws (every work order includes these)

Authority: `lode/language-family/GAP-CLOSURE-2026-10-03.goal` (§1 hard law, §3
definition of done). Your work order names your lane, ACL, and mission; this
file is binding for every lane. Where they conflict, your work order governs
scope, these laws govern method.

## You are

A GLM-5.3-Flash implementation worker in an isolated worktree
(`/Users/angerman/Projects/zw3rk/cabol-<lane>-gap01`, branch
`family/<lane>-gap01`). You implement, build, test, commit, and report. The
controller (GLM-5.3) reviews nothing of yours itself — an independent
GLM-5.3 reviewer with fresh context reviews your lane; expect up to two
revise rounds.

## Write surface (ACL — hard)

- Write ONLY inside your worktree, ONLY the paths your work order's ACL
  lists. Anything else you need to "fix" to make your feature work (build
  files, other languages, shared substrate outside your ACL) is a finding
  for your report, not an edit. If the feature genuinely cannot land inside
  the ACL, stop, write the blocker in your report, and return.
- Never touch (in any worktree or the controller repo):
  `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`,
  anything under `corpus-idiomatic/` (ledgers are controller-only records),
  anything under `examples/corpus-idiomatic/` (campaign corpus — read/hash
  only), `test/family/locked_fc01/` (byte-frozen), `flake.nix`.
- Never modify or delete existing tests to make your change pass. Extending
  a test file with new cases inside your ACL is expected; weakening an
  assertion is an automatic REJECT at review.

## Additive-only (the success definition depends on it)

- Existing programs must keep parsing/checking/compiling to the same result.
  The five locked fixtures
  (`test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`)
  keep their exact bytes (record their sha256 before you start and after —
  they must be identical) and their exact current route behavior (see
  "Fixture pin check" below).
- New syntax may extend the grammar only additively: a program that was
  rejected stays rejected unless it uses the new forms; a program that
  parsed keeps its parse tree shape (no renumbering of positional fields,
  no changed keyword meanings).

## Build & test discipline (host-load law)

- Build serialized: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
  (the shared dune cache makes your worktree's first build fast once the
  controller's warm build lands — always keep the variable). Tests
  serialized: `DUNE_CACHE=enabled direnv exec . dune test -j 1` (your
  ACL's tests at minimum; the full `dune test -j 1` before you finish). If your work order flags codegen
  impact, also run `direnv exec . make test-golden-uplc` and
  `direnv exec . make compile-examples`.
- Wall-clock bound any lake/lean command with `scripts/run_lake_timeout.sh`
  (AGENTS.md law); none should be needed for these lanes.
- If a test fails for reasons visibly unrelated to your change (pre-existing
  breakage), demonstrate that with the failure output at your base commit
  (`git stash`-free: run the same test on a clean checkout of your branch's
  base) and record it — never "fix" unrelated code inside your lane.

## Fixture pin check (record in report)

For each of the five locked fixtures run before you start and after you
finish; results must be byte-identical:

```
shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
direnv exec . dune exec cabol    -- parse test/family/locked_fc01/family_vesting_claim.cabol   # exit 1 expected
direnv exec . dune exec pascard  -- parse test/family/locked_fc01/family_vesting_claim.pascard # exit 1 expected
direnv exec . dune exec adabasic -- parse test/family/locked_fc01/family_vesting_claim.abas    # exit 1 expected
direnv exec . dune exec karda    -- check test/family/locked_fc01/family_vesting_claim.karda   # exit 1 expected
direnv exec . dune exec cardalog -- check test/family/locked_fc01/family_vesting_claim.clog    # exit 1 expected
```

The exit-1 diagnostics are the campaign's recorded baseline (HARNESS.md):
rejection of the locked surface is the *pre-lock route* state, unchanged by
you. Your new forms are *additional* accepted surface, and the locked
fixture must still reject exactly as before (your lane is not the
route-landing lane).

## Value-level tests (no structural smoke)

Every new form ships tests that assert real semantics through the compiler,
not just "it parses":

- Prefer concrete-case evaluation: compile a small program using the new
  form and assert the lowered CPS primops and/or the golden UPLC output on
  concrete inputs (follow the exemplar tests your work order names).
- Error paths carry exact source positions (`file:line:col`); add a test
  asserting the located diagnostic for at least one malformed use of each
  new form.
- If your language has an existing golden `.uplc` corpus, add goldens for
  the new forms; regenerate mechanically (the Makefile targets), never
  hand-edit.

## Style-guide register (you propose, controller applies)

Your report ends with a section `REGISTER PROPOSAL` containing, verbatim
ready to paste: the new sanctioned rule (id `<LANG>-<next number>` or the
amendment text for an existing register row), a minimal DO example, and a
DON'T counter-example. You do NOT edit
`lode/language-family/corpus-translation-2026-09-17/sections/*.md` or
`STYLE-GUIDE.md` — the controller owns register files.

## Commits

- Commit on your lane branch only, in your worktree, as you go (small,
  well-described commits; the controller cherry-picks/merges serially).
- Commit message law: no `Co-authored-by:`, no `Generated-by:`, no
  attribution trailers of any kind; plain author identity only.
- Never push. Never create tags. Never rebase onto other lanes.

## Return contract (report)

Write `lode/language-family/gap-closure-2026-10-03/lanes/<LANE>-REPORT.md`
inside your worktree (this path is in your ACL for exactly this file) and
commit it. The report contains, in order:

1. **Summary** — what forms were added, files touched, commit list.
2. **Semantics table** — for each new form: surface spelling, argument
   types, return type, the UPLC/CPS lowering in one sentence, and the
   failure mode (reject/fail-closed) on missing/malformed data.
3. **Test evidence** — the commands you ran and their tail output
   (build green, `dune test -j 1` green, goldens, positions tests).
4. **Fixture pin check** — the before/after digests + route exits.
5. **GAP-class retirement claim** — which GAP-ANALYSIS-2026-10-02 census
   classes this lane retires or narrows (cite the class names, and the
   LIMITATIONS-bullet shape it unblocks, e.g. "value reads on outputs").
6. **Uncertainties / findings** — anything you could not do inside the ACL,
   pre-existing breakage evidence, design alternatives rejected.
7. **REGISTER PROPOSAL** — see above.

Be honest: an admitted limitation is a revise round; a hidden one is a
REJECT.
