# Karda Stage 0 R20 — independent bounded review

**REJECT. Do not grant the heavy regeneration/reproduction lease. No integration chain is accepted.** R20 repairs several exact R19 cases, including the authentic R8 field access, the new resolution enums, ordinary-module/module-type confusion, expression/structure extension obligations, and Boolean reproduction counts. Adjacent compiler-controlled cases still prove unsound R8 relationships, signature visibility, extension coverage, Dune contexts, and reproduction wire validation.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna`, branch `family/karda-stage0-r20-luna`, HEAD `ffc7b1421bf608292b69f8f4d5e81270ec8f75ed`. Base: `035ec11701f01f146e275b44e734ee0be54d04c5`. The rejected candidate chain is:

```text
ded7f57f6277c352713ab5f9ffb799cb037eb4a6  test: add Karda Stage 0 R20 blocker controls
3f1482389b619f0d6ddffb31c070b2dec232d53d  fix: close Karda Stage 0 R20 blockers
98e12a951d8573dcf01f729940459bf8ba71a50c  refactor: bind effective Dune context identity
ffc7b1421bf608292b69f8f4d5e81270ec8f75ed  fix: reject value aliases as R8 modules
```

This review applies the global/project instructions, locked five-language migration goal, Phase 8 Karda authority, Stage 0 work orders, shared host-evidence design, and [R19 rejection](../karda-stage0-r19-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found. The frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. The controller started at `ac3bcafd9bfd54d2a368d34fabc245ae92ee28b3`, with the protected dirty ledger and the two unrelated untracked corpus goal/plan files. All executable controls ran in reviewer-owned copies under `/tmp/karda-r20-astra-review-20260917`, using OCaml `5.3.0` and Dune `3.18.2`.

## Repairs confirmed

- The authentic frozen R8 runner now exits 0 with `PASS source-bound R8 controls=9`. `source_map_v3` field access and the authentic generated-client strings are accepted. Empty Dune stanza assertions remain refused.
- All 110 earlier comment, unused-string, raw-string, and locally defined fake-module substitutes fail. R19's printed ordinary/raw words, shadowed string parameters, `_local` identities, and caller-supplied `Surface` module parameters also fail. These are real compiler-valid controls, using each adapter's frozen assertion object.
- Complete tiny certificates now accept `disabled-context` and `disabled-prelude` records with their obligations. Direct `-nopervasives`, the same-file wildcard environment form, literal `enabled_if false`, the exact `(= 1 0)` condition, dependency-only ownership, and absent selected stanzas no longer fail at the enum validator. Missing copy/include inputs and conflicting generated-source rules are refused.
- An ordinary `module S` no longer supplies a `module type S` constraint. The simple signature-local alias positive resolves; its hidden-member negative has an obligation. The prior nested alias capture, self-shadowing, `module type of`, and inner-signature controls retain their expected results.
- Expression and structure extensions now contribute no application from their payload and retain an exact `extension` obligation, including the formerly empty-blocker `[%%unknown let v = 1]` case. Ordinary, nested, structure, and type attributes remain outside executable applications.
- A real one-file Git fixture completes two fresh compiler builds and analyses. Both wrong pins, source/path/span hashes, row OID/size/coverage mutations, changed application projections, Boolean counts, null application rows, and null scope rows refuse completion and preserve the previous receipt. Malformed/non-Git inputs no longer produce Python tracebacks.
- Ten UTF-8/compiler-diagnostic controls retain the exact rejected-member byte range while keeping the preceding valid call bound.

## Blocker 1 — R8 still accepts names and inert text as executable relationships

The repair adds exclusions and allowed suffixes in [characterize_r8.py:207](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/characterize_r8.py:207). It still does not establish a source → compiler call → result → assertion relation. Each of these compiler-valid GEN3 substitutes is accepted:

```ocaml
let gen3 x=x
let compile x=x
let assert_helper x=x
let value = assert_helper (compile (gen3 true))
```

```ocaml
let gen3=1
let compile=1
let assert_valid x=x
let value = assert_valid (abs gen3 + abs compile)
```

The first has only identity functions; the second has neither compilation nor an assertion. `_helper`, `assert_equal`, and shadowed `assert_bool` substitutes pass. In contrast, a real nested native `assert (compile (gen3 true))` is reported as `missing executable OCaml term: assert`; `Pexp_assert` is walked but is not recognized as assertion evidence.

An empty genuine OUnit suite is also enough:

```ocaml
open OUnit2
let suite = "gen3 compile assert" >::: []
```

With each input's required words, this passes all five GEN inputs and FC05/06. Each fixture compiles with `ocamlfind ocamlc -package ounit2 -i`; none contains a test assertion or product call.

Both located-client adapters accept a fake public module hidden behind a first-class unpack:

```ocaml
module type Api = sig
  val compile_auto : string -> unit
  val compile_located : string -> unit
