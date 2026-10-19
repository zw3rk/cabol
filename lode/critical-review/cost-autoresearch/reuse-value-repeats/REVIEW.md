verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 1. Author: muse. Reviewed exactly
`git diff f67d7a539 HEAD` at HEAD
`5451f6a390d5f8432f600a1058421245af5695a1`, branch
`family/cost-reuse-value-repeats`: `scripts/cost/reuse.py`,
`scripts/test/cost/test_reuse.py`, and `USAGE.md`.

## Findings

No blocking correctness findings. No required changes.

The nonempty branch at `scripts/cost/reuse.py:292` preserves exact
classification first, then tests the earlier `(op class, structural hash)`
history for a different spine. History updates after classification. This
counts first operations on later equal copies, leaves the first occurrence
of an op/value uncounted, and keeps subsequent identity repeats exact.
Terminal operations never enter the value history. Equal-value costs use
the existing `call_cost`; the CPU and memory summaries include all four
specified terms, including re-projections.

Nonblocking regression-coverage gaps: the five new tests catch seven of
nine tested mutations. They do not catch changing the exact/equal `elif`
to an independent `if`, or dropping op class from the value-history key.
The first mutation double-counts identity repeats after a different equal
copy has appeared; the second confuses different operations on equal
values. Independent review probes catch both. The submitted code handles
both correctly. Retaining the interleaved and second-copy-repeat probe
cases as repository regressions would strengthen future coverage.

The module docstring and `USAGE.md:830` explicitly describe value-level
reuse and an upper bound, rather than identity or guaranteed savings.
The bound concerns the specified builtin categories. It does not bound
all end-to-end CPU savings: both spot-checked actual savings exceed it.
No claim that it bounds total evaluator savings is accepted by this review.

## What I checked

Read the supplied order, author's report, validation JSON, scoped diff,
applicable agent instructions, and relevant analyzer/test/cost-model code.
The existing tests are unchanged; the test diff only adds five methods.

All scratch artifacts are under:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/reuse-value-probes/
```

In the commands below, `P` denotes that directory and `T` denotes
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`.

### Existing outputs and authentic traces

Extracted the base implementation with:

```sh
git show f67d7a539:scripts/cost/reuse.py > "$P/base_reuse.py"
PYTHONDONTWRITEBYTECODE=1 python3 -B "$P/real_traces.py"
```

The probe ran the already-built
`_build/default/src/tools/cost_trace/cost_trace_main.exe` on seven
baseline-r3 rows and two baseline-r2 rows, with each row's actual
`measure.json` context id rendered through `cost.contexts`. It then ran
base and HEAD `reuse.py --trace ... --json-out ...` against each identical
saved tracer output. No synthetic trace substitutes were used here.
The selected UPLC files have no adjacent source maps.

For each comparison, filtered only the five new keys from HEAD output,
serialized the remaining object using the CLI's existing `indent=1` and
trailing newline, and compared bytes against base JSON. All 20 old keys,
including every nested walk, list, decode, scope and exact-cost record,
were byte-identical on all nine traces (1,863,112 compared bytes).
The only added keys were `equal_value_walk_cpu`, `equal_value_walk_mem`,
`equal_value_calls`, `value_reuse_bound_cpu`, and `value_reuse_bound_mem`.

Baseline-r3 results (CPU units):

| Case | Context | Outcome | Exact walk | Equal-value walk | Value bound | Old JSON |
| --- | --- | --- | ---: | ---: | ---: | --- |
| fc05-pascard-vault | vault_family_claim | unit | 491,465 | 574,615 | 1,541,232 | identical |
| fc05-pascard-vault | vault_family_cancel | unit | 81,663 | 491,465 | 1,048,280 | identical |
| fc06-cardalog-dispatch | htlc_family_refund | unit | 244,989 | 491,465 | 1,495,493 | identical |
| fc06-cardalog-dispatch | htlc_family_claim | unit | 244,989 | 491,465 | 1,378,186 | identical |
| fc05-cardalog-claim | vault_literal_claim | unit | 0 | 328,139 | 494,719 | identical |
| fc00-cabol-ref | fc00_byte | unit | 0 | 0 | 0 | identical |
| fc05-pascard-vault | vault_family_underpaid | check:error term | 491,465 | 574,615 | 1,541,232 | identical |

