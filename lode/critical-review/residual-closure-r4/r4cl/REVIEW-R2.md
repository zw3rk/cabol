verdict: REVISE

# R4CL — round-2 focused re-review

reviewer: gpt-6.1-sol (codex CLI, fresh context, round-2 focused re-review; assigned by the user on 2026-10-13)

## Scope (commits reviewed)

Read round-1 `lode/critical-review/residual-closure-r4/r4cl/REVIEW.md`
completely before examining the fix. Reviewed `3f4f3ae75ab431e8dd47fabd58d9a38229805f4c`
against its parent `7ba3f2a7ae207b47de83f149957061c8b7aec96e`, on
`family/r4cl-res01` (HEAD is the fix). The three round-1 MEDIUM points
are resolved. One inherited, still misleading assertion in the current
verbatim-ready KRD-30 text prevents ACCEPT; see new finding 1.

`git show --format= --name-status 3f4f3ae75` returned exactly:

```text
M	lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md
```

`git diff --numstat 3f4f3ae75^ 3f4f3ae75` returned exactly:

```text
96	21	lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md
```

The fix is report-only. CBL-42 and the dated re-base section are unchanged
(sections compared directly from `git show` and the worktree).

## Per-point resolution table with evidence

Paths below are repository-relative; `report` means
`lode/language-family/residual-closure-2026-10-05/lanes/R4CL-REPORT.md`.

| Round-1 point / related correction | Resolution and independent evidence |
|---|---|
| Retired count diagnostic | **Resolved.** `report:355` cites E2905. `src/karda/locked_ast.ml:45` defines it; `src/karda/locked_check.ml:607` emits the quoted message plus the operand type. Existing pins: `test/karda/test_karda_count_route.ml:288`, `:297`, `:307`, `:313`. My scalar, view, Boolean and vector probes reproduce the full message and location below. E2828 remains a reduction code (`locked_ast.ml:32`), not the count-misuse code. |
| KRD-06 ordering law omitted | **Resolved.** `report:378` states that a VALUE binding shadows the prim and the call must come first. Sequential bindings enter the value environment at `locked_check.ml:851`, `:872`, `:913`; an environment hit refuses a call before prim lookup at `:413`. Existing accept/refuse tests: `test_karda_count_route.ml:258`, `:273`. My prim-first probe passes; both reduction-bound and literal-bound `count` calls refuse E2905 below. |
| Operand wording too narrow | **Resolved.** `report:342`, `:345`, `:358` cover byte lists, Constr fields and unchecked fields. `locked_check.ml:609` accepts exactly `TBytesList \| TDataList \| TUnknown`, returning `TInt`; `locked_ast.ml:300` maps byte-list and unchecked datum fields accordingly. My datum-list, signatories, Constr-list and raw-datum-field probes pass. `test_karda_count_route.ml:216`, `:230` cover byte lists; `test/karda/test_ep_karda_m4.ml:543`, `:564` cover Constr/unknown lists. |
| Brackets-only claim / unapplied name | **Resolved.** `report:359`, `:374` distinguish application from a name read. `locked_check.ml:30` resolves bound names first and emits E2821 for an unbound unapplied prim. Both juxtaposition forms pass below; `n:count;` emits the exact quoted E2821 message; `count:3` and the exact `minNumSignatures` binding idiom pass. M4 pins: `test_ep_karda_m4.ml:546`, `:594`. |
| Remaining count semantics and semantic DON'T | **Supported.** `src/karda/locked_emit.ml:361` walks null/tail and adds one without inspecting elements; `:395` seeds zero; `:645` untags raw lists. Existing value assertions cover declared quorum/empty lists (`test_karda_count_route.ml:341`), malformed non-list rejection (`:417`), and duplicate membership (`:362`). I reran only the duplicate-membership value case: length quorum accepts, membership quorum rejects on the same `[a; a; dud]` / `[a]` context. This semantic DON'T is not a syntax refusal. |
| Report consistency and fix-round disclosure | **Consistent within this scope.** Historical E2828/11-test/pre-rebase-pin statements (`report:55`, `:148`, `:176`, `:225`) are explicitly superseded by `:395` and `:487`, as round-1 INFO already records. The current TestList has 13 entries (`test_karda_count_route.ml:438`). The existing sweep JSONL has exactly 770 rows, all HOLD, with 154 per language, matching `report:466`; census arithmetic at `:104` is 124; signature arithmetic at `:446` is 13+4+1=18 and 13+16+1=30. The current cabol SHA-256 is `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5`, matching the dated correction and `fixture-pins-stage0.txt:2`. `report:517` claims CLI probes only and `:537` explicitly excludes builds/test suites: no new gate rerun is claimed. Its 12 probe rows agree with my results. |

## Probes (command and exact output)

All new files are under the user-authorized probe directory. `--help`
confirmed `karda check FILE`; I invoked the prebuilt binary directly,
using `subprocess.run(..., timeout=30)` without any build. For each filename
below, the executed command is the following with that filename substituted:

```sh
B=/Users/angerman/Projects/zw3rk/cabol-r4cl-res01/_build/default/src/karda/karda_main.exe
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes
"$B" check "$P/<filename>"
```

Complete, exact commands, stdout, stderr and exits for all 23 CLI runs are
in [check-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/check-results.json) and
[reduction-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/reduction-results.json).
Successful checks also emit CPS optimization/structural-warning messages;
those streams are preserved there, not presented as silent success.

