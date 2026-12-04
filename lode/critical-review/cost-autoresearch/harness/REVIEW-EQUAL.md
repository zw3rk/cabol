verdict: REVISE
# Independent review of the cost guard's equal mode
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff 659ab06cd..HEAD` on `family/cost-equal`, one commit:
`18a9fe1f1 cost: equal mode for one verdict matrix across languages`. The diff
changes `scripts/cost/guard.py`, adds `scripts/test/cost/test_equal.py`, adds the
Make target, and updates the cost section of `USAGE.md`. Read the supplied work
order, the applicable instructions, and `REVIEW.md` / `REVIEW-R2.md` alongside
the changed code and existing matrix/compare paths.

The ordinary equality/difference/coverage cases work, the existing 73 tests
pass, and the supplied real matrix reproduces all four required counts.
**REVISE:** invalid verdict/kind cells can report equality; the Make recipe
never cleans its temporary directory; an invalid UTF-8 input exits 1 rather
than the required input-error status 2.

This dossier is the only worktree modification. No commit was made. Probe
programs, inputs, outputs, baseline extraction, and logs are under:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cost-equal-probes/
```

Commands below run from the worktree with `P` abbreviating that absolute
directory, `A` the author's absolute `scratchpad/takeover/grok/cost-equal`
directory, and `PYTHONDONTWRITEBYTECODE=1`. Only Python 3 standard-library
programs were used for execution probes. `probes.py` records the exact argv,
exit, stdout, and stderr of **73 CLI runs** in `results.json` and `probes.log`,
and separately saves each run's streams. It does not invoke compilers.

```sh
python3 -u "$P/probes.py" > "$P/probes.log" 2>&1
python3 -u "$P/mutations.py" > "$P/mutations.log" 2>&1
```

Both diagnostic drivers exited 0. Those exits mean the drivers completed;
the observed guard statuses, including the failures below, are recorded
individually. `mutations.py` changes definitions only in memory and runs the
author's nine equal-mode tests against each mutation. It reads the Make
recipe without executing it.

## Behaviour table

Observed text below is exact unless explicitly described as a summary or
excerpt. `\n` denotes a newline. Complete streams and concrete inputs are in
`results.json` and the per-probe files.

