verdict: ACCEPT

# R4CL — round-3 focused re-review

reviewer: gpt-6.1-sol (codex CLI, fresh context, round-3 focused re-review; assigned by the user on 2026-10-13)

## Scope

Read `REVIEW-R2.md` completely first. Reviewed
`93278e08dd052321d502cc9aa1bee00665a556af` against its parent on
`family/r4cl-res01`; HEAD and the tracked worktree match that fix.
`git show --format= --name-status 93278e08d` returned exactly:

```text
M	lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md
```

`git diff --numstat 93278e08d^ 93278e08d` returned exactly:

```text
56	5	lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md
```

Only the report changed. Below, `report` means that repository-relative path.

## Resolution of the round-2 finding with evidence

**Resolved.** `report:350` restricts the working reduction claim to Boolean
membership vectors; `report:353` explicitly says unchecked-list reductions
do not compile. My `+/` and `&/` membership probes compile, all three
unchecked-list reductions reproduce the quoted diagnostic at `report:574`,
and `count[datum`data]` over the same StakeDatumV1 field compiles.

Read all 592 report lines and searched the whole file with:

```sh
rg -n 'UnIData|unknown-width|unknown|unchecked|TUnknown|reduct|\+/|&/' lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md
```

No remaining statement offers an unchecked/unknown-width list reduction
as working. The old assertion at `report:148` is explicitly SUPERSEDED;
`report:550` recounts the rejected assertion and immediately says it does
not compile. Other unchecked-list claims concern `count`, not reductions.
The dated re-base and fix-round-1 corrections (`report:424`, `report:490`)
still govern historical E2828 and pre-rebase operand/spelling statements.

The new section is consistent with independently reproduced CLI results:
three identical failures, seven CPS substitutions (`report:568`), and
successful membership reductions with nine substitutions (`report:582`).
Successful checks also emit structural warnings; full streams are retained
below. It claims no build or executable repair (`report:553`, `report:587`).
The defect description matches `src/karda/locked_check.ml:396` and the
unbound head used at `src/karda/locked_emit.ml:680`, `:689`, `:696`.
`git show e582c2e00:src/karda/locked_surface.ml` also contains that unbound
head in the pre-lane walker (`:2522`, `:2531`, `:2538`), supporting the
pre-existing-defect disclosure. Its repair remains outside this lane.

No regression in the other KRD-30 corrections:

| Report claim | Independent check-route evidence |
|---|---|
| E2905; scalar/Boolean/vector/view refusals (`report:358`) | Four misuse probes refuse E2905 with the stated operand types and locations. |
| Operand law (`report:361`) | Declared datum list, signatories, Constr fields and unchecked field all compile. |
| Juxtaposition (`report:363`) | Both `count datum`signers` and `count constrFields ctx`redeemer` compile. |
| Ordinary name / E2821 (`report:366`, `report:377`) | Both canonical threshold bindings and `count:3` compile; unbound `n:count;` refuses E2821. |
| Ordering law (`report:381`) | Prim-before-binding compiles; the same call after `count:+/signed;` refuses E2905. |

## Probes (command and exact output)

Generated 22 fresh probe sources from the production spending/any-validator
templates (`test/karda/test_karda_count_route.ml:199`,
`test/karda/test_ep_karda_m4.ml:465`). Ran the prebuilt binary directly,
sequentially, with `subprocess.run(..., timeout=30)`, without building.
For every filename below, the command was:

```sh
B=/Users/angerman/Projects/zw3rk/cabol-r4cl-res01/_build/default/src/karda/karda_main.exe
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes
"$B" check "$P/<filename>"
```

[check-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes/check-results.json)
contains every expanded command, exit, and complete exact stdout/stderr
(including all successful-check warnings). Thirteen checks succeed;
nine produce the expected refusals.

`unchecked-sum.karda`, `unchecked-all.karda`, and
`bound-unchecked-sum.karda`: each exit 1, empty stdout, identical exact stderr:

```text
CPS optimizations: 7 substitutions
KARD-E2801 line 3, column 1-line 3, column 11: error: [BE-CPS-WF] Free variable in CPS (compiler bug): lk_red_head_68
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

`membership-sum.karda`, `membership-all.karda`, and
`membership-all-direct.karda`: each exit 0, with the exact stderr first line
`CPS optimizations: 9 substitutions`. `unchecked-count.karda`: exit 0,
stderr begins `CPS optimizations: 8 substitutions`; its source differs
from `unchecked-sum.karda` only by replacing `+/datum`data` with
`count[datum`data]`. Exact stdout, one line per respective command:

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes/membership-sum.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes/membership-all.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes/membership-all-direct.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-r3-probes/unchecked-count.karda
```

The other nine exit-0 probes are `declared-quorum.karda`,
`signatories-count.karda`, `constr-count-brackets.karda`,
`constr-count-juxtaposition.karda`, `datum-count-juxtaposition.karda`,
`prim-before-binding.karda`, `canonical-threshold.karda`,
`canonical-minNumSignatures.karda`, and `bound-count-value.karda`.

The remaining six probes each exit 1, with empty stdout and exactly this
single-line stderr (filenames label the respective command):

```text
count-scalar.karda:
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is Integer
count-view.karda:
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is PosixTime
count-boolean.karda:
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is Boolean
count-vector.karda:
KARD-E2905 line 5, column 5-line 5, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is a Boolean vector
shadowed-count.karda:
KARD-E2905 line 6, column 5-line 6, column 10: `count` is bound to data, not a function: only lambdas, projections and types apply
unapplied-count.karda:
KARD-E2821 line 4, column 5-line 4, column 10: primitive `count` is not a value: call it, as in count[...]
```

## New findings

None. No revised working-form claim is contradicted by these probes.

## What I did not check

No dune, lake, build, test executable/suite, sweep, census, fixture-pin rerun,
or CABOL runtime requalification. Existing value assertions for empty/non-list
counts and the membership discriminator were inspected, not rerun. Historical
gate execution and the fix author's shell history were not independently
reconstructed. No executable gate rerun or defect repair is required for
this report-only resolution. Wrote only this dossier and the authorized
round-3 probe files/results; preserved the existing untracked sweep artifact.
No commit or push.
