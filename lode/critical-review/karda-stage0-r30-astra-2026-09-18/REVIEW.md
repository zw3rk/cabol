# Karda Stage 0 R30 — independent immutable review

**REJECT. Do not integrate R30 or grant a heavy regeneration/reproduction lease.** The seven-function gate passes, but it does not test the required adapter outcomes at their original seams. Five retained discarded-result cases and two external compiler impostors still pass those seams. R30 also rejects the authentic installed client, accepts another disconnected writer, crashes on valid type constraints, and misapplies nested signature constraints. The repaired Dune spans do not close the remaining context and argv defects.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r30-luna`, branch `family/karda-stage0-r30-luna`.

```text
Base:                e248813934b9a7012e56589428c25d39ef1d8289
Red contract:        4477a854f7f523cf2e565065724b45dbba350593
Value/writer repair: d6b62ea95affc90eb0f9625d32a3e19a1b96adf3
Candidate:           a9e64aaec6a3171a07d260f82526c291637d54e4
Controller entry:    676a4f8d63d18e61e3d3f399e0aff020febe8cdd
Source authority:    e6827f7ef3aca40b685f08f7de10c36af280540e
```

Authority: supplied global/project instructions; the locked five-language migration goal; Phase 8 HTML, including locked FC01 and LD-K1–K3; Stage 0 work orders; shared OCaml host-evidence foundation design; and the complete [R29 rejection](../karda-stage0-r29-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Review used exact Git archives and reviewer-owned tiny workspaces under `/tmp/karda-r30-astra-review-20260918`, with the existing Nix-provided OCaml **5.3.0** and Dune **3.18.2**. Evidence filenames below are relative to that directory. Candidate files were read only.

## 1. History and evidence authenticity pass; the test contract is incomplete

Ancestry, clean candidate status and `git diff --check` pass. The three commits change only seven allowed files: `Makefile`, `characterize_r8.py`, `scope_graph.py`, `check_scope.py`, `semantic.ml`, `independent_scope.ml`, and new `test_r30_red.py`. The red commit changes only Makefile and the new test. No earlier assertion, source fixture or retained artifact changes.

`test_r30_red.py` is identical at red and HEAD, SHA-256 `64a927ca9315d7dd128044e62e9c87f50e7109f2d6dc6928aac91187a07adb85`. The detached red archive reproduces `PASS R30 baseline receipt controls=7 cases=39 red=5`. HEAD reproduces `PASS R30 red contract controls=7`.

The embedded gzip/base64 data is authentic: **all ten decoded objects equal the original retained R29 JSON objects**. This includes all 20 R26 and 19 R27 source records, twelve complete executable sources, three external cases, two disconnected writers, three R29 namespace sources and two R29 Dune sources. Compression itself is not a finding. The omissions and misuse occur in the tests:

- **Wrong adapter inputs.** None of the 39 retained records has a `forms` field. `_retained_cases` therefore uses its fallback for every record. Six GEN3 cases get their actual input tuple. Thirty other GEN/FC05–06 cases also get GEN3 inputs, although their real adapters require different forms. The three installed cases omit `installed FC01` and `installed FC05`. `_collect_retained` calls `_requires` directly; recording an adapter label does not invoke that adapter. At the red commit only **one** of these 39 altered-seam evaluations accepts; the exact real-seam replay has six discarded-result acceptances at R29 and still five at R30.
- **Executable controls have no adapter assertions.** All twelve exact sources compile, link against real OUnit, and execute. The two real positives fail their assertions against the false mock compiler, as intended; the ten attacks exit 0. The new test checks only compilation and those historical runtime exits. It never calls an adapter or requires an attack to refuse or a positive to accept. Its misleading `test_real_seven_controls_compile_link_and_execute` name does not alter this gap.
- **External controls exercise a byte shortcut.** Their source is passed against a different frozen host file. The new pre-parser hash gate returns the requested `dependency` wording. The located-client test also changes the actual forms and omits its required declarations. When each source is the selected source of its real adapter, two still accept.
- **No complete namespace certificates.** `test_namespace_certificates_agree_on_selected_ids` calls only `scope_graph.inspect_source`. It never calls the independent checker or OCaml oracle. For destructive type substitution it requires only a nonempty declaration table, so the retained false certificate passes the test. The nested positive checks an internally composed export-proof string, not the compiler-selected identity. Its complete independent checker still fails.
- **Incomplete Dune assertions.** The embedded Dune source loop contains only the two R29 additions. It compares both implementations and uses R29's blocker counts as a lower bound. The older missing global blockers and valid quoted argv cases are absent. Original-token spans are asserted only for the repeated multiline imports.
- The exact earlier real/fake assertion pair and several R26–R28 namespace/Dune cases are not included as required paired adapter/certificate oracles. Baseline receipts do retain individual source hashes and outcomes, an improvement over R29, but read `execution_run` where the original retained records use `execution`, leaving `review_run` null. The complete original runtime evidence remains in the embedded data.

These are **test defects**, separate from the implementation defects below. Preserve this immutable red file. Do not modify existing assertions to make the implementation pass.

Evidence: `history-results.json`, `evidence-authenticity.json`, `embedded-evidence.json`, `r30-baseline-receipt.json`, `real-adapter-results.json`.

## 2. Source equality and spelling filters do not prove selected identities

`characterize_r8.py:866–875` now compares the entire supplied text with `ROOT/source/path`. If bytes differ and any required form contains a dot, it returns `dependency blocker: selected imported product identity unavailable` before parsing. This is a broad byte-equality shortcut, not evidence about an import. It makes the three test snippets appear blocked while leaving the same selected replacement sources accepted at their actual adapters. It also makes an unrelated byte change sufficient for a dependency diagnostic.

The exact 46-case source-authority replay supplies the frozen `source/src/karda/surface.ml`, selects each retained source at its real path, and invokes `ADAPTERS[adapter]` with the real manifest assertion:

| Retained cases | R30 result |
| --- | --- |
| 20 exact R26 execution/writer negatives | All refuse |
| Six R27 `1=2` false branches | All refuse |
| Six R27 local no-op runners | All refuse |
| Six R27 discarded compiler results | GEN3 refuses; **the other five accept** |
| Original disconnected installed writer | Refuses |
| Direct and value-alias positives | Both accept |
| Real `OUnit2.assert_equal` versus imported fake assertion | Both refuse, including the real positive |
| Three separately compiled public-spelling cases | **Both located-client adapter cases accept**; migration refuses for missing compiler form, not an authenticated external dependency |

The retained twelve-executable matrix was also independently rerun through the real GEN3 adapter, compiled and executed:

| Complete executable | Adapter | Runtime exit with false compiler |
| --- | --- | --- |
| Direct native positive | Accept | 1, expected assertion failure |
| Value-alias native positive | Accept | 1, expected assertion failure |
| Imported no-op runner | Refuse because of **real `OUnit2.assert_bool`** | 0 |
| Imported suite constructor discarding its test | **Accept** | 0 |
| Qualified imported fake assertion | Refuse | 0 |
| Bound discarded compiler result | Refuse | 0 |
| Direct contained discarded compiler result | Refuse | 0 |
| Computed false branch | Refuse | 0 |
| Local false comparison operator | **Accept** | 0 |
| Imported false comparison operator | **Accept** | 0 |
| Discard helper named `discard` | Refuse | 0 |
| Local `Surface` after `open Cabol_karda` | **Accept** | 0 |

Additional complete programs isolate the remaining mistakes. Every row compiles and links:

| Complete new control | Adapter | Runtime exit |
| --- | --- | --- |
| Genuine qualified `OUnit2.assert_bool` | **Refuse** | 1 |
| Unqualified runner from separately compiled `Fake_runner` | **Accept** | 0 |
| Unqualified assertion from separately compiled `Fake_assertion` | **Accept** | 0 |
| Rename discard helper to `consume` | **Accept** | 0 |
| Bind `(let _ = Surface.compile_auto "x" in true)`, then assert it | **Accept** | 0 |
| Put that discarded expression directly inside `assert_bool` | **Accept** | 0 |
| Ignore one compiler call, then assert a separate compiler result | **Refuse** | 1 |
| Assert `Surface.compile_auto (gen3 true)` directly | **Refuse** | 1 |

The causes are visible and reproduced:

- `_authenticated_application` still ignores the selected module/member IDs. Regex aliases and public names plus a source declaration-name set stand in for package/signature/view identity (`characterize_r8.py:263–309`). The local `Surface` control selects a different implementation yet authenticates as the product compiler.
- The new qualified-name rejection treats native `OUnit2.assert_bool` as untrusted while an unknown unqualified imported declaration passes (`:921–933`). Missing binding IDs do not establish OUnit identity.
- The new discard filter operates on the callee names `ignore` and `discard`, then removes compiler IDs by their **callee spelling**, not the consumed value edge (`:627–645`). It misses `consume` and `let _`, and rejects an independent real result if another call with the same spelling is ignored.
- The direct assertion fallback accepts a descendant compiler callee when it is the only callee in an argument, even if its value is discarded; conversely it rejects valid nested argument computation (`:676–680`). `expression_value_flows` returns one Boolean and still exports all produced applications rather than the applications producing the returned value (`independent_scope.ml:474–496,1101–1107`).
- Arithmetic/comparison folding still assumes native behavior for unresolved imported operators, and unknown local conditions leave both branches available (`independent_scope.ml:898–930`). Both false-operator programs establish the failure at runtime.

These are direct source-relationship checks, not a claim to bypass the authentic runner's immutable host hash. That hash and the constant shared-blocked status do not repair accepting adapter paths. Missing accepted import/context evidence must block the affected claim because the identity is missing, not because source bytes differ.

Evidence: `real-adapter-results.json`, `adapter-adjacent-results.json`, `adapter-r29-adjacent-results.json`, `new-adapter-results.json`, `composed-adapter-results.json`. Sources, compile/link argv, runtime argv, exits and output are retained.

## 3. Writer repair regresses the real client and accepts a disconnected replacement

The authentic R8 command now exits **1**:

```text
FAIL installed-client-vs-documentation: write_text parameters are not authenticated
```

The real source defines `let write_text path text = ...` and calls `write_text client_source source`. R30 requires three named parameters in a regex and a third identifier-bearing argument (`characterize_r8.py:727–733,966–979`). This is a regression from R29's authentic 9/9 result. The collector exits 0 after recording the failure; that is not a passing runner.

A new complete installed-client counterexample satisfies those new filters:

```ocaml
let write_text destination source bytes =
  let destination = "unrelated-empty-output" in
  let bytes = "" in
  let oc = open_out_bin destination in
  let bytes = "" in
  output_string oc bytes; flush oc; close_out oc
