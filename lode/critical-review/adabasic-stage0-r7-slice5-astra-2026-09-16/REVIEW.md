# AdaBasic Stage 0 R7 slice 5 Astra review

**REJECT — this bounded correction slice is not ready for acceptance.** Some local improvements work, but the original source-level resolution failures remain, the evaluator still invents results, and the checker still accepts a coherent false source graph.

The reviewer made no edits. All probes were bounded; no full census, frontend build, or broad gate ran.

## 1. The seven tests do not establish the claimed corrections

The reviewer explicitly ran these seven fixture-local methods, bypassing the corpus-loading `setUpClass`:

```text
test_nested_patterns_modules_and_labelled_optional_arguments
test_lexical_shadowing_and_module_alias_resolution
test_partial_pipeline_and_atat_calls_have_locations
test_resolver_rejects_scope_and_external_ownership_shortcuts
test_builder_body_edit_changes_evaluation
test_a4g_transformations_stay_on_their_host
test_checker_product_cycle_and_type_mismatch_are_rejected
```

Result: **7 passed in 0.053 seconds**, command bounded by `timeout 20`.

This is the reviewer’s reproduced selection, not evidence of which seven the worker ran. The worker supplied no exact seven-test command or execution receipt.

The new resolver test supplies handcrafted `scope_end` values that production never emits. The A4G test checks host names without checking the helper’s actual result. No selected test exercises the prior coherent forged graph through `check()`.

## 2. Production scope resolution still fails the original fixtures

In `lib/inventory.py`, `_symbols` does not copy or derive scope endpoints. The new visibility checks therefore receive no `scope_end` on real compiler-libs output.

The actual AST → symbols → resolver pipeline produced:

| Source control | Actual result |
|---|---|
| Function-local `f`, followed by an outer `f 1` | Outer call still selects the inner declaration |
| `let f x = x` followed by nonrecursive `let f = f 1` | RHS still selects the new declaration |
| Local `concat` plus `String.concat` | Now remains unresolved instead of misbinding |
| Unknown qualified module | Now remains unresolved |

Both failing fixtures emitted **zero `scope_end` fields**. These are the exact earlier failures, not merely unimplemented full-corpus cases.

The compiler-libs exporter now carries nested paths, callee locations, and argument locations. That is useful progress. Its new `value-binding.scope`, however, is the declaration/RHS span, not the binding’s visibility region (`bin/ast_inventory.ml:88–98`). Argument records carry locations and index labels, not resolved AST child identities. The resolver does not consume these new parent paths.

## 3. The evaluator remains a collection of source-name recipes

The fixed GEN7 template was partly replaced, and the small direct builder-body-edit fixture passes. However, `lib/evaluator.py:59–100` still hardcodes argument roles `name` and `purpose`, the identifier `token`, the `"Any"` prefix, and the helper spelling `replace_once`.

Three bounded probes returned:

```text
uncalled_builder:
  CONTRACT AnyGHOST
  ACCEPT

identity_helper:
  CONTRACT RecoveryVault
  OTHER TOKEN
  END CONTRACT

global_helper:
  CONTRACT RecoveryVault
  OTHER TOKEN
  END CONTRACT
```

The first fixture contains a builder declaration, an unused `token`, and an unrelated `[("GHOST", 1)]` value—**no builder invocation**. The evaluator nevertheless invents `AnyGHOST`.

The second defines `replace_once source before after = source`; its correct result is unchanged. The evaluator substitutes anyway.

The third defines the pinned helper semantics using `Str.global_replace`. Both `TOKEN` occurrences should change, but the evaluator changes only the first (`evaluator.py:100`). This restores the earlier first-replacement bug.

The cross-host accumulation fault is locally fixed by `programs[host_start:]`. The new test does not prove source-faithful transformation: its supposed replacement helper actually returns its source unchanged.

## 4. The checker still accepts a coherent false graph

The reviewer independently read the 186 pinned Git blobs and blob IDs. The reviewer then constructed an in-memory candidate with:

- Correct owned row identities.
- Empty AST inventory rows, calls, and resolution gaps.
- The 16 values demanded by the checker’s unchanged replay templates.
- Fabricated program and occurrence IDs and verdicts.
- All values falsely attributed to `examples/adabasic/always_accept.abas`, using that file’s correct host identity.
- Consistent value links and a recomputed content hash.

