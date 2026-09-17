# Karda Stage 0 R23 — independent immutable review

**REJECT. Approval is not the sole blocker. Do not grant a heavy regeneration/reproduction lease or integrate this candidate.** R23 repairs the exact physical extension mismatch, the three reported top-level module-type open examples, and several Dune cases. It still accepts false R8 relationships in every OCaml adapter combination. Nested module-type opens and actual Dune contexts remain incorrect. Correcting the held R14 assertion cannot make this package acceptable.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna`, branch `family/karda-stage0-r23-luna`, immutable HEAD `36309ef493bf42cad32da0544e27811f05b2d7c3`, base `a05c75238faa99aa93988b02af6aaad7060ebc14`. Base ancestry passes. The complete seven-commit change is:

```text
f41b64b test: characterize Karda Stage 0 R23 blockers
635d9c4 fix: bound physical extension payloads
7bc62b9 fix: import module-type views through opens
d11089b fix: close Karda Stage 0 R23 blockers
1c4f49c refactor: tighten R23 adapter checks
482898e refactor: verify executable adapter call relationships
36309ef fix: reject shadowed public R8 modules
```

Authority: global/project instructions, the locked five-language migration goal, Phase 8 authority, Stage 0 work orders, the shared OCaml host-evidence design, and the complete [R22 rejection](../karda-stage0-r22-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller entry HEAD was `c734d18f364926902aeab09e0075d28f9856d5b6` on `integration/four-language-completion-20260908`.

All executable review work used reviewer-owned copies under `/tmp/karda-r23-astra-review-20260918`, with Nix-provided OCaml `5.3.0` and Dune `3.18.2`. Preserved R22 controls were rerun against R23; new controls independently exercised neighboring source shapes and Dune behavior. Candidate sources, tests, build outputs and evidence were not modified or regenerated.

## Confirmed repairs and retained controls

- All **31 R18–R23 focused tests pass**: R18 7/7, R19 6/6, R20 5/5, R21 5/5, R22 4/4, R23 4/4. The wider focused selection has **53 passes and the one held R14 assertion failure** described below.
- The full authentic R8 runner exits 0 with `PASS source-bound R8 controls=9`. Missing declaration/module/suite metadata, wrong hashes and wrong suite values remain refused. Replacing required declaration names with an unrelated existing declaration is now refused in all ten combinations. `[{}]` is also refused without the previous `TypeError`. The 130-case metadata matrix includes authentic controls and two harmless reversal operations on empty/single-element module lists.
- All 110 earlier comment, string and local fake-module substitutions remain refused. The exact six `Cabol_impostor` direct/transitive-prefix cases are now refused. The exact R22 inert-write example is refused. First-class-module and simple empty-literal-suite controls retain refusal.
- The R22 top-level `open M` shadowing negative now leaves `N.hidden` unresolved. Its global/local open positives bind `N.f`. The 92 preserved source controls otherwise retain their application resolutions and blocking-obligation counts. Compiler results are retained separately; an old fixture name ending in `good` is not itself compiler acceptance evidence.
- All three raw walkers now exclude class-field and class-type-field extension payload applications. Semantic extension obligations remain present. Expression, structure, type, module, pattern, signature, class and object controls keep their tested boundaries. Attribute payloads do not create executable applications or extension obligations. The R22 physical mismatch is repaired.
- Original `< 2 1`, `<> 1 1`, `= true 1` and `= 01 1` cases now disable compilation. Unknown and list-valued operators no longer raise the reported exception. Ancestor `-nopervasives` reaches the actual producer call site. Ordinary local `:standard` inherits it, and direct subtraction removes it. Local lists without `:standard` replace inherited flags.
- The one-file Git reproduction succeeds through two fresh OCaml builds/analyses. Its 16 negative variants preserve the previous receipt. All eight extra strict replay variants and **all 67 direct strict-wire controls** retain refusal. Non-Git input has no traceback or Git `fatal:` output.
- All ten byte-range controls preserve the preceding valid member call and identify the exact rejected member span, including UTF-8, astral characters and unusual line separators.

## Blocker 1 — R8 still trusts module spellings and syntactic containment

All **ten OCaml input/assertion combinations** accept an unrelated, separately compiled `cabol_karda.ml` with no-op implementations:

```ocaml
module Surface = struct
  let compile_auto _ = ()
  let compile_located _ = ()