let run_capture _ = ignore (Sys.command ":")
(* The full specimen retains the exact nested client payload and real suite. *)
let test _ =
  let compile_cmd = Printf.sprintf "%s ocamlc" "unused-command" in
  let bytes = "" in
  write_text client_source source bytes;
  run_capture compile_cmd;
  run_capture out_exe
```

The adapter **accepts**, `_reachable_client_has_io` reports true, OCaml compiles it, and real OUnit exits **0**. The program writes **zero bytes** to the unrelated file, creates **no requested client** and **no executable**, and invokes no compiler. Lexical parameter names survive local shadowing; the regex has no argument-to-parameter or return-flow proof. Rejecting the literal strings `"not a compiler command"` and `"true"` is another specimen-specific filter, not ordered compiler argv or result evidence.

Evidence: `r8-runner-results.json`, `new-writer-results.json`, and the complete source under `new-writer/source/test/karda/test_installed_source_truth_client.ml`.

## 4. New constraint crashes and incorrect selected views

Both new nested-constraint handlers are non-exhaustive: `semantic.ml:505` and `independent_scope.ml:676` handle only `Pwith_modtype` and `Pwith_modtypesubst`. Valid ordinary and destructive type constraints now raise `Pattern matching failed` in **both raw walkers**, exit 2. Their Python producer exits 1 with a traceback. Both walkers handled the same sources without crashing at the red/base implementation, and OCaml accepts both sources.

A minimal valid example is:

```ocaml
module type S = sig type t val f : int -> int end
module X : S with type t = int = struct
  type t = int
  let f x = x
