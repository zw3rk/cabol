# AdaBasic Stage 0 R7 slice 6 Astra review

**REJECT — slice 6 contains useful fixes, but source resolution, evaluation, and independent graph checking still have correctness blockers.**

The reviewer made no edits and ran only bounded probes.

The following fixes passed:

- The original simple local-scope fixture now selects the outer `f` after leaving the inner function.
- Nonrecursive `let f = f 1` now selects the preceding `f` declaration on its RHS.
- Exact multiline UTF-8 application slices match compiler-libs byte locations.
- The original false `source-file` attribution is rejected with `source ownership`.
- Full `check()` accepts a structurally valid DAG containing string and dictionary input references, rejects duplicate product IDs, and rejects a cycle without raising an exception.
- Timer-enabled and timer-disabled inventories have identical report bytes. Timers remain external.
- Five focused fixture-local tests passed in 0.030 seconds.

## 1. Nested local scope still leaks

`lib/inventory.py:130–135` uses the **maximum** end position of all ancestor value bindings. That extends an inner declaration to the outermost enclosing binding.

This actual compiler-libs → `_symbols` → resolver fixture fails:

```ocaml
let f x = x
let outer () =
  let inner () = let f x = 99 in f 0 in
  f 1
```

Both applications select the inner declaration at byte 42. The final `f 1` must select the top-level declaration at byte 0. The reported inner scope incorrectly extends to byte 68.

The original simple cases are fixed; the scope algorithm is still unsound for one additional nesting level.

## 2. The evaluator still fabricates values from lexical patterns

The new direct renamed-formal, identity, and global-replacement fixtures pass. However, extraction still ignores the resolved AST and relies on regexes.

Bounded probes produced:

| Source control | Incorrect extracted result |
|---|---|
| A builder call exists only inside `(* … *)` | `CONTRACT PHANTOM\nACCEPT` |
| A builder is shadowed by a new function returning `"UNRELATED"` | Uses the old builder and emits `CONTRACT PHANTOM\nACCEPT` |
| Three-argument helper returns its second argument | Performs a first replacement in the first argument |
| Identity helper is written as `String.concat "" [src]` | Performs a first replacement |

Relevant code:

- `evaluator.py:62–87`: regex-selected definitions and calls, without lexical binding resolution.
- `evaluator.py:76–80`: `token` spelling still triggers enumeration of tuples elsewhere in the host.
- `evaluator.py:94–107`: helper semantics are selected by body text. Any body other than the exact identity spelling or one containing `"global_replace"` defaults to `"first"`.

These are fabricated successful evaluations, not merely the explicitly open unsupported-expression obligations.

## 3. The checker accepts an equivalent forged builder graph

The reviewer repeated the audit against independently read pinned Git blobs and IDs. The original false `source-file` graph now produces sixteen ownership errors.

The reviewer then retained the coherent values, hashes, identities, and empty AST inventory, but attributed the values as `parameterized-builder` records to the real GEN7 host. A fabricated top-level consumer call and matching expression digest completed the supplied links.

Results from the unchanged public checker:

```text
ORIGINAL_FALSE_SOURCE_GRAPH ['source ownership invented-0', ...]
BUILDER_FALSE_SOURCE_GRAPH []
VALID_TYPED_DAG []
DUPLICATE_PRODUCTS ['duplicate product id']
TYPED_CYCLE ['typed product cycle']
```

The complete probe exited 0 in **6.225 seconds**, under a 35-second bound.

`checker.py:178–179` treats the existence of any matching `let … = String.concat` text in the host as builder ownership. It does not connect the claimed value to a particular declaration, invocation, or consumer. AST coverage is still checked only against candidate-supplied AST records.

The raw-file guard and structural product checks are real improvements. Independent source-graph validation is not established.

## 4. External timing reports only the last host’s call metrics

The external-output change works. A two-host probe showed identical timer-on/off inventory bytes and no `timers` field in the report.

Its metrics were nevertheless wrong as an inventory summary:

```text
ACTUAL_CALLS 3
inventory.calls.applications 1
inventory.paths 2
```

The same `call_metrics` dictionary is overwritten for every host. `_calls` also starts its internal timer after constructing the line index.

The slice-6 measurement receipt is now reproducible for **expression correctness**. The reviewer ran:

```bash
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 bin/measure_calls.py \
  --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --path test/adabasic/test_adabasic.ml \
  --ast bin/ast_inventory.exe \
  --out /dev/null
```

It exited 0 and reproduced:

```text
applications: 4826
new_exact_equal: true
old_expression_equal: false
new/exact SHA-256:
0e6a25e00a39dfb6c80d293460740c2f4aff3de32a9a660bc85a7f0d5eb1aa04
AST SHA-256:
432d65845c002e9ed42adbcfb34b3a2b8cc7519ce7cc477140b94ec743f41e7f
```

New timings were 3.079, 3.292, and 2.974 seconds. The script now exposes its command, sample order, and reference computation. It still lacks hashes for the benchmark and Python implementation files, and returns success even if `new_exact_equal` is false. Its “old” loop measures line extraction, whereas the new loop constructs complete call records; this is not a complete before/after inventory benchmark.

## Smallest next work order

1. Add the nested-scope fixture and derive visibility from the correct AST construct and child role. Do not approximate scope with an ancestor’s maximum end position.
2. Add comment-only calls, shadowed builders, and the two helper-body controls above. Evaluate resolved declarations and arguments. Remove the default first-replacement fallback; an unsupported body must not produce a claimed value.
3. Add the forged-builder graph to the full checker tests. Require a source-supported occurrence/invocation/consumer chain and independently established inventory coverage. Keep the passing DAG and duplicate/cycle regressions.
4. Store call timings per host or aggregate them explicitly. Include indexing in the measured phase. Hash the measurement implementation and fail the measurement command on expression mismatch.

These remain explicitly open:

- Dune/interface/open ownership.
- Legacy hardcoded checker replay.
- Located unsupported evaluator obligations.
- Expanded reads-denied coverage.
- Fresh mutation matrix and exception policy.
- Producer source/signature proof.

No full Stage-0 or census acceptance follows from the passing local fixes.