| Input / probe | Expected | Observed |
|---|---|---|
| Two valid equal cases, default reference (`equal-valid`) | 0; equality | 0; stdout `other: 0 differing rows\nall equal to ref\n`; stderr empty |
| Three valid rows in different orders (`equal-reordered`) | 0 | 0; same stdout as `equal-valid` |
| Two planted verdict differences, names `a`, `z` (`verdict-difference`) | 1; both rows printed | 1; stdout `other: 2 differing rows\nother a accept/None -> reject/check\nother z reject/check -> accept/None\n1 case differs from ref\n` |
| Kind only: check → evaluator (`kind-difference`) | 1; row printed | 1; stdout `other: 1 differing row\nother x reject/check -> reject/evaluator\n1 case differs from ref\n` |
| Kind only: check → non_unit (`non-unit-kind-difference`) | 1; row printed | 1; stdout `other: 1 differing row\nother x reject/check -> reject/non_unit\n1 case differs from ref\n` |
| `alpha`, `beta` agree with each other; both differ from explicitly selected, last-named `ref` (`two-agree-against-reference`) | 1; both compared to ref | 1; stdout `alpha: 1 differing row\nalpha x reject/evaluator -> reject/check\nbeta: 1 differing row\nbeta x reject/evaluator -> reject/check\n2 cases differ from ref\n` |
| First non-reference case equal; last differs (`last-case-differs`) | 1; last checked | 1; stdout `same: 0 differing rows\nlast: 1 differing row\nlast x reject/check -> reject/evaluator\n1 case differs from ref\n` |
| Shared row agrees, differing name sets (`row-set-difference`) | 2; all exclusive names printed | 2; stdout empty; stderr `equal: row names differ for other: only in ref: a-ref, z-ref; only in other: a-other, z-other\n` |
| Two cases with distinct coverage differences (`row-set-multiple-cases`) | 2; both cases' exclusive names | 2; stderr `equal: row names differ for alpha: only in ref: x; only in alpha: a\nequal: row names differ for beta: only in ref: x; only in beta: b\n` |
| Missing named case (`missing-case`) | 2 | 2; stderr `equal: missing case other\n` |
| Single case (`single-case`) | 2 | 2; stderr `equal: fewer than two cases\n` |
| No `--case` (`zero-cases`) | 2 | 2; argparse reports the required `--case` argument |
| Same selector twice, with/without another case (`duplicate-selector`, `duplicate-selector-with-other`) | 2 | Both 2; stderr `equal: duplicate case ref\n` |
| Reference exists in file but is not named (`external-reference`) | 2 | 2; stderr `equal: reference unselected is not a named case\n` |
| Compile failure instead of rows (`compile-failure`) | 2 | 2; stderr `equal: experiment failure in other: compiler exploded\n` |
| Experiment timeout instead of rows (`experiment-failure`) | 2 | 2; stderr `equal: experiment failure in other: evaluator timed out\n` |
| Error status or error field alongside valid rows (`error-with-valid-rows`, `error-field-with-valid-rows`) | 2 | Both 2; stderr `equal: experiment failure in other: failure with leftover rows\n` |
| Excluded case, no rows (`excluded`) | 2 | 2; stderr `equal: experiment failure in other: no verdict rows (status excluded)\n` |
| Rows absent/null, object rather than list, or zero rows (`rows-missing`, `rows-wrong-shape`, `zero-rows`) | 2 | All 2; stderr `equal: experiment failure in other: no verdict rows (status measured)\n` |
| Both cases have zero rows (`both-zero-rows`) | 2; no vacuous equality | 2; stderr `equal: experiment failure in ref: no verdict rows (status measured)\nequal: experiment failure in other: no verdict rows (status measured)\n` |
| Invalid case status (`invalid-status`) | 2 | 2; stderr `equal: experiment failure in other: no verdict rows (status garbage)\n` |
| Duplicate row hides an earlier opposite kind (`duplicate-row-hides-flip`) | 2 | 2; stderr `equal: duplicate row name in other: x\n` |
| Duplicate named case ID hides an earlier difference (`duplicate-case-id`) | 2 | 2; stderr `equal: duplicate case id other\n` |
| Verdict `error`, `unknown`, null, boolean, list, object, or absent (`invalid-verdict-*`, `missing-verdict`) | 2 | All 2; diagnostics identify each case, row `x`, and the invalid verdict |
| Row is not an object (`non-object-row`) | 2 | 2; diagnoses a non-script verdict in both cases |
| Row name absent, null, empty, or object (`missing-name`, `null-name`, `empty-name`, `object-name`) | 2 | All 2; stderr `equal: ref has a row with no name\n` |
| Both reject rows omit `reject_kind` (`reject-kind-missing`) | 2 | **0**; stdout `other: 0 differing rows\nall equal to ref\n`; stderr empty |
| Both reject rows have null kind (`reject-kind-null`) | 2 | **0**; same false equality stdout |
| Both reject rows have kind `timeout`, empty string, boolean, object, or list (`reject-kind-unknown`, `-empty`, `-boolean`, `-object`, `-list`) | 2 | **All 0**; same false equality stdout |
| Both accept rows carry kind `check` (`accept-carries-kind`) | 2 | **0**; same false equality stdout |
| Only non-reference reject has null kind (`only-other-reject-kind-null`) | 2 | **1**; stdout `other: 1 differing row\nother x reject/check -> reject/None\n1 case differs from ref\n` |
| Only reference accept carries kind (`only-reference-accept-kind`) | 2 | **1**; stdout `other: 1 differing row\nother x accept/check -> accept/None\n1 case differs from ref\n` |
| JSON null, array, string, number, empty object, or object-valued `cases` (`json-*`) | 2 | All 2; stderr `equal: not a matrix document\n` |
| Non-object case; absent ID; empty cases (`json-case-not-object`, `json-case-without-id`, `json-empty-cases`) | 2 | All 2; respectively `equal: a case is not an object\n`, `equal: missing case id\n`, `equal: missing case ref, other\n` |
| Text that is not JSON (`not-json`) | 2 | 2; stderr identifies the file and `Expecting value: line 1 column 1 (char 0)` |
| Nonexistent file (`missing-file`) | 2 | 2; stderr identifies the file and `No such file or directory` |
| File containing byte `0xff` (`invalid-utf8`) | 2; input diagnostic | **1**; stdout empty; unhandled `UnicodeDecodeError` traceback |
| Repeated fixed command, different hash seeds; then reordered cases/rows (`deterministic-1`, `-2`, `-reordered`) | Identical stdout, stderr and JSON bytes; 1 | All identical; all exit 1. Exact output below |
| Existing `compare`, identical documents, old and current guard | 0; unchanged | Both 0; stdout `[]\n`; stderr `no flips\n` |
| Existing `compare`, source digest changed, old and current guard | Refused; unchanged | Both 1; stdout empty; stderr `coverage: source digest differs for a\n` |
| Existing `compare`, kind changed, old and current guard | 1; unchanged | Both 1; identical flip JSON; stderr `1 flip(s)\n` |
| Existing harness test discovery | All pass | 0; **73 tests, OK**, no skips |
| Author's real five-fixture matrix, PasCard reference, twice | 1; counts 34 / 28 / 28 / 27 | Both 1; required counts; identical stdout and JSON bytes; all 117 differing rows checked independently |
| Make target aggregate membership (static) | Standalone | Only occurrences are `.PHONY` and its own definition; no aggregate dependency/invocation |
| Make target matrix-build failure propagation (static) | Nonzero; equal not invoked | Recipe uses `matrix ... && equal ...`; no failure suppression |
| Make target cleanup (static) | Remove temporary files on failure | **Fails requirement:** `mktemp -d`, no cleanup command or trap anywhere in recipe |

