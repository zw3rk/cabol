# Karda Stage 0 R27 — independent immutable review

**REJECT. Do not integrate this candidate or grant a heavy regeneration/reproduction lease.** R27 repairs the exact R26 execution negatives, value-alias positive, quoted expansion examples and several imported-member examples. It records the unavailable shared-host certificate honestly. However, all ten OCaml adapter/input combinations still accept false relationships. The new namespace implementation also introduces wrong-declaration resolutions that both complete certificate paths accept. Signature reconstruction, Dune context evidence and the paired red contract remain incomplete. The separate held R14 assertion does not explain these defects.

Reviewed candidate: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna`, branch `family/karda-stage0-r27-luna`, exact HEAD **`ef6fee2077e2a75aabf0d505069e914c8bf7bea9`**, based on rejected R26 **`2320a2eb68602293879909ab174bd325bad12990`**. The range contains:

```text
900e6fe4d2925e52ed0f3fe07b7dad4d149333fc test: characterize Karda Stage 0 R27 blockers
ef6fee2077e2a75aabf0d505069e914c8bf7bea9 fix: close Karda Stage 0 R27 evidence edges
```

Ancestry and `git diff --check 2320a2e..ef6fee2` pass. Controller entry HEAD was `0823b062e24877534c5f99db13917cbfe70d89f1` on `integration/four-language-completion-20260908`. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

Authority: supplied global/project instructions, the locked five-language migration goal, Phase 8 HTML authority, Stage 0 work orders, shared OCaml host-evidence design, and the complete [R26 rejection](../karda-stage0-r26-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. All executable checks used reviewer-owned copies under `/tmp/karda-r27-astra-review-20260918`, with Nix-provided OCaml **5.3.0** and Dune **3.18.2**. Evidence names below refer to that directory. No candidate file or existing test assertion was edited by the reviewer.

## 1. The R27 red history does not establish the required contract

The original `900e6fe` contract has **four failures and one pass** when each function runs independently. Its first failure is the wrong expectation: the selected test only asserts `true`, while compiler calls live in unselected/dead helpers. The assertion nevertheless expects adapter acceptance. R26 correctly refuses that specimen. The fix changes the selected test to compile and assert its result, retaining the acceptance assertion. This is a different positive source, not a demonstrated correction of the intended negative.

The final seven-test contract has **two passes and five failures against the pre-fix source/checker implementation**, and seven passes at R27. Its selected-runner positive and constant shared-boundary check already pass before the fix. The alias and type-declaration tests were added with the fix. The recursive case tests a structure recursive module, not the retained recursive-signature failure. The imported case checks invented `import:Option` strings without a signature or compiler oracle; its source uses a list where the selected `Option.map` expects an option. The purported located-obligation test checks formula helpers and disabled status, never the emitted obligation table or byte span. None of its adapter assertions expects refusal.

Thus there are real pre-fix failures for alias resolution, structure recursion and quoted expansion, but no paired red coverage for all ten adapter identities, the retained abstract/substitution/recursive-signature cases, unsupported flags, or exact obligation tables. The red commit also adds the shared-status implementation and changes `test_shared.py`; it is not an implementation-free baseline. Preserve both commits and their assertions as evidence. Do not rewrite this history to claim the frozen R27 contract was satisfied.

Evidence: `r27-red-results.json`, `final-contract-base-results.json`, `focused-results.json`, and the exact Git diff of `test_r27_red.py`.

## 2. Execution and imported identities remain unproved in all ten inputs

The authentic R8 runner exits 0 with `PASS source-bound R8 controls=9`. All **20 exact R26 execution/writer negatives** are now refused: six wrong-suite, six literal-false-branch, six helper-passed-to-`ignore`, and two disconnected/shadowed writer controls. The direct and value-alias positives both pass. These are useful repairs.

New complete executable controls still expose all six GEN/FC05–06 inputs:

- Replace literal `false` with the false comparison `1=2`. Each adapter accepts; each real sequential OUnit executable exits 0 without invoking the fail-fast mock compiler.
- Locally define `let run_test_tt_main _ = ()`. Each adapter accepts; each complete executable exits 0 without running the selected suite. The runner is selected by spelling, not its declaration identity.
- Compile inside a discarded expression, then assert unrelated `true`. Each adapter accepts. Running the same six sources with a compiler returning `true`, then `false`, yields **12 successful OUnit runs**. The asserted value does not depend on the compiler result.

For example, the following selected GEN3 body is accepted:

```ocaml
let test _ =
  let unrelated =
    ((if 1=2 then ignore (Surface.compile_auto "x")); true)
  in
  assert_bool "gen3 compile assert" unrelated
