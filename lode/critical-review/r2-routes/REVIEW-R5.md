Reviewer: codex gpt-6.1-sol, lane 77 review r5 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

## Verdict: REVISE

**One BLOCKING finding:** the purpose gate proves the entry context's ScriptInfo kind, but `si_gate_proven` suppresses the check for **every** context value. A supported datum schema can supply a different context to an inlined helper. With the outer ledger context valid, HEAD accepts all four non-Constr ScriptInfo kinds in that second context; accepted PRE `ce729eb1e` rejects them. This leaves an accepted-lane regression despite repairing all five r4 helper-only probes.

Reviewed `git diff cab2532f8 996e57e18`, branch `family/r2-routes-20261112`, HEAD `996e57e18764b0002d3a52be86390fcd35d2bce9`. Read REVIEW-R4.md, its probes, the r5 order, author report, and relevant evidence/code. No code fixes or tracked-worktree writes. Evidence below is in this review directory unless stated otherwise.

## BLOCKING

### B1. A gate check of the entry value does not dominate the kind of a different context value

Minimal complete validator, `gate-datum.clog`:

```prolog
:- module(review_probe, [main/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(main/1).
:- use_module(nested_schema).
:- predicate(helper/1).
:- argument(helper/1, 1, script_context, in).
:- determinism(helper/1, semidet).
helper(script_context(_Tx, _R, _Info)).
main(script_context(_T,_R,spending_script(_F,just(payload(C))))) :- helper(C).
```

Sibling schema, `nested_schema.clog`:

```prolog
:- constructor(datum, 0, payload(script_context)).
```

Supply a valid spending context whose inline datum is `payload(C)`. `C` is a separate Data value, `Constr 0 [validTxInfo, Constr 0 [], SI]`. Keep the outer ScriptInfo and both TxInfo envelopes valid, and change **only the inner SI**. Complete pinned-pluc arguments are in `gate-datum.inputs.json`; the generator is `adversarial.py`.

| Inner SI | BASE, all three levels | PRE default | PRE -O1 / -O0 | HEAD, all three levels |
|---|---|---|---|---|
| Valid spending ScriptInfo | accept | accept | accept | accept |
| `I 0` | accept | reject, builtin fault | reject, error term | **accept** |
| `B #00` | accept | reject, builtin fault | reject, error term | **accept** |
| `List []` | accept | reject, builtin fault | reject, error term | **accept** |
| `Map []` | accept | reject, builtin fault | reject, error term | **accept** |
| `Constr 99 [I 7, B #78, List []]` | accept | accept | accept | accept |

Levels are default, `-O1`, and `-O0`. Accept means evaluator exit 0 with unit; reject means evaluator exit 6 with the recorded rejection kind. These are successful production CLI compilations followed by actual pinned-pluc evaluations. No setup failure is counted as rejection.

**Changed location:** `src/cardalog/locked_lower_common.ml:743-748`, especially the unconditional `scope.si_gate_proven` at **:744**. It returns true without testing which value `scrutinee` denotes. The flag is set once for the entire program at `src/cardalog/locked_lower.ml:1159`, then the helper's first SI check is omitted by `src/cardalog/locked_lower_common.ml:1134-1146`. The purpose gate unwraps only the entry parameter's field 2 (`src/cardalog/purpose_shape_gate.ml:476-482`); it never checks the datum-derived `C`'s ScriptInfo. Temporal domination by a check of another value is insufficient.

The same four reject-to-accept changes reproduce with `--unchecked=purpose` and with `--unchecked=purpose-tag`, at all three levels: **36 PRE→HEAD acceptance regressions** across checked / those two policies. With `--unchecked=ledger-context`, both PRE and HEAD accept the malformed inner SI, as the disabled class permits; those cells are not findings. BASE accepts these inner-SI inputs too, which does not meet the required PRE contract.

