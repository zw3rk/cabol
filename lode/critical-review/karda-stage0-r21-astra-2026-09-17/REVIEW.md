# Karda Stage 0 R21 — independent bounded review

**REJECT. The code does not accept. Approval is not the sole blocker. Do not grant the heavy regeneration/reproduction lease or integrate this chain.** R21 fixes the exact R20 source-order examples, several extension positions, and strict reproduction inputs. Independent compiler-controlled cases still prove false R8 relationships, qualified module-type leaks, incomplete extension boundaries, and incorrect Dune contexts. The preserved R14 failure is a stale assertion; correcting it alone cannot make this package acceptable.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna`, branch `family/karda-stage0-r21-luna`, HEAD `f5a425add6ab939a6dfc7135c5431362a4c8cd40`, base `ffc7b1421bf608292b69f8f4d5e81270ec8f75ed`.

```text
17e8efe  test: add Karda Stage 0 R21 blocker controls
3f239b0  fix: close Karda Stage 0 R21 blockers
f5a425a  refactor: isolate Dune ancestor context selection
```

Authority: global/project instructions, the locked five-language migration goal and Phase 8 Karda contract, Stage 0 work orders, the shared OCaml host-evidence design, and the [R20 rejection](../karda-stage0-r20-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found. The frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller HEAD at entry was `18600e2eef07e8e5e1008b9f6febbb0ca7e3714e`, on `integration/four-language-completion-20260908`, with the protected dirty ledger and two unrelated untracked corpus goal/plan files. Entry branch, status, worktrees and processes are retained in the evidence snapshot.

All executable controls ran in reviewer-owned copies under `/tmp/karda-r21-astra-review-20260917`, using Nix-provided OCaml `5.3.0` and Dune `3.18.2`. The candidate, its tests and artifacts were not edited or regenerated.

## Confirmed repairs

- The authentic frozen R8 runner exits 0: `PASS source-bound R8 controls=9`. Native `Pexp_assert` evidence is now recognized. The original helper-name, direct empty-suite, first-class unpack and inert `hold` examples are refused. All 110 prior comment, ordinary/raw-string and locally defined fake-module substitutes remain refused.
- R20's signature-local forward reference now remains unresolved. With the outer signature present, `M.N.f` binds and `M.N.hidden` does not. Direct `A.S` and the prior signature-local `M.S` positive now bind. Nested alias, self-shadowing, ordinary-module-as-module-type and hidden-member controls retain their expected results.
- The original expression, structure, type, pattern, module, module-type, signature-item and class-expression extension cases retain an exact extension obligation without payload applications. The physical reproduction analyzer now agrees with the two application walkers for the original expression/structure/type controls.
- Same-file `-nopervasives`, dev/release profile selection when only one profile matches, and the simple ordered-set subtraction example have the expected outcomes and accepted enums. Missing copy/include inputs and conflicting generated-source rules remain refused. The dependency-only case retains its context obligation.
- The real one-file Git replay completes two fresh OCaml builds and analyses. Wrong repository/pins, hashes, coverage, OID/size, projection, Boolean count, null records, equal-float sizes/offsets/counts, duplicate keys and malformed JSON all refuse completion and preserve the prior receipt. A further 67 direct controls reject non-integer/negative wire numbers, nested/top-level duplicate keys and invalid UTF-8. The non-Git case has neither a traceback nor Git's `fatal:` output. This closes the reproduced R20 wire-validation blocker.
- Ten byte-range/compiler-diagnostic controls keep the preceding valid call bound and identify the exact rejected member span, including UTF-8 and unusual line-separator cases.

## Blocker 1 — R8 still accepts inert suites, false public identities and unused generated source

The new checks in [characterize_r8.py:356](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/characterize_r8.py:356) still inspect callee spellings, substrings, suffixes and literals. They do not establish the required source → authentic compiler declaration → result → executed assertion relationship.

These compiler-valid GEN3 controls are accepted:

```ocaml
let gen3 x=x
let compile_auto x=x
let assert_equal x=x
let value=assert_equal (compile_auto (gen3 true))
```

```ocaml
open OUnit2
let compile_auto x=x
let ()=compile_auto ()
let empty=[]
let suite="gen3 compile assert" >::: empty
```

The first contains only identity functions. The second contains an empty suite and no product call or assertion. The equivalent nonempty suite, containing only `"noop" >:: (fun _ -> ())`, also passes. With each adapter's required words in the suite label, both suite variants pass all five GEN inputs and FC05/06. Local shadowing of `assert_bool` is still accepted. The new R21 test's source labeled `authentic` itself defines identity functions named `gen3` and `compile`; native `assert` makes a real assertion, but does not authenticate a product compiler.

Both located-client adapters accept an unrelated separately compiled module:

```ocaml
(* impostor.ml, compiled independently *)
let compile_auto _=()
let compile_located _=()
```

The client binds `module Surface = Impostor`, supplies the expected local declarations and strings, calls those no-op methods, reads a local `source_map_v3` record field, and constructs a no-op OUnit suite. Both adapters accept. A second compiled module with `module Surface = Impostor`, aliased as `Karda` by the migration client, also passes that adapter with an unrelated `Sys.command "true"`. These fixtures compile with `ocamlfind ocamlc -package ounit2 -I <fixture> -i <client>`; the API identity is demonstrably unrelated to the product.

The installed-client adapter accepts this unused value:

```ocaml
let write_text x=x
let unused=write_text {raw|let fc01_source="x"
let fc05_source="y"
let compile_located x=x
let a=compile_located fc01_source
let b=compile_located fc05_source
let c=print_endline "installed FC01"
let d=print_endline "installed FC05"
|raw}
```

Nothing is written, compiled or executed. [characterize_r8.py:305](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/characterize_r8.py:305) trusts the name `write_text` to expose nested source. Renaming R20's inert `hold` helper is sufficient to recover the false acceptance.

These cases cover **all ten OCaml adapter input/assertion combinations**. They test the adapter semantics against the frozen assertion objects; they do not claim altered bytes bypass the runner's frozen hash check. Separately, the full authentic runner still accepts a manifest with all `declarations` fields removed. Empty stanza assertions remain correctly refused, but the R8 Dune adapter still accepts `(tests (names fake))`, `(copy_files# /nonexistent)` and an unrelated generated rule. Stanza shapes do not authenticate a copy/generated relationship.

Evidence: `r8-adjacent-results.json`, `r8-new-results.json`, `r8-module-results.json`, `r8-extra-results.json`, `r8-runner-results.json`.

## Blocker 2 — qualified module types escape signatures, shadowing and local scope

The source-order repair replaces signature pre-seeding with traversal in order. The added global `registered_module_types` tables introduce a new visibility bypass: [semantic.ml:160](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/semantic.ml:160), [independent_scope.ml:126](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/independent_scope.ml:126). Qualified fallback retrieves exports by printed path without proving that the current module view exposes them.

```ocaml
module M : sig end = struct
  module type S = sig val hidden : int -> int end
end
module N : M.S = struct let hidden x=x end
let v=N.hidden 1
```

OCaml rejects the hidden `M.S`. The producer binds `N.hidden`; the independent checker accepts the complete certificate with **zero blocking obligations**. The same result occurs after replacing `M` with a later empty module, or after declaring `M.S` inside a `let module` whose scope has ended. All three compiler-rejected controls get checker-accepted, zero-blocker certificates.

The adjacent positive also fails:

```ocaml
module M = struct module type S = sig val f : int -> int end end
module A=M
module N : A.S = struct let f x=x end
let v=N.f 1
```

OCaml accepts; both reconstructions leave `N.f` unresolved. Qualified lookup must follow the selected module declaration, aliases and constrained exports, not a process-wide spelling table. Module-type export IDs are also exempted from ordinary declaration-table membership in the checker; this is not the accepted shared certificate's complete declaration model.

Evidence: `source-results.json`, cases `qualified_hidden_module_type`, `qualified_shadowed_module_type`, `qualified_local_module_type_escape`, `qualified_alias_module_type_good`; the original fixed cases are `signature_forward_hidden`, `signature_source_order_good`, `signature_source_order_hidden`, `named_module_type_qualified` and `signature_module_alias_good`.

## Blocker 3 — class fields remain outside the extension boundary; metadata is overblocked

Both sources are rejected by OCaml but produce complete checker-accepted certificates with **zero applications and zero blocking obligations**:

```ocaml
class c = object [%%unknown] end
```

```ocaml
class type c = object [%%unknown] end
```

Adding a payload call, as in `class c = object [%%unknown f 1] end`, leaks that call into all three raw application walkers. The same occurs in an object expression and in a class-type field. The retained application has only a generic missing-semantic-record obligation; the exact unsupported extension is absent. The scanners added at [semantic.ml:95](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/semantic.ml:95) and [independent_scope.ml:75](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/independent_scope.ml:75) omit `Pcf_extension` and `Pctf_extension`.

Conversely, the new extension scan traverses attributes and blocks this compiler-valid metadata payload:

```ocaml
let f x=x
let v=f 1
[@@@sample [%unknown f 2]]
```

Its only executable application is `f 1`. OCaml accepts the unprocessed metadata; the certificate incorrectly records an executable `extension` blocker for it. The boundary must cover every executable extension constructor while keeping attribute payloads outside executable evidence.

Evidence: `source-results.json`, all `extension_class_field_*`, `extension_object_field_payload`, `extension_class_type_field_*`, `attribute_extension_metadata`; `raw-extension-results.json` records the three walkers' exact payload application spans.

## Blocker 4 — effective Dune semantics and producer/checker contexts still disagree

Tiny complete certificates and independent `dune describe rules -j 1` establish:

| Input | Dune behavior | R21 behavior |
| --- | --- | --- |
| `enabled_if (= 1 0)`, `(= 2 1)`, `(not true)`, or valid `(= 1 1)` | Correctly omits or retains compilation rules | Producer crashes with `TypeError: unhashable type: 'list'` |
| Ancestor `env` adds `-nopervasives` | Compiler command contains the flag | Producer omits it; checker rejects the generated context |
| Same ancestor, child `(flags (-w A))` replaces defaults | Command omits `-nopervasives` | Checker wrongly accumulates it; rejects producer's correct local flags |
| Included file adds the flag | Command contains it | Checker accepts `ignore` as bound; only a generic include-support obligation remains |
| `env` contains matching `dev` first, then `_` | First matching profile supplies `-nopervasives` | Last profile wins; `ignore` is bound; checker accepts with **zero blockers** |
| Existing source and generated rule with `(mode fallback)` | Valid compilation from existing source | Full checker still refuses Dune support provenance |
| Disabled stanza containing no application | No compilation rule | Certificate still has zero blocking obligations |

The formula crash is at [scope_graph.py:607](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/scope_graph.py:607): `value in {True, False}` hashes the parsed list. The checker uses identity comparisons and thus differs from the producer. The R21 test calls only the checker for these formulas, so all five new focused tests pass despite the broken producer.

The ancestor helper exists, but [scope_graph.py:825](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r21-luna/scope_graph.py:825) still calls `_effective_flags(nearest, stanza)`. The checker receives all ancestor records. Its accumulation does not implement replacement when `:standard` is absent. Both parsers overwrite earlier matching `env` entries, explaining the zero-blocker profile counterexample:

```lisp
(env
 (dev (flags (:standard -nopervasives)))
 (_   (flags (:standard -w A))))
(library (name probe) (modules probe))
```

Binding these incorrect flags into context digests does not make them effective Dune facts. Included stanzas still are not expanded. The fallback exception exists only in the checker's helper; the producer still rejects every existing generated target, and the full support path does not authenticate the valid fallback control. Non-fallback generated targets still lack an authenticated derivation path: missing output fails and existing output conflicts. Existing copy input succeeds with its support obligation; missing copy input fails. These results do not establish generated/copied/installed compilation closure.

Evidence: `dune-results.json` (22 cases), `dune-oracle-results.json` (12 independent rule oracles), `dune-closure-results.json` (six complete certificates and Dune oracles).

## R14: exact unapplied assertion correction

`test_r14_red.py:37` defines an **instance variable**, not a same-named method:

```ocaml
let f x = x
let object_value = object
  val f = fun x -> x + 1
  method run = f 1
end
```

OCaml's typed tree identifies the instance-variable reference. Compiling this exact fixture and printing `object_value#run` exits 0 and prints `2`; the outer `f` would yield `1`. R21 correctly resolves the call to the `instance-variable` declaration. The preserved assertion selects the outer value and is stale. The exact minimal correction is:

```diff
--- a/test_r14_red.py
+++ b/test_r14_red.py
@@
-                 if item["name"] == "f" and item["kind"] == "value")
+                 if item["name"] == "f" and item["kind"] == "instance-variable")
```

This changes only which exact declaration the existing equality asserts. It is **proposed, not applied**. No test-approval scope is expanded here. Evidence: `r14-results.json`, `source-results.json` case `object_field`, and the focused failure at line 49. This stale assertion is not a code defect and is not a reason for this rejection.

## Independence, commands and limits

Poisoning the copied producer's semantic source, executable, stamp, physical walker and analyzer does not affect checking the one-host baseline. The checker exits 0 and changes no file bytes, sizes, inodes or mtimes. Runtime producer/checker separation and read-only verification remain intact. Their repeated semantic blind spots remain correctness defects. This standalone package still does not consume the accepted versioned shared host-evidence certificate required by the Stage 0 work order.

The focused selection finishes with **45 passes and one stale R14 assertion failure**. All five R21 tests pass. There are 76 compiler/source/full-certificate cases, 22 Dune cases, six Dune closure/oracle pairs, 12 additional Dune oracles, 110 old R8 substitutes, 24 new R8 adapter cases, the original adjacent/module controls and three full R8 runner variants. Reproduction uses only a one-file Git fixture: 17 baseline/negative variants, eight strict-wire replay variants and 67 additional direct wire controls. No production reproduction ran.

With `E=/tmp/karda-r21-astra-review-20260917`, commands used `PYTHONDONTWRITEBYTECODE=1`:

```sh
timeout 55 python3 -u "$E/focused_controls.py"      # resumed with 40s, 30s, 15s bounds
timeout 55 python3 -u "$E/source_controls.py"       # five bounded batches
timeout 55 python3 -u "$E/dune_controls.py"         # final 30s resume
timeout 40 python3 -u "$E/dune_closure_controls.py"
timeout 30 python3 -u "$E/dune_oracle_controls.py"
timeout 30 python3 -u "$E/r8_adjacent_controls.py"
timeout 20 python3 -u "$E/r8_module_controls.py"
timeout 55 python3 -u "$E/r8_extra_controls.py"     # two bounded batches
timeout 55 python3 -u "$E/r8_new_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py" authentic
timeout 55 python3 -u "$E/r8_runner_controls.py" deleted_declarations empty_stanza
timeout 40 python3 -u "$E/reproduction_control.py"
timeout 30 python3 -u "$E/reproduction_extra_controls.py"
timeout 15 python3 -u "$E/strict_wire_controls.py"
timeout 20 python3 -u "$E/raw_extension_controls.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 30 python3 -u "$E/byte_controls.py"
```

Collectors preserve completed cases before their aggregate bound and resume without changing product assertions. Their final invocations exit 0 while retaining expected refusals and defects in JSON. The first authentic R8 attempt hit its 25-second subprocess bound during concurrent tiny controls; it is retained as inconclusive. The serial repeat finishes in 9.60 seconds with exit 0. No individual control timeout remains unresolved. Every compiler/Dune subprocess had its own bound; Dune described rules only. The R14 oracle used bounded `ocamlc -dtypedtree -i`, `ocamlc -o` and fixture execution. `git diff --check ffc7b14..f5a425a` exits 0. `make -n test-r21-red check test-reproducibility` confirms that `check` still omits R14 and R16–R21, and that the reproduction recipe still does not forward `REPO`; an eventual authorized production run must set `SOURCE_REPO` explicitly.

No physical census, production full checker, mutation gate, corpus/integration gate, frontend build, Lean/Blaster job, production archive or heavy reproduction ran. The stored receipt remains `complete: false`; nine sealed file hashes are stale, and `checker_applications.ml` remains outside the seal list. Historical artifacts are not R21 acceptance evidence.

**Required next step:** replace R8 spelling evidence with checked declaration and execution relationships; resolve module types through persistent module export views; complete the executable extension boundary; and align both Dune reconstructions with actual profile, ordered-set, include and derivation semantics. Obtain a fresh immutable bounded review before any heavy lease. This report grants no integration, M2/Stage 0 closure, later-stage qualification, push or deployment authority.

## Preservation

All **270 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status are unchanged. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither modified nor staged. Only this report is committed with `git commit --only`. Nothing was pushed.

Reviewer scripts, exact fixture sources, command output, manifests, receipts and preservation snapshots remain in `/tmp/karda-r21-astra-review-20260917`. The result JSON files retain individual commands, outcomes and counterexamples; `preservation-results.json` records candidate and ledger preservation.
