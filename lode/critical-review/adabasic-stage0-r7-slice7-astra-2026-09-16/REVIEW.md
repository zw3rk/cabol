# AdaBasic Stage 0 R7 slice 7 Astra review

**REJECT — slice 7 fixes several controls, but still fabricates evaluations and accepts a forged source graph.** No edits or broad gates were run.

## 1. Local scope remains incorrect

`inventory.py:130` now selects the nearest enclosing value binding, which fixes the previous nested fixture. A value binding still does not define the complete lexical scope:

```ocaml
let f x = x
let value = ((let f x = 99 in f 0), f 1)
```

Actual compiler-libs → `_symbols` → `_resolve_calls` selects the inner declaration for both calls. The sibling `f 1` must select the top-level declaration. The inner scope incorrectly extends through the surrounding tuple.

Function parameters also disappear because all `binding-pattern-*` nodes are skipped:

```ocaml
let f x = x
let use f = f 1
```

The call resolves to top-level `f`, instead of parameter `f`. The previous nested case, simple recursive calls, and exact multiline UTF-8 application slices passed.

## 2. The evaluator still infers semantics from text

Bounded extraction probes produced these wrong results:

| Source | Actual incorrect result |
|---|---|
| Builder shadowed by `let make ~title ~kind = "UNRELATED"` | Emits `CONTRACT PHANTOM\nACCEPT` using the earlier builder |
| Builder component `"(* literal *)"` | Replaces the string contents with spaces |
| Helper body `if false then Str.global_replace … else src` | Replaces both tokens, although the helper returns unchanged `src` |

The constant-body shadow is the **original slice-6 counterexample**, still unfixed. The new regression tests only shadow one concatenating builder with another.

Causes are explicit in `evaluator.py:34`, `evaluator.py:70`, and `evaluator.py:104`: comment masking ignores string boundaries; builder resolution omits declarations with other bodies; helper behavior depends on whether its text contains `global_replace`. The `token` spelling recipe also remains at line 89.

Comment-only labelled builder calls, renamed formals, the tested identity/global helpers, and the tested unsupported/second-argument helpers passed. Those improvements do not establish source-faithful evaluation.

## 3. Full `check()` accepts a coherent forged declaration/invocation/consumer chain

`checker.py:182` compares candidate-supplied records with other candidate-supplied records.

The bounded probe independently read all 186 pinned Git blobs and IDs. It supplied the required 16 replay values as invented builder occurrences on the GEN7 host. With no inventory call, the checker correctly returned 16 `builder invocation chain` errors.

Adding one fabricated AST application and a matching fabricated inventory call made the unchanged public checker return:

```text
after_coherent_forged_inventory_errors: []
```

The claimed source span was byte `[0,1)`, containing only `(`. The invented declaration ID had no source proof; consumer text was `ignore 42`. Source hashes and report digest remained coherent. Only Git reads were cached; checker semantics were not patched.

The same full-check probe confirmed:

```text
valid_dag: []
duplicate: ["duplicate product id"]
cycle: ["typed product cycle"]
```

Both string and dictionary product references worked without exceptions. The command was bounded by `timeout 35` and completed in **4.156 seconds**.

## 4. Inventory call timers retain only the last host

`inventory.py:214` reuses one metrics dictionary across hosts. A two-host probe produced:

```text
actual_calls: 3
inventory.paths: 2
inventory.calls.applications: 1
```

Timer-on and timer-off inventories had identical canonical bytes. Indexing and extraction now have separate external measurements.

The slice-7 receipt’s measurement-script, inventory-script, and AST-executable hashes all match current files. A bounded probe of `measure_calls.main()` returned **0** for correct expressions and **1** after deliberately corrupting an expression. Its single-host `per_host` receipt does not fix the inventory aggregation defect. No performance or timeout-cause conclusion follows from these checks.

Seven fixture-local tests passed in **0.022 seconds**, with the report-loading `setUpClass` bypassed to avoid the stale large report:

```text
test_calls_use_exact_multiline_utf8_byte_spans
test_compiler_libs_scope_visibility_uses_value_binding_ids
test_evaluator_requires_a_real_builder_invocation_and_formals
test_evaluator_obeys_identity_and_global_replacement_helpers
test_evaluator_ignores_comment_calls_and_uses_shadowed_builder
test_evaluator_does_not_apply_unsupported_or_second_argument_helpers
test_checker_product_cycle_and_type_mismatch_are_rejected
```

## Smallest next work order

1. Derive local-let, parameter, and recursive visibility from AST constructs and child roles. Add the sibling and parameter fixtures above alongside existing positive controls.
2. Resolve every declaration that can shadow a supported builder. Evaluate a deliberately small supported AST subset; unsupported bodies must produce located obligations, never guessed values. Preserve literal bytes and add the constant-shadow, comment-in-string, and false-branch controls unchanged.
3. Independently establish builder declaration, invocation, arguments, and consumer occurrences from pinned source. Reject the coherent fabricated inventory above through full `check()`. Retain the passing product-graph controls.
4. Record call timings per host and explicit totals; assert that the two-host fixture reports three applications.

Keep these gaps explicitly open: **Dune/interface/open ownership; legacy hardcoded checker replay; located unresolved evaluator obligations; expanded reads-denied coverage; fresh mutation matrix and exception policy; producer source/signature proof.**
