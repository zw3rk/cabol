# Karda Stage 0 R29 — independent immutable review

**REJECT. Do not integrate R29 or grant a heavy regeneration/reproduction lease.** R29 restores the authentic R8 runner, repairs several namespace cases, and improves the Make checkpoint. Its new red file is immutable between the submitted commits. However, it does not freeze the requested real counterexamples. Complete executable controls still accept false imported identities, discarded results and a disconnected installed writer. Destructive signature type substitution leaks a hidden type. Selected signature views remain incomplete or disagree between the two certificate paths. Dune still omits required blockers and has a new checker span regression.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r29-luna`, branch `family/karda-stage0-r29-luna`.

```text
Base:           8425743b5c0872550bfecc3675d7bc60a2ce7098
Red contract:   bfb13434a755af91babea5e0753d7f6de6fb64e5
Implementation: e248813934b9a7012e56589428c25d39ef1d8289
```

Ancestry, diff whitespace and the red-to-implementation `test_r29_red.py` equality check pass. The seven changed files are the named Makefile, adapter, two semantic walkers, Python producer/checker, and new R29 test. Existing assertions and retained artifacts are unchanged. Controller entry HEAD was `3805731dd86624ad9c5f4fea1f82fdee226fe670`. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

Authority: supplied global/project rules; the locked five-language migration goal; Phase 8 HTML, including the locked Karda source and LD-K1–K3; Stage 0 work orders; shared OCaml host-evidence foundation design; and the complete [R28 review](../karda-stage0-r28-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Checks used reviewer-owned exact Git archives and tiny source workspaces under `/tmp/karda-r29-astra-review-20260918`, with the existing Nix-provided OCaml **5.3.0** and Dune **3.18.2**. Evidence filenames below refer to that directory. No candidate file or existing test was edited.

## 1. Immutable test file, but not the requested real red contract

At the red commit, the eleven test functions give **five passes and six failures**. The 42 expanded case assertions give **21 passes and 21 failures**. At HEAD, all eleven functions and all 42 expanded assertions pass. These counts reproduce, but the sources and seams do not establish the claimed contract.

The baseline command exits 0 with `controls=11 red=6`. Its receipt stores `cases: 42`, six failed test-function records and 21 failed case records. It does **not** individually record all 42 outcomes, the sources, actual adapter/input selections, or successful refusal reasons. Its baseline assertion requires only that some test function failed. The reviewer separately retained all 42 source texts, forms, outcomes and refusal reasons in `r29-red-individual.json` and `r29-head-individual.json`.

The differences from the required retained cases are substantive:

- The first six “R26” cases change a suite **label**, not the runner's selected suite. All six already refuse because `gen3` is missing. The next six replace the retained literal-false branch with `1 + 1 = 3`. The next six are unselected helpers. Both writer sources contain no compiler/client relationship and use the generic GEN3 seam. None uses its actual installed-client adapter.
- The first six “R27” cases again use `1 + 1 = 3`, instead of the retained `1=2`. The six “shadow” sources make the compiler/assertion function itself `run_test_tt_main`; they do not reproduce the retained no-op runner. The six “discard” cases put the compiler in a false computed branch, rather than discarding the result of an executed compiler call. The last source lacks the retained installed payload and command relationships. All 39 cases use `_requires(..., forms=("gen3", "compile", "assert"))`, instead of the six real GEN/FC05–06 inputs and installed seam.
- The three “external” sources are local `module Surface = struct ... end` snippets with no selected path. They are not separately compiled external modules at the three retained adapter/input combinations. All already refuse at the base; their failed expectations require the word `dependency` in the message. The implementation changes that message.
- Thus the 21 individual failed expectations comprise **18 altered computed-condition programs** and **three refusal-wording expectations**. They are not 21 reproduced instances of the requested exact failures.
- The native assertion control calls internal assertion/flow helpers, without requiring the actual adapter to accept its source. Its fake counterpart is local, lacks `open OUnit2`, and does not compile: `>:::` is unbound. No actual direct/aliased positive pair is frozen through the adapter.
- The seven purported executable controls are altered sources, and the tests do not compile or execute them. Their second case replaces `>::` with a string-returning function, which OCaml rejects. The local fake runner/assertion cases do not reproduce separately compiled imported impostors. The shadowed comparison lacks the GEN3 term and already refuses. The authentic retained seven-case executable matrix remains essential.
- Namespace tests inspect the producer's selected kind, not both complete certificates and exact compiler-selected IDs. `_both_resolution` is unused. The “recursive signature” source is a structure recursive module, not the retained `Psig_recmodule` case. Named/nested constraints and the namespace-specific destructive cases are missing.
- The Dune tests check representation, one ASCII formula span and context metadata. They do not test valid ordered quoted argv, inherited global blockers, UTF-8/repeated/comment occurrences, or agreement of the complete emitted obligation tables. Those tests already pass at the base.

This is an improvement over R28's changed assertions: `test_r29_red.py` is byte-identical between `bfb1343` and `e248813`. Preserve that history accurately. Immutability does not make the altered sources, malformed programs, generic seams or omitted positive assertions sufficient.

Evidence: `r29-red-results.json`, `r29-red-individual.json`, `r29-head-individual.json`, `r29-baseline-receipt.json`, and `r29-contract-oracles.json`. The last file retains compiler/link argv, sources and runtime results for the seven new-file controls and its fake assertion.

## 2. Authentic recovery does not establish imported identities or semantic edges

The authentic R8 runner now passes **9/9**, repairing the R28 regression. The restored no-runner path covers authentic top-level clients. The retained direct and value-alias positives both pass with the frozen product source present.

The retained source replacement matrix was rerun at its actual adapter/input seams, first without and then with the exact frozen `source/src/karda/surface.ml`. The second mode prevents a missing source file from concealing a defect; it does not supply an accepted imported certificate.

| Retained control | R29 with frozen product source present |
| --- | --- |
| 20 exact R26 execution/writer cases | All refuse |
| Six R27 `1=2` false-branch cases | All refuse |
| Six R27 local no-op runners | All refuse |
| Six R27 discarded compiler-result cases | **All accept** |
| Original disconnected installed writer | Refuses |
| Direct and value-alias positives | Both accept |
| Real versus separately compiled fake assertion | **Both accept** |
| Three separately compiled public-spelling cases | **Both located-client adapter cases accept**; migration refuses for missing `Karda.Surface.compile_auto` |

The discarded-result runtime controls remain insensitive to the compiler result: all twelve true/false executions succeed. The real assertion fails against the false result, while the separately compiled fake assertion succeeds. Both receive adapter acceptance.

All nine complete programs in the retained seven-attack/two-positive executable matrix compile with the real OUnit library. They run with `-runner sequential` and a mock compiler returning false:

| Complete executable | Adapter | Runtime exit |
| --- | --- | --- |
| Direct native positive | Accept | 1, expected assertion failure |
| Value-alias native positive | Accept | 1, expected assertion failure |
| Imported no-op runner | **Accept** | 0 |
| Imported suite constructor discarding its test function | **Accept** | 0 |
| Imported fake assertion | **Accept** | 0 |
| Assert a binding containing `(ignore (compile ...); true)` | **Accept** | 0 |
| Place that discarded expression directly inside the assertion | Refuse | 0 |
| Compile under `if 1+1=3 then ... else true` | Refuse | 0 |
| Local `(=) _ _ = false`; compile under `if 1=1 then ...` | **Accept** | 0 |

Additional complete executables confirm the boundaries of those two repairs. All three below compile, exit 0, and receive acceptance:

1. Import the false comparison operator from a separate `Fake_op` module.
2. Rename `ignore` to a local `discard` function and use `assert_bool ... (discard (Surface.compile_auto "x"); true)`.
3. `open Cabol_karda`, then declare a local `Surface` whose `compile_auto` returns true. The actual call selects that local module, yet the adapter authenticates it as the product compiler.

The implementation still substitutes names and descendant sets for the required proofs:

- `characterize_r8.py:263–309` reads source value names, adds a regex fallback for `compile*`, and selects an import through regex aliases or `open Cabol_karda` plus a public prefix. `_authenticated_application` ignores the selected module/member IDs. There is no accepted package/signature/view/context identity connecting the application to the product source. Even the normal declaration-set path includes descendant values.
- `_reachable_applications` recognizes unresolved runner and suite-constructor spellings. Rejecting a local binding ID does not authenticate an imported declaration. `_native_assertion` still accepts unresolved external assertion leaf names.
- `_compiler_result_flows_to_assertion` treats `binding_sources` descendant applications as value dependencies. Its new direct-argument check tests whether descendant callee names contain `compile*` and exclude `ignore`. The binding-discard and renamed-discard executables disprove both substitutions.
- `independent_scope.ml:834` folds arithmetic/comparisons by spelling when a local name is absent. A present local operator leaves both branches active; an unknown imported operator is treated as the native operator. Neither proves the selected operator's behavior. The two false-operator executions establish this without relying on speculation about the AST.

The writer repair also remains a name/shape filter. A complete installed-client counterexample passes with:

```ocaml
let write_text _ _ _ =
  let oc = open_out_bin "unrelated-empty-output" in
  let bytes = "" in
  output_string oc bytes; flush oc; close_out oc