The unchanged checker returned:

```text
COHERENT_FALSE_SOURCE_GRAPH []
```

The probe exited 0 in **7.391 seconds**, under a 35-second bound.

The new count check compares calls against **candidate-supplied** AST nodes (`checker.py:128–133`). Deleting both still passes. The new host guard verifies path identity without proving that the claimed value occurs or is constructed there. Independently gathered `facts` remain unused.

Product checking has a real local improvement: a unique-ID self-cycle now returns `typed product cycle`. But:

```text
DUPLICATE_HIDES_CYCLE []
DICT_TYPED_INPUT_EXCEPTION TypeError("unhashable type: 'dict'")
```

Duplicate product IDs overwrite graph nodes and can conceal a cycle. Dictionary-form typed inputs accepted by `_product_errors` crash the earlier loop in `check()` at lines 199–201. The focused test calls only `_product_errors`, so it misses the public checker failure. Producer types still lack source/signature proof.

## 5. The mutation driver is not a reliable acceptance gate

A nonzero final status for unexpected acceptance has been added. However:

- Checker exceptions are counted as successful rejections.
- No passing fresh base candidate is required first.
- Several mutations leave dependent data stale.
- `coherent-forged-graph` deletes calls but leaves supplied AST applications, so it exercises a count mismatch rather than the reconciled attack.
- `wrong-producer-type` still edits a producer ID.
- The `Fictional` case assumes such a call exists in the base candidate.
- The cross-host mutation can be a no-op when both records already share a path.

The stated unexecuted mutation-matrix gap must remain open.

## 6. The timing improvement is plausible, but its receipt preserves an incorrect expression representation

`shasum -a 256 -c logs/r7-slice5-sha256-20260916.txt` passed **all eight entries**.

The receipt records three old/new timing samples and equal expression hashes. It omits the benchmark command/script, Python/tool identities, warm-up and execution order, exits, and the serialization being hashed. The reviewer found no retained benchmark implementation.

The bounded check of the same pinned host measured:

```text
NEW_CALL_SECONDS 3.96
applications 4826
EXACT_SPAN_MISMATCHES 4384 OF 4826
OLD_LINE_TEXT_EQUAL True
```

Thus the change preserves the old stripped starting-line strings. It does **not** establish exact application-expression identity. For example:

```text
reported: let result = f
actual:   f
             1
             2
```

The repeated `splitlines()` work has been removed from `_calls`, which addresses the measured hotspot. This supports a limited local improvement, not the earlier unexplained serialization-timeout claim.

Timer handling also needs correction:

- `_calls` starts its timer after building the line index.
- A shared metrics dictionary is overwritten for each host.
- `ADABASIC_TIMERS=1` puts elapsed times inside the returned inventory, which `report.generate` includes in the deterministic report and content hash.

A small probe confirmed `timers` appears in the inventory. Measurements must stay in external receipts.

## Smallest next work order

1. Replace the handcrafted resolver test with the actual compiler-libs → `_symbols` → resolver pipeline. Fix the two original scope cases and assert the exact selected declaration. Keep Dune/interface ownership open.
2. Add paired source controls for an uncalled builder, renamed formal parameters, an identity replacement helper, and global replacement with two matches. Resolve the function body before applying semantics. Unsupported forms must produce a located unresolved obligation instead of a fabricated value.
3. Add the reconciled false-source graph above as a full `check()` regression. Check occurrence/source ownership independently. Reject duplicate product IDs; handle both input representations consistently; add a passing typed-DAG control. Do not count exceptions as semantic rejection.
4. Store exact application slices using compiler-libs byte spans. Compare against raw pinned bytes, including multiline and UTF-8 fixtures.
5. Move timers outside reports and retain a reproducible bounded measurement command with tool hashes, sample order, exits, and per-phase results. Do not rerun the full mutation matrix until its unchanged fresh base passes.

The worker’s listed gaps remain open, verbatim:

- “full corpus scope-end/recursive visibility still needs compiler-libs parent context”
- “Dune/interface/open ownership is not fully repaired”
- “checker replay still contains legacy hardcoded independent templates”
- “reads-denied coverage has not yet been expanded to import-time/io.open/Path.read_*”
- “mutation matrix has not been executed against a fresh candidate”

No Stage-0 acceptance or closure of those gaps follows from this slice.