```

The walker marks only literal Boolean branches inactive. Its binding-source relation still includes every descendant application and identifier, including discarded computations. The adapter still uses [source containment](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/characterize_r8.py:632) as a result-dependency fallback. [Reachability](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/characterize_r8.py:536) retains an explicit no-runner suite fallback. In the retained message-bearing R25 matrix, all six missing-runner cases, five external fake-assertion cases and four disconnected-result cases remain accepted. The six renamed-label positives also pass; they are not negatives.

Both located-client adapters and the migration adapter still accept the three separately compiled external-public-spelling specimens. [Compiler authentication](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/characterize_r8.py:239) still relies on regex module aliases and public-name prefixes. There is no authenticated imported compiler declaration. The retained complete assertion pair is also unchanged: real OUnit rejects expected `true` versus mock result `false`, while a separately compiled no-op `Fake.assert_equal` passes; both sources are accepted by the adapter.

The installed adapter refuses the previous literal-empty writer, but accepts this adjacent implementation:

```ocaml
let write_text _ _ _ =
  let oc = open_out_bin "unrelated-empty-output" in
  let bytes = "" in
  output_string oc bytes; flush oc; close_out oc
let run_capture _ = ignore (Sys.command "true")
```

The supplied client source and destination are discarded. `compile_cmd` is `"not a compiler command"`; `out_exe` is `"nonexistent-client-executable"`. The complete OUnit program exits 0 and creates only a zero-byte unrelated file. [Writer checking](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/characterize_r8.py:641) now proves some local channel connections, but any binding ID in the output bytes argument suffices. Command checking still proves only names and the presence of `Sys.command` in the helper body. It does not connect actual argv, destination, installed imports, output executable or result.

Together these controls cover all ten combinations: five GEN, FC05–06, two located-client adapters, migration and installed source-truth. They test replacement-source relationships; they do not claim to bypass the full runner's frozen host hash.

Evidence: `r8-r26-results.json`, `r8-r26-alias-results.json`, `r8-r26-assertion-results.json`, `r8-r27-results.json`, `value-results.json`, `r8-r25-results.json`, `r8-r25b-results.json`, `r8-r25c-results.json`, and `r8-runner-results.json`.

## 3. Namespace additions introduce accepted wrong bindings

Both complete certificate paths accept the following with **zero blocking obligations**, resolving the final callee to the **type** declaration:

```ocaml
let t x = x
module M = struct type t = int end
open M
let v = t 1
```

OCaml resolves the call to the outer value `t`. The analogous class control binds `c 1` to a **class** declaration instead of the outer value `c`, again with checker exit 0 and no blocker. A record-label control binds `f 1` to the **label**; the independent checker then fails with `FAIL: module child identity src/probe.ml`. All three sources compile, and all three resolve to their outer values at the pre-fix baseline. These are R27 regressions. Adding declaration kinds without separating their namespace lookup is insufficient.

Nested module-type declarations are now deliberately omitted by [the producer registration helper](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/semantic.ml:86) and the corresponding checker helper whenever `module_path` is nonempty. A valid `module M = struct module type S = ... end` certificate omits `S` and still passes. This also turns the disputed R18 declaration-omission assertion green. It does not establish the required complete declaration table. Destructive type substitution is emitted as an exported type even though OCaml's resulting signature is empty.

The ten retained R25 signature/open fixtures still pass independent checking, with the exact three repaired pairs and their include variant selecting or hiding the intended member. R27 also repairs the simple structure-recursive positive. The actual R26 signature obligations remain:

| Case | R27 result |
| --- | --- |
| Abstract inner module type shadows outer concrete type | Producer blocks the hidden member; checker reconstructs a different environment and rejects the certificate |
| Concrete counterpart | Correct bound member; checker passes |
| Valid destructive module substitution followed by `module type of Alias` | Producer leaves `X.N.f` unresolved; checker fails module-environment equality |
| Valid recursive signature exporting `X.A.f` | Both paths leave the member unresolved |
| `with module type` positive/negative pair | Producer leaves both members unresolved; checker fails declaration identity |
| Destructive-substitution scope exit | Correct outer module type restored |

The [producer still discards all `Pmty_with` constraints](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r27-luna/semantic.ml:439). The checker's added constraint code cannot refine an already captured named signature and treats any existing same-name binding as a refinement of an abstract declaration. Both `Psig_recmodule` branches still create empty export views. These implementation differences explain the reproduced certificate disagreements. Empty opens still carry the retained spurious open obligation.

Evidence: `source-r25-results.json`, `source-r26-results.json`, `source-r27-results.json`, and `source-r27-base-results.json`. Complete source, Typedtree output, graphs and checker results are retained. Compiler rejection in the abstract/hidden cases occurs at the final member, not an invalid earlier declaration.

## 4. Dune semantics improve, but imported context evidence remains unsound

Quoted profile expansion and quoted/embedded unknown-variable refusal now match the retained tiny Dune oracles. Unsupported-variable flags are counted even when the OCaml source has no application. The exact `List`/`Option.map`, `Seq` fallback and missing-module application examples also improve.

The new `IMPORTED_MODULE_VALUES` dictionaries are hand-written name sets, not authenticated interface views. They introduce these counterexamples:

| Input | Independent oracle | R27 certificate |
| --- | --- | --- |
| `-open List`; `let cmp x y = 0` then `compare cmp [1] [2]` | `Stdlib.List.compare`; compiler succeeds | `prelude:compare`, no blocker; checker accepts |
| `-open Stdlib`; `ignore 1` | Compiler succeeds | Says `Stdlib` is unavailable |
| `-open DoesNotExist`; source only `let v = 1` | Compiler rejects missing module | No application or context obligation; checker accepts |
| Quoted single flag `"-open List"`; `ignore 1` | Dune preserves one argv atom; compiler rejects unknown option | Ordinary prelude resolution, no blocker; checker accepts |
| Multiline `(:standard\n  %{unknown})` flags | Located Dune error | Obligation emitted at `0:0` |

The last case uses normalized printed forms with `text.find`, which cannot recover the original whitespace or byte span. The first counterexample has no incidental unresolved argument: `cmp` is a local function, and Typedtree explicitly selects `Stdlib.List.compare`.

The accepted shared host-evidence certificate/profile remains unavailable. `shared_host_evidence_status()` explicitly returns `acceptance: false`, `m2: blocked`, and blocked support/generated/copied/installed contexts. `test_shared.py` now exercises that refusal and no longer runs the migration-ledger test. `make test-shared-boundary test-r27-red` passes in the reviewer copy and prints the missing-certificate reason. This satisfies the bounded dependency-reporting improvement. It supplies no accepted tool version, authority profile, certificate or context proof. Neither these local graphs nor the retained migration ledger can substitute for shared acceptance. M2 and all four context classes remain blocked.

Evidence: `dune-r25-results.json`, `dune-r24-closure-results.json`, `dune-r26-open-results.json`, `dune-r27-results.json`, and `driver-shared-r27.log`. Dune oracles only describe rules in tiny explicit workspaces with `-j 1`; imported-name oracles use actual ordered `ocamlc` flags.

## 5. Gates, physical evidence and preservation

R18–R27 yields **48 passes out of 49 tests**. R18 is 6/7; its unauthenticated generated-context acceptance assertion still fails. All other tests in that interval pass, including R27's seven. The wider R14–R27 focused selection yields **70/72**; its other failure is held R14. Thirteen additional selected R11–R13 source checks yield **12/13**, both before and after R27. The retained R11 assertion indexes the `+` application as though it were the later `f` call; it remains an earlier failing gate, not a new R27 regression. No assertion was changed or waived.

R16/R17/R22/R23/R27 now have named targets with `##` comments. `make -n check test-reproducibility test-r14` includes every R18–R27 gate, retains `SOURCE_REPO=$(REPO)`, and keeps R14 visibly separate. The self-documenting help still omits every numbered target because its regex excludes digits; it also omits the shared target with its leading space. Fix help discovery and describe the shared gate as missing-certificate refusal while that is its actual behavior.