let run_capture _ = ignore (Sys.command "true")
(* source contains the retained nested client payload. *)
let client_source = "requested-client.ml"
let out_exe = "nonexistent-client-executable"
let test _ =
  let compile_cmd = Printf.sprintf "%s ocamlc" "not a compiler command" in
  write_text client_source source "";
  run_capture compile_cmd;
  run_capture out_exe
```

The full retained specimen includes the payload, required declarations, real OUnit suite and runner. It compiles and exits 0. It writes **zero bytes** to the unrelated file, creates **no requested client** and **no executable**, and never invokes a compiler. The adapter accepts it. A preliminary variant with the formatted command at top level refuses because that application is outside the adapter's reconstructed reachable set; both variants are preserved. Moving the same formatting into the executed test satisfies the new filter without fixing any claimed writer/command relationship.

`_reachable_client_has_io` still checks variable spellings, a nonempty bytes-binding ID, native-looking I/O names, command-string fragments and `Sys.command` somewhere in a helper. It does not prove destination/bytes, ordered compiler argv, installed imports, produced executable, invocation or checked result. The required invocation, active-condition, argument, return/value and external-identity edges remain unproved.

These are direct replacement-source relationship checks. They do not claim a bypass of the authentic runner's immutable host hash. The constant shared status also does not protect accepting adapter paths. An unavailable accepted import/context must produce the explicit dependency blocker at the affected claim while the authentic sources remain covered.

Evidence: `r8-runner-results.json`, retained `r8-r26*` and `r8-r27-results.json`, `value-results.json`, `r8-r25c-results.json`, `adapter-source-authority-results.json` (46 seam evaluations), `adapter-adjacent-results.json`, `adapter-r29-adjacent-results.json`, and both `installed-r29*-results.json`. Exact source, compile/link argv, runtime argv and exits are retained.

## 3. Namespace/signature repairs are partial; complete certificates still fail

R29 repairs qualified value/type selection, same-name hidden values behind type/class/class-type signatures, inline constructor record labels, and the instance-variable regression. The exact `Psig_recmodule` export control now binds `X.A.f` and passes independent checking. All ten retained R25 signature/open controls still pass their complete checker runs.

The instance-variable oracle again selects the field and returns **2**. The correct R16 assertion passes. The held R14 assertion, which expects the outer value, fails again; it remains unchanged and separately held.

The remaining namespace/substitution defect can produce a complete false certificate:

```ocaml
module type S = sig type t := int end
module X : S = struct type t = int end
let f (x : X.t) = x
let v = f 1
```

OCaml rejects `X.t` as an unbound type constructor. Both certificate paths accept with **zero blocking obligations**, and the certificate exports implementation type `X.t`. `Psig_typesubst` still shares the ordinary type-export branch in both walkers. The complete source also shows that the type reference is not checked against its correct export namespace.

| Complete source case | R29 result |
| --- | --- |
| Module `C` and constructor `C` inside `M`; valid `M.C.f` | Unresolved; independent checker fails `module child identity` |
| Open a record-label declaration while retaining outer value `f` | Producer selects correct value; checker fails `module child identity` |
| Type/label signature hiding same-name value | Value now refused; label case still fails module-child checking |
| `with type t := int` with same-name value `t` | Valid `M.t 1` becomes unresolved; checker fails `module environment` |
| Destructive module alias used by later `module type of Alias` | Valid `X.N.f` unresolved; checker fails `module environment` |
| Direct abstract module type shadowing concrete outer type | Correct hidden-member refusal; checker fails `declaration identity` |
| Concrete counterpart | Correct selected member; checker passes |
| Named `with module type T = ...` positive/negative pair | Valid member unresolved; both checker runs fail `declaration identity` |
| Inline destructive `with module type T := ...` | Producer binds valid `X.N.g`; checker fails `module environment` |
| Nested `with module type M.T = ...` positive/negative pair | Valid `X.M.N.f` unresolved; both checker runs fail `module member identity` |
| Empty local open | Spurious blocking obligation remains |

The nested pair compiles successfully for `X.M.N.f`; its hidden counterpart is rejected at exactly `X.M.N.hidden`. The implementation reduces constraint paths to their final name and transforms captured views differently between walkers. Destructive filtering still removes exports by name across namespaces. Intermediate module lookup still uses name-only export selection. The module-child checker assumes every child identity is a module, which rejects type children such as record labels.

The repaired simple cases do not establish distinct value, instance-variable, type, constructor, label, class, class-type, module and module-type lookup/export behavior as a whole. Keep the physical declaration table complete while fixing the selected namespace/view. Do not remove physical declarations to satisfy an old absence assertion.

The unchanged held R18 nested-module-type absence assertion remains separate. Its desired deletion conflicts with physical declaration completeness. The second pre-existing R18 failure concerns generated-context acceptance; the required external context remains blocked. Neither failure is waived, edited or used to excuse the defects above.

Evidence: `source-r25-results.json`, `source-r26-results.json`, `source-r27-results.json`, `source-r28-results.json`, `source-r29-results.json`, selected `source-results.json`, and `r14-results.json`. Every complete fixture retains both certificate commands, declaration/export records and the independent compiler outcome/Typedtree.

## 4. Dune argv and original-byte obligations remain incomplete

R29 fixes the exact `Domain.DLS.get` flattening example by requiring `val`/`external` at column zero. It also fixes the retained UTF-8 formula offset and separates two identical single-line formula occurrences. The clean List comparison, Stdlib open, and retained ordered-open controls retain their expected selections.

| Complete Dune control | Oracle and R29 result |
| --- | --- |
| `flags ("-open" "List")` | Dune supplies two argv atoms and OCaml accepts the source; R29 disables compilation and leaves `map` unresolved |
| Same quoted pair after `:standard` | Accepted; therefore the valid pair's earlier refusal remains inconsistent |
| Inherited `env` flags with missing open; no application | Compiler rejects; context records failure, but global obligations and blocking count are empty/zero; checker passes |
| Invalid single atom `"-open DoesNotExist"`; no application | Compiler rejects; global obligations and blocking count are empty/zero; checker passes |
| Missing `-open` module on another line | Both complete paths emit `0:0` |
| Ordinary single-line missing open | Producer emits `56:74`; **checker reconstructs `56:0` and rejects the certificate** |
| UTF-8 comment before multiline `%{unknown}` | Corrected to bytes `66:76` |
| Repeated single-line formula in two stanzas | Corrected to distinct spans `45:67` and `115:137` |
| Comment containing `%{unknown}` before a live multiline formula | Both paths point to the comment at `2:12`; the actual token is at `70:80` |
| Repeated multiline missing opens | Both obligations remain `0:0` |

The new single-line regression follows directly from `check_scope.py:857–858`: `source_span` is now stateful, but the checker calls it separately for `start` and `end`. The first call consumes the occurrence; the second returns no match. The complete producer/checker mismatch is retained in `dune-r29-import-span-results.json`.

Both implementations still locate obligations with `text.find` on reconstructed values. An occurrence counter does not attach the record to its original parsed atom. Comments, quote boundaries and multiline forms remain unaccounted for. Inherited context failures still need their own global obligations independently of host application count. Support and generated-target obligations also retain `0:0` spans.

The regex over ambient `ocamlc -where` `.mli` text remains in both imported-member implementations. Column-zero formatting does not prove the selected exported signature, ordered `-I` context, tool/package identity or absence of nested members. The exact Domain example is repaired; the authority requirement is not.

Two retained exploratory compiler specimens have independent source type errors: `compare compare [1] [2]` after opening List, and passing three arguments to Stdlib `compare` after subtracting the List open. Their compiler rejections are not counted as resolver defects. The separate `list_compare_clean` source compiles, and the Dune rule output still verifies ordered-set subtraction.

`shared_host_evidence_status()` and unchanged `test_shared.py` retain the correct explicit block: `acceptance: false`, `m2: blocked`, and blocked support/generated/copied/installed contexts. The named shared target prints the missing-certificate refusal. It does not invoke or read the migration ledger. No accepted shared tool version/profile/certificate/context input was supplied; those boundaries remain blocked.

Evidence: `dune-r26-open-results.json`, `dune-r27-results.json`, `dune-r28-results.json`, `dune-r29-results.json`, `dune-r29-import-span-results.json`, and `driver-results.json`. Dune commands only describe rules in tiny workspaces with `-j 1`; there was no Dune build.

## 5. Bounded checkpoint, verification and preservation

The independent **R18–R29 selection passes 68/70 assertions**. Its only failures are the two pre-existing R18 assertions described above. The wider focused **R14–R29 selection passes 90/93**; its additional failure is held R14. All eleven R29 test functions pass. R20/R21 authentic-adapter and R16 instance-variable regressions from R28 are repaired.

Read-only `make help` and `make -n check test-reproducibility test-r14` pass. `check` now includes **R18 through R29**, including previously omitted R28. The shared target is visible and describes missing-certificate refusal. R14 stays separate, and `SOURCE_REPO=$(REPO)` is preserved. No full `make check` or production regeneration ran.

Preserved controls pass:

- **67/67** strict-wire negative controls refuse invalid types/offsets, duplicate keys and invalid UTF-8.
- Tiny one-file Git reproduction runs two fresh analyses successfully. **16/16** negative variants and **8/8** extra replay controls refuse while preserving the supplied receipt. Non-Git input gives a controlled diagnostic without traceback or Git fatal output. The valid fixture legitimately writes its new receipt.
- All three raw walkers exclude extension-payload applications in the five expression/structure/type/class-field/class-type-field cases.
- Poisoning the reviewer copy's producer source, binary, stamp, physical walker and analyzer leaves independent baseline checking successful. Verification changes no bytes or metadata.
- All ten byte-boundary controls preserve the earlier valid call and exact compiler-rejected member span, including UTF-8, astral characters and unusual separators.

The candidate's physical manifests and retained `out/` files are byte-identical to the base: **206 rows, 158 OCaml hosts, 38,208 applications**. All 206 frozen source hashes match. This is read-only retention evidence, not a fresh production acceptance. The production reproduction receipt remains `complete: false`; ten seal entries remain stale and `checker_applications.ml` remains outside the seal.

Evidence: `focused-results.json`, `strict-wire-results.json`, `reproduction-results.json`, `reproduction-extra-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `physical-seal-results.json`, and the preservation files.

