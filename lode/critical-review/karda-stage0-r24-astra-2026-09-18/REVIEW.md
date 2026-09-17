# Karda Stage 0 R24 — independent immutable review

**REJECT. Approval is not the sole blocker. Do not integrate this candidate or grant a heavy regeneration/reproduction lease.** R24 fixes the reported nested structure/local-open examples and several Dune formulas and flag lists. It still accepts false relationships in all ten OCaml adapter/input combinations. Signature opens/includes, Dune string evaluation, and actual compiler-option name resolution remain unsound. The held R14 assertion is not the reason for rejection.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna`, branch `family/karda-stage0-r24-luna`, immutable HEAD `57ef606b506d9bb7b0735bd9707bae83aef46198`, base `36309ef493bf42cad32da0544e27811f05b2d7c3`. Base ancestry and `git diff --check 36309ef..57ef606` pass. The four commits are:

```text
6258827 test: characterize Karda Stage 0 R24 blockers
d3aa4fb fix: preserve source-ordered Karda module-type opens
c2fd9e8 fix: authenticate executed Karda adapter paths
57ef606 fix: model exact Dune formulas and ordered contexts
```

Authority: global/project instructions, the locked five-language migration goal, Phase 8 authority, Stage 0 work orders, the shared OCaml host-evidence design, and the complete [R23 rejection](../karda-stage0-r23-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller entry HEAD was `c8417f467f87393cbdeadecb5863ddad55c22d5c` on `integration/four-language-completion-20260908`.

All executable probes used reviewer-owned copies under `/tmp/karda-r24-astra-review-20260918`, with Nix-provided OCaml `5.3.0` and Dune `3.18.2`. The previous review's collectors were copied, inspected, retargeted and rerun. New fixtures independently test nearby syntax and actual compiler/Dune behavior. Direct adapter negatives use the frozen assertion objects and replacement source in a reviewer-owned selected path. They test the claimed source relationship; they do **not** claim that replacement source bytes bypass the complete runner's frozen source hash.

## 1. All ten adapter combinations still have false acceptance

The full authentic runner exits 0 with `PASS source-bound R8 controls=9`. All ten genuine OCaml metadata combinations pass. Missing metadata, substituted declaration names, wrong hashes and wrong suite values remain refused. The 130-case metadata matrix has 12 acceptances: ten authentic controls and two harmless reversals of empty/single-element module lists. All 110 preserved comment/string/local-fake-module substitutions are refused. These are retained controls, not proof of the semantic relationships below.

Nine combinations still accept the exact R23 separately compiled no-op `Cabol_karda` implementation. The installed-client combination now refuses that old specimen, but accepts the adjacent unused-helper specimen described below.

| Adapter/input | Remaining false relationship |
| --- | --- |
| Located client, `mode-and-local-call-control` | Unrelated external `Cabol_karda.Surface` accepted as the product compiler |
| Located client, `located-client-exact-bytes` | Same unrelated external implementation accepted |
| GEN3 | External no-op compiler, unused same-line helper, false branch, unrelated assertion, external fake assertion, and no-runner suite accepted |
| GEN5 | External no-op compiler; old empty/no-op suite and fake-assertion controls still accepted |
| GEN7 | Same |
| GEN10 | Same |
| GEN11 | Same |
| Installed source-truth client | Identity writer, unused nested I/O/command helper, and unexecuted client string accepted |
| Migration | Unrelated external `Cabol_karda.Karda.Surface` accepted |
| FC05/06 | External no-op compiler; old empty/no-op suite and fake-assertion controls still accepted |

All 24 R23 replacement sources remain compiler-valid. Eighteen are still accepted. The two new refusals are the old installed specimen under its two outer-module variants. **Ten of the 19 exact R22 relationship negatives still pass**, as do ten of the 24 preserved adjacent controls. The new 43-case R24 matrix has 36 false acceptances; every source passes the OCaml compiler. Explicit literal-empty runner suites remain refused.

The selected-source check at [characterize_r8.py:655](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna/characterize_r8.py:655) compares the adapter's just-read source with that same selected file after comments/strings are masked. It adds no import/declaration authentication. Public trust still terminates at textual `Cabol_karda.`, `Cabol_backend.` and `Cabol_kernel.` prefixes and selected root spellings. Passing a path removes the new standalone-snippet refusal. The actual imported source/signature/command context is not consulted.

The new [function-range index](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna/characterize_r8.py:475) still uses line starts and indentation. It rejects the multiline nested helper in `test_r24_red.py` but accepts this exact preserved R23 source:

```ocaml
open OUnit2
module Surface = Cabol_karda.Surface
let test _=let unused ()=let _=Surface.compile_auto "x" in assert_bool "ok" true in ignore unused
let suite = "gen3 compile assert" >::: ["test" >:: test]
```

The retained exact fixture has the complete `let test` body on one line. Adding a sequential OUnit runner yields one passing test even when both mock compiler functions raise if called. A `false` branch containing the compiler/assertion pair also passes the adapter and the executable oracle. GEN5, GEN7, GEN10, GEN11 and FC05/06 still accept even the multiline unused-helper shape. The execution gate is still restricted to the exact GEN3 form set. Suite labels supply required terms; there is no proof that a runner executes that suite. `Fake.assert_bool` from a separately compiled no-op module is still treated as an assertion. The newly defined `_compiler_result_flows_to_assertion` is never called; no tested relationship binds an assertion to the compiler result.

For the installed adapter, a same-line unused function contains the real spellings `open_out_bin`, `output_string`, `flush` and `Sys.command`. An identity `write_text` receives the raw client text elsewhere. A suite references the outer test. The adapter accepts this source. Compiling and running it with `-runner sequential` exits 0 with one passing test, no compiler invocation and no client file. The required I/O and command applications are merely inside a constructed function. Even the syntactic reachability check does not connect the client text, writer arguments, channel, file path, compile argv, installed imports, executable or result.

The Dune R8 adapter still accepts `(tests (names fake))`, a nonexistent copy input and an unrelated generation action. Exact metadata checks do not establish those edges.

Evidence: `r8-r22-results.json`, `r8-new-results.json`, `r8-r23-results.json`, `r8-r24-results.json`, `r8-execution-results.json`, `r8-extra-results.json`, `r8-metadata-results.json`, `r8-adjacent-results.json`, `r8-module-results.json`, `r8-runner-results.json`. The new execution records include argv, stdout, exit status and the absent client file.

## 2. Structure/local-open repairs do not cover signature environments

All four exact R23 nested global/local-open controls are repaired: `N.f` binds and `N.hidden` remains unresolved. The 104 preserved source fixtures otherwise retain their application resolutions and blocker counts. Local-open expiry, later declarations and alias capture keep their tested behavior. New ordinary include/alias positives and their hidden-member negatives also pass.

Both complete certificate paths nevertheless accept this source with **zero blocking obligations**:

```ocaml
module M = struct module type S = sig val f : int -> int end end
module type S = sig val hidden : int -> int end
module X : sig open M module N : S end = struct
  module type S = sig val f : int -> int end
  module N = struct let f x = x let hidden x = x end