Constrain the gate-derived fact to the context value it actually checks, including only established aliases. A first match of a different value must retain its own check. Add a real-input regression for a second context under a named-purpose entry. This is the same-value requirement from the r5 order, not a request to validate arbitrary datum contents automatically: the user program explicitly matches that datum value as `script_context`.

Evidence: `adversarial-{PRE,HEAD,BASE}/results.json`, generated `.uplc` files, the two source files above, `gate-datum.inputs.json`, and `adversarial-comparison.json`. The r4 parent already omitted this helper check; r5 repairs the five original cases but still does not restore PRE on this additional supported route.

## Requested probes and dominance review

### Five review-r4 helper-only routes

Freshly reran `whole-helper`, `whole-layers`, `whole-library-redeemer-layers`, `whole-library-tx-layers`, and `whole-library-datum-layers` on PRE, HEAD, and BASE, at default / `-O1` / `-O0`: **270 completed evaluations**.

- PRE and HEAD agree on all **90/90** verdict/rejection-kind cells: valid spending and arbitrary Constr-99 accept; Integer/Bytes/List/Map ScriptInfo reject. Default uses builtin fault; `-O1` and `-O0` use the error term.
- BASE accepts all four non-Constr kinds: exactly **60 intended BASE→HEAD changes**, including the supplementary `-O0` cells.
- All compilations and evaluations completed without experiment errors. Evidence: `probe.py`, `{BASE,PRE,HEAD}/results.json`, and `comparison.json`.

### Other requested paths

`adversarial.py` ran **306 evaluations per revision** on PRE and HEAD, with static refusals recorded separately. The only verdict/kind differences are B1's 36 cells.

- Multi-clause helpers: tested a checking clause followed by a raw-variable clause, and the reverse order, followed by another matching helper. All malformed SI values still reject. Clause alternatives are the supported disjunction mechanism; literal `(A; B)` is a parser refusal on both revisions.
- Count and Fold: `count(helper(C), N), N >= 0, helper(C)` and a `sum` over a helper whose context pattern filters rows, followed by a Bool match. No missed checks. Literal `findall/3` is refused as unknown (`CLOG-E3008`) on both revisions; the supported `count`/`sum` paths exercise Count/Fold directly.
- Negation: the language's `not(helper(C)), helper(C)` keeps malformed-SI rejection. Literal backslash-plus syntax is a parser refusal; `not` lowers through Count. Valid contexts reject this deliberately contradictory program on both revisions.
- Helper before checking helper: a raw-variable helper call preceding the first context match retains the check.
- Two context variables: checked both orders of a helper on the entry variable and a helper on a `context/1` result. Also checked the outer context first, then a distinct datum-contained context in a later helper (`distinct-datum`): malformed inner SI still rejects when there is no program-global purpose gate. The named-entry variant exposes B1. Attempted direct context reconstruction with `=` is outside this parser; the declared datum route provides an authentic distinct value instead.
- Direct and mutual recursion: both refused with `CLOG-E3016` on PRE and HEAD at all three levels; no recursive lowering occurs.
- Named-purpose gate plus `context/1` re-match: checked default policy and each of `--unchecked=ledger-context`, `--unchecked=purpose`, `--unchecked=purpose-tag`. Non-Constr **entry** SI still rejects. The gate is emitted independently of those options and still unwraps entry SI; B1 concerns its unjustified application to another value.

The continuation-scoped `si_proven` table uses exact CPS variable names and `Fun.protect` removal. Its Bool-only marking and refusal to mark Count/Fold paths are consistent with these probes. I found no independent branch-lifetime leak in that table. The program-global gate shortcut is unsound.

## Headroom, artifacts, survey, and maintained cells

`test_guard_blueprint` passes **4/4**, including all source/level floor checks and blueprint/Flat coherence. `test_guard_blueprint.ml` and its floors are unchanged from BASE. Fresh BASE/HEAD compilations additionally establish **12/12 byte-identical UPLC-text and Flat artifact pairs** for CU-125, the locked fixture, and owner_wins across the four levels.

