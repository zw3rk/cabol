# Karda Stage 0 R28 — independent immutable review

**REJECT. Do not integrate R28 or grant a heavy regeneration/reproduction lease.** The candidate repairs some exact examples and preserves the explicit shared-host dependency block. However, its frozen red contract does not establish the requested failures, and the implementation changes that contract. Complete executable controls still accept false adapter relationships. Both certificate paths accept wrong namespace bindings and hidden values. Other signature paths disagree. The authentic R8 runner and three previously passing numbered assertions regress. These defects are separate from the held R14 and R18 assertions.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r28-luna`, branch `family/karda-stage0-r28-luna`.

```text
Base:           ef6fee2077e2a75aabf0d505069e914c8bf7bea9
Red contract:   ebe2091795d750c3608701a4d680ae8670afffd0
Implementation: 8425743b5c0872550bfecc3675d7bc60a2ce7098
```

Ancestry and `git diff --check ef6fee2..8425743` pass. Controller entry HEAD was `81aa0fe8cbf87522458b73e2193a220bd88bcde9`. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

Authority: supplied global/project rules; the locked five-language migration goal; the Phase 8 HTML, including LD-K1–K3; Stage 0 work orders; the shared OCaml host-evidence foundation design; and the complete [R27 review](../karda-stage0-r27-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Executable checks used reviewer-owned archives and tiny source workspaces under `/tmp/karda-r28-astra-review-20260918`, with Nix-provided OCaml **5.3.0** and Dune **3.18.2**. Evidence filenames below refer to that directory. The candidate and existing assertions were not edited.

## 1. The frozen red contract is not the requested paired contract

Running each original test function at `ebe2091` gives **five passes and five failures**. Splitting its internal case loops exposes the reason:

- All 20 purported R26 negatives already pass on R27. The first six change a suite **label**, not the runner's selected suite. The next six use nonliteral conditions instead of the retained literal-false cases. Twelve refusals are simply `missing executable OCaml term: gen3`. The two writer cases never call the installed adapter; they fail because no compiler call exists.
- All 19 purported R27 negatives already pass on R27. Eighteen fail for missing `gen3`; the writer fails for no compiler relationship. The “shadow runner” source makes the compiler/assertion function itself the runner. It does not reproduce the retained no-op runner. Every case uses the same generic GEN3 seam, rather than the six actual GEN/FC05–06 inputs and installed seam.
- The three public-spelling cases are local structures passed with no selected path. All hit the pre-existing `qualified adapter lacks selected import context` refusal. They do not reproduce the three separately compiled external adapter cases.
- The native/direct/aliased positives lack the required `gen3` term. Their original acceptance assertions fail for that reason. In `8425743`, those acceptance assertions are replaced with assertions about internal assertion/flow helpers. The actual adapter is no longer required to accept those sources.
- Five original signature cases already pass. The sixth has an invalid semicolon after `module type T`, so it fails parsing. The implementation changes that source to valid syntax. The “abstract-shadow” case uses a concrete inner module type; the “recursive-signature” case is a structure recursive module. Neither reproduces the retained abstract or `Psig_recmodule` failure.
- Of seven namespace cases, the type-capture and nested module-type declaration checks are genuine R27 failures. The class and label sources avoid the retained open-module capture shape and already pass. The destructive-removal assertion changes from absence in the physical declaration table to presence plus absence from exports. The `constraint-view` positive is invalid: OCaml rejects it because the constrained signature has no type `t`.
- The Dune group passes a full Dune string as a flags context instead of selecting the parsed context. Its List/Stdlib cases incorrectly expect unresolved calls. The implementation reverses these expectations and changes the context construction. The quoted-atom representation assertion is changed. The multiline case originally calls a list-taking helper with a dictionary and raises `TypeError`; the implementation repairs that call. The no-application missing-open case has no assertion about an import obligation. The multiline case never checks an emitted span.

The final ten-test contract gives **seven passes and three failures on the R27 implementation**, and ten passes on R28. Those three grouped failures do not rescue the original red history. No import failure from a missing newly introduced Python helper occurred; the observed nonsemantic failures are malformed OCaml, a wrong helper argument shape, missing requested terms, and changed expectations. The original declaration/span assertions do not check selected declaration IDs or the complete emitted obligation table against compiler oracles.

The red commit also changes the Makefile. No existing R14–R27 test file changes in the candidate range. Preserve both R28 commits and both versions of `test_r28_red.py`; do not rewrite this history as a completed immutable red contract.

Evidence: `r28-red-results.json`, `red-individual-results.json`, `head-individual-results.json`, `final-contract-base-results.json`, `contract-oracles-results.json`, and `git diff ebe2091..8425743 -- test_r28_red.py`. The 26 compiler-oracle runs retain exact original/final signature and namespace sources and diagnostics.

## 2. Adapter audit: false relationships remain and authentic controls regress

The complete authentic R8 runner now exits **1**. It reports failures for the migration adapter, all five GEN inputs, installed source-truth, and both located-client adapters. R27's same authentic runner passed all nine controls. Removing the no-runner fallback also removes the valid direct top-level client path, and the new import-name check cannot authenticate several actual compiler spellings. These are generic semantic refusals, not explicit unavailable-authority blockers.

The retained replacement-source matrix covers all ten OCaml adapter/input combinations: five GEN inputs, FC05–06, two located-client adapters, migration, and installed source-truth. It was run first without a copied product source and then with the exact frozen `source/src/karda/surface.ml` available to R28's new helper. The second mode prevents a missing source file from concealing an adapter defect. It does not supply an accepted imported certificate.

| Retained control | R28 with frozen surface source present |
| --- | --- |
| 20 exact R26 execution/writer negatives | All refused |
| Six R27 `1=2` false-branch negatives | All refused |
| Six R27 locally shadowed no-op runners | All refused |
| Six R27 discarded compiler-result cases | **All accepted** |
| R27 disconnected installed writer | **Accepted** |
| Direct and value-alias GEN3 positives | Both accepted |
| Native versus separately compiled fake assertion | **Both accepted** |
| Three external-public-spelling cases | Refused for missing executable calls after no-runner removal; authentic located/migration controls also fail |

The six discarded-result programs remain insensitive to the compiler result: all twelve executions with the mock returning true and false succeed. The complete native assertion program fails against a false result; the separately compiled `Fake.assert_equal` program succeeds. Both are accepted by the adapter.

Additional complete GEN3 executables confirm adjacent failures. Each compiles with the real OUnit library and runs with `-runner sequential`. The direct and aliased native controls fail against the mock compiler's false result, as expected. All seven controls below are accepted by R28 and exit **0**:

1. Import a no-op `run_test_tt_main` from `Fake`, while using the real `OUnit2.assert_bool`.
2. Import a replacement `>::` which constructs a real OUnit no-op test and discards the supplied test function.
3. Use separately compiled `Fake.assert_bool`.
4. Bind `(ignore (Surface.compile_auto "x"); true)` and assert that binding.
5. Place that discarded computation directly inside the assertion argument.
6. Compile only under `if 1+1=3 then ... else true`.
7. Define local `(=) _ _ = false`, then compile under `if 1=1 then ... else true`.

The implementation explains these results:

- `characterize_r8.py:277` still authenticates an import through a regex alias target plus a set of names from a source file. That set includes descendant value declarations, without an imported signature, selected export view, package identity, or source/interface linkage. `_authenticated_application` also accepts any local module/member ID pair as compiler authentication.
- Runner and suite identities still depend on spelling and absence of a local binding. Imported impostors have no authenticated identity. `_native_assertion` likewise accepts unresolved external assertion names.
- `_compiler_result_flows_to_assertion` still uses source containment at line 633. Binding-source edges include discarded descendant computations. Invocation, argument, return and value-dependency edges are not proved by those sets.
- `independent_scope.ml:805` folds integer comparisons by operator spelling without checking the selected operator declaration. Other computed conditions remain active. This admits both condition controls above.
- `_reachable_client_has_io` still accepts any binding ID as the bytes argument, tests names such as `client_source`, `compile_cmd`, and `out_exe`, and looks for `Sys.command` in a helper body. It does not prove actual destination/bytes, compiler argv, installed imports, produced executable, executable invocation, or checked result.

The retained installed counterexample writes zero bytes to `unrelated-empty-output`, ignores the requested destination and client bytes, uses `compile_cmd = "not a compiler command"`, and uses `out_exe = "nonexistent-client-executable"`. The complete OUnit program succeeds. With the frozen source file present, the adapter accepts it. The new source-name lookup is therefore not an imported compiler or installed-context proof.

No-runner fallback removal is real. It does not cure the remaining spelling/containment substitutes or establish authentic positives. Until accepted imported/context authority is supplied, each dependent claim must return its explicit dependency blocker. A global constant status alone does not make these accepting adapter paths sound.

Evidence: `r8-runner-results.json`, retained `r8-r26*` and `r8-r27-results.json`, `value-results.json`, `adapter-source-authority-results.json` (120 adapter evaluations, including all three external cases), and `adapter-adjacent-results.json`. Exact source, compiler/link argv, runtime argv and exits are retained. These are replacement-source relationship tests, not a claim to bypass the full runner's frozen host hash.

## 3. Namespace and signature certificates remain unsound

R28 fixes the retained unqualified type/class capture examples. It also restores nested module-type declarations. The retained label example now selects the correct outer value in the producer, but the complete checker still fails `module child identity src/probe.ml`.

Filtering a few value kinds does not separate the remaining namespaces:

```ocaml
module M = struct let t x = x type t = int end
let v = M.t 1
```

This compiles. Both complete certificate paths accept it with zero blocking obligations and select the **type** declaration for `M.t`. Qualified lookup still selects exports by name without namespace.

```ocaml
module M : sig type t end = struct type t = int let t x = x end
let v = M.t 1
```

OCaml rejects the final hidden value. Both certificate paths bind it to the implementation value and accept with zero blockers. The equivalent class and class-type signatures also leak same-name values and pass both checkers. A record-label signature leaks its hidden value in the producer, then fails independent module-child checking. Signature restriction still matches names across namespaces.

Further complete controls show:

- A constructor `C` collides with module `C`, making a valid `M.C.f` unresolved and causing independent module-child failure.
- An inline constructor record, `type t = C of { f : int }`, omits the physical record-label declaration `f`; both certificates accept the incomplete table.
- `with type t := int` removes a same-name **value** export as well as the type. OCaml accepts the retained value call; the producer leaves it unresolved and the checker fails module-environment equality.
- Destructive signature type substitution still exports the removed type. Plain module substitution still exports/looks up the wrong alias view.

There is also a new instance-variable regression:

```ocaml
let f x = x
let obj = object val f = (fun _ -> 2) method run = f 1 end
```

Both R28 certificate paths select outer value `f`, with zero blockers. OCaml selects the instance variable. The same object-field control resolves to `instance-variable` in R27, and the retained executable oracle returns **2**. R28's `VALUE_KINDS` filters out instance variables. Consequently the correct R16 assertion now fails and the separately held, wrong R14 expectation becomes green. That green is a regression signal, not authority to close or modify R14.

The retained ten R25 signature/open controls still pass independent checking, including the exact positive/negative signature pairs. Empty opens retain a spurious obligation. The more demanding signature cases remain:

| Case | R28 complete certificate result |
| --- | --- |
| Abstract nested type selected through `open M` | Hidden member refused; producer/checker now agree |
| Direct abstract module type shadows concrete outer type | Producer refuses hidden members; checker still reconstructs a different environment |
| Concrete counterpart | Correct bound member; checker passes |
| Destructive module substitution used by later `module type of Alias` | Valid `X.N.f` unresolved; checker fails module environment |
| `Psig_recmodule` exporting `X.A.f` | Both paths leave valid member unresolved |
| Named `with module type` positive/negative pair | Both unresolved; checker fails declaration identity |
| R28's valid inline destructive `with module type` example | Producer binds `X.N.g`; checker fails module environment |
| Substitution scope exit | Correct outer type restored |

Both `Psig_recmodule` branches still register empty exports rather than predeclaring and filling the recursive signature view. The producer's new constraint code and independent walker's different constraint code do not implement the same selected signature transformation. Named signatures retain captured views, and substitution filtering is name-based.

The R18 assertion requiring absence of a nested physical module-type declaration is unchanged and remains held. Restoring that declaration is required by the complete declaration-table contract. Its failing absence assertion is classified separately; it is neither waived nor edited and does not excuse the errors above.

Evidence: `source-r25-results.json`, `source-r26-results.json`, `source-r27-results.json`, `source-r28-results.json`, `source-results.json`, `source-base-results.json`, and `r14-results.json`. Each complete control retains source, producer graph, independent checker command/result, Typedtree or compiler rejection, declaration IDs and original application spans. Hidden-member compiler failures occur at the intended final member, except the explicitly invalid R28 `constraint-view` specimen.

## 4. Dune imports, argv and obligations

R28 repairs the exact List comparison, Stdlib open, direct missing-open/no-application, and ordinary multiline unknown-variable examples. The hard-coded member dictionaries are gone. Their replacement is a regex over the ambient `ocamlc -where` module `.mli`, which is still not an accepted imported-signature view.

| Complete control | Oracle and R28 result |
| --- | --- |
| `-open Domain`; `let v = get 1` | Compiler rejects unbound `get`; both certificates bind `import:Domain:get` with zero blockers. The regex found **`Domain.DLS.get`** inside a nested signature. |
| Valid `flags ("-open" "List")` | Dune supplies two argv atoms and OCaml accepts `map ... [1]`; R28 marks the valid flag pair invalid and refuses the call. Adding `:standard` changes this outcome. |
| Inherited `env` flags with `-open DoesNotExist`; no application | Compiler rejects the missing module. Context metadata records the unavailable import, but global obligations and `blocking_obligation_count` are empty/zero; checker passes. |
| Invalid single argv atom `"-open DoesNotExist"`; no application | Compiler rejects the option. Context contains a flag/import problem, but global obligations and blocking count are again empty/zero; checker passes. |
| `-open` and missing module on separate lines | Located import obligation emitted at **0:0**. |
| UTF-8 comment before multiline `%{unknown}` | Token is at bytes **66:76**; both paths emit **62:72**, using character offsets. |
| Repeated unknown expression in two stanzas | Both obligations point to the first occurrence, **45:67**. |

The retained ordered-open List/Option and Seq fallback controls still select their expected members. The additional ordered-set subtraction control removes `-open List` as expected; it does not establish a new failure. It remains preserved with actual Dune rules and compiler argv.

Original-byte location cannot be reconstructed with `text.find` on printed forms or the first matching token. Quoted boundaries must remain argv boundaries through expansion, and context failures must enter the complete blocking table even when the host has no application. Ambient interface text must not substitute for selected compiled imports, `-I` order, package/tool identities or the accepted authority profile.

`shared_host_evidence_status()` and unchanged `test_shared.py` correctly retain `acceptance: false`, `m2: blocked`, and blocked support/generated/copied/installed contexts. The normal shared test prints the explicit unavailable-certificate refusal. It does not invoke the migration ledger. No accepted shared tool version/profile/certificate/context input is available; all those acceptance boundaries remain blocked.

Evidence: `dune-r25-results.json`, `dune-r24-closure-results.json`, `dune-r26-open-results.json`, `dune-r27-results.json`, `dune-r28-results.json`, and `driver-results.json`. Dune commands only describe rules in tiny workspaces with explicit `-j 1`; compiler oracles use the actual ordered flags. No Dune build ran.

## 5. Gates, build scope and preserved evidence

The independently invoked **R18–R28 tests yield 55/59 passes**. Failures are the new R20/R21 authentic-adapter regressions, the held R18 nested-declaration absence assertion, and the pre-existing R18 generated-context acceptance assertion. The wider focused **R14–R28 selection yields 77/82**; its additional failure is the new R16 instance-variable regression. Held R14 is green for the wrong binding and remains separately unqualified. The R28 ten-test target itself passes.

`make help` now includes numbered targets. It still omits the shared target because that line starts with a space, and the shared description still says accepted compatibility rather than missing-certificate refusal. `make -n check test-reproducibility test-r14` retains R18–R27, keeps R14 separate and preserves `SOURCE_REPO=$(REPO)`, but **does not invoke R28**. Adding a named target without adding it to `check` does not establish the requested checkpoint.

The writer's reported `make build` did not have an explicit controller heavy lease. Read-only expansion establishes its exact scope: create `build`/`out`, then compile `analyzer.ml`, `independent.ml`, and `semantic.ml` with three separate **60-second** `ocamlfind ocamlc` limits. It does not invoke Dune, frontend compilation, corpus tests or production regeneration. Classify it as bounded walker compilation outside an explicit lease; do not infer heavyweight product work, and do not credit it as qualification evidence. The reviewer did not repeat that target in the candidate.

Preserved bounded controls pass:

- **67/67** strict-wire negative controls are refused.
- Tiny one-file Git reproduction performs two fresh analyses. All 16 negative variants and eight additional replay controls are refused while preserving the supplied receipt. Non-Git input receives a controlled diagnostic without traceback or Git fatal output.
- All three raw walkers exclude extension-payload applications in five expression/structure/type/class-field/class-type-field cases.
- Poisoning the reviewer copy's producer source, binary, stamp, physical walker and analyzer leaves independent baseline checking successful. Verification changes no bytes or metadata.
- Ten byte-boundary cases retain the valid preceding call and the exact compiler-rejected member range, including UTF-8, astral characters and unusual separators.

The physical manifests and retained artifact tree are byte-identical to R27: **206 rows, 158 OCaml hosts, 38,208 applications**. All 206 frozen source hashes match. This was a read-only retention check. The production receipt remains `complete: false`; ten seal entries remain stale and `checker_applications.ml` remains outside the seal. Nothing was regenerated or repaired.

Evidence: `focused-results.json`, `strict-wire-results.json`, `reproduction-results.json`, `reproduction-extra-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `physical-seal-results.json`, and `r14-results.json`.