end
module Karda = struct module Surface = Surface end
```

The clients use `module Surface = Cabol_karda.Surface`; the migration case uses `module Karda = Cabol_karda.Karda`. Each replacement source passes `ocamlfind ocamlc -package ounit2 -I <review-fixture> -i`. These are direct adapter controls with the frozen assertion objects. They prove unsound interpretation of the source relationships; they do **not** claim that changed source bytes bypass the complete runner's frozen source hash.

| Adapter/input | False relationship accepted |
| --- | --- |
| Located client, `mode-and-local-call-control` | No-op external `Cabol_karda.Surface` accepted as the product compiler |
| Located client, `located-client-exact-bytes` | Same unrelated installed-module spelling accepted |
| GEN3 | Unrelated compiler plus suite-label terms accepted |
| GEN5 | Unrelated compiler; original aliased empty and no-op suites also accepted |
| GEN7 | Same |
| GEN10 | Same |
| GEN11 | Same |
| Installed source-truth client | Unused identity writer and unused I/O/command names accepted |
| Migration | Unrelated `Cabol_karda.Karda.Surface` accepted |
| FC05/06 | Unrelated compiler; original aliased empty and no-op suites also accepted |

The trust decision in [characterize_r8.py:249](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/characterize_r8.py:249) still ends at a textual `Cabol_karda.`, `Cabol_backend.` or `Cabol_kernel.` prefix. No selected source or installed declaration identity is authenticated. Tightening the old `Cabol_` prefix to three public spellings does not establish product identity. Local inline public-module substitutes also pass GEN3 and the other suite adapters in the tested matrix.

The new execution test at [characterize_r8.py:494](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/characterize_r8.py:494) assigns applications to column-zero `let` ranges. It runs only when the required forms contain the exact GEN3 set. GEN5, GEN7, GEN10, GEN11 and FC05/06 still accept the R22 empty-suite/unused-call and external fake-assertion cases: **10 of the 19 exact R22 controls remain accepted**.

GEN3 itself accepts this unused nested helper:

```ocaml
open OUnit2
module Surface = Cabol_karda.Surface
let test _ =
  let unused () =
    let _ = Surface.compile_auto "x" in
    assert_bool "ok" true
  in
  ignore unused
let suite = "gen3 compile assert" >::: ["test" >:: test]
```

The compiler call and assertion never run. A tiny sequential OUnit oracle appends `run_test_tt_main suite` and makes both mock compiler functions raise if called. It exits 0 with one passing test. GEN3 also accepts a separately compiled no-op `Fake.assert_bool` and a suite that has no runner at all. Syntactic containment in a reachable outer function does not prove that a nested function executes, nor that an assertion refers to the compiler result.

The installed adapter is bypassed by adding unused functions whose callees are `open_out_bin`, `output_string`, `flush` and `Sys.command` to an identity `write_text` example. Its raw string mentions the public compiler spelling and expected sources/messages. The adapter accepts it. Compiling and executing the outer unit exits 0 with empty output and creates no files. No client is written, installed, compiled or run. The checks at [characterize_r8.py:642](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/characterize_r8.py:642) authenticate a set of callee names, without the required data/control relationships.

The R8 Dune adapter also still accepts `(tests (names fake))`, a nonexistent copy input and an unrelated generation action. Exact required metadata improves table integrity, but does not repair these semantic claims.

Evidence: `r8-r22-results.json` (19), `r8-new-results.json` (24 preserved adjacent controls), `r8-r23-results.json` (24 new controls, 20 accepted, all compiler-valid), `r8-execution-results.json`, `r8-metadata-results.json`, `r8-extra-results.json`, `r8-adjacent-results.json`, `r8-module-results.json`, `r8-runner-results.json`.

## Blocker 2 — nested opens still select the older module type

Both independent paths accept this complete certificate with **zero blocking obligations**, binding `N.hidden`:

```ocaml
module M = struct module type S = sig val f : int -> int end end
module A = struct
  module type S = sig val hidden : int -> int end
  open M
  module N : S = struct let f x = x let hidden x = x end
  let v = N.hidden 1
