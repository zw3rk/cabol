# Karda Stage 0 R22 — independent bounded review

**REJECT. The code does not accept. Approval is not the sole blocker. Do not grant a heavy regeneration/reproduction lease or integrate this chain.** R22 repairs several exact R21 examples. Independent controls still prove false R8 relationships in all ten OCaml adapter combinations, wrong module-type visibility after opens, inconsistent extension boundaries, and incorrect Dune contexts. The held R14 assertion remains stale; its correction alone cannot make this package acceptable.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna`, branch `family/karda-stage0-r22-luna`, HEAD `a05c75238faa99aa93988b02af6aaad7060ebc14`, base `f5a425add6ab939a6dfc7135c5431362a4c8cd40`.

```text
2efe4b1 test: characterize Karda Stage 0 R22 blockers
d296503 fix: close Karda Stage 0 R22 blockers
f560c23 refactor: centralize R8 authentication predicates
7374de2 fix: bind R8 declaration and suite metadata
a05c752 fix: authenticate transitive R8 module aliases
```

Authority: global/project instructions, the locked five-language migration goal and Phase 8 Karda contract, Stage 0 work orders, the shared OCaml host-evidence design, and the [R21 rejection](../karda-stage0-r21-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller HEAD at entry was `ba5e228493d84095c7b16c2177a62d339dc3ff40`, on `integration/four-language-completion-20260908`, with the protected dirty ledger and two unrelated untracked corpus goal/plan files.

All executable controls ran in reviewer-owned copies under `/tmp/karda-r22-astra-review-20260918`, using Nix-provided OCaml `5.3.0` and Dune `3.18.2`. Candidate code, tests, build outputs and artifacts were not edited or regenerated.

## Confirmed repairs

- All four R22 tests and all five R21 tests pass. The full authentic R8 runner exits 0 with `PASS source-bound R8 controls=9`. Removing declaration metadata now fails. Missing module metadata, missing suite metadata, wrong declaration/module digests and wrong suite values are refused in all ten OCaml input/assertion combinations. The 110 earlier comment, string and local fake-module substitutes remain refused.
- The exact R21 hidden, shadowed and expired-local qualified module types now leave the call unresolved. The qualified module alias positive binds. Nested constrained exports, transitive module aliases, a scoped local shadow with a previously captured alias, and a module include retain the tested visibility. The R21 signature source-order controls retain their expected outcomes.
- Class-field and class-type-field extensions now produce exact extension obligations in both semantic reconstructions; their payload calls are absent from both application walkers. Class, class-type, object and other tested extension positions retain blockers. Attribute payloads no longer create executable extension obligations, including structure, class, class-type, pattern and module metadata.
- The four original R21 equality/negation formulas no longer crash. First matching `dev` profile precedence is fixed when both entries contain flags. A local flag list without `:standard` now replaces ancestor defaults in the tested case.
- The one-file Git reproduction succeeds with two fresh OCaml builds and analyses. Invalid repositories, pins, hashes, rows, OIDs, sizes, projections, counts and malformed records refuse completion and preserve the previous receipt. All eight strict replay variants and all **67 direct strict-wire controls** retain refusal. Non-Git input has neither a traceback nor Git's `fatal:` output.
- All ten byte-range controls keep the preceding valid call bound and identify the exact rejected member span, including UTF-8, astral characters and unusual line separators.

## Blocker 1 — R8 still authenticates spellings and unused syntax

The 19 new compiler-valid controls are all accepted and cover **all ten OCaml adapter input/assertion combinations**. They exercise adapter semantics against the frozen assertion objects; they do not claim changed bytes bypass the runner's frozen source hash.

The two located-client adapters and migration adapter accept unrelated modules compiled separately with `ocamlc`. Renaming the impostor to `Cabol_impostor` is sufficient. The following alias chain also passes:

```ocaml
module A = Cabol_impostor
module B = A
module Surface = B
```

`Cabol_impostor` contains only no-op `compile_auto` and `compile_located` functions. The migration version exposes the same no-op methods under `Surface`. Neither belongs to the product. The trust decision at [characterize_r8.py:237](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/characterize_r8.py:237) terminates on a `Cabol_` spelling prefix, without authenticating the selected source or installed declaration. Transitive traversal does not establish that identity.

All five GEN adapters and FC05/06 accept this pattern, with the required terms in the suite label:

```ocaml
open OUnit2
module Surface = Impostor
let unused () = Surface.compile_auto "x"
let unused_assert () = assert_bool "unused" true
let empty = []
let suite = "gen3 compile assert" >::: empty
```

The suite is empty; neither function runs. `Impostor.compile_auto` is a separately compiled no-op. Replacing the assertion with a separately compiled no-op `Fake.assert_bool` also passes. The new compiler/assertion predicate applies only to the exact GEN3 form set and still uses callee spellings. The original R21 empty and no-op suites continue to pass GEN5, GEN7, GEN10, GEN11 and FC05/06 without this extra setup.

The installed-client adapter accepts an unused raw string passed to identity `write_text` when two unused identity calls named `output_string` and `flush` are added. The nested string calls the impostor's `Surface.compile_located`, declares `fc01_source` and `fc05_source`, and contains the two expected print messages. Nothing writes, compiles or runs the nested client. Checking that those callee names occur does not authenticate file writing or installed compilation.

The new metadata hashes improve integrity of the reconstructed tables but do not prove execution relationships. All ten assertions also accept replacing their declaration-name list with one unrelated existing declaration. Supplying `[{}]` for that list raises an uncaught `TypeError` in every combination. The R8 Dune adapter still accepts `(tests (names fake))`, a nonexistent copy input and an unrelated generated action.

Evidence: `r8-r22-results.json`, `r8-metadata-results.json` (130 cases), `r8-new-results.json`, `r8-extra-results.json`, `r8-adjacent-results.json`, `r8-module-results.json`, `r8-runner-results.json`.

## Blocker 2 — opens do not import module-type visibility

This source gets a complete checker-accepted certificate with **zero blocking obligations** and `N.hidden` bound:

```ocaml
module type S = sig val hidden : int -> int end
module M = struct module type S = sig val f : int -> int end end
open M
module N : S = struct let f x=x let hidden x=x end
let v = N.hidden 1
```

OCaml rejects `N.hidden`: `open M` selects `M.S`, which exposes only `f`. Both reconstructions retain the outer `S`. Their `visible_exports` functions carry values and modules but omit the module-type environment: [semantic.ml:368](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/semantic.ml:368), [independent_scope.ml:419](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/independent_scope.ml:419).

The paired positives remove the outer `S` and call `N.f` after either `open M` or `let open M in`. OCaml accepts both; both evidence paths leave `N.f` unresolved. Direct qualified lookup repairs do not cover opened visibility. The ordinary declaration table still omits module-type export declarations, and the checker still exempts them from declaration-table membership. This remains outside the complete shared declaration model.

Evidence: `source-results.json`, cases `qualified_open_shadow_negative`, `qualified_open_good`, `qualified_local_open_good`, and the qualified/nested/alias controls.

## Blocker 3 — the physical analyzer still traverses extension payloads

R22 fixes `independent.ml` and `checker_applications.ml` but leaves [analyzer.ml:30](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/analyzer.ml:30) without class-field and class-type-field boundaries.

```ocaml
let f x=x
class c = object [%%unknown f 1] end
```

The physical analyzer reports payload application bytes `[38,41)`; both other raw walkers report no applications. For `class type c = object [%%unknown f 1] end`, it reports `[33,36)` while both other walkers again report none. The semantic extension obligation is now correct, but physical generation and fresh reproduction still use this inconsistent analyzer. The original expression, structure and type extension controls agree across all three walkers.

Evidence: `raw-extension-results.json`; exact extension obligations and metadata exclusions are in `source-results.json`.

## Blocker 4 — Dune formulas and effective contexts remain incorrect

Independent `dune describe rules -j 1` oracles and tiny complete certificates establish:

| Input | Dune behavior | R22 behavior |
| --- | --- | --- |
| `(< 2 1)`, `(<> 1 1)`, `(= true 1)`, `(= 01 1)` | No compilation rule | Both paths enable compilation; checker accepts zero blockers |
| Unknown formula operator | Located Dune refusal | Both paths enable compilation; checker accepts zero blockers |
| Nested invalid formula `((= 1 1))` | Located Dune refusal | Both context evaluators crash with `TypeError: unhashable type: 'list'` |
| Ancestor `-nopervasives`, no local flags | Compiler command contains the flag | Producer omits it; checker rejects its context |
| Local or ancestor env adds `-nopervasives`; stanza has `(:standard -w A)` | Flag remains active | Both paths lose it; checker accepts `ignore` bound with zero blockers |
| `(:standard \ -nopervasives)` | Flag is absent | Both paths retain its spelling and wrongly disable the prelude |
| `(env (dev) (_ (flags (:standard -nopervasives))))` | First profile uses defaults | Both paths choose the later profile's flag |
| Included or nested-included env adds the flag | Compiler command contains it | Checker accepts `ignore` bound; only generic include support is blocked |
| Existing source plus a fallback generation rule | Valid source compilation | Full checker still rejects support provenance |
| Disabled stanza with no application | No compilation rule | Certificate still has zero blocking obligations |

The formula fix removes only the first list-hashing site. [scope_graph.py:617](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/scope_graph.py:617) and its checker counterpart still hash a list-valued operator. Unsupported comparisons default to enabled, and integer coercion changes Dune string equality.

Both flag tokenizers now return a single parenthesized string instead of individual tokens. Thus `:standard` and subtraction checks never recognize the intended tokens; the two matching implementations agree on incorrect contexts. The producer still calls `_effective_flags(nearest, stanza)` at [scope_graph.py:839](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna/scope_graph.py:839), omitting ancestors from the real generation path. The R22 test compares the helpers directly and misses this call-site defect.

Valid included compilation stanzas and copied compilation inputs still yield only obligations instead of authenticated derived contexts. The missing generated-output control produces a generation traceback; Dune accepts its recipe. Conflicting existing generated targets and missing copy/include inputs remain correctly refused. Existing copy support and dependency-only inputs retain obligations. These outcomes do not establish generated/copied/installed compilation closure.

Evidence: `dune-results.json` (32 cases), `dune-oracle-results.json` (32 independent oracles), `dune-closure-results.json` (15 complete-context/oracle attempts), `formula-totality-results.json`. The collector initially assumed every generator produced a graph; that reviewer-only assumption was corrected, and the missing-output case was rerun with its failure retained.

## Held R14 assertion and approval dependency

The exact fixture in `test_r14_red.py:37` declares instance variable `val f`, not method `f`. OCaml's typed tree confirms that the call uses the instance variable. Compiling and executing the fixture prints `2`; the outer value would produce `1`. R22 correctly selects the `instance-variable` declaration. The minimal correction remains:

```diff
-                 if item["name"] == "f" and item["kind"] == "value")
+                 if item["name"] == "f" and item["kind"] == "instance-variable")
```

This is **proposed, not applied**, and remains subject to the held assertion-approval decision. No test-approval scope is expanded. It is not a code defect and is not the reason for rejection. Evidence: `r14-results.json`, `focused-results.json`, source case `object_field`.

## Independence, commands and limits

Poisoning the review copy's producer semantic source, binary, stamp, physical walker and analyzer does not affect the one-host baseline check: exit 0, no changed bytes, sizes, inodes or mtimes. The checker compiles its own semantic and raw-application walkers in temporary directories. It imports the launcher and root constant from `scope_graph.py`, not the producer's semantic records. Tested runtime separation and read-only checking remain intact; duplicated semantic defects still invalidate the evidence. The package still does not consume the accepted versioned shared host-evidence certificate required by the Stage 0 work order. Its `test_shared.py` invokes the migration-ledger test, not that certificate interface.

The focused selection completes with **49 passes and one stale R14 assertion failure**. There are 92 source/compiler/full-certificate controls, 32 Dune cases and 15 additional context cases, the R8 matrices described above, ten byte controls, and only a one-file Git reproduction fixture. That fixture has 17 baseline/negative variants, eight strict replay variants and 67 additional direct controls. No production reproduction ran.

With `E=/tmp/karda-r22-astra-review-20260918`, commands used `PYTHONDONTWRITEBYTECODE=1`:

```sh
timeout 55 python3 -u "$E/focused_controls.py"       # two bounded batches
timeout 55 python3 -u "$E/source_controls.py" qualified extension attribute
timeout 55 python3 -u "$E/source_controls.py" qualified baseline object signature
timeout 55 python3 -u "$E/source_controls.py" qualified signature
timeout 55 python3 -u "$E/source_controls.py"        # final remaining cases
timeout 55 python3 -u "$E/dune_controls.py"          # two bounded batches
timeout 55 python3 -u "$E/dune_closure_controls.py"  # final 40s resume
timeout 35 python3 -u "$E/dune_oracle_controls.py"
timeout 55 python3 -u "$E/r8_r22_controls.py"
timeout 55 python3 -u "$E/r8_metadata_controls.py"   # final 35s resume
timeout 55 python3 -u "$E/r8_extra_controls.py"      # final 45s resume
timeout 45 python3 -u "$E/r8_new_controls.py"
timeout 30 python3 -u "$E/r8_adjacent_controls.py"
timeout 20 python3 -u "$E/r8_module_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py" authentic deleted_declarations empty_stanza
timeout 40 python3 -u "$E/reproduction_control.py"
timeout 25 python3 -u "$E/reproduction_extra_controls.py"
timeout 15 python3 -u "$E/strict_wire_controls.py"
timeout 25 python3 -u "$E/raw_extension_controls.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 30 python3 -u "$E/byte_controls.py"          # final 15s resume
timeout 25 python3 "$E/r14_oracle.py"
```

Collectors retain completed cases before their aggregate bounds and resume without changing product assertions. Their final invocations exit 0 while recording expected refusals and defects. No individual control timeout remains unresolved. The original source-filter command and metadata collector each used an additional 55-second resume. Formula totality was also checked directly in both paths under a 15-second bound; its exact inputs and outcomes are saved. All OCaml/Dune subprocesses were bounded. Dune only described rules. `git diff --check f5a425a..a05c752` in the candidate exits 0. `make -n check test-reproducibility` confirms that `check` still omits R14 and R16–R22 and that the reproduction recipe does not forward `REPO`; any eventual authorized production run must set `SOURCE_REPO` explicitly.

No physical census, production full checker, mutation gate, corpus/integration gate, frontend build, Lean/Blaster job, production archive or heavy reproduction ran. The saved receipt is still `complete: false`; ten sealed file hashes are stale, and `checker_applications.ml` remains outside the seal list. Historical artifacts are not R22 acceptance evidence.

**Required next step:** prove R8 declaration and execution relationships, carry module-type environments through opens, complete the physical extension boundary, and reconstruct actual Dune formulas, ordered flags and derivations in both paths. Freeze a repaired candidate and obtain another independent bounded review before requesting a heavy lease. This report grants no integration, M2/Stage 0 closure, later-stage qualification, push or deployment authority.

## Preservation

All **271 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status are unchanged. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither modified nor staged. Only this report is committed with `git commit --only`. Nothing was pushed.

Reviewer scripts, exact fixture sources, command output, manifests, receipts and preservation snapshots remain in `/tmp/karda-r22-astra-review-20260918`. `final-results.json` summarizes the executed matrix; `preservation-results.json` records preservation.