## 6. Bounded R29 correction package

Preserve R28 as an immutable rejected specimen. A new task-qualified worktree, frozen work order and exact ACL are required. Keep the correction within the two semantic walkers, Python producer/checker, R8 adapter, a new paired R29 test, and named Make/shared-refusal seams. Do not authorize changes to existing assertions, retained legacy evidence, the ledger, or shared-foundation acceptance.

1. **Freeze real cases before implementation.** Retain the exact 20 R26 and 19 R27 sources at their actual adapter/input seams, all three separately compiled external cases, real/fake assertion pair and authentic direct/aliased positives. Add the seven executable adapter controls, exact namespace/signature cases, and Dune byte/argv cases in this report. Record each baseline result separately, including why a refusal occurs. Keep preservation positives identified as positives. Do not label wrong-source, wrong-helper or missing-term failures as semantic red evidence. Do not change frozen assertions to fit the implementation.
2. **Require actual imported identities and semantic edges.** Authenticate runner, suite constructor, compiler, assertion and I/O through accepted selected declarations. Prove invocation, condition, argument, return/value dependency, writer destination/bytes, compiler argv, installed imports, executable and result edges. Remove containment and spelling/import-name substitutes. Where that authority is unavailable, return an explicit dependency blocker and retain authentic source coverage.
3. **Repair namespaces and signatures together.** Separate value, instance-variable, type, constructor, label, class, class-type, module and module-type lookup and export restriction. Retain every physical declaration, including inline labels. Restore instance-variable resolution. Apply constraints to selected named/nested/abstract signature views, remove only the substituted namespace member, and predeclare recursive signature exports. Require both complete certificate paths and independent compiler selections for every pair. Keep R14 and the R18 declaration-absence assertion held and unchanged.
4. **Finish admitted Dune semantics while preserving the external block.** Carry quoted atoms and ordered argv without flattening. Use original byte occurrences for each obligation. Count inherited import/context failures without relying on application count. Reject nested-signature member flattening. Accepted imported signature/profile/context evidence is a dependency; ambient `.mli` regexes are not a substitute. M2/support/generated/copied/installed remain blocked until the external inputs are accepted.
5. **Make the bounded checkpoint durable.** Add R29 to `check` together with R18–R28, repair shared-target help/description, and report held failures separately. Rerun the affected compiler/Dune fixtures, 67 strict-wire controls, tiny reproduction/refusal/receipt controls, independent verification, raw extension and byte controls. Freeze exact commits and obtain fresh Astra review before requesting a heavy lease.