## 6. Bounded R30 correction package

Preserve R29 as an immutable rejected specimen. Use a new task-qualified worktree, frozen work order and exact ACL. Keep corrections within the two semantic walkers, Python producer/checker, R8 adapter, a new R30 paired contract and named Make/shared-refusal seams. No existing assertion changes, retained-evidence rewrites, ledger edits, shared-foundation acceptance or heavy jobs are authorized by this review.

1. **Freeze the real sources before implementation.** Copy the exact retained R26/R27 sources at their actual adapter/input seams, all three separately compiled external cases, real/fake assertion pair, direct/alias positives, and seven complete executable controls. Add this report's imported/local compiler/operator/discard controls, disconnected writer, type-substitution/nested-signature pairs, and Dune cases. Record every source, adapter/input, baseline result and actual refusal reason individually. Compile executable controls and require both full certificate paths plus compiler-selected IDs for namespace/signature cases. Do not relabel altered computed branches or message checks as the requested failures.
2. **Replace identity and descendant-name substitutes.** Use accepted selected declarations for compiler, runner, suite, assertion and I/O. Prove invocation, selected condition/operator, arguments, returned value/dependency, destination/bytes, ordered compile argv, installed imports, executable and checked result. A descendant callee set is not a return/value edge. If accepted authority is unavailable, emit the explicit dependency blocker for the affected claim while retaining authentic source coverage.
3. **Finish namespace-specific views together.** Preserve every physical declaration. Resolve intermediate modules separately from constructors. Apply ordinary/destructive type and module substitutions only in their namespace and selected named/nested view. Carry recursive signature exports. Correct record-label child validation and abstract/named/nested constraint identity agreement. Preserve repaired instance-variable behavior. Keep held R14 and the R18 absence assertion unchanged and separate.
4. **Carry parsed byte occurrences and ordered argv.** Preserve quoted atoms, each original byte span and stanza membership. Obtain both endpoints from one occurrence. Exclude comments from occurrence selection. Count inherited failures without applications, and keep selected imported signatures/profile/context as an explicit external dependency. Do not use ambient interface regexes as authority.
5. **Retain the corrected checkpoint and obtain fresh review.** Add R30 alongside R18–R29 without changing existing expectations. Rerun the bounded complete cases, authentic R8, 67 strict-wire controls, tiny reproduction/refusal/receipt checks, independence, raw extensions and byte controls. Report held failures separately. Freeze exact commits and request fresh Astra review before any heavy lease or integration.