## Findings and exact required changes

### E1 — High: an invalid verdict/kind cell can be reported equal

Locations: `scripts/cost/guard.py:632` (`_experiment_failure`), `:650`
(`_index_rows`), and `:745` (comparison). The new validation checks verdicts
and row names but does not validate their rejection-kind relationship.
`.get("reject_kind")` then treats absent and null kinds alike. Matching
invalid values compare equal. The existing `_validate_document` for
`compare` already enforces this relationship and the three `REJECT_KINDS`.

Independent reproducers, each expected to exit 2:

```sh
python3 scripts/cost/guard.py equal "$P/reject-kind-missing.json" --case ref --case other
python3 scripts/cost/guard.py equal "$P/reject-kind-null.json" --case ref --case other
python3 scripts/cost/guard.py equal "$P/accept-carries-kind.json" --case ref --case other
```

**Each exits 0**, stderr empty, stdout exactly:

```text
other: 0 differing rows
all equal to ref
```

In the first two inputs the sole row `x` rejects but provides no rejection
kind. In the third it accepts while carrying `check`. Both named cases use
the same invalid cell; the guard therefore claims equality without having
established two valid outcomes. Five additional invalid-kind forms also
produce this exact false pass. Invalid cells on only one side instead exit
1, wrongly treating an input error as a script-outcome difference.

**Required change:** validate every row of every selected case, including
the reference, before comparing or emitting equality/JSON. For a reject,
require a string in the existing `REJECT_KINDS` (`check`, `evaluator`,
`non_unit`); missing/null/unknown/non-string kinds must exit 2. For an accept,
allow only an absent/null kind; any non-null kind must exit 2. Identify the
case and row in the diagnostic. Add regressions for matching invalid cells
on both sides and invalid cells on each side separately, asserting exit 2
and no equality output. Keep `equal`'s permission to compare different
sources and keep the existing `compare` identity restrictions.

### E2 — Medium: the Make target retains all temporary artifacts