end
let v = X.f 1
```

The destructive companion uses `sig type t val t : int -> int end`, `with type t := int`, and a valid same-name value `X.t`. This independently establishes the regression; it does not rely on the pre-existing malformed R28 assertion that constrains a nonexistent type.

The nested repair also installs the replacement exports on **every empty child module** of the parent, without proving which module type each child uses (`semantic.ml:537–542`, `independent_scope.ml:706–711`). With `M.T` constrained, a sibling declared `Empty : sig end` and a sibling using a distinct abstract `U` both gain a producer-bound `f`. OCaml rejects those hidden members. The independent checker rejects all three new complete nested certificates, including the valid `X.M.N.f` control, with `module member identity`. Thus this is a producer export leak and a producer/checker mismatch, not a complete false-certificate acceptance for those new controls.

The retained cases still show:

| Complete source case | R30 result |
| --- | --- |
| `sig type t := int end`; later use `X.t` | **Both certificate paths accept with zero blockers**; OCaml rejects `X.t`; implementation type remains exported |
| Retained nested `M.T` positive/hidden pair | Producer now selects positive/refuses hidden; both full checkers fail `module member identity` |
| Module `C` and constructor `C`; valid `M.C.f` | Unresolved; checker fails `module child identity` |
| Open record-label declaration while retaining outer value `f` | Correct selected value; checker fails `module child identity` |
| Hidden same-name value behind label signature | Refusal, but checker still fails module-child validation |
| Destructive module alias used by later `module type of` | Valid call unresolved; checker fails `module environment` |
| Named `with module type T = ...` pair | Checker fails `declaration identity` |
| Inline destructive `with module type T := ...` | Producer binds valid member; checker fails `module environment` |
| Empty local open | Spurious blocker remains |

`Psig_typesubst` still shares the ordinary exported-type branch in both walkers (`semantic.ml:685`, `independent_scope.ml:829`). The complete destructive-type false certificate remains a distinct acceptance defect. All ten retained R25 signature/open controls retain passing complete checker results, and recursive signature export and instance-variable selection remain repaired. Preserve physical declarations while fixing namespace-specific exports and selected views.

Evidence: `source-r25-results.json` through `source-r29-results.json`, `source-r30-adjacent-results.json`, `constraint-crash-results.json`, `source-results.json`. Complete graph/checker runs and compiler Typedtrees or exact compiler rejections are retained.

## 5. Dune span repairs work for the frozen additions, but parsing remains incomplete

R30 repairs the single-line checker endpoint regression, the retained comment-before-formula case (`70:80`), and repeated multiline missing opens (`56:75`, `135:154`). Both full certificate paths agree on those repairs. Prior UTF-8 and repeated single-line formula repairs remain.

The unresolved cases are still material:

- Valid `flags ("-open" "List")` is treated as disabled/unresolved, while the same quoted pair after `:standard` works. Dune supplies two valid argv atoms.
- An inherited `env` missing open with no application still produces **zero global blockers**. An invalid single atom `"-open DoesNotExist"` with no application also has zero global blockers. Both full checkers pass despite failed compilation contexts.
- The new comment filter searches for any semicolon earlier on the line, including one **inside a quoted atom**. The valid Dune source `(flags (:standard -pp "cat; cat" -open\n DoesNotExist))` yields a missing-open obligation at **0:0**, accepted by the checker. Real `dune describe rules -j 1` accepts the stanza and emits the open arguments. The source has an actual missing-open occurrence; the parser did not preserve its span.
- Both implementations still recover occurrences with `text.find` and regex fallback, not locations attached to parsed atoms. Support/generated obligations and inherited contexts remain incomplete. Ambient interface regexes still do not authenticate selected signatures, ordered include paths or tool/package identities.

The two retained exploratory `compare` snippets have independent source type errors. They are not counted as resolver defects. No Dune build ran; the Dune oracle only described tiny rules.

`shared_host_evidence_status()` and the named shared boundary target still correctly report `acceptance: false`, `m2: blocked`, and missing accepted certificate/profile. No shared acceptance or ledger access is introduced.

Evidence: `dune-r26-open-results.json`, `dune-r27-results.json`, `dune-r28-results.json`, `dune-r29-results.json`, `dune-r30-adjacent-results.json`.

## 6. Focused verification, held tests and preservation

The independent R18–R29 selection passes **66/70 assertions**; the wider selected R14–R29 set passes **88/93**. All eleven old R29 functions still pass. The five failures are:

1. New R28 producer exception on its constraint-view case. That old case itself constrains a nonexistent type; do not silently rewrite its assertion. The separately compiled valid ordinary/destructive controls above establish the actual product regression.
2. New R21 positive adapter refusal for nested compiler arguments. Its tiny source lacks an OUnit import; the complete `native_composed_argument` control independently compiles, runs the native assertion and reproduces the false refusal.
3. Held R18 physical-declaration absence assertion, still incompatible with retaining the physical table.
4. Held R18 generated-context acceptance assertion, still blocked by missing accepted context.
5. Held R14 instance-variable expectation. Correct R16 behavior and the field selection remain intact.

No held assertion was edited or waived. The seven new R30 test functions pass despite the defects above. The authentic R8 failure is an additional regression, not hidden in the held set.

Preserved controls pass:

- **67/67** strict-wire invalid type/offset, duplicate-key and UTF-8 controls refuse.
- Tiny one-file Git reproduction performs two fresh analyses successfully. **16/16** negative variants and **8/8** additional replay controls refuse and preserve the supplied receipt. Non-Git input gives a controlled diagnostic. The successful fixture legitimately replaces its receipt.
- Three raw walkers exclude extension-payload applications in all five retained expression/structure/type/class-field/class-type-field cases.
- Poisoning the reviewer copy's producer source, executable, stamp, physical walker and analyzer leaves independent checking successful, with no verification byte or metadata changes.
- Ten byte-boundary controls retain the valid call and exact rejected-member span, including UTF-8, astral characters and unusual separators.
- `make help`, `make -n check test-reproducibility test-r14`, and `timeout 10 make test-shared-boundary` exit 0. R30 is added alongside R18–R29; R14 remains separate and `SOURCE_REPO=$(REPO)` remains intact.

The physical manifests and `out/` evidence remain identical to the base: **206 rows, 158 OCaml hosts, 38,208 applications**, with all 206 frozen source hashes matching. This is retention evidence, not fresh production qualification. The production receipt is still `complete: false`, ten seal entries remain stale, and `checker_applications.ml` remains outside the seal.

The entire `source/` tree is unchanged, including `typed_refusal_boundary.ml` (SHA-256 `3d6c91d449d0d580a6388a297d0dcd220c4628bdc99290a4344f9eafeef09942`). Locked FC01 still requires its actual typed imports, spending combinator, explicit export, public canonical route and Boolean-to-UPLC-Unit boundary. No source or test in this package establishes new public locked-FC01 support; Stage 0 remains blocked. No native frontend build or later-stage qualification was attempted.

Evidence: `focused-results.json`, `strict-wire-results.json`, `reproduction-results.json`, `reproduction-extra-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `history-results.json`, `preservation-results.json`.