This report grants no integration, Stage 0/M2 closure, later-stage qualification, assertion-change approval, push or deployment authority.

## Commands, bounds and immutable state

The exact queue and per-case subprocess argv, exits and logs are retained in the evidence directory. Main commands:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 1650 python3 -u /tmp/karda-r29-astra-review-20260918/focused_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 -u test_r29_red.py --baseline --receipt /tmp/karda-r29-astra-review-20260918/r29-baseline-receipt.json
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 -u /tmp/karda-r29-astra-review-20260918/r29_contract_oracles.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r29-astra-review-20260918/adapter_r29_adjacent.py
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 -u /tmp/karda-r29-astra-review-20260918/installed_r29_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 35 python3 -u /tmp/karda-r29-astra-review-20260918/installed_r29_v2_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 35 python3 -u /tmp/karda-r29-astra-review-20260918/source_r29_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 40 python3 -u /tmp/karda-r29-astra-review-20260918/dune_r29_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r29-astra-review-20260918/dune_r27_clean_compare.py
PYTHONDONTWRITEBYTECODE=1 timeout 10 make test-shared-boundary
```

All these collector/driver commands exit 0. The baseline command runs in `red-tool`; the shared target runs in `tool`. A collector's exit 0 means collection completed, not candidate acceptance. The queue records 32 invocations totaling about 717 seconds: one source-authority attempt and four focused-test attempts hit their 55-second collector bounds, saved their completed cases, and resumed. Both collectors completed; no individual oracle timeout remains unresolved. Tiny OCaml/Dune subprocess limits are 10–20 seconds. The separate selected source collector uses `timeout 40 .../source_controls.py baseline object_field object_method` and exits 0.

No heavyweight Dune, full mutation, corpus, production, integration, Lean or Blaster job ran. No candidate build target was invoked. The smallest next useful checks are the complete failing adapter, signature and Dune cases above after a bounded correction.

All **278 candidate files** retain bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD remains `e248813934b9a7012e56589428c25d39ef1d8289` and status is clean. Held R14 retains SHA-256 `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e`; held R18 retains `dc86ee8d001068bc586916baf417d7c00712a7e6158fdc97f5b4ba3b1065564b`.

The protected migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. Both pre-existing untracked Cardano corpus goal/plan files retain bytes and metadata. See `before.json` and `preservation-results.json`.

Only this report is committed in the controller repository with `git commit --only`. Nothing is pushed.