end
```

OCaml rejects `N.hidden`. The later `open M` selects `M.S`, whose exported signature contains only `f`. Replacing the structure open with `let open M in let module N : S = ... in N.hidden 1` has the same false result. The paired `N.f` programs compile successfully, but both certificates leave their calls unresolved.

R23 resets opened bindings to `type_path=[]` in [semantic.ml:167](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/semantic.ml:167). Lookup at [semantic.ml:185](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/semantic.ml:185) still gives longer module paths priority over later open events. The independent implementation repeats these rules at [independent_scope.ml:72](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/independent_scope.ml:72) and line 142. Moving the R22 example into an ordinary module is enough to retain the defect.

Global `open struct ... end` also fails to import the module type: its `N.f` positive is unresolved, and its invalid `N.hidden` call is bound. That certificate retains a generic open obligation, so it is not another zero-blocker result. Expired local opens and a declaration after an open keep the tested correct order. The new repeated-declaration probes are retained with their OCaml duplicate-definition errors; the rejection does not rely on them.

The declaration table still omits module-type declarations and the checker still exempts these exports from declaration-table membership at [check_scope.py:910](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/check_scope.py:910). This remains outside the required complete namespace model.

Evidence: `source-results.json`, especially `r23_nested_global_{f,hidden}`, `r23_nested_local_{f,hidden}`, `r23_open_struct_{f,hidden}`, `r23_local_expiry_*` and `r23_later_decl_*`; `source-r22-comparison.json`. The full source matrix contains 104 fixtures with generation, independent verification and compiler output.

## Blocker 3 — Dune formulas, ordered flags and support closure remain wrong

Independent `dune describe rules -j 1` oracles demonstrate the following differences. The complete-context controls exercise actual generation and checker call sites, not just equal helper results.

| Input | Dune 3.18.2 | R23 |
| --- | --- | --- |
| `(< 2 10)` / `(< 10 2)` | String ordering: disabled / enabled | Numeric ordering: enabled / disabled |
| `(and)` and `"true"` | Enabled | Disabled |
| `(= true "true")`, `(= false "false")` | Enabled | Disabled |
| `(<> true "true")` | Disabled | Enabled; checker accepts zero blockers |
| Equivalent escaped string atoms | Equal after decoding | Compared as different raw spellings |
| `(= (= 1 1) (= 1 1))` | Located syntax refusal | Enabled; checker accepts zero blockers |
| `(env (dev) (_ (flags (:standard -nopervasives))))` | Empty first profile uses defaults | Still selects the later flag; this exact R22 blocker remains |
| Local `(flags ())` after inherited `-nopervasives` | Clears inherited flags | Retains the flag |
| `(:standard -open List -open Option)` | Both ordered `-open` options | `(-open List Option)` |
| `(:standard -w +a-4)` | Preserves argument `+a-4` | Splits it into `+a -4` |
| `(-w B :standard)` after inherited `-w A` | B before inherited A | `(-w A B)` |
| `(:standard \ :standard)` | Removes inherited flags | Retains inherited `-nopervasives` |
| `(:standard \ (-nopervasives \ -nopervasives))` | Retains `-nopervasives` | Removes it; checker accepts `ignore` bound with zero blockers |
| `development` profile while Dune uses `dev` | Does not select that profile | Selects its flag |

The formula code at [scope_graph.py:583](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/scope_graph.py:583) and [check_scope.py:282](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/check_scope.py:282) is now total on the tested malformed shapes, but mixes Boolean atoms with comparison strings and introduces numeric ordering. Nested expressions inside comparison operands are accepted instead of refused.

The ordered-set implementation at [scope_graph.py:675](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r23-luna/scope_graph.py:675) and its independent counterpart tokenizes punctuation with a regex, deduplicates options and flattens nested subtraction. In the nested-subtraction control, Dune's actual compiler command includes `-nopervasives`; both certificate paths omit it and bind `ignore` as a prelude declaration. Fixing the ancestor call site is necessary but does not establish the flags' semantics.

Support closure is unchanged. Included and nested-included env flags do not reach the compilation context. Both checker-accepted certificates bind `ignore` despite Dune's `-nopervasives`; a generic include obligation remains. Included compilation stanzas and copied compilation inputs still have unclosed contexts. A valid existing source with a fallback generation rule still fails the checker. A valid absent generated-output recipe still causes a generation traceback. Conflicting existing generated targets and missing copy/include inputs remain refused. A disabled stanza with no application still has zero blocking obligations.

These retained obligations are not proof of generated/copied/installed compilation closure. Unknown formula syntax must also be distinguished from a valid false condition. Treating both as disabled is incomplete when no application creates a context obligation.

Evidence: `dune-results.json` and `dune-oracle-results.json` (32 original cases), `dune-closure-results.json` (15 original complete-context/oracle cases), `dune-r23-oracle-results.json` (26 additional oracles), and `dune-r23-closure-results.json` (13 additional complete-context/oracle cases). Wildcard-before-profile probes are retained as Dune errors, not mislabeled valid precedence examples.

## Held R14 assertion and independent reconstruction

`test_r14_red.py:37` declares `val f`, an instance variable. The typed-tree oracle and executable both confirm that `object_value#run` uses it: the program prints `2`; the outer value would produce `1`. The implementation's `instance-variable` binding is correct. The proposed one-word expectation change from `"value"` to `"instance-variable"` remains **unapplied and unapproved**. It is not a product defect or the reason for rejection. Neither this review nor any proposed R24 work expands its approval scope.