## 7. Exact bounded R31 correction scope

Preserve R30 as an immutable rejected specimen. Use a new task-qualified worktree and frozen work order. Keep the write ACL to Makefile, the R8 adapter, both semantic walkers, Python producer/checker and new `test_r31_red.py`; no change to the public typed-refusal boundary is justified by these findings. Existing tests, retained evidence, the migration ledger and all shared acceptance/status claims remain protected. No heavy lease is granted.

1. **Freeze real tests first.** Invoke each real adapter at its exact manifest/path input for all 39 retained cases. Freeze the three external dependency cases, exact native/fake assertion pair, direct/alias positives, all twelve executable adapter verdicts and the new complete controls above. Assert compilation/runtime semantics and adapter acceptance/refusal separately. Freeze both complete namespace certificates and OCaml-selected identities; include ordinary/destructive type constraints and unrelated nested siblings. Include all retained Dune cases and the quoted-semicolon span. Record each source, actual input, expected verdict, baseline outcome and refusal reason. Do not infer missing `forms` or use old buggy outputs as the sole oracle.
2. **Replace the shortcuts.** Remove byte-equality dependency classification, blanket qualified-name rejection, callee-spelling discard filters and writer regex/literal blacklists. Prove selected compiler/OUnit/I/O identities, invocation, selected condition/operator, argument/parameter and return-value dependencies, writer destination/bytes, ordered compiler argv, produced executable and checked execution. Restore authentic R8 behavior. If accepted external authority is unavailable, block the affected claim with its exact missing identity/context while preserving source coverage.
3. **Correct views in both paths.** Handle every constraint constructor without crashing. Apply a constraint only to its resolved module-type declaration and dependent selected views. Preserve unrelated empty/abstract siblings and source-order capture. Remove destructive types only from the exported type namespace, retain same-name values and physical declarations, and close the retained child/member/environment identity mismatches.
4. **Carry Dune tokens and contexts.** Preserve quote boundaries, comments, ordered argv, stanza identity and original byte spans in parsed atoms. Emit inherited/invalid-context blockers independently of application count. Keep unavailable imported signature/profile/context authority explicit.
5. **Verify before another review.** Run the new complete red/green controls, authentic R8, focused R18–R31, 67 strict-wire checks, tiny reproduction/receipt checks, checker independence, raw-extension and byte controls. Report held assertions separately without changing them. Freeze exact commits and obtain fresh Astra review before integration or heavy work.

