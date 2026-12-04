# CardaLog Stage 0 census R5 — Astra review

**REQUEST CHANGES.** R5 exposes open dependencies, but it still omits consumers and falsely closes source, assembly, and product records. Stage 0 permits unresolved dependencies; these findings concern missing or incorrect evidence.

1. **False exact bytes remain.** `/tmp/cardalog_ast_analyzer_r5.ml:294` and `:351` retain prior bindings when a new value is unknown. Independent probes produced:

   | Probe | R5 result | Required result |
   |---|---|---|
   | Bind `source="OLD"`, shadow it with `Sys.getenv`, parse `source` | Exact `OLD` | Open dependency |
   | Match with an unknown guard | Exact fallback `SECOND` | Open dependency |
   | `let helper _ source = S.parse source`; call `helper "LABEL" "ACTUAL"` | Exact `LABEL` | Exact `ACTUAL` |
   | Partially apply `helper tag source` with captured outer `source="OUTER"` | Exact `OUTER` | No saturated consuming call |
   | `Printf.sprintf "value(%d)." 0x10` | Exact `value(0x10).` | `value(16).` |
   | Shadow `String.concat` with a local implementation | Evaluates the standard primitive | Respect the local definition |
   | Define `read_file _ = "ACTUAL"` and pass a scratch filename | Reads live file bytes | Respect the local definition |

   Relevant additional spans: analyzer `:66` drops non-variable parameters; `:98` treats unknown guards as false; `:153` and `:164` reuse integer spelling; `:175` dispatches reads by spelling; `:311` walks unsaturated closures. Reads at `:20` use arbitrary live filesystem paths without manifest verification. These repeat unresolved R5 design findings.

2. **The static application inventory remains incomplete and misidentifies local functions.** `Planner.plan_source` is absent from analyzer `:206` and the report’s sink registry. Actual omitted calls include:

   - `test/cardalog/test_planner.ml:42`, `:49`, `:705`, `:718`, `:933`.
   - `test/cardalog/test_fact_catalog.ml:151`, `:282`.
   - `test/cardalog/test_count_execution.ml:513`.
   - `test/cardalog/test_sum_execution.ml:65`.
   - `test/cardalog/test_aggregate_foundation.ml:290`.

   A direct `P.plan_source ~bounds:[] "ACTUAL"` probe emits **zero occurrences**. A wrapper around a local parser alias also emits zero because `body_reaches_sink` at `:262` uses textual substrings.

   Conversely, `let compile_surface x = x` is falsely identified as `Cabol_cardalog.Cardalog_tooling.compile_surface`. This affects the real census: `test_gen11_bounded_horn.ml:578` calls the local wrapper defined at `:65`, but the report invents a tooling API call alongside its actual `Surface.compile` call.

3. **Explicit source refusals remain classified as supported compiled programs.** At pinned `test/cardalog/test_cardalog.ml:3500`, all seven concrete inputs to `parse_err` are `supported-positive` / `supported-compiled-program`. The helper explicitly fails on `Ok`; its inputs include `"FACT payment(10)\n"` and `"GUESS payment(10).\n"`.

   The resolver-refusal cases at `:3537` and `:3548` retain the same incorrect classifications. `/tmp/final_fix_r5_semantics.py:4` uses a fixed helper-name list; it does not derive outcomes from assertions.

   Classification also inherits the first same-hash record through `/tmp/final_ast_rebuild_r5.py:34`. The `helper_then_lock_paid_source` records at `test_gen11_bounded_horn.ml:66` and `:578` are unconditional source refusals although the consuming test includes compilation and runtime acceptance/rejection branches. Its actual baseline outcome needs evidence.

4. **Assembly closure is still disconnected from consumers.** None of the **58 assembly IDs** appears in any of the **422 occurrence mappings**. Assembly “consumer” IDs are generated from program IDs, without linkage to a consuming application.

   Of 37 assemblies marked `replayed`, **11 replay their asserted result as a literal**. For example, `assembled:test_cardalog:c7-bad-datum-kind` contains only a `result` component and `{"op":"literal","component":"result"}`. `/tmp/final_augment_cardalog_r5.py:21` closes these by matching result length/hash against any exact occurrence, without retaining that occurrence or the builder derivation. This does not establish the assembly recipe requested by the prior review.

5. **Product provenance and nested reconciliation remain inconsistent.**

   - All **39** closed AST products use the same generic producer: `"preceding Syntax.parse/parse_string or in-repo AST constructor"`. There are no producer IDs or checked derivation edges.
   - `test_checked.ml:253`, `[ declaration; query ]`, remains an undifferentiated parsed-or-checked product.
   - `test_ox_h11_prolog_nongoals.ml:485`, `Planner.analyze checked`, still becomes an open **source** dependency despite accepting `Checked.program`.
   - All **171** `embedded_inventory_reviews.cardalog.reconciliation.status` values remain `"zero-gap"`.
   - Nested `source_consumers` retain **164 `"external"`** entries, while corresponding `sink_occurrences` contain **125 open dependencies plus 39 products**.
   - Sink dependencies in `test_planner.ml` name `test_cardalog.exe` as their owning test.

   The report must reconcile these views and give unresolved provenance its correct owner and dependency kind.

6. **Passing validation does not establish these invariants or clean reproducibility.** In separate scratch copies:

   - Replacing a closed assembly recipe with `{"op":"invented-operation","component":"does-not-exist"}` passes `/tmp/validate_cardalog_r5.py` and unmodified `audit_document`.
   - Replacing all 39 product producers with `"NOT_A_REAL_PRODUCER"` passes both.
   - Changing a seed program disposition from `supported-positive` to `approved-removal`, then running the report rebuild, preserves the invented removal. The generator reads its output as its mutable seed; source pins do not determine its classifications.

   Pin the reviewed seed and derivation inputs, and validate recipes, producer edges, dispositions, and all nested views.

Verified checks:

- All four supplied artifact SHA-256 values match.
- All **171** staged host files match their blobs at `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Fresh scratch build using `ocamlfind ocamlc -package compiler-libs.common,yojson,str -linkpkg` — **exit 0**, with warnings.
- Two independent executions of that rebuilt analyzer over the **124** pinned OCaml inputs — **exit 0**, byte-identical to the submitted occurrence JSON, SHA `f54018914203dfa86c735d7740eca766135b90beb1a8f64fed3781c51d92ddfc`.
- `python3 /tmp/test_cardalog_ast_analyzer_r5.py` — **PASS**.
- `python3 /tmp/validate_cardalog_r5.py` — **PASS**.
- `python3 /tmp/validate_cardalog_lexical_r5.py` — **PASS**.
- Unmodified `audit_document(D, final=False)` — **0 errors**.
- Fourteen independent scratch probes ran with **5-second bounds**; rebuild and regeneration commands used **60-second bounds**.

Probe inputs, outputs, rebuilt analyzer, regenerations, and validator mutations are retained at:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r5-acceptance-t74mk8bp`

No repository files or supplied writer artifacts were edited. The pre-existing migration-ledger modification remains present.