For every trace, independently checked the trace-order value-history rule,
disjoint exact/equal index sets, nonterminal equal-value arguments, every
equal-value call's CPU/memory against `CostModel.builtin_cost` with
`builtin_sizes`, category totals, and the four-term CPU/memory summary.
All checks passed. Commands, byte counts, hashes and results are saved in
`real-commands.json` and `real-results.json`; base, HEAD, filtered JSON,
traces, stdout and stderr are retained alongside them.

### Edge probes and costs

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B "$P/synthetic_mutations.py"
```

Seven independent synthetic cases passed:

| Case | Equal-value call indexes | Exact call indexes |
| --- | --- | --- |
| One list's suffix equals another list's whole value | 5, 7, 8 | 6, 9 |
| Physically shared suffix | none | 2 |
| Third copy, followed by repeats on the second copy | 3, 4, 5, 6, 7, 8 | 9, 10 |
| Interleaved walks of two equal copies | 1, 3, 6 | 4, 7, 8 |
| Separate op classes and first occurrences | 3, 4, 5 | none |
| Terminal operations and missing hashes | none | 2, 5 |
| Summary with exact walks, equal walks, decodes and both projections | 1 | 2 |

These cover all four walk builtins, including `nullList`/`chooseList`
sharing the empty-test class while retaining their individual builtin
prices. Each case checks exact/equal membership, equal CPU/memory, and
the complete summary formula. Results: `synthetic-results.json`.

### Tests and mutation discrimination

```sh
TMPDIR="$P/tmp" PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_reuse.py
```

Result: **28 tests passed, 0 failures, 0 errors, 0 skipped**.
The built-tracer tests ran. Output: `unittest.log`.

Ran the five new tests separately against each scratch-only mutation.
They failed on: disabling equal-value counting; ignoring structural hash;
excluding the empty-test class; requiring the same rather than a different
spine; zeroing equal-value costs; omitting equal-value CPU from the bound;
and counting terminal hash repeats. Failures were assertions, not setup
errors. The two surviving mutations are described in Findings and fail
the independent probes. All nine mutations are therefore discriminated
by the combined review checks. Details: `mutation-results.json`,
`mutant.*.py`, and `mutant.*.log`. Production files were never mutated.

### Author validation spot-checks

Reran HEAD through its public `--uplc`/`--context` route for these two
baseline-r2 rows, separately from the saved-trace comparisons:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B scripts/cost/reuse.py --uplc "$T/cost-run/baseline-r2/measure.work/fc05-pascard-vault.uplc" --context vault_family_claim --tracer _build/default/src/tools/cost_trace/cost_trace_main.exe --json-out "$P/baseline-r2.fc05-pascard-vault.vault_family_claim.direct.json"
PYTHONDONTWRITEBYTECODE=1 python3 -B scripts/cost/reuse.py --uplc "$T/cost-run/baseline-r2/measure.work/fc06-cardalog-dispatch.uplc" --context htlc_family_refund --tracer _build/default/src/tools/cost_trace/cost_trace_main.exe --json-out "$P/baseline-r2.fc06-cardalog-dispatch.htlc_family_refund.direct.json"
```

Both direct JSON results match their saved-trace HEAD analyses. Recomputed
actual savings from the matching r2/r3 `measure.json` rows and checked
every numerical field in the two corresponding `validation.json` records.
All match, including the report table:

| Case / context | r2 CPU | r3 CPU | Actual saving | Old exact + decode + reproject | Equal-value | New bound |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| fc05-pascard-vault / vault_family_claim | 56,429,451 | 33,212,997 | 23,216,454 | 5,925,009 | 8,197,527 | 14,122,536 |
| fc06-cardalog-dispatch / htlc_family_refund | 31,738,478 | 21,589,687 | 10,148,791 | 2,760,393 | 3,927,259 | 6,687,652 |

The new bound's memory totals are respectively 4,896 and 2,400. This
spot-check reproduces the reported numbers; it does not independently
requalify the author's broader attribution of the remaining savings.

No dune/lake/Lean builds, pluc invocations, commits, pushes or source edits
were performed. Only this dossier and the permitted probe files were
written. The full cost suite was outside this review's requested checks.
