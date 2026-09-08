# APPROVE — C03 R15 composition scanner/template scope — 2026-09-08

## Verdict and exact scope

**APPROVE the scanner, authoritative WORK ORDER template, and four manual
merge-resolution decisions at exact committed head
`019902d8a4a2dc8d499f9a71c74b78348eb6192f`.**

Worktree:
`/Users/angerman/Projects/zw3rk/cabol-c03-composition-20260908`

Composition merge:
`692b3dd28bb47650b64c654fcb19464fffb2693c`

Parents:

- root integration parent: `9afe6a345d2dc3d1d8c78a83767ed1688b8d63ed`
- immutable C03 candidate parent: `5740e3a145d130177654bb39ffe5841c52bc4a91`
- common base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`

Focused repair history after the merge:

```text
b7a78fc39 test(family): expose static parameter dispatch forms
af8c072fc fix(family): resolve known parameter dispatch forms
9a1e3c335 test(family): bind work-order template to required task identity
809296beb test(family): expose remaining literal dispatch expansions
830305756 fix(family): classify unresolved dispatch expansions conservatively
660b9e194 test(family): expose literal dispatch assignment flow
c56e6f78b fix(family): retain static dispatch assignment flow
173f45a8f test(family): retain possible dispatch across assignment transforms
019902d8a fix(family): propagate possible dispatch through static assignments
```

This approval does not yet approve the whole composition head. At review time
the worktree also had an uncommitted change to
`scripts/test/family/test_glm_four_launchers.sh` from a separate watchdog
investigation. That file is outside this focused repair range. The whole
composition remains held until that experiment finishes, the worktree returns
to an exact reviewable state, and its lifecycle disposition is reviewed.

## Scanner repair assessment

The final scanner resolves the ordinary `$name` and `${name}` forms. It parses
the `?`, `-`, `+`, and `=` parameter operators with and without `:` when the
value is known. For unresolved transforms, it classifies a literal dispatch
alternative or a reference to a known dispatch-valued variable
conservatively. Static assignments retain that possible-dispatch state through
aliases, parameter transforms, default-assignment side effects, and a third
alias. A later literal safe overwrite clears the state.

The scanner does not execute shell expansion. The implementation uses a
classification sentinel for possible dispatch and preserves the existing
non-executing `printf`/`echo` reference boundary. This is an appropriate
fail-closed repair for the reviewed static executable-position class.

Fresh independent direct/bounded probes passed for:

```text
${dispatcher:?must-set}
${dispatcher?must-set}
${dispatcher:-./unused}
${dispatcher-./unused}
${dispatcher:+./glm-dispatch.sh}
${dispatcher+./glm-dispatch.sh}
${dispatcher:=./unused}
${dispatcher=./unused}
${dispatcher#not-a-prefix}
${dispatcher%not-a-suffix}
${dispatcher/not-present/replacement}
${missing:-./glm-dispatch.sh}
${missing-./glm-dispatch.sh}
```

The matrix required every direct form to report
`direct dispatch lacks glm_bounded_start` and every matching
`glm_bounded_start` plus unconditional `glm_bounded_wait` form to pass.

The independent assignment-flow matrix also passed:

- plain static alias;
- prefix, suffix, and substitution transforms of a known dispatch value;
- a transformed second alias followed by a third alias;
- `${alias:=$dispatcher}` side effect used first as a `printf` argument;
- literal `${alias:=./glm-dispatch.sh}` side effect;
- safe `printf` alias control;
- explicit safe overwrite after a conservative dispatch classification.

## Authoritative template assessment

`.grok/skills/glm-lane/references/work-order-template.md` now requires:

- a task name;
- `cabol-<lane>-<task>` worktree identity;
- `family/<lane>-<task>` branch identity;
- an exact required 40-hex reviewed controller base;
- the absolute controller root.

It no longer names `family/*-dev` or an optional short base. A unit regression
reads the actual authoritative template and verifies these fields and negative
conditions. This closes the template inconsistency in the immutable-candidate
review.

## Merge-resolution assessment

`git show --remerge-diff 692b3dd28` identifies exactly four manual conflicts:

1. Makefile `.PHONY`: the resolution retains root's D03 targets and C03's FE
   isolation, dispatch-doc, four-launcher, installer, installed-client, and
   install targets.
2. `WO-OX-CARDALOG-BOUNDED-SPECIALIZATION.md`: current product and approval
   text remains; cwd and branch are task-qualified for OX-H03.
3. `WO-OX-CARDALOG-COMPARISONS.md`: current product and approval text remains;
   cwd and branch are task-qualified for OX-H05; the duplicate Lane field is
   absent.
4. `WO-OX-CARDALOG-REAL-VALUE-WALK.md`: the newer existing
   `cabol-cardalog-ox-h12-r1` / `family/cardalog-ox-h12-r1` identity remains;
   the competing duplicate header is absent.

No conflict marker remains in the reviewed live controller, skill, WORK ORDER,
or family-test paths.

## Exact commands and outcomes

```text
git rev-parse HEAD
# 019902d8a4a2dc8d499f9a71c74b78348eb6192f

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60s \
  python3 -m unittest -q scripts/test/family/test_glm_dispatch_docs.py
# exit 0; Ran 44 tests; OK

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60s \
  python3 scripts/test/family/check_glm_dispatch_docs.py --repo .
# exit 0; repository census PASS

git diff --check 9afe6a345d2dc3d1d8c78a83767ed1688b8d63ed..HEAD
# exit 0

independent scan_text direct/bounded/reference/overwrite matrix
# exit 0; all 23 classified cases PASS
```

Focused review logs:

```text
/private/tmp/cabol-completion-20260908/c03-r15-composition-rereview-logs/
```

The manager's paired RED/GREEN logs are:

```text
/private/tmp/cabol-completion-20260908/c03-conservative-expansion-red.log
/private/tmp/cabol-completion-20260908/c03-conservative-expansion-green.log
/private/tmp/cabol-completion-20260908/c03-assignment-flow-red.log
/private/tmp/cabol-completion-20260908/c03-assignment-flow-green.log
/private/tmp/cabol-completion-20260908/c03-assignment-taint-red.log
/private/tmp/cabol-completion-20260908/c03-assignment-taint-green.log
/private/tmp/cabol-completion-20260908/c03-template-regression-red.log
/private/tmp/cabol-completion-20260908/c03-parameter-template-green.log
```

No repository file, commit, branch, installed skill, running process, or
upstream state was changed by this focused review.