This report grants no integration, Stage 0/M2 closure, later-stage qualification, existing-assertion changes, push or deployment authority.

## Commands, bounds and immutable state

Main commands, run from reviewer archives/workspaces:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -u test_r30_red.py
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -u test_r30_red.py --baseline --receipt /tmp/karda-r30-astra-review-20260918/r30-baseline-receipt.json
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -u /tmp/karda-r30-astra-review-20260918/review_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -u /tmp/karda-r30-astra-review-20260918/adjacent_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -u /tmp/karda-r30-astra-review-20260918/focused_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r30-astra-review-20260918/constraint_crash_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 15 python3 -u /tmp/karda-r30-astra-review-20260918/composed_adapter.py
PYTHONDONTWRITEBYTECODE=1 timeout 10 make test-shared-boundary
```

Both submitted-gate commands exit 0 with the results above. Collector/queue exit 0 means collection completed, not acceptance. `queue-results.json` and `adjacent-queue-results.json` retain exact bounded per-script argv and exits; per-case JSON retains compiler/checker/runtime argv, output and limits. Tiny OCaml/Dune oracles use 10–15 second limits. The first focused collector hit its 150-second outer limit after saving 57 completed cases; a bounded resume completed all 93. No individual oracle timeout remains unresolved. The crash collector initially had a reviewer import-path setup error; after correcting only that collector, both base and HEAD results were collected successfully.

No heavyweight Dune, full mutation/corpus, production, integration, Lean or Blaster job ran. The smallest next useful checks are the failing real adapter controls and valid type-constraint pair after R31 corrections.

All **279 candidate files** retain bytes, sizes, inodes and mtimes; no file was added. HEAD remains the exact candidate and status remains clean. Held R14 retains SHA-256 `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e`; held R18 retains `dc86ee8d001068bc586916baf417d7c00712a7e6158fdc97f5b4ba3b1065564b`.

The protected migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408`, and mtime_ns `1789392383807807861`. Pre-existing untracked Cardano corpus goal/plan files were not touched. Only this report is committed in the controller repository with `git commit --only`. Nothing is pushed.