Bounded preserved controls pass:

- **67/67 strict-wire controls refused.** The one-file Git reproduction completes two fresh OCaml analyses; 16 negative variants and eight extra replay negatives are refused while preserving the prior receipt. Non-Git input gives a controlled error without a traceback or Git fatal output.
- All three raw walkers exclude extension-payload applications in five expression/structure/type/class-field/class-type-field controls.
- Poisoning the reviewer copy's producer source, binary, stamp, physical walker and analyzer leaves the independent baseline checker successful. Verification changes no bytes or file metadata.
- Ten byte-range cases retain the preceding valid member call and exact rejected-member span, including UTF-8, astral characters and unusual line separators.
- The held R14 source is unchanged. The compiler/executable oracle confirms that `val f` is an instance variable and the method returns `2`. Its proposed assertion correction remains unapplied and unapproved.

The retained physical manifests are byte-identical to R26: **206 rows, including 158 OCaml hosts, and 38,208 application records**. All 206 frozen source files exist and match their row hashes. This is a read-only retention check, not production recertification. The retained reproduction receipt still has `complete: false`; ten seal hashes remain stale and `checker_applications.ml` remains outside the seal. These artifacts were not regenerated or repaired.

Evidence: `physical-seal-results.json`, `strict-wire-results.json`, `reproduction-results.json`, `reproduction-extra-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `r14-results.json`, `earlier-results.json`, `earlier-base-results.json`, and `focused-results.json`.

## Fully bounded next correction package

Preserve R27 as a rejected immutable specimen. Freeze a new task-qualified worktree, work order and exact ACL limited to `semantic.ml`, `independent_scope.ml`, `scope_graph.py`, `check_scope.py`, `characterize_r8.py`, a new `test_r28_red.py`, and the named Make/shared-refusal seams. Do not authorize existing assertion changes, legacy evidence repair or shared-foundation acceptance through this package.

1. **Freeze the actual paired contract first.** Add independent positive/negative assertions for the 20 exact R26 execution/writer cases, 19 new R27 adapter cases, three external-public-spelling cases, native/fake assertion pair, direct/aliased result positives, the retained exact signature pairs, seven new namespace/source cases and the Dune counterexamples above. Preserve complete source, actual compiler/Dune argv, selected declarations and obligation spans. Run each new assertion against immutable R27 and record the intended red result. Do not change a negative source into a positive to obtain green.
2. **Correct adapter relationships.** Use selected imported declarations for runner, suite constructors, compiler, assertion and I/O identities. Connect invocation, condition, argument, return, writer destination/bytes, compile argv, installed imports, executable and result edges. Remove the no-runner fallback, containment proof and name-based import substitutes. For unavailable imported/context authority, return an explicit dependency blocker; do not invent acceptance.
3. **Repair namespace and signature semantics together.** Keep all physical declarations while separating value/type/constructor/label/class/class-type/module-type lookup. Preserve nested and abstract module-type declarations, apply constraints to the selected signature view, implement substitutions without exporting removed names, and predeclare recursive signature exports. Both complete certificate paths must select the correct outer values in the new namespace pairs and agree on the retained abstract, substitution and recursive-signature obligations.
4. **Close the admitted Dune cases, preserve the external block.** Retain quoted atom boundaries and ordered argv, locate unsupported syntax in original bytes, and enumerate missing import/context obligations independently of application count. Replace the hard-coded member tables with accepted imported-signature evidence when available. Until the shared tool/profile/certificate/context inputs are accepted, keep M2/support/generated/copied/installed acceptance blocked and test the refusal; no migration-ledger or legacy-graph substitute.
5. **Keep the durable bounded gates.** Fix numbered-target help discovery; retain all R18–R28 gates and separately classified R14. Preserve the existing disputed assertions and report them honestly. Rerun the smallest affected compiler/Dune fixtures, all 67 strict-wire controls, tiny reproduction/refusal/receipt controls, checker independence, raw extension and byte boundaries. Record candidate/source hashes and obtain a fresh immutable Astra review before any heavy lease request.

This report grants no integration, Stage 0/M2 closure, later-stage qualification, assertion-change approval, push or deployment authority.

## Commands and immutable state

Exact collector argv, exits, timings and log paths are retained in `queue-results.json`; tiny compiler/Dune oracle subprocesses have 10–20 second limits. The queue's 55-second focused collector timeout resumed from saved completed cases and finished with exit 0. No individual compiler/Dune timeout remains unresolved. Representative exact commands:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 1250 python3 -u /tmp/karda-r27-astra-review-20260918/focused_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r27-astra-review-20260918/red_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 -u /tmp/karda-r27-astra-review-20260918/final_contract_on_base.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r27-astra-review-20260918/r8_r27_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 -u /tmp/karda-r27-astra-review-20260918/value_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r27-astra-review-20260918/source_r26_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r27-astra-review-20260918/source_r27_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 30 python3 -u /tmp/karda-r27-astra-review-20260918/source_r27_base_controls.py namespace
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r27-astra-review-20260918/dune_r27_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 15 python3 -u /tmp/karda-r27-astra-review-20260918/dune_r27_clean_compare.py
PYTHONDONTWRITEBYTECODE=1 timeout 40 python3 -u /tmp/karda-r27-astra-review-20260918/earlier_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 40 python3 -u /tmp/karda-r27-astra-review-20260918/earlier_base_controls.py
```

The collectors finish with exit 0 while recording the candidate refusals and defects described above. `make test-shared-boundary test-r27-red` ran with `PYTHONDONTWRITEBYTECODE=1 timeout 10` in the reviewer copy and exits 0. Candidate-side `make help`, `make -n check test-reproducibility test-r14`, ancestry and diff-whitespace checks are read-only and exit 0. No heavyweight Dune build, product corpus/mutation gate, production regeneration/reproduction/full checker, frontend build, integration, Lean or Blaster job ran.

All **276 candidate files** retain their bytes, sizes, inodes and mtimes; candidate HEAD and clean status remain unchanged. Held R14 retains SHA-256 `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e`. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. Both pre-existing untracked Cardano corpus goal/plan files retain their bytes and metadata. See `before.json` and `preservation-results.json`.

Only this report is committed in the controller repository with `git commit --only`. Nothing is pushed.
