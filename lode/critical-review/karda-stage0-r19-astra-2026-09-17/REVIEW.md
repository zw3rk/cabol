# Karda Stage 0 R19 — independent bounded review

**REJECT. Do not grant the heavy regeneration/reproduction lease.** R19 repairs the exact R18 module-type alias capture and self-shadowing cases, ordinary attribute exclusion, and the missing source-manifest authentication. It still accepts unrelated R8 meanings, now fails an authentic R8 control, and cannot verify its own new Dune resolution outcomes. Module-type namespace confusion and extension handling remain unsound. No integration chain is accepted.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna`, branch `family/karda-stage0-r19-luna`, HEAD `035ec11701f01f146e275b44e734ee0be54d04c5`. Base: `265624cad42199b04fd3714dd906f174ccf6283e`. Rejected candidate chain:

```text
bd733885b072a2c6735e3c86bc2466563932d8e4  test: add Karda Stage 0 R19 blocker controls
bcdf139eb1250b78823afc40cf2d0064acf8637e  fix: close Karda Stage 0 R19 blockers
dcda38423ba02a8bd157467a5456a55e1dfa57db  refactor: expose bounded Karda R19 controls
035ec11701f01f146e275b44e734ee0be54d04c5  fix: keep manifest refusal controls quiet
```

This review applies the project instructions, locked five-language migration goal, Phase 8 Karda authority, Stage 0 work orders, [shared host-evidence design](../shared-ocaml-host-evidence-foundation-design-astra-2026-09-15/REVIEW.md), and [R18 rejection](../karda-stage0-r18-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found. Source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. The controller began at `f2d5d21c182d199bbfd225fdcef587db1b0e73b3`, with the preserved dirty ledger and two unrelated untracked campaign files. Executable probes used reviewer-owned copies under `/tmp/karda-r19-astra-review-20260917`; OCaml was `5.3.0`, Dune `3.18.2`.

## Repairs confirmed

- Full tiny producer/checker certificates now agree with OCaml for R18's nested alias pair: `T` retains the outer `S`, `M.f` binds, and `M.hidden` remains an obligation. The valid `module type S = S` self-shadowing case terminates and binds the outer type. Longer alias chains and `module type of` capture have paired controls. Earlier inner-signature and repeated-local-module repairs remain intact.
- All 110 R18 adapter substitutes now fail: plain/quoted/raw/nested-raw comments, unused ordinary/raw strings with `ignore`, `succ`, or `abs`, and the previous locally defined fake `Surface` calls. Twenty combined-identifier/unused-substring controls and the exact `_fake` suffix control also fail.
- Ordinary, nested expression, and structure attribute payloads no longer add applications. Full tiny certificates pass; the real call outside each attribute remains present.
- Missing copy inputs, missing includes, and missing generated outputs/recipes now make the full tiny checker refuse Dune provenance.
- A real tiny Git fixture completes two fresh compiler builds and analyses. Changing either manifest pin, a source SHA, path hash, row OID/size, row coverage, application span hash, or application projection is refused. All refused variants preserve the pre-existing receipt. The controller contains the frozen authority commit; the tool repository does not.
- Ten diagnostic controls retain exact UTF-8 byte ranges for the rejected member and do not damage the preceding valid call. They cover ASCII, non-ASCII text, Unicode line/paragraph separators, U+0085, escaped newline, form feed, vertical tab, carriage return, and an astral character.

## Blocker 1 — R8 still matches names and words rather than executable relationships

The authentic runner exits **1**:

```text
FAIL located-client-exact-bytes: missing executable OCaml term: source_map_v3
```

The frozen client contains `ignore art.Artifacts.source_map_v3` at line 145. The new identifier projection drops the field name in [independent_scope.ml:201](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/independent_scope.ml:201). Both the original manifest and the declaration-deleted variant fail at this same point. Empty Dune assertions are separately refused.

The opposite error remains. Each of these compiler-valid GEN3 substitutes is accepted:

```ocaml
let () = print_endline "gen3 compile assert"
```

```ocaml
let gen3_local x=x
let compile_local x=x
let assert_local x=x
let value = assert_local (compile_local (gen3_local true))
```

```ocaml
let words = "gen3 compile assert"
let use words = print_endline words
let () = use "unrelated"
```

The last case's required string is unused. The parameter shadows `words`, but the new string-alias table retains the outer string. A tagged raw string behaves the same way. A locally defined `>:::` identity operator with the string `"xgen3x_xcompilex_xassertx"` is also accepted, despite containing only substrings and no assertions.

Using each adapter's actual frozen assertion object:

| Substitute | Incorrect acceptances |
| --- | ---: |
| Required words passed only to `print_endline` | 7/10 |
| Same words in a tagged raw string passed to `print_endline` | 7/10 |
| Unrelated function with a first-class module parameter named `Surface`, inert required declarations, and printed words | 9/10 |

All substitutes in this table compile. The first two rows pass all five GEN inputs, installed-client, and FC05/06. The third also passes both located-client adapters: a caller-supplied module parameter is accepted as the public `Surface` API solely from its spelling. The migration adapter is the one refusal in that row.

[characterize_r8.py:204](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/characterize_r8.py:204) still accepts arbitrary argument literals/identifiers, callee prefixes, and unbound API spellings. The suffix check explicitly rejects `_fake` but accepts `_local`; its adjacent comment claims a source-literal requirement that the branch does not enforce. [independent_scope.ml:150](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/independent_scope.ml:150) resolves string aliases by name without the needed shadowing rules. Adding more excluded function names cannot establish the required source/value/call/assertion relation.

The Dune R8 adapter still accepts the exact R18 false substitute:

```lisp
(tests (names fake))
(copy_files# /nonexistent)
(rule (target fabricated.ml) (action (echo unrelated)))
```

These direct adapter controls isolate semantic checking from the outer frozen-source hash check. They do not claim that modified source bytes evade the runner's hash gate. The semantic adapters themselves remain unproved.

## Blocker 2 — Dune outcome/schema regression and incomplete effective contexts

R19 creates `disabled-context` and `disabled-prelude` outcomes, but [check_scope.py:628](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/check_scope.py:628) does not admit either enum. Thus the exact direct `-nopervasives`, literal `enabled_if false`, dependency-only, and absent-selected-stanza certificates all fail with:

```text
FAIL: resolution-kind enum
```

The supplied R19 Dune test calls `checker_resolution` directly and therefore misses this full-certificate failure. The outcome must retain a precise obligation and survive the complete checker.

Effective context errors also remain:

```lisp
(env (_ (flags (:standard -nopervasives))))
(library (name actual) (modules probe))
```

For `let v = ignore 1`, both reconstructions still bind `prelude:ignore`, retain zero blockers, and the full tiny checker passes. Independently, bounded `dune describe rules -j 1` includes `-nopervasives` in the actual compiler rule, and `ocamlc -nopervasives -i` rejects `ignore`.

`(enabled_if (= 1 0))` is likewise treated as enabled and passes with zero blockers. Dune's independent rule description has no OCaml compilation rules for that library. A literal disabled stanza containing no application also has zero blockers, showing that the new context handling is attached only to application resolution.

Generated provenance is still not a derivation proof. The checker accepts a library compiling a physical `probe.ml` alongside `(rule (target probe.ml) (action (echo unrelated)))`, and labels its provenance authenticated merely from existing bytes and a nonempty action. Dune itself refuses the fixture with `Multiple rules generated for _build/default/probe.ml`. The retained generated-target text obligation does not justify the positive authenticated flag or valid compilation context. Missing copy inputs are now refused, but copy/glob/include closure, effective ancestor/environment flags, generated output derivations, and installed-command contexts are not established by this change.

## Blocker 3 — module and module-type namespaces are still confused

This complete source produces a certificate accepted by the full tiny checker with **zero blockers**:

```ocaml
module S = struct let hidden x=x end
module M : S = struct let hidden x=x end
let v = M.hidden 1
```

OCaml rejects the annotation with `Unbound module type "S"`. Both reconstructions fall back from a missing `Pmty_ident` to a same-named ordinary module: [semantic.ml:283](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/semantic.ml:283) and [independent_scope.ml:278](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/independent_scope.ml:278). The alias repair must preserve namespace identity as well as declaration-time capture.

Valid qualified `A.S` and signature-local module-type declarations still lose their exports. In particular, `module M : sig module type S = sig val f : int -> int end module N : S end = ...; M.N.f 1` compiles, but the certificate marks `M.N.f` unresolved. `Psig_modtype` is skipped instead of extending the signature environment. Its hidden-member counterpart is correctly refused. These are independent positive/negative compiler controls.

The previously recorded class/self/unpacked-module binder gaps, duplicate logical or-pattern binding, false `M.f` non-application obligation, and false `open struct end` obligation remain in fresh tiny certificates. The accepted Stage 0 work order also still requires consumption of an accepted versioned shared host-evidence certificate. R19 continues to supply its local producer/checker implementations; it does not close that architectural dependency.

## Blocker 4 — extension payloads cross the application boundary

The attribute repair is real, but the new independent walker still uses default extension traversal. Both `let v = [%unknown f 1]` and `[%%unknown let v = f 1]` contribute an application from inside the unexpanded payload. Their full tiny certificates pass, with a generic missing-name obligation rather than an exact unsupported-extension obligation.

More decisively:

```ocaml
let f x=x
[%%unknown let v = 1]
```

produces zero applications and **zero blocking obligations**, and the full checker accepts it. OCaml rejects the uninterpreted extension. [checker_applications.ml:45](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/checker_applications.ml:45), the producer raw walkers, and both semantic reconstructions need one consistent boundary: payload calls are not executable evidence before expansion; the unexpanded construct itself remains an exact blocker. Skipping an attribute callback alone does not implement that rule.

## Blocker 5 — reproduction remains permissive and is not consistently quiet

The new Git row/pin/hash authentication repairs all exact R18 mutations. The independent one-file fixture uses the real selected path `src/karda/probe.ml`, manually constructed Git row/application expectations, and real subprocesses. Only the fixture root, independently chosen commit, and source repository are substituted; no build or analyzer result is mocked.

Of 17 variants, the authentic case and an application manifest with **`"count": true`** both emit `complete: true` and `source_bound: true`. [reproduce.py:92](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r19-luna/reproduce.py:92) relies on Python equality, where `True == 1`, rather than strict wire types. Reject malformed manifest types before comparing or archiving.

A nonexistent source directory and a Git repository missing the pin produce controlled refusals. An existing non-Git directory still emits Git's fatal diagnostic and a Python traceback because `main` performs its own unguarded `rev-parse` before the guarded helper. `applications: [null]` and `rows: null` also produce tracebacks. They preserve the prior receipt, but do not meet the requested quiet fail-closed behavior.

The supplied R19 mutation test gives the helper the tool repository, which lacks the authority pin; its non-pin mutations can therefore fail before reaching the mutated field. It has no valid baseline. Retain the real tiny paired fixture instead of relying on that refusal alone.

Reproduction remains a physical application replay, not a complete scope/checker/R8/seal replay. The Make target still does not forward `REPO`; any future authorized production run must explicitly set `SOURCE_REPO=/Users/angerman/Projects/zw3rk/cabol`. Retained candidate artifacts remain historical: the receipt says `complete: false`, the stored resolver names R15, eight sealed tool hashes are stale, and the new walker/test are unsealed. No artifact was regenerated for this review.

## Independence, commands, and limits

The checker passes a full tiny certificate after poisoning the copied producer's semantic source, executable and stamp, plus `independent.ml` and `analyzer.ml`. Before/after file hashes, sizes, inodes and mtimes are identical across checking. This confirms the earlier independence and read-only repair; shared blind spots above are still correctness failures.

The focused result is **35 passes and one failure**. All six R19, seven R18, six R17, and eight R16 controls pass. The remaining selected R15/R14 controls preserve the old R14 failure whose assertion expects an outer value where OCaml binds the object instance variable. That test was not changed or used to reject the correct binding. Two initial test-collector working-directory errors were corrected in the reviewer harness and rerun successfully; no candidate test was edited.

With `E=/tmp/karda-r19-astra-review-20260917`, all Python commands used `PYTHONDONTWRITEBYTECODE=1`:

```sh
timeout 55 python3 -u "$E/focused_controls.py"
timeout 45 python3 -u "$E/focused_controls.py"       # resume, corrected collector cwd
timeout 55 python3 -u "$E/source_controls.py"        # three bounded batches
timeout 45 python3 -u "$E/source_controls.py"        # six additional adjacent cases
timeout 55 python3 -u "$E/dune_controls.py"
timeout 55 python3 -u "$E/r8_extra_controls.py"
timeout 50 python3 -u "$E/r8_extra_controls.py"      # resume remaining cases
timeout 35 python3 -u "$E/r8_identifier_controls.py"
timeout 50 python3 -u "$E/r8_relationship_controls.py"
timeout 30 python3 -u "$E/r8_package_controls.py"
timeout 15 python3 -u "$E/r8_shadow_controls.py"
timeout 55 python3 -u "$E/r8_runner_controls.py"
timeout 50 python3 -u "$E/reproduction_control.py"
timeout 20 python3 -u "$E/independence_controls.py"
timeout 30 python3 -u "$E/byte_controls.py"
```

The first focused batch, first two source batches, and first extra-adapter batch reached their aggregate wall-clock limits and resumed from completed cases. No individual compiler/control timeout remains unresolved. The completed collectors exit 0 while retaining the expected refusals and the authentic R8 failure in their result records. The four tiny Dune oracle commands are recorded verbatim in `dune-oracle-results.json`; each uses `dune describe rules -j 1 --root <isolated-fixture>` with a 15-second subprocess bound. They describe rules only; no Dune build ran. The separate compiler refusal uses a 10-second bound.

Evidence includes 49 source/compiler/full-certificate cases, 15 Dune certificates, 178 OCaml adapter relationship/substitute probes, ten byte-range controls, 17 real tiny reproduction variants, and read-only independence. `git diff --check 265624c..035ec11` exits 0. `make -n test-r19-red check test-reproducibility` confirms that the new target exists but `check` still excludes R16–R19 and R14.

No production physical census, full scope checker, full mutation suite, corpus/integration gate, frontend build, Lean/Blaster job, production archive, or heavy reproduction ran. There is **no accepted integration chain and no heavy lease**. Fix the full-certificate/schema failures, executable R8 relationships, effective context and derivation proof, module-type namespace/signature handling, extension obligations, and reproduction input validation; then obtain another immutable bounded review. This report grants no M2, Stage 0, or later-stage closure.

## Preservation and evidence

All **268 candidate files** retain their bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean Git status are unchanged. The protected dirty ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408`, and mtime_ns `1789392383807807861`. It was not changed or staged. Only this report is committed. Nothing was pushed.

Evidence remains in `/tmp/karda-r19-astra-review-20260917`. `final-results.json` records collector/result hashes and the preservation snapshot; `source-results.json`, `dune-results.json`, `dune-oracle-results.json`, `r8-relationship-results.json`, `r8-package-results.json`, `r8-shadow-results.json`, `r8-runner-results.json`, and `reproduction-results.json` retain the exact counterexamples and subprocess outputs.