This report grants no integration, Stage 0/M2 closure, later-stage qualification, assertion-change approval, push or deployment authority.

## Commands, time limits and immutability

Collector subprocess argv, exits and logs are retained in `queue-results.json`, per-case result JSON and `driver-results.json`. Representative exact commands:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 1250 python3 -u /tmp/karda-r28-astra-review-20260918/focused_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/focused_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/contract_cases.py red
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/contract_cases.py head
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 -u /tmp/karda-r28-astra-review-20260918/contract_oracles.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/source_r28_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/dune_r28_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/adapter_adjacent.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r28-astra-review-20260918/adapter_source_authority.py
PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-shared-boundary test-r28-red
```

The last command runs in the reviewer `tool` archive and exits 0 with the shared refusal and ten-test R28 pass. An earlier reviewer outer limit of 45 seconds terminated that target; the bounded 180-second rerun completed. Three 55-second focused collector attempts timed out after saving completed tests; the explicit resumed collector finished with exit 0 and all 82 results. Individual red/head and source-authority collectors similarly resumed from saved cases and completed. Tiny compiler/Dune oracle subprocesses have 10–20 second limits; no individual oracle timeout remains unresolved. Collector exit 0 means evidence collection completed, not candidate acceptance.

Read-only candidate `make help`, `make -n build check test-reproducibility test-r14`, ancestry and diff-whitespace checks exit 0. No heavyweight Dune/full mutation/corpus/production/integration job, Lean job or Blaster job ran.

All **276 candidate files** retain bytes, sizes, inodes and mtimes. HEAD remains `8425743b5c0872550bfecc3675d7bc60a2ce7098` and status is clean. Held R14 retains SHA-256 `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e`; held R18 retains `dc86ee8d001068bc586916baf417d7c00712a7e6158fdc97f5b4ba3b1065564b`. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. Both pre-existing untracked Cardano corpus goal/plan files retain bytes and metadata. See `before.json` and `preservation-results.json`.

Only this report is committed in the controller repository with `git commit --only`. Nothing is pushed.