end
let v = X.N.hidden 1
```

OCaml rejects `X.N.hidden`. The signature's later `open M` selects `M.S`, which exposes only `f`. The paired `X.N.f` source compiles, but both certificate paths leave its call unresolved. Replacing `open M` with `include module type of M` produces the same wrong positive and negative results. The retained typed-tree diagnostics confirm the selected public view.

`signature_exports` still discards `Psig_open` and `Psig_include` at [semantic.ml:454](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna/semantic.ml:454); the independent implementation repeats that omission. Top-level and nested structure `open struct ... end` also still fail to import the new module type. Their hidden calls bind to the older type, although a generic open obligation remains. Those cases are not zero-blocker acceptance.

Module-type declarations remain outside the ordinary declaration table. The checker still exempts module-type exports from membership at [check_scope.py:945](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna/check_scope.py:945). The required complete, source-ordered namespace model is still absent.

Evidence: `source-results.json` (104 preserved fixtures), `source-r23-comparison.json`, `source-r24-results.json` (12 new compiler-paired fixtures). The new signature negatives fail specifically at the hidden member; they do not depend on an earlier invalid duplicate declaration.

## 3. Dune contexts still disagree with Dune and the compiler

R24 repairs string ordering for `< 2 10`/`< 10 2`, empty conjunction, Boolean/string comparisons, and refusal of comparison operands that are lists. The original flag controls now preserve empty local flags, repeated `-open`, `+a-4`, standard placement, standard subtraction, the reported nested subtraction, and selection of `dev` rather than `development`. The earlier empty-first-profile and ancestor/local inheritance controls pass.

The new complete-context probes still expose these discrepancies:

| Input | Dune/OCaml oracle | R24 producer/checker |
| --- | --- | --- |
| Bare or quoted `true` / `false` | Valid Boolean conditions | Producer reports the valid state; checker treats the atom as invalid and rejects the complete context |
| `(<> "%{profile}" dev)` | Compilation disabled | Enabled; checker accepts zero blockers |
| `(<> "a\n" "a\010")` | Decoded strings are equal; compilation disabled | Enabled; checker accepts zero blockers |
| Corresponding `=` controls | Compilation enabled | Disabled; valid calls remain unresolved |
| `(= %{unknown} %{unknown})` | Located unknown-variable error | Enabled; checker accepts zero blockers |
| `(unknown true)` with `let v = 1` | Located syntax error | Context records invalid formula, but checker accepts zero blocking obligations |
| `(:standard \ "-nopervasives")` after inherited flag | Removes the flag | Retains the flag |
| `(:standard -w A \ -nopervasives)` after inherited flag | Removes the flag, retains ordered `-w A` | Appends the subtraction operand; retains `-nopervasives` twice |
| Flat `(flags -nopervasives -w -32)` | Preserves all three tokens | Producer retains only `-32`; checker rejects its context |
| `-open List -open Option` | `compare` selects `Stdlib.Option.compare` | Binds `prelude:compare`; checker accepts zero blockers |
| `-open Option -open List` | `compare` selects `Stdlib.List.compare` | Same incorrect binding, zero blockers |
| `-nopervasives -open Stdlib` | `ignore` is available again | Reports disabled prelude |

Bare `true`/`false` and their quoted forms are a new complete-context regression: the independent `_forms` parser drops top-level atoms. The same defect affects an unparenthesized single flag and the flat flag sequence. The preserved literal-disabled cases now fail the checker.

The decimal-escape equality failure is the exact escaped-string R23 blocker, still present. Both implementations use Python `ast.literal_eval` for Dune strings; Python's octal interpretation does not implement Dune decimal escapes. Quoted variables are not expanded, and unknown variables are treated as ordinary comparison strings. The new `formula_obligations` field is not incorporated into the certificate's top-level blocking count when the source has no applications.

Ordered-set subtraction is recognized only when a list has exactly three elements with the backslash in the middle. Valid longer left/right sequences are concatenated instead. Quoted flag atoms are not decoded before subtraction. Retaining `-open` token order is also insufficient: [scope_graph.py:327](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r24-luna/scope_graph.py:327) and the independent checker still bind bare prelude names without applying the ordered opens. The two `compare` programs compile under their actual flags and fail without them. Their typed trees identify the exact selected module members.

Support closure remains incomplete. Included and nested-included environment flags do not affect the actual compilation context. Both certificates bind `ignore` despite Dune's `-nopervasives`, retaining only a generic include obligation. Included compilation stanzas and copied compilation inputs remain unclosed. An existing source with a valid fallback rule still fails the checker. An absent generated output with a valid recipe still produces a generation traceback. Missing inputs and conflicting existing generated targets remain refused. These obligations and errors do not establish generated/copied/installed compilation closure.

Evidence: `dune-results.json` and `dune-oracle-results.json` (32 preserved cases), `dune-closure-results.json` (15), `dune-r23-oracle-results.json` (26), `dune-r23-closure-results.json` (13), `dune-r24-closure-results.json` (13), `dune-r24-open-results.json` (3), `dune-r24-atom-results.json` (4). Dune only ran `describe rules -j 1` in isolated tiny projects. Compiler oracles used `ocamlc -dtypedtree -i` with the actual ordered flags. The earlier invalid wildcard-before-profile fixtures remain recorded as Dune errors, not valid precedence evidence.

## Preserved boundaries and held R14 assertion

All **34 R18–R24 focused tests pass**: R18 7/7, R19 6/6, R20 5/5, R21 5/5, R22 4/4, R23 4/4, R24 3/3. The wider focused selection has **56 passes and the one held R14 assertion failure**. R24's new adapter test rejects a standalone unselected snippet and a multiline helper; neither exercises the still-accepted selected-path/same-line cases.

- All three raw walkers exclude executable extension payload applications, including the repaired class-field and class-type-field cases. The semantic extension obligations and non-executable attribute boundaries remain intact across the preserved source controls.
+- One-file Git reproduction completes through two fresh OCaml builds/analyses. All 16 negative variants preserve the prior receipt. All eight additional replay negatives and **all 67 direct strict-wire controls** retain refusal. Non-Git input has neither a traceback nor Git `fatal:` output.
+- Poisoning the reviewer copy's producer semantic source, executable and stamp, physical walker and analyzer leaves the baseline checker successful. No bytes, size, inode or mtime change during checking. It reconstructs through its own temporary semantic/raw walkers. Runtime separation remains intact; shared mistakes still invalidate agreement.
+- All **ten byte-range controls** preserve the preceding valid member call and identify the exact rejected member span, including UTF-8, astral characters and unusual line separators.
+
+Evidence: `raw-extension-results.json`, `reproduction-results.json`, `reproduction-extra-results.json`, `strict-wire-results.json`, `independence-results.json`, `byte-results.json`, `r14-results.json`, and `final-results.json`. Candidate production evidence was not regenerated or repaired.

`test_r14_red.py:37` declares `val f`, an instance variable. The compiler and executable oracle confirm that the method selects it and returns `2`; the outer value returns `1`. The implementation's `instance-variable` binding is correct. The proposed expectation edit remains **unapplied and unapproved**. It cannot make R24 acceptable.

The required versioned shared host-evidence certificate is still not consumed. `test_shared.py` runs the migration-ledger test, not the shared certificate interface. The saved reproduction receipt still says `complete: false`. Ten seal hashes are stale, and `checker_applications.ml` is absent from the seal list. These historical artifacts are not R24 acceptance evidence.

`make -n check test-reproducibility` still omits the focused R14 and R16–R24 gates. The reproduction recipe still does not forward `REPO` as `SOURCE_REPO`. The Make integration requested by R23 did not land.

## Smallest next package and authorization boundary

Freeze an R25 package with the following acceptance steps before another review:

1. Consume authenticated selected source/import declarations and actual AST binding/control edges in **all ten** OCaml adapter combinations. Prove runner-to-suite-to-test/helper execution, compiler input/result/assertion flow, and writer/file/installed compile/run relationships. Remove line/indentation ownership, public-module spelling trust and suite-label substitutes. Keep the authentic runner and all preserved/new negatives. Do not treat the unused new result-flow helper as an implemented check.
2. Complete source-ordered module-type handling through structure and signature opens, `open struct`, signature/structure includes, aliases, constrained exports and scope exit. Put module-type declarations in the normal namespace/declaration model. Preserve the repaired nested-open controls and add the exact zero-blocker signature counterexamples.
3. Decode the admitted Dune syntax and expansions exactly; reject unsupported variables with counted obligations. Evaluate general ordered-set sequences/subtraction and apply ordered compiler flags to selected declarations at the real producer/checker call sites. Finish the required authenticated shared support/generated/copied/installed contexts before claiming that dependency complete. Keep unresolved dependencies explicit.
4. Add durable focused Make targets, preserve the independent raw/checker paths and strict replay controls, and leave the held R14 assertion unchanged.

Obtain a fresh review of the repaired immutable commit **before requesting a heavy lease**. This report grants no integration, M2/Stage 0 closure, later-stage qualification, test-expectation approval, push or deployment authority.

## Commands, limits and preservation

The exact argv, limits, exit codes, source fixtures, compiler diagnostics, Dune rules and receipts are retained under `/tmp/karda-r24-astra-review-20260918`. `replay_queue.py` runs each preserved collector with `timeout 55`; completed cases are saved and aggregate timeouts resume only unfinished cases. It records every invocation in `replay-queue-results.json`. Each OCaml/compiler/Dune subprocess also has its own bound. All Python calls set `PYTHONDONTWRITEBYTECODE=1`.

Additional commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r24-astra-review-20260918/r8_r23_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r24-astra-review-20260918/r8_r24_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r24-astra-review-20260918/source_r24_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r24-astra-review-20260918/dune_r24_closure_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r24-astra-review-20260918/dune_r24_open_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r24-astra-review-20260918/dune_r24_atom_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r24-astra-review-20260918/r8_execution_oracle.py
git diff --check 36309ef..57ef606
make -n check test-reproducibility
```

No Dune build, physical census, production regeneration/reproduction, production full checker, full mutation/corpus/integration gate, frontend build, Lean or Blaster job ran. No heavy lease was requested or used. No candidate assertion was edited.

Every collector completed with exit 0 while recording the expected refusals and defects above. Aggregate 55-second timeouts were resumed from completed cases; no individual timeout remains unresolved. The queue itself ran under `timeout 1200`. Tiny OUnit executable oracles used `-runner sequential`. `final-results.json` records the checked totals and preservation assertions.
+
+All **273 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status remain unchanged. The held R14 test is byte-identical. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither edited nor staged. Both pre-existing untracked Cardano corpus goal/plan files retain their bytes and metadata. Preservation records are `before.json` and `preservation-results.json`.
+
+Only this report is committed on the controller branch with `git commit --only`. Nothing was pushed.
