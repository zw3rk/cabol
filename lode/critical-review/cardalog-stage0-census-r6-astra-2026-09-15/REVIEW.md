# CardaLog Stage 0 census R6 — Astra review

**REQUEST CHANGES.** R6 reproduces deterministically, but it still omits consumers and falsely closes classifications, product provenance, and assembly links.

All repository spans below refer to pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e`.

1. **False exact bytes remain.** Independent probes against the submitted binary produced:

   | Probe | R6 result | Required result |
   |---|---|---|
   | `S.parse (let source = Sys.getenv "S" in source)` with outer `source="OLD"` | Exact `OLD` | Open dependency |
   | `let f (source, _) = S.parse source`, called with `"ACTUAL"` and outer `source="OUTER"` | Exact `OUTER` | Exact `ACTUAL` or open |
   | `let f (source:string) = S.parse source` | Exact outer `OUTER` | Respect the parameter |
   | `match Some "ACTUAL" with Some source -> S.parse source` | Exact outer `OUTER` | Respect the pattern binding |
   | Local `String.concat` or `Printf.sprintf` returning `"ACTUAL"` | Exact `INVENTED` from the standard primitive | Respect the local module |
   | Read an unlisted file under the supplied root | Exact unmanifested bytes | Manifest verification or open |
   | Read `ROOT/../unlisted.clog` | Exact bytes outside the root | Manifest verification or open |

   Relevant analyzer spans: `/tmp/cardalog_ast_analyzer_r6.ml:98` retains unknown nested bindings; `:71` discards formal patterns; `:390`–`:391` visits match bodies without binding their patterns; `:140`–`:188` dispatches primitives by spelling; `:21`–`:31` checks a path prefix rather than a pinned manifest.

   The simpler R5 unknown-binding, wildcard-parameter, partial-application, integer-formatting, top-level primitive-shadowing, and arbitrary external-path probes now pass or conservatively remain open.

2. **Consumers remain missing.** The independent static AST inventory found registered sink applications absent from the occurrence file, including:

   - `src/cardalog/surface.ml:1620` and `:1643`: `Syntax.parse`.
   - `test/cardalog/test_b05_origins.ml:187`, `:204`, `:208`, `:220`, `:231`, `:238`, `:241`, `:242`, `:246`, `:263`: `Surface.compile`.
   - `test/cardalog/test_c4g_extensional.ml:41`: `R.analyze_source`.
   - `test/cardalog/test_scriptcontext_abi_semantics.ml:92` and `:103`: `M.compile`.

   The B05 tests are registered at lines 266–273 as partially applied OUnit callbacks. R6 suppresses their definitions but never inventories their eventual callback bodies.

   Separate probes emit **zero occurrences** for a saturated `wrapper "TAG" "ACTUAL"` whose body returns a function, `let f = function source -> S.parse source`, `"ACTUAL" |> S.parse`, and a parser call inside a match guard. Relevant analyzer spans are `:322`–`:337`, `:353`, and `:384`–`:391`.

   Direct `Planner.plan_source`, aliases/wrappers around it, and the false local `compile_surface` probe are fixed. However, `Planner.plan_source` remains absent from the report’s `consumer_sink_registry`.

3. **Classifications still follow names rather than assertions.** `/tmp/fix_cardalog_semantics_r6.py:4`–`:17` uses a fixed helper-name list.

   - **43 exact programs** are marked `supported-negative` because their chains include `assert_not_shape`. In `test_gen11_bounded_horn.ml:77`–`:90`, that helper requires the absence of a shape refusal, and `assert_arts` requires a compiled artifact. These are false source refusals.
   - **10 exact `source_error` inputs** at `test_planner.ml:49` remain `supported-positive` / `supported-compiled-program`. The helper explicitly fails on `Ok` at line 51.
   - Resolver-refusal sources at `test_cardalog.ml:3537` and `:3548` remain supported compiled programs.

   The seven `parse_err` cases are now correctly negative. Same-hash calls remain separate, and the earlier unconditional-negative classification for the direct `helper_then_lock_paid_source` compilation has changed. This does not establish its baseline outcome: the underlying consuming test still permits alternative branches.

4. **Product IDs are present but do not establish provenance or types.** `/tmp/normalize_cardalog_r6.py:72`–`:85` picks the nearest earlier parser location, without following the consumed value.

   At `test_checked.ml:253`, `C.check_program [ declaration; query ]` links to the parser occurrence whose call chain is **`test_legacy_surface_characterization` at line 400**. The actual input combines a parsed declaration with explicit constructors at lines 227–252.

   All **185** closed products retain the undifferentiated type `parsed-or-checked-ast`. `Planner.analyze checked` at `test_ox_h11_prolog_nongoals.ml:485` still becomes an open **source** dependency, despite consuming `Checked.program`.

5. **Assembly links are fabricated by proximity.** `/tmp/normalize_assemblies_r6.py:16`–`:21` selects the nearest sink location.

   All **27 replayed assemblies** link to this one occurrence:

   ```text
   ast:/tmp/cardalog-ast-pinned/test/cardalog/test_fc0506_dispatch_honesty.ml:31:45:1523:Cabol_cardalog.Surface.compile
   ```

   Its call chain is `test_fc06_reordered_rules_byte_identical` → `assert_compiles` → `compile_source`, and its resolution is open. For example, the FC05 cancel mutation `assembled:test_fc0506_dispatch_honesty:fc05-cancel-ben-cust`, whose host span is lines 189–201, falsely links to that FC06 test.

   Literal-result recipes are now open, which fixes that part of R5. Real recipes still need verified links to their actual consuming applications.

6. **Nested reconciliation and ownership remain inconsistent.**

   - All **171** nested `embedded_inventory_reviews.cardalog.reconciliation.status` values remain `"zero-gap"`.
   - Nested `source_consumers` contain **556 `"external"`** entries.
   - Corresponding `sink_occurrences` contain **371 open dependencies plus 185 products**.
   - Nested sink dependencies still name `test_cardalog.exe` for other tests, including `test_planner.ml` and `test_ox_h11_prolog_nongoals.ml`.

   `/tmp/fix_cardalog_deps_r6.py` updates row dependencies, while `/tmp/normalize_cardalog_r6.py:40` writes the wrong generic command into sink dependencies.

7. **Validation still accepts invented evidence and unapproved removals.** In separate scratch copies, each mutation passed `/tmp/validate_cardalog_r6.py` and unmodified `audit_document(D, final=False)`:

   - Replace every producer ID with `NOT_A_REAL_PRODUCER`.
   - Replace a replayed recipe with `{"op":"NO_SUCH_RECIPE","component":"NO_SUCH_COMPONENT"}`.
   - Link an assembly to an unrelated `test_checked.ml` occurrence.
   - Change an exact positive program to `approved-removal`.

   I also changed one positive row in a **scratch seed** to `approved-removal`, ran the complete R6 transformation sequence, and validated it. Every step passed; the invented removal survived.

   R6 regenerates ordinary AST records using a default-positive classification plus the name list. It inherits rows and assemblies from rejected R5. `/tmp/finalize_cardalog_r6.py:5`–`:16` hashes and chmods whichever seed it receives; it does not enforce the asserted origin hash. The validator compares dispositions with that same seed. This is not independent classification derivation.

Verification completed:

- All four supplied SHA-256 values match and remain unchanged.
- All **171** staged host files match their pinned Git blobs.
- The documented build command, `ocamlfind ocamlc -package compiler-libs.common,yojson,str -linkpkg`, **fails: `Unbound module "Z"`**.
- Adding `zarith` builds successfully, with warnings.
- Two executions of the rebuilt analyzer over the **124** pinned OCaml inputs exactly reproduce occurrence SHA-256 `04b3f7c87166bfad36e00d2306ae4ee0efbad95c2f6dd4f9454a031c7456bc7c`.
- `python3 /tmp/test_cardalog_ast_analyzer_r6.py` — **PASS**.
- `python3 /tmp/validate_cardalog_r6.py` — **PASS**, confirming the claimed 171/626/1124/568/185/371/58 counts.
- `python3 /tmp/validate_cardalog_lexical_r6.py` — **PASS**.
- Unmodified `audit_document(D, final=False)` — **0 errors**.
- **34 independent probes** used five-second limits. Builds, regeneration, validators, and seed transformations used 60-second limits.

Probe inputs/results, rebuilt analyzer, regeneration outputs, static application inventory, mutation artifacts, and logs are retained at:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r6-acceptance-15rdh5sv`

Re-run the focused probes with:

```sh
python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r6-acceptance-15rdh5sv/rerun-probes.py
```

No repository files or supplied candidate artifacts were edited. The pre-existing migration-ledger modification remains present.