Location: `Makefile:1430`. The complete recipe ends at the `equal` command.
It allocates `work` with `mktemp -d` and writes the matrix and compiled
artifacts there, but has no cleanup action or trap. This includes the
expected exit-1 path today and matrix-generation failures after creating
the directory. This is a static finding; the target was **not run**, as
instructed.

Command: `python3 -u "$P/mutations.py"`. Its exact static-audit output is:

```text
MAKE_REFERENCES [(1425, '.PHONY: test-cost-fixture-matrix'), (1429, 'test-cost-fixture-matrix: ## Compare the five locked vesting fixtures to PasCard. Expected to fail until that compiler work lands. Not part of make test.')]
MAKE_AUDIT {'phony': True, 'help': True, 'cleanup_present': False, 'matrix_and_equal_chained': True, 'bindir': True, 'default_evaluator': True}
```

**Required change:** arrange cleanup of the successfully created temporary
directory on success and failure, including matrix-build failure and
`equal`'s expected nonzero result. Preserve the failing command's status;
cleanup must not turn failure into success. Retain the `&&` sequencing,
standalone target, five selectors, installed bindir, default evaluator,
PasCard reference, and expected-failure help text.

### E3 — Low: a decoding failure uses the verdict-difference status

Location: `scripts/cost/guard.py:790`. `load_document` reads UTF-8, but
`cmd_equal` catches only `OSError` and `JSONDecodeError`.

```sh
python3 scripts/cost/guard.py equal "$P/invalid-utf8.json" --case ref --case other
```

Input is exactly one byte, `ff`. Observed exit **1**, stdout empty. The
traceback is preserved in `invalid-utf8.stderr`; its exact final line is:

```text
UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
```

This fails closed, but it violates the required distinction between exit
1 for outcome differences and exit 2 for unusable input.

**Required change:** handle matrix text-decoding failures in `equal`'s input
error path, returning 2 with an actionable file diagnostic and no traceback.
Add an invalid-encoding regression. No existing-mode change is needed.

## Determinism, JSON, and existing-mode evidence

Repeated the same `equal` command and `--json` output path with
`PYTHONHASHSEED=1` and `2`, saving the first JSON bytes before the second run.
Then reversed both the case list in the input document and every case's row
list while retaining CLI selection order. All three exits were 1; stdout,
stderr, and JSON were identical. Output order follows the requested case
order and sorts row names within each case. Exact stdout:

```text
beta: 3 differing rows
beta a reject/check -> reject/evaluator
beta m reject/non_unit -> reject/check
beta z reject/check -> accept/None
alpha: 1 differing row
alpha m reject/non_unit -> accept/None
2 cases differ from ref
```

Exact probe summary:

```text
DETERMINISM {'stdout': True, 'stderr': True, 'json': True, 'sha256': '3b35f93122b71c85dbc758eb8d45636dd559f4c7556d0dee67cbdebf2a69d2bf'}
COMPARE_PARITY identical True
COMPARE_PARITY source-change True
COMPARE_PARITY kind-change True
CHANGED_EXISTING_FUNCTIONS ['parse_args']
```

The last line comes from comparing the AST of each pre-existing function
against `git show 659ab06cd:scripts/cost/guard.py`, ignoring source positions.
All pre-existing executable functions except parser registration are
unchanged, including `cmd_matrix`, `build_matrix`, `cmd_compare`, and its
validation/coverage checks. The three compare probes run both that extracted
baseline and HEAD and compare exits and complete streams.

```sh
python3 -m unittest discover -s scripts/test/cost
```

Exit 0; exact final unittest summary from the captured driver run:

```text
Ran 73 tests in 4.042s

OK
```

Full output is in `unit-tests.stdout` and `unit-tests.stderr`. An earlier
direct run also passed all 73 tests in 1.766s.

## Do the author's equal tests discriminate?

Ran all nine unmodified tests against each in-memory mutation. No production
file or test file was edited. Full results are in `mutation-results.json`,
`mutations.log`, and `mutation-*.log`.