end
module Surface = (val (module struct
  let compile_auto _=()
  let compile_located _=()
end : Api))
```

The full fixture adds inert required declarations, calls these fake methods with the required literals/identifiers, reads a local record's `source_map_v3` field, and constructs an empty OUnit suite. It compiles and both adapters return success. The migration adapter accepts the corresponding `Karda.Surface` fake plus an unrelated `Sys.command "true"`. The R8 checker ignores the unpack obligation and never authenticates these API identities.

The installed-client adapter accepts an unused raw OCaml string passed to a local identity function `hold`. Its payload defines a fake `compile_located`, passes local `fc01_source`/`fc05_source` strings through it, and prints the two installed-client labels. The nested source is never written, compiled, or executed. [characterize_r8.py:285](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/characterize_r8.py:285) parses any multiline `let` string carried by a non-excluded application, then treats its names and prints as evidence. The simpler unused nested GEN3 fake also passes.

These controls cover false acceptances for all ten OCaml adapter input/assertion combinations. They isolate adapter semantics; they do not claim modified source bytes evade the runner's frozen hash check. The authentic runner also still accepts a manifest with all `declarations` fields removed. The exact old Dune substitute remains accepted by its R8 adapter:

```lisp
(tests (names fake))
(copy_files# /nonexistent)
(rule (target fabricated.ml) (action (echo unrelated)))
```

The full scope checker now refuses missing copy provenance; the R8 adapter itself still claims success from stanza shapes alone.

## Blocker 2 — signature-local module types are visible before declaration

Both reconstructions pre-seed every signature-local module type before traversing the signature: [semantic.ml:304](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/semantic.ml:304), [independent_scope.ml:345](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/independent_scope.ml:345). This changes source-order visibility.

```ocaml
module type S = sig val f : int -> int end
module M : sig
  module N : S
  module type S = sig val hidden : int -> int end
end = struct
  module type S = sig val hidden : int -> int end
  module N = struct let f x=x let hidden x=x end
end
let value = M.N.hidden 1
```

OCaml rejects `M.N.hidden`: `N` uses the earlier outer signature. Both reconstructions instead bind it, and the complete checker accepts the certificate with **zero blocking obligations**. Changing only the call to `M.N.f 1` makes OCaml accept, while the certificate incorrectly marks that call unresolved. Removing the outer `S` also produces a checker-accepted, zero-blocker certificate despite OCaml's unbound module-type error at the forward reference.

Qualified module-type exports remain incomplete. Both valid `module M : A.S` and a later `module N : M.S` after a signature-local export compile but retain unresolved valid calls. Adding qualified string comparison did not preserve the module-type export environment. The earlier class/self/unpacked-module and non-application obligation gaps remain; this package still does not consume the accepted versioned shared host-evidence certificate required by its work order.

## Blocker 3 — extension exclusion covers only two syntax positions

Each following compiler-rejected source produces a complete certificate accepted with **zero applications and zero blocking obligations**:

```ocaml
type t = [%unknown]
let [%unknown] = 0
module M = [%unknown]
module type S = [%unknown]
module type S = sig [%%unknown] end
class c = [%unknown]
```

These are six separate fixtures, not one combined source. Adding `f 1` payloads in type, pattern, module, or signature extensions leaks those calls back into the application census. The retained obligation is a generic missing semantic record rather than the exact unsupported extension.

[checker_applications.ml:64](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/checker_applications.ml:64) and `independent.ml` skip only expression and structure extensions; their other default traversal callbacks still descend into extension payloads. Both semantic walkers explicitly discard several other extension constructors without obligations. Further, the original `analyzer.ml` used for physical reproduction was not updated: fresh builds still count payload applications inside expression/structure extensions that the new independent/checker walkers omit. One consistent boundary is required across all walkers and syntax positions.

## Blocker 4 — Dune facts still disagree with Dune

Full tiny certificates and independent `dune describe rules -j 1` controls establish:

| Input | Actual Dune behavior | Accepted certificate behavior |
| --- | --- | --- |
| `(enabled_if (= 2 1))` or `(enabled_if (not true))` | No compilation rule | Enabled; local call bound; zero blockers |
| Literal disabled stanza with no application | No compilation rule | Zero blockers |
| Ancestor `env` adds `-nopervasives` | Compiler command includes flag | No effective flag; `ignore` bound; zero blockers |
| Included file adds that environment flag | Compiler command includes flag | `ignore` bound; only a generic include-support obligation |
| `env (release ...)`, default dev profile | Flag absent | Prelude disabled anyway |
| `flags (:standard \\ -nopervasives)` | Flag absent | Prelude disabled anyway |
| Existing source plus a generated rule with `(mode fallback)` | Valid compilation rule from existing source | Checker refuses Dune support provenance |

[scope_graph.py:578](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/scope_graph.py:578) and [check_scope.py:276](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/check_scope.py:276) recognize a short list of literal false strings rather than the effective condition. Environment/profile selection, ordered-set subtraction, ancestor inheritance, and include expansion are not reconstructed. Binding their output into a digest authenticates the same incorrect facts.

The generated-rule fix makes authentication impossible for any generated target: a missing output fails, while an existing output also fails through `candidate.exists()`. This correctly catches the exact duplicate-rule negative, but rejects the valid fallback positive and supplies no generated-output derivation path. A real existing copy input passes; missing copy inputs fail. Those pairs do not establish copy/generated/installed-command closure.

## Blocker 5 — reproduction wire validation is still permissive

The strict Boolean-count repair is real. The real tiny replay nevertheless emits **`complete: true` and `source_bound: true`** for each of:

- a Git row's byte size changed from an integer to the equal float;
- an application's `callee_end` changed to the equal float;
- an argument end offset changed to the equal float;
- duplicate JSON count keys ending in `"count": true, "count": 1`.

`validate_manifests` checks only selected wire types, compares other numeric values with Python equality, and uses ordinary `json.loads`. The final candidate/application comparison also uses permissive equality. Reject malformed records and duplicate keys before archiving, building, or publishing completion.

Existing non-Git input now produces a controlled Python refusal, but [reproduce.py:141](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r20-luna/reproduce.py:141) still emits Git's `fatal: not a git repository` diagnostic before it. The new test only checks the absence of `Traceback`, so it does not establish the requested quiet behavior. All rejected real-fixture variants preserve the prior receipt.

The supplied R20 Boolean-count test still invokes the helper with the tool repository, which lacks the authority pin; it can fail before reaching count validation. The independent valid baseline above reaches the real count check. Reproduction remains an application replay rather than complete scope/checker/R8/seal reproduction. The Make target still does not forward `REPO`; an eventual authorized production run must explicitly set `SOURCE_REPO=/Users/angerman/Projects/zw3rk/cabol`.

## Independence, commands, and limits

The complete tiny checker still succeeds after poisoning the copied producer semantic source, executable, stamp, physical walker, and analyzer. Checking changes no file bytes, sizes, inodes, or mtimes. This confirms runtime producer/checker independence and read-only verification; matching independent blind spots above remain correctness failures.

The focused selection gives **40 passes and one failure**. All five R20 controls pass. The one failure is the preserved R14 object-instance-variable assertion already identified by R19 as inconsistent with OCaml; no test was changed, and this correct binding was not used to reject R20.

The completed evidence includes 64 source/compiler/full-certificate fixtures, 22 Dune certificates plus four support-closure pairs, twelve Dune rule-description oracles, ten byte-range controls, 25 real tiny reproduction variants, and R8 baseline/substitute/relationship controls. With `E=/tmp/karda-r20-astra-review-20260917`, Python controls used `PYTHONDONTWRITEBYTECODE=1`:

```sh
timeout 55 python3 -u "$E/focused_controls.py"       # resumed with 30s and 25s bounds
timeout 55 python3 -u "$E/source_controls.py"        # four batches; final 20s resume
timeout 55 python3 -u "$E/dune_controls.py"          # final 40s resume
timeout 30 python3 -u "$E/dune_oracle_controls.py"
timeout 30 python3 -u "$E/dune_closure_controls.py"
timeout 55 python3 -u "$E/r8_relationship_controls.py"
timeout 40 python3 -u "$E/r8_adjacent_controls.py"
timeout 45 python3 -u "$E/r8_extra_controls.py"      # resumed with 30s and 20s bounds
timeout 20 python3 -u "$E/r8_module_controls.py"
timeout 15 python3 -u "$E/r8_shadow_controls.py"
timeout 30 python3 -u "$E/r8_identifier_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py"     # final 30s resume
timeout 40 python3 -u "$E/reproduction_control.py"
timeout 30 python3 -u "$E/reproduction_extra_controls.py"
timeout 15 python3 -u "$E/raw_extension_controls.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 30 python3 -u "$E/byte_controls.py"
```

Collectors preserve completed cases before their aggregate bound. Resumed collectors finish with exit 0 while retaining expected rejections and defects in JSON; no individual compiler/control timeout remains unresolved. Every tiny compiler/Dune subprocess has its own bound. Dune describes rules only; no Dune build ran. `git diff --check 035ec11..ffc7b14` exits 0. `make -n test-r20-red check test-reproducibility` confirms that `check` still omits R14 and R16–R20.

No production physical census, full scope checker, full mutation suite, corpus/integration gate, frontend build, Lean/Blaster job, production archive, or heavy reproduction ran. The stored artifacts remain historical: receipt `complete: false`, an R15 resolver label, nine stale sealed file hashes, and an unsealed checker walker. No artifact was regenerated in the candidate. These are not acceptance evidence for R20.

**Required next step:** repair the executable relationships, source-order module-type environment, exhaustive extension boundary, effective Dune semantics/derivations, and strict reproduction input validation, then obtain another immutable bounded review. This report grants no heavy lease, integration approval, M2 closure, Stage 0 closure, or later-stage qualification.

## Preservation

All **269 candidate files** retain identical bytes, sizes, inodes, and mtimes; no file was added. Candidate HEAD and clean status are unchanged. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408`, and mtime_ns `1789392383807807861`. It was neither changed nor staged. Only this report is committed, using `git commit --only`. Nothing was pushed.

Reviewer scripts, exact sources, full subprocess output, manifests, receipts, and preservation snapshots remain under `/tmp/karda-r20-astra-review-20260917`. The `*-results.json` files retain the counterexamples and commands; `final-results.json` records their hashes and the final preservation check.