The spending probes use the production `spendingValidator` template
(`test_karda_count_route.ml:199`), with the declared datum module matching
the field. Constr probes use the production `anyValidator` template
(`test_ep_karda_m4.ml:465`). No invented field or reconstructed artifact.

Every DO code example and the fix's added spelling/name examples check
with exit 0 (exact stdout lines):

```text
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-quorum.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-signatories.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-constr-brackets.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-constr-juxtaposition.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-unchecked-datum.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-canonical-minNumSignatures.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-canonical-threshold.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-prim-before-binding.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-juxtaposition.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/do-count-value.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/discriminator-length.karda
ok: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/r4cl-probes/discriminator-membership.karda
```

These include the exact quorum block, signatories, Constr fields (bracket
and juxtaposition), unchecked datum field, canonical `minNumSignatures`
and `threshold` bindings, prim-before-binding composition, ``count datum`signers``,
and `count:3`. The two discriminator programs also check green.

Misuse probes return exit 1, empty stdout, and exactly the following stderr
(each heading supplies the filename for the command above):

`dont-scalar.karda`:

```text
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is Integer
```

`dont-view.karda`:

```text
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is PosixTime
```

`dont-boolean.karda`:

```text
KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is Boolean
```

`dont-vector.karda`:

```text
KARD-E2905 line 5, column 5-line 5, column 10: `count` counts a data list (a signatory list, Constr fields, or an unchecked list field); this argument is a Boolean vector
```

`dont-unapplied.karda`:

```text
KARD-E2821 line 4, column 5-line 4, column 10: primitive `count` is not a value: call it, as in count[...]
```

`dont-shadowed.karda`:

```text
KARD-E2905 line 6, column 5-line 6, column 10: `count` is bound to data, not a function: only lambdas, projections and types apply
```

`dont-shadowed-literal.karda`:

```text
KARD-E2905 line 5, column 5-line 5, column 10: `count` is bound to data, not a function: only lambdas, projections and types apply
```

The semantic membership DON'T was checked independently with the
already-built value test, one selected case, sequentially, with all test
log/cache outputs disabled:

```sh
/Users/angerman/Projects/zw3rk/cabol-r4cl-res01/_build/default/test/karda/test_karda_count_route.exe -only-test 10:eval-count-is-not-the-membership-sum -runner sequential -no-cache-filename -no-output-file -no-output-html-dir -no-output-junit-file
```

Exact stdout (exit 0; **one executed, twelve skipped**, not a 13/13 rerun):

```text
SSSSSSSSSS.SS
Ran: 13 tests in: 0.01 seconds.
OK: Cases: 13 Skip: 12
```

Exact stderr:

```text
CPS optimizations: 8 substitutions
CPS optimizations: 10 substitutions
```

## New findings with severity

1. **MEDIUM — a remaining register claim advertises a broken reduction path.**
   `report:350` says reductions own unknown-width integer lists, specifically
   that `+/` over such a list UnIData-sums each element (`:351`). This clause
   survives in the verbatim-ready KRD-30 proposal, but this unchecked datum
   list cannot currently reach that execution: the real check route fails
   CPS well-formedness. The same template's ``count[datum`data]`` checks green;
   substituting only ``s:+/datum`data; require["sum";s>=0];`` fails. The
   raw field is sanctioned `StakeDatumV1.StakeDatum.data`
   (`src/family_datums/family_datums_data.ml:1008`), typed `TUnknown`
   (`locked_ast.ml:307`) and accepted by the reduction checker
   (`locked_check.ml:396`). In `locked_emit.ml:680`, `r_head` is allocated
   but the walker never binds it with HeadList before using it at `:689`
   (sum) / `:696` (all); the compiled probe reports that exact free variable.
   Separate sum, all and bound-list probes reproduce the failure; a combined
   count/sum/all probe also fails. This is pre-existing executable behavior,
   not introduced by `3f4f3ae75`; it is a newly found misleading assertion
   left in the register deliverable.

   Minimal counterexample command: `"$B" check "$P/probe-unchecked-sum.karda"`.
   Exit 1, empty stdout, exact stderr:

```text
CPS optimizations: 7 substitutions
KARD-E2801 line 3, column 1-line 3, column 11: error: [BE-CPS-WF] Free variable in CPS (compiler bug): lk_red_head_68
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

   `"$B" check "$P/probe-unchecked-all.karda"` and
   `"$B" check "$P/probe-bound-unchecked-sum.karda"` return exit 1 with
   the identical stderr above. All sources and full records remain in
   the probe directory.

   Requested fix stays **report-only**: remove or qualify the unsupported
   unknown-list-reduction claim in KRD-30; retain the supported Boolean
   membership-vector reduction distinction. No source repair or executable
   gate rerun is required for that text correction. No other new finding.

## What I did not check

No dune, lake, build, full test suite, route-sweep rerun, census rerun, CABOL
runtime requalification, or historical contention reproduction. I inspected
existing test assertions and the existing sweep artifact; their historical
execution claims were not re-established here. The one selected built value
case above is the only test I reran. I did not independently reconstruct the
fix author's shell history; the report's no-build/no-suite disclosure is
consistent with the diff and independently reproduced CLI outcomes.
Only this dossier and probe-directory files were written. No commit, push,
source/test/report edit, or other checkout operation.