| Author test | Removed/changed behaviour | Observed discrimination |
|---|---|---|
| `test_equal_cases_pass` | Ignore explicit reference | Fails; also protects row-order independence and permitted different sources |
| `test_verdict_difference_exits_1_and_names_the_row` | Ignore all row differences | Fails; **passes** if only verdict comparison is removed but kind comparison remains |
| `test_kind_difference_exits_1_and_names_the_row` | Ignore kind comparison | Fails |
| `test_row_sets_exit_2_and_name_the_rows` | Skip coverage rejection | Fails (uncaught lookup error rather than expected status 2) |
| `test_missing_case_exits_2` | Skip missing-case rejection | Fails (uncaught lookup error rather than expected status 2) |
| `test_failed_case_exits_2` | Skip experiment-failure validation | Fails |
| `test_single_case_exits_2` | Remove minimum-case guard | Fails |
| `test_output_order_is_deterministic` | Reverse sorted row output | Fails; also fails when kind comparison is removed |
| `test_json_content` | Omit JSON writing | Fails; also fails for kind omission, reverse row order, or ignored explicit reference |

The verdict fixture changes **both** verdict and kind (`accept/None` versus
`reject/check`); therefore it does not isolate the verdict component. All
nine tests survive replacing the comparison condition with
`if before_kind == after_kind: continue`. For correctly validated cells,
kind equality already implies verdict equality, so this survivor alone is
not a separate behavioural defect. E1 is the demonstrated defect: that
validity precondition is currently missing and untested.

All nine tests also survive deleting the zero-row guard, duplicate-selector
guard, external-reference guard, or case `error`-field check separately.
The corresponding safeguards work in the current code, as the independent
CLI probes show, but the author's tests do not protect them. In particular,
the failed-case fixture has `status:error`, an error field, and empty rows
together; it cannot distinguish those three checks individually. These
mutation survivors are test-coverage limits, not claims that HEAD currently
passes those invalid inputs.

## Author's real matrix

Ran this command twice; no matrix regeneration or compiler invocation:

```sh
python3 scripts/cost/guard.py equal "$A/matrix.json" \
  --case locked-fc01-cabol --case locked-fc01-pascard \
  --case locked-fc01-adabasic --case locked-fc01-karda \
  --case locked-fc01-cardalog --reference locked-fc01-pascard \
  --json "$P/real-equal.json"
```

Both exits **1**, stderr empty. Each selected case has 118 unique rows with
the same name set. Independently recomputed differences directly from the
input, checked every JSON difference's name and four verdict/kind fields,
and checked every printed differing row against those input cells. All
**117** differences are present exactly once; stdout contains 122 lines.
Exact count lines and final summary, excerpted from the complete stdout:

```text
locked-fc01-cabol: 34 differing rows
locked-fc01-adabasic: 28 differing rows
locked-fc01-karda: 28 differing rows
locked-fc01-cardalog: 27 differing rows
4 cases differ from locked-fc01-pascard
```

Both stdout files and both successive JSON byte sequences are identical.
Evidence: `real-equal-1.stdout`, `real-equal-2.stdout`, `real-equal.json`,
`results.json`, and `real-verification.json`.

```text
matrix.json SHA-256: 1e6fae556c60fd776681935b995ba7acf49ad6400ee17f946dfe77332d4684da
real-equal.json SHA-256: 4f7c317ff403c00f739cca6a8551d82d2f2d9dc1ee570ab591771385f7aad58c
```

The expected pre-equalization differences are reproduced, not a finding
against this tool change. No other count was observed.

## What I did not check

- Did not run `test-cost-fixture-matrix`, `make test`, Dune, Lake, or any build.
  Target cleanup, aggregate membership, and failure propagation were assessed
  from the recipe, not a compiler-backed execution.
- Did not regenerate the author's matrix or independently qualify the
  compiler/evaluator outcomes it contains. Checked the new mode against its
  actual supplied bytes and independently recomputed all comparisons.
- Did not review compiler equalization, optimization, language semantics,
  proof qualification, on-chain conformance, or unrelated repository changes.
- Did not fix tool code or tests, commit, push, publish, or modify historical
  dossiers. E1–E3 require author revision.