| CU-125 level | Unchanged floor / measured maximum | Flat bytes BASE = HEAD |
|---|---:|---:|
| default | 327 | 1850 |
| -O0 | 11 | 4852 |
| -O1 | 19 | 4816 |
| -O2 | 171 | 4108 |

Each maximum successfully Flat-encodes; maximum + 1 exits 2 with `Term nesting too deep in flat encode`. Evidence: `measure.py`, `measure-results.json`, `measure.log`, and `guard-blueprint.log`.

Fresh R2-var / R2-tx entry artifacts remain identical to r4 at default and `-O1` in both representations (225/645 and 350/891 Flat bytes). R1 and the named-purpose probes also remain identical: **34 entry/R1/named artifact pairs** checked. The five helper routes and `R2-body-redeemer` / `R2-body-datum` match PRE in text and Flat (**14 pairs**). To be precise, those two R2-body probes do change from r4: their `context/1`-derived variables conservatively keep the check. The author report discloses that distinction. Evidence: `artifact-comparison.json`, `artifacts/results.json`, and `artifacts.log`.

The 60-column survey was freshly executed: **360/360 verdict cells unchanged**, and the full result JSON, including artifact hashes, bytes and recorded costs, equals both the retained author r5 result and r4 result. Evidence: `survey/results-r5.json` and `survey.log`.

The new cells at `test/cardalog/test_locked_purpose.ml:169-244` compile real programs and pass actual `U.Constr` / `U.I` / `U.B` / list / map Data to `Eval.evaluate_validator_with_data`; they do not reconstruct verdicts or use synthetic result dictionaries. I reproduced their exact six Data inputs for both programs and both levels with pinned pluc: **24/24 expected verdicts**, including the empty-byte-string mutation used by the maintained test. Evidence: `maintained_cells.py`, `maintained-cells.inputs.json`, `maintained-cells.results.json`. I did not execute the reference evaluator, consistent with the evaluation restriction.

`test/cardalog/dune` changes only the `test_locked_purpose` stanza's libraries list, adding `cabol.common` for `Optimization_level`. No other stanza changes. `git diff --check cab2532f8 996e57e18` passes. No additional blocker was found in the four-file fix diff.

## Commands, provenance, and limits

- `DUNE_CACHE=disabled timeout 900 direnv exec . dune build -j 1 @install` — exit 0 (`build.log`).
- `DUNE_CACHE=disabled timeout 180 direnv exec . dune build -j 1 test/cardalog/test_guard_blueprint.exe` — exit 0 (`focused-build.log`).
- From this scratch directory, with pinned pluc first on PATH, scratch TMPDIR and `OUNIT_RUNNER=sequential`: `timeout 240 /Users/angerman/Projects/zw3rk/cabol-r2routes/_build/default/test/cardalog/test_guard_blueprint.exe` — exit 0, 4/4 OK.
- `PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 <review-dir>/probe.py HEAD` and likewise PRE / BASE — exit 0. Reused r4's built PRE/BASE executables; their SHA-256 digests still match r4 provenance, and relevant archived source bytes match `git show ce729eb1e:...` / `af229f683:...`.
- `PYTHONDONTWRITEBYTECODE=1 timeout 480 python3 <review-dir>/adversarial.py HEAD` and likewise PRE — exit 0. Also ran the B1 program on BASE using the same driver.
- `PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 <review-dir>/measure.py`, `... artifacts.py`, `timeout 480 ... survey.py`, and `timeout 120 ... maintained_cells.py` — all exit 0. Each individual compiler invocation is bounded to 120 or 180 seconds; each evaluator invocation is bounded. Flat encoding uses the same pinned pluc.

All evaluations use only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. No full `dune test`, reference evaluation, source fixes, commits, pushes, stash operations, or environment-variable dumps. All scratch and this review are confined to the requested review directory; tracked worktree status remains clean. The author's broader reported suites were inspected as evidence, not independently rerun or claimed here. This is a focused compiler-correctness/security review, not family-wide release qualification.