Poisoning the reviewer copy's producer semantic source, executable and stamp, physical walker and analyzer leaves the one-host baseline checker successful. No byte, size, inode or mtime changes occur during checking. The checker compiles its own semantic and raw-application walkers in temporary directories. Runtime separation and read-only verification remain intact; duplicated semantic mistakes still invalidate their agreement.

The required versioned shared host-evidence certificate is still not consumed. `test_shared.py` invokes the migration-ledger test, not the shared certificate interface. That architecture and the unclosed generated/installed contexts remain explicit dependencies. The saved reproduction receipt still says `complete: false`; ten seal hashes are stale, and `checker_applications.ml` remains outside the seal list. Historical artifacts are not R23 acceptance evidence.

## Smallest next correction and limits

Freeze a bounded R24 package with these explicit substeps:

1. Authenticate product, OUnit, writer and command declarations from their selected source/import contexts. Apply relationship validation to all ten adapter combinations. Replace column-based ownership and suite-label recognition with AST binding identities and actual suite/helper call edges. Distinguish constructing an unused function or string from executing it; bind compiler inputs, results, assertions, file writes and installed compile/run commands. Preserve the authentic runner and the complete negative matrices.
2. Represent module-type bindings and opens in one persistent source-ordered namespace environment. Cover nested/global/local opens, `open struct`, aliases, constrained exports, includes and scope exit with exact selected-declaration pairs. Keep module-type declarations in the ordinary declaration model.
3. Reconstruct the admitted Dune Boolean/string grammar and ordered-set expressions exactly. Preserve atom decoding, operand types, empty conjunction/disjunction, option ordering/duplicates, explicit empty flags, nested subtraction, profile order and inherited/local environments. Test the real generation/checker paths against tiny Dune oracles. Complete authenticated include/copy/generated/installed contexts through the required shared foundation; retain exact blockers until that dependency is accepted.

