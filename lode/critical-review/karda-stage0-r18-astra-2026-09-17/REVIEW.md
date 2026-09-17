# Karda Stage 0 R18 — independent bounded review

**REJECT. Do not grant the heavy regeneration/reproduction lease.** R18 fixes the exact R17 inner-signature and repeated-local-module cases, the Unicode line mapping, and the source-repository selection seam. It still authenticates compiler-rejected hidden members, accepts non-executable R8 substitutes, and leaves required Dune contexts unproved. Its new independent application walker introduces an attribute-boundary regression. Reproduction accepts mismatched source manifests as complete.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna`, branch `family/karda-stage0-r18-luna`, HEAD `265624cad42199b04fd3714dd906f174ccf6283e`. Base: `4831cbfeda6d00a4afd0402d3e98d84efee0380e`. Exact candidate chain:

```text
56dff201b7ed54615df6aaf6a7b68102a3c210f7  test: add Karda Stage 0 R18 red controls
205e7a8c967ea204ce12b953eb9d83da96f7ac0c  fix: close Karda Stage 0 R18 lexical and evidence blockers
0a73f3e32bd9d56ed3586fd580d3fae74db7061e  refactor: authenticate Karda R18 contexts independently
265624cad42199b04fd3714dd906f174ccf6283e  fix: require executable R8 terms from parsed source
```

The review applies the project instructions, locked five-language migration goal, Phase 8 Karda authority, Stage 0 work orders, [shared host-evidence design](../shared-ocaml-host-evidence-foundation-design-astra-2026-09-15/REVIEW.md), and [R17 rejection](../karda-stage0-r17-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found along the working paths. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. The controller began this review at `01a3ea492473e158c21fd47dc09a81073629cfcf` on `integration/four-language-completion-20260908` with the preserved dirty ledger and two unrelated untracked campaign files. Executable probes used reviewer-owned copies under `/tmp/karda-r18-astra-review-20260917`; OCaml was `5.3.0`.

## Repairs confirmed

- The exact R17 inner `S` and repeated local `M` leaks now retain missing-member obligations. The valid outer-signature counterpart resolves correctly. Full tiny producer/checker certificates, not only helper results, establish this.
- Functor-parameter shadowing, outer/local/outer module scope, module-alias capture, nested signature exports, latest exports, ordinary methods, instance variables, and the type/value namespace controls retain the prior repairs.
- Twenty diagnostic controls cover ASCII, `é`, U+2028, U+0085, U+2029, form feed, vertical tab, carriage return, an astral character, and an escaped newline, separately inside strings and comments. Every reconstructed rejection range selects `M.missing`; none corrupts the preceding valid `M.f`. The original string U+2028 case now reports `[79,88)`, and U+0085 reports `[78,87)`. The compiler controls confirm the diagnostic bytes. A valid Unicode source also compiles and remains bound.
- All ten OCaml adapter inputs reject the original plain/quoted/raw comments or unused strings followed by `ignore ()`, and the prior `succ 1` substitutes. The combined-identifier attack is rejected. These repairs do not establish executable assertion semantics, as below.
- Hosts now retain a Dune context and digest that the checker separately reconstructs. Copy/generated edges and action text are included. The exact selected library and dependency-only cases still agree.
- `SOURCE_REPO` can select a source repository distinct from the tool directory. A real one-file Git reproduction completes two real builds and analyses; canonical results match while temporary-path provenance differs. A repository missing the trusted commit and a nonexistent directory are refused. Application-projection mismatch is refused without replacing the existing receipt.

## Blocker 1 — module-type aliases do not capture their lexical environment

This complete source still generates a certificate accepted by the full tiny checker with **zero blocking obligations**:

```ocaml
module type S = sig val f : int -> int end
module type T = S
module A = struct
  module type S = sig val hidden : int -> int end
  module M : T = struct let f x=x let hidden x=x end
  let v = M.hidden 1