Keep the repaired physical extension boundary, strict replay, byte ranges and independent checker intact. Add the focused R22/R23 successor gates to the actual Make driver: `make -n check test-reproducibility` still omits R14 and R16–R23, and reproduction still requires `SOURCE_REPO` because the recipe does not forward `REPO`. Do not edit the held R14 assertion as part of a routine correction.

Obtain another fresh review of the repaired immutable commit **before requesting a heavy lease**. This report grants no integration, M2/Stage 0 closure, later-stage qualification, push or deployment authority.

## Commands and evidence

With `E=/tmp/karda-r23-astra-review-20260918`, every Python invocation set `PYTHONDONTWRITEBYTECODE=1`. The exact collectors and subprocess arguments/output are retained there:

```sh
timeout 55 python3 -u "$E/focused_controls.py"          # resumed in three batches
timeout 55 python3 -u "$E/source_controls.py" qualified extension attribute
timeout 55 python3 -u "$E/source_controls.py" r23_
timeout 55 python3 -u "$E/source_controls.py"           # resumed; final 20s batch
timeout 55 python3 -u "$E/dune_controls.py"             # resumed; final 15s batch
timeout 35 python3 -u "$E/dune_oracle_controls.py"
timeout 55 python3 -u "$E/dune_closure_controls.py"
timeout 35 python3 -u "$E/dune_r23_oracles.py"
timeout 55 python3 -u "$E/dune_r23_closure_controls.py" # two batches
timeout 55 python3 -u "$E/r8_r22_controls.py"
timeout 55 python3 -u "$E/r8_new_controls.py"
timeout 55 python3 -u "$E/r8_r23_controls.py"
timeout 55 python3 -u "$E/r8_extra_controls.py"         # two batches
timeout 55 python3 -u "$E/r8_metadata_controls.py"      # resumed; final 15s batch
timeout 30 python3 -u "$E/r8_adjacent_controls.py"
timeout 20 python3 -u "$E/r8_module_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py" authentic deleted_declarations empty_stanza
timeout 50 python3 -u "$E/r8_runner_controls.py" empty_stanza
timeout 25 python3 -u "$E/r8_execution_oracle.py"
timeout 40 python3 -u "$E/reproduction_control.py"
timeout 25 python3 -u "$E/reproduction_extra_controls.py"
timeout 15 python3 -u "$E/strict_wire_controls.py"
timeout 25 python3 -u "$E/raw_extension_controls.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 30 python3 -u "$E/byte_controls.py"             # final 15s resume
timeout 25 python3 -u "$E/r14_oracle.py"
```

Final collector invocations exit 0 while recording expected refusals and the defects above. Aggregate bounds retain completed cases and were resumed; no individual timeout remains unresolved. Two source collectors briefly overlapped their reviewer result file; the final complete sequential resume restored all 104 case records. No product assertion was changed. The tiny executable suite was rerun with explicit `-runner sequential`; Dune only described rules. `git diff --check a05c752..36309ef` exits 0.

No Dune build, physical census, production regeneration/reproduction, production full checker, full mutation/corpus/integration gate, frontend build, Lean or Blaster job ran. No heavy lease was requested or used. `final-results.json` summarizes completed checks; exact fixtures, compiler output, Dune rules, manifests and receipts remain alongside it.

## Preservation

All **272 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status remain unchanged. The held R14 test is byte-identical. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither edited nor staged. Unrelated controller material was not touched. Preservation snapshots are in `before.json` and `preservation-results.json`.

Only this report is committed on the controller branch with `git commit --only`. Nothing was pushed.