end
```

OCaml rejects `M.hidden` as unbound. Replacing it with `M.f 1` compiles, but the certificate marks that valid call unresolved and the checker accepts the wrong classification. Both outcomes and the compiler Typedtree are retained in `source-results.json` under `signature_alias_nested_hidden` and `signature_alias_nested_good`.

The new persistent list stores the module-type AST without its definition environment: [semantic.ml:653](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna/semantic.ml:653), [independent_scope.ml:407](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna/independent_scope.ml:407). Expanding `T` resolves its `S` in the later caller environment, selecting `A.S`. Resolve the alias at declaration time or retain its lexical environment and exact module-type identity.

This valid self-shadowing variant exposes the same defect:

```ocaml
module type S = sig val f : int -> int end
module A = struct
  module type S = S
  module M : S = struct let f x=x end
  let v = M.f 1
end
```

OCaml accepts it. Production generation exceeds a 15-second per-probe bound; independent semantic reconstruction exceeds an 8-second bound. Both reviewer process groups were stopped. The self-reference must refer to the outer declaration, not recursively reopen its own unelaborated AST.

The previously reported adjacent gaps remain: qualified `A.S` loses a valid member; a top-level class method loses its outer function; object self and unpacked-module binders are absent; an or-pattern emits two declarations for one logical binding; `let v = M.f` gets a false missing-export obligation; and `let open struct end in 1` gets a false missing-open obligation. These all have fresh compiler and tiny certificate evidence. Two additional duplicate-module-type controls are explicitly rejected by OCaml as duplicate declarations; they are not the authority for the valid alias counterexample above.

The accepted work order requires a versioned consumer of the shared host-evidence foundation. R18 still supplies local producer/checker scope implementations; no accepted shared certificate and Karda adapter replaces them. This architecture requirement remains open.

## Blocker 2 — R8 still substitutes words and unrelated calls for assertions

The adapters now parse supplied bytes, but [characterize_r8.py:203](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna/characterize_r8.py:203) accepts declaration names, callee prefixes, arbitrary decoded string substrings, and lexical fallback text. `_has_meaningful_application` excludes only `ignore`, `Pervasives.ignore`, `succ`, and `pred`. An unrelated `abs` application is enough.

Each row below uses the actual frozen assertion object for all ten OCaml adapter inputs; all substitute sources compile successfully:

| Substitute | Incorrect acceptances |
| --- | ---: |
| Required words in an unused ordinary string, then `abs 1` | 7/10 |
| Required words in an unused tagged raw string, then `abs 1` | 7/10 |
| Required words as substrings in an unused string, then `abs 1` | 7/10 |
| Raw-string comment terminator attack, then `abs 1` | 6/10 |
| Nested raw-string comment terminator attack, then `abs 1` | 6/10 |
| Locally defined fake compile functions plus unused required words | 10/10 |

For GEN3, each of these is accepted despite containing no compile operation or assertion:

```ocaml
let unused = "gen3 compile assert"
let v = abs 1
```

```ocaml
(* {|*)|} gen3 compile assert *)
let v = abs 1
```

The raw and nested-raw attacks still fool `_executable_text`. Compiler-libs sees only the unrelated call, but the fallback allows the exposed comment words. The nested example is `(* outer (* {|*) *)|} gen3 compile assert *) *)`.

Callee prefixes also pass: local identity functions named `gen3_fake`, `compile_fake`, and `assert_fake`, called in a chain, satisfy GEN3 without any `Pexp_assert`. For the ten-adapter fake-call control, `Surface.compile_auto`, `Surface.compile_located`, and `Karda.Surface.compile_auto` are locally defined identity functions. Unused strings hold the required terms and the required declarations are inert. A separately declared function contains `Sys.command "true"`; it was typechecked, never executed. All ten adapters accept these unrelated meanings.

There is a new positive refusal: a real `assert (compile (gen3 true))` passes, but prefixing `let quote = '"'` makes it fail with `missing executable OCaml term: assert`. OCaml accepts both. The lexical projection mistakes the character literal's quote for a string delimiter; the AST record does not supply an assertion node to avoid that fallback.

The Dune adapter still accepts the exact R17 substitute:

```lisp
(tests (names fake))
(copy_files# /nonexistent)
(rule (target fabricated.ml) (action (echo unrelated)))
```

The authentic nine-control runner passes, and deleting all supplied declaration expectations also passes. Empty Dune assertions are refused. Direct adapter probes isolate semantic checking from the outer source hash; they do not claim that changed frozen source bytes bypass the runner's hash gate. The unresolved requirement is source-bound executable assertions and their resolved call/value/input relationships, not a longer unrelated-callee exclusion list.

## Blocker 3 — Dune context records do not establish effective compilation

All ten full tiny Dune certificates pass. In particular:

- `(flags -nopervasives)` still resolves `ignore` as `prelude:ignore`, with zero blockers. The independently run `ocamlc -nopervasives -i` rejects it.
- `(enabled_if false)` now records `disabled=true` and `compilation_enabled=false`, yet owns the file as `library:actual`, resolves its applications, and passes with zero blockers.
- Missing copy inputs, includes and generated targets retain zero-span text obligations. Their new edges contain the Dune stanza digest, literal path and action text, but no authenticated copy-source/generated-output bytes or replayed derivation. Generated-source ownership still selects the compiling library correctly; its input/action/output proof remains missing.

All three frozen Dune sources still match their manifest and controller Git blobs; both parsers agree on their 2, 1 and 34 stanzas. Hashing a reconstructed stanza context does not apply flags, expand and authenticate the support closure, or prove installed-client command contexts. Required contexts remain unproved under the shared design's explicit M2 gate. R18's context test checks producer/checker equality and field presence; it cannot detect their shared failure to enforce those fields.

## Blocker 4 — independent application enumeration crosses the metadata boundary

The checker now independently compiles `checker_applications.ml` and no longer imports `validate.independent_records`. Poisoning the copied producer's semantic source, executable and stamp, plus `independent.ml` and `analyzer.ml`, leaves the tiny checker passing. Checking changes no bytes, sizes, inodes or mtimes in that fixture. This is a real independence improvement.

However, the new [checker_applications.ml:45](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna/checker_applications.ml:45) uses `Ast_iterator.default_iterator` without the attribute exclusion used by the producer. This compiler-valid source produces one executable application, then fails checking:

```ocaml
let f x=x
let v=f 1
[@@@doc_sample f 4]
```

Result: `FAIL: missing application probe.ml:35`. Removing the attribute application, or replacing its payload with a Unicode string, passes. The existing `test_attribute_boundary.py` still passes because it exercises the old producer walker, not the new checker path. Add the metadata boundary to both independent traversals and retain a full certificate regression.

## Blocker 5 — reproduction does not authenticate its supplied source manifests

Read-only Git controls confirm that the controller contains the exact frozen commit and `src/karda/karda.ml`; the candidate tool repository does not. Explicit source-repository selection repairs the old archive-root bug. The Make target still runs only `python3 reproduce.py`, so a future authorized run must supply `SOURCE_REPO=/Users/angerman/Projects/zw3rk/cabol`; Make's `REPO` variable is not forwarded to this script.

The real tiny reproduction was then repeated with one change at a time:

| Mutation | Result |
| --- | --- |
| Source repository lacks the trusted commit | Refused; receipt preserved |
| Source directory does not exist | Refused; receipt preserved |
| Application projection differs | Refused; receipt preserved |
| `physical-scope.json` has an all-zero pin | **Accepted, complete/source_bound** |
| Selected source row has an all-zero SHA-256 | **Accepted, complete/source_bound** |
| `physical-applications.json` has an all-zero pin | **Accepted, complete/source_bound** |

The control sets only `ROOT`, `PIN`, and `SOURCE_REPO` to a reviewer-owned one-file Git fixture and changes its input manifests. It does not replace subprocesses or mock build/analyzer results. [reproduce.py:40](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r18-luna/reproduce.py:40) takes paths from the supplied scope, and the final comparison checks only the application projection. It never matches either supplied pin or selected source hash against the archive. Bind the manifests to the independently trusted source authority before emitting a completion receipt.

Reproduction still covers only physical applications, not complete scope certificates, checker acceptance, R8 semantics or the seal. Retained candidate artifacts remain historical: the receipt is incomplete, the stored resolver names R15, seven sealed tool hashes are stale, and the new walker/test are unsealed. They were deliberately not regenerated and do not qualify R18.

## Commands, outcomes and limits

All seven supplied R18 tests, all six R17 tests, and all eight R16 tests pass. Selected bounded R15/R14 controls bring the focused result to **29 passes and one failure**. The failure remains R14's incorrect expectation that an object instance-variable call binds the outer value; the compiler Typedtree selects the instance variable. The test was neither changed nor used to reject the corrected binding. The existing attribute test also passes, with the limitation above.

Collector commands used `E=/tmp/karda-r18-astra-review-20260917`; all Python calls set `PYTHONDONTWRITEBYTECODE=1`:

```sh
timeout 55 python3 -u "$E/source_controls.py"
timeout 55 python3 -u "$E/dune_controls.py"
timeout 55 python3 -u "$E/r8_extra_controls.py"
timeout 50 python3 -u "$E/r8_extra_controls.py"     # resume completed cases
timeout 35 python3 -u "$E/r8_identifier_controls.py"
timeout 40 python3 -u "$E/byte_controls.py"
timeout 35 python3 -u "$E/byte_comment_controls.py"
timeout 40 python3 -u "$E/lexical_controls.py"
timeout 45 python3 -u "$E/reproduction_control.py"
timeout 55 python3 -u "$E/focused_controls.py"
timeout 30 python3 -u "$E/focused_controls.py"      # resume completed cases
timeout 40 python3 -u "$E/extra_controls.py"
timeout 25 python3 -u "$E/paired_controls.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py"
```

The source collector ran in three batches: the first reached the aggregate 55-second bound; the second stopped at the self-shadow probe's 15-second timeout; the final collector records and safely kills that timeout and finishes. The R8 and focused collectors each reached an aggregate bound once, then resumed to completion. Other collectors exited 0 while retaining expected refusals in their result records. Independent self-shadow reconstruction separately reached its 8-second bound. No unrelated processes were signalled. Evidence covers 39 source/compiler cases, ten Dune certificates, 131 main/identifier adapter substitutes, eight lexical controls, twenty diagnostic controls, strict schema/range probes, read-only independence, and seven real tiny reproduction variants.

`git diff --check 4831cbf..HEAD` exits 0. `make -n check` still excludes R14, R16, R17 and R18. `make -n test-r14` does nothing; `test-r16-red` and `test-r17-red` have no rules. `test-r18-red` exists but is not a `check` dependency. Tests that invoke the production full checker or physical mutation suite were excluded under the review lease; their smallest permitted replacements are the retained tiny certificate/schema controls.

No production physical census, full scope checker, full mutation suite, corpus/integration gate, frontend/Dune/Lean build, production archive, or heavy reproduction gate ran. No heavy lease is granted; there is no accepted integration chain. Fix the lexical module-type capture, executable R8 relationships, context enforcement/provenance, independent metadata boundary, and manifest authentication, then obtain a fresh bounded review before scheduling regeneration. This report grants no integration, M2 closure, Stage 0 closure, or later-stage approval.

## Preservation and evidence

All **267 candidate files** retain their bytes, size, inode and mtime; no file was added. HEAD and clean Git status are unchanged. The protected dirty ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11628007, inode `233350408`, and mtime_ns `1789392383807807861`. It was not changed or staged. Only this report is committed. Nothing was pushed.

Evidence remains in `/tmp/karda-r18-astra-review-20260917`. `final-results.json` records collector/result hashes and the preservation snapshot. Main result hashes:

| Evidence | SHA-256 |
| --- | --- |
| `source-results.json` | `49ae94f6bf52e0691756ea04ebc0f9944bf842f3bb87ea4a1420d782e1ac4bb9` |
| `dune-results.json` | `f7e7287ec30fe575d2f475fd3bed4c5a2f83fb86d1cf98c4042c81b9e193b09c` |
| `r8-extra-results.json` | `529989259f3ea38356b17b8b6ff4ab215866414bc7488fe7b78ed08283f5e586` |
| `r8-identifier-results.json` | `cf435bd7f11b4ab8397cb54d4b0a1f2f8d049ca5a9a849dc1be2e5e3cfeba3ec` |
| `byte-results.json` | `72942b4e3b2020be6df73fa11a6fe43580f984883a6b41c1394d3ddae8d79a91` |
| `reproduction-results.json` | `e0f20718975df73b8aac233340f5f9564d9634e299a144ebd9dcb73c4a5533f6` |
| `focused-results.json` | `780049565a50e3977a945864a80e7a80c8cb1d3ea4fd11fa5a422600a5e26c67` |
| `independence-results.json` | `fe8985e2074b2155e0cfeb8f35b92b14e05c6bb03708759d32eb52ae88d592fc` |
