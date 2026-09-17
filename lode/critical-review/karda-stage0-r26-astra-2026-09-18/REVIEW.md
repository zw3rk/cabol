# Karda Stage 0 R26 — independent immutable review

**REJECT. Approval is not the sole blocker. Do not integrate this candidate or grant a heavy regeneration/reproduction lease.** R26 repairs the three exact R25 signature counterexamples, local owner-name collisions, several Dune lexical cases, and explicit source-repository forwarding. All ten OCaml adapter/input combinations still accept false relationships. Nearby abstract/signature-constraint cases expose hidden members with zero blockers. Imported-open evidence now invents declarations from the last module spelling. Quoted Dune expansion and unsupported flags remain unsound. The held R14 assertion does not explain these defects.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna`, branch `family/karda-stage0-r26-luna`, immutable HEAD `2320a2eb68602293879909ab174bd325bad12990`, base `0bb03e380db00fd1429cfdd61f67f08d1dac01eb`. Ancestry and `git diff --check 0bb03e3..2320a2e` pass. Reviewed commits:

```text
c9aa061 test: characterize Karda Stage 0 R26 blockers
6d79d30 test: correct R26 ordered-set control
c38c2af fix: close Karda Stage 0 R26 identity and context edges
2320a2e fix: authenticate Karda suite execution edges
```

Authority: global/project instructions, the locked five-language migration goal, Phase 8 authority, Stage 0 work orders, shared OCaml host-evidence design, and the complete [R25 rejection](../karda-stage0-r25-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller entry HEAD was `d0594c558118527b68494ef0ec871e2192268917` on `integration/four-language-completion-20260908`.

Every executable probe used reviewer-owned copies under `/tmp/karda-r26-astra-review-20260918`, with Nix-provided OCaml `5.3.0` and Dune `3.18.2`. Preserved collectors were inspected, copied, retargeted and rerun; new source, execution and Dune controls test adjacent cases. Tiny Dune projects have explicit workspace roots. No missing candidate workspace was treated as product success or failure.

**1. Declaration IDs do not yet establish execution, value flow or imports.** The authentic runner exits 0 with `PASS source-bound R8 controls=9`. All ten authentic OCaml metadata controls pass. The 130-case metadata matrix retains only those ten controls and harmless reversals of empty/single-element module lists. All 110 preserved comment/string/local-fake-module substitutions are refused. The exact 19-case R22 and 43-case R24 matrices are refused.

R26 changes ownership from a function spelling to a declaration ID and removes the active indentation fallback. The old range helpers remain unused. This repairs the six same-named dead-helper cases, and the exact GEN3 multiline-regex result-flow case is now refused. These are real improvements, but the R25 message-bearing matrix still accepts 27 of 37 cases: missing runners, constant-false branches, external fake assertions, disconnected results in GEN5/7/10/11, and sources with harmless suite-label changes. The three preserved located-client/migration external-module specimens still pass. Of the 13 R25 specimens that submit the same complete source to the adapter and executable oracle, six dead-branch cases remain accepted and execute successfully without calling the fail-fast mock compiler.

New R26 controls show the remaining execution defect in **all six GEN/FC05–06 inputs**. Every complete source compiles and passes a real sequential OUnit runner in each of three variants:

- The runner selects a different suite, while the unselected suite contains the compiler/assertion calls.
- The compiler occurs in a constant-false branch inside an expression whose result is unrelated `true`.
- The selected test passes the compiler/assertion helper to `ignore`, without invoking it.

All **18** are accepted. For example, the selected GEN3 source is:

```ocaml
open OUnit2
module Surface = Cabol_karda.Surface
let test _ =
  let unrelated = ((if false then ignore (Surface.compile_auto "x")); true) in
  assert_bool "gen3 compile assert" unrelated
let suite = "gen3 compile assert" >::: ["test" >:: test]
let () = run_test_tt_main suite
```

The separately compiled mock `Surface.compile_auto` raises if invoked. The executable exits 0 with one passing test. This is not an adapter-only omission of the runner.

[Reachability](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/characterize_r8.py:532) still roots every `>:::` constructor, without authenticating a runner selecting it. It follows every function identifier appearing in argument subtrees as if called; `ignore helper` therefore executes the helper in the model. Branches are traversed unconditionally. The new [binding-source table](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/independent_scope.ml:718) associates every descendant application with the enclosing binding, including applications in discarded/dead expressions. That is not a value edge. The [assertion check](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/characterize_r8.py:585) also accepts source-range containment. It remains special to GEN3. A compiler-valid GEN3 pair additionally shows a false refusal: direct result assertion passes, but introducing `let alias = compiled` causes `compiler result does not reach the executed assertion`, while both executables pass.

Imports remain based on [regular-expression module aliases and public-name prefixes](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/characterize_r8.py:242). The new `callee_member_id` is emitted but never consumed by the adapter. Both located-client adapters still accept a separately compiled no-op `Cabol_karda.Surface`; migration still accepts a separately compiled no-op `Cabol_karda.Karda.Surface` and an identity `compile`. An absent local assertion/module ID still counts as a native assertion, so `Fake.assert_equal` from a separate no-op module passes. A new complete executable pair compares expected `true` with the mock compiler's `false`: both sources are accepted, the real OUnit assertion fails with exit 1, and substituting the separately compiled no-op assertion passes with exit 0. Assertion-message terms still substitute for the claimed semantic relationships. A selected host digest does not authenticate its imported compiler or assertion declaration.

The installed adapter refuses the exact old no-op writer, but both new complete programs pass:

- `write_text` really opens an unrelated file, writes `""`, flushes and closes it; it discards the client bytes and destination arguments.
- Those same I/O names are local no-op functions, and `write_text` calls them.

In both cases, `run_capture` ignores its argument and executes `Sys.command "true"`. `compile_cmd` is `"not a compiler command"`; `out_exe` is `"nonexistent-client-executable"`. The raw string has the expected client/compiler spellings but is never compiled or run. Both real OUnit executables exit 0. The first produces only a zero-byte unrelated file; neither creates the client. The [writer gate](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/characterize_r8.py:626) checks the presence of I/O callee spellings inside a helper body. It proves neither selected I/O identities nor channel, bytes, destination, argv, installed imports, executable or result edges.

Thus all ten combinations remain affected: two located-client inputs, five GEN inputs, installed source-truth, migration, and FC05/06. The unchanged Dune R8 adapter still accepts `(tests (names fake))`, a nonexistent copy source, and an unrelated generation action. These replacement-source probes isolate adapter relationships; they do not claim to bypass the full runner's frozen host hash.

Evidence: `r8-r22-results.json`, `r8-new-results.json`, `r8-r23-results.json`, `r8-r24-results.json`, `r8-r25-results.json`, `r8-r25b-results.json`, `r8-r25c-results.json`, `r8-r25d-results.json`, `r8-r26-results.json`, `r8-r26-alias-results.json`, `r8-r26-assertion-results.json`, `r8-extra-results.json`, `r8-adjacent-results.json`, `r8-module-results.json`, `r8-metadata-results.json`, and `r8-runner-results.json`.

**2. Signature namespace reconstruction remains incomplete.** The three exact R25 positive/negative pairs now resolve correctly, as does their include variant. R24 signature-open/include, structure-open/include and alias controls remain repaired. All 104 preserved source fixtures and all 12 R24 fixtures complete with checker exit 0 and unchanged application resolutions. The only resolution changes in the ten R25 fixtures are the six repaired members of the three exact pairs. Checker exit 0 validates the supplied evidence; it does not erase reported obligations.

Both complete certificate paths still accept the following source with **zero blocking obligations**:

```ocaml
module type S = sig val hidden : int -> int end
module X : sig
  module type S
  module N : S
end = struct
  module type S = sig val f : int -> int end
  module N = struct let f x = x let hidden x = x end
end
let v = X.N.hidden 1
```

OCaml rejects the final reference because `X.N` is abstract. The paired concrete `S` exposing `hidden` compiles and is correctly bound. [Both walkers still discard an abstract `Psig_modtype`](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/semantic.ml:441), allowing the earlier outer `S` to remain visible.

The nearby `with module type` pair is also unsound:

```ocaml
module type T = sig val hidden : int -> int end
module type S = sig module type T module N : T end
module X : S with module type T = sig val f : int -> int end = struct
  module type T = sig val f : int -> int end
  module N = struct let f x = x let hidden x = x end
end
let v = X.N.hidden 1
```

The checker accepts with zero blockers, while OCaml rejects specifically `X.N.hidden`. Replacing the final member with `f` compiles, but both evidence paths leave it unresolved. [The constraint walker ignores `Pmty_with` constraints](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/semantic.ml:405).

A valid destructive module substitution followed by `module N : module type of Alias` is unresolved by the producer and rejected by the checker with `FAIL: module environment src/probe.ml`. The producer reuses the target module without introducing the alias name; the independent walker creates another module record. A valid recursive signature's `X.A.f` is also unresolved because the new recursive-group environment still contains empty exports. The destructive substitution scope-exit control correctly restores the outer module type. Valid empty named/structure opens still receive a spurious open obligation. Source review also confirms that type, constructor, label, class and class-type signature declarations remain omitted; this is not the required complete namespace model.

Evidence: `source-r24-results.json`, `source-r25-results.json`, `source-r26-results.json`, `source-results.json`, and `source-comparison.json`. The new eleven signature probes retain exact source, compiler output, graph and checker results. Compiler rejections cited above occur at the final reference, not at an invalid earlier declaration.

**3. Dune lexical and imported-context evidence remains unsound.** R26 repairs bare/quoted Boolean atoms, exact three-digit decimal escapes, hexadecimal escapes, line continuations, unquoted embedded unknown-variable refusal, flat flag vectors, and the tested repeated-subtraction forms. Invalid formula obligations are now counted even when the OCaml source has no application. These repairs do not close expansion or flag obligations:

| Input | Independent oracle | Producer/checker |
| --- | --- | --- |
| `(= "%{profile}" dev)` | Enabled | Disabled |
| `(<> "%{profile}" dev)` | Disabled | Enabled, zero blockers |
| `(= "%{unknown}" "%{unknown}")` | Located unknown-variable error | Enabled, zero blockers |
| Bare, quoted or embedded unknown variable in flags | Located Dune error | Dropped or retained literally, enabled, zero blockers |
| `-open List`, then `ignore` | `Stdlib.ignore` | Invented `dune-open:List:ignore`, zero blockers |
| `-open DoesNotExist`, then `ignore` | Compiler rejects missing module | Invented `dune-open:DoesNotExist:ignore`, zero blockers |
| `-open List -open Option`, then `map` | `Stdlib.Option.map` | Unresolved |
| `-open Seq -open Option`, then `fold_left` | Falls back to `Stdlib.Seq.fold_left` | Unresolved |

Quoted atoms return directly from the decoder before variable expansion. Flag evaluation does not propagate unsupported syntax into counted obligations. The new [producer import branch](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/scope_graph.py:327) and [checker branch](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r26-luna/check_scope.py:835) simply select `opened[-1]` for any prelude-table name. They neither load authenticated interface declarations nor test module membership or fallback. The exact R25 ordered `compare` examples and `-nopervasives -open Stdlib` now get the expected module spelling, but that is not a declaration proof. The negative `-nopervasives -open List` case is also accepted even though OCaml rejects the open before reading the source.

Support closure remains incomplete. Included and nested-included `-nopervasives` environments still leave `ignore` bound to the prelude and retain only a generic include obligation. Included compilation stanzas and copied compilation units remain disabled/unclosed. The valid existing-source fallback case still has two blockers; the valid absent generated-output case still raises a generation traceback. An existing generated-target conflict is blocked. Ancestor/local inheritance, empty-first-profile and repaired subtraction controls retain their tested behavior. These results do not establish required generated/copied/installed command contexts.

Evidence: all retained `dune*-results.json` collections, especially `dune-r24-closure-results.json`, `dune-r24-open-results.json`, `dune-r24-atom-results.json`, `dune-r25-results.json`, and new `dune-r26-open-results.json`. Dune oracles use only `dune describe rules -j 1 --root <tiny-project>`. Imported-name oracles use actual ordered flags with `ocamlc -dtypedtree -i`. No product Dune build ran.

**4. Test contract, durable gates and preserved boundaries.** R18–R26 has **40 passes out of 42 tests**: R18 5/7; R19 6/6; R20 5/5; R21 5/5; R22 4/4; R23 4/4; R24 3/3; R25 4/4; R26 4/4. The wider focused selection has **62 passes and three failures**.

The original R26 red commit has **three passes and one failure before the fixes**. Its only failing test compares producer/checker Dune formula statuses; it does not independently assert all correct formula meanings. The execution, signature and purported counted-obligation tests already pass at the rejected R25 base. The signature test uses the tiny compiler-rejection wrapper, and its first two cases do not preserve the shadowing outer `M` from the actual R25 counterexamples. The obligation test checks only disabled/status helpers, not the emitted obligation table. Green results from these tests therefore do not cover the claimed repairs. Commit `6d79d30` also includes checker implementation changes as well as the ordered-set expectation correction. No reviewer edited a candidate assertion.

The two existing R18 failures remain: `test_r18_red.py:55` expects the declaration table to omit module-type `S`, and `test_r18_red.py:108` expects an unauthenticated generated context to be enabled. The separate scope assertions must remain preserved. Their reported mismatch with the new declaration/provenance model does not authorize expectation edits. The held `test_r14_red.py:49` is unchanged; its `val f` is an instance variable. The retained compiler/executable pair again establishes method result `2` versus outer-function result `1`. Its proposed expectation correction remains unapplied and unapproved.

R26 adds a documented `test-r26-red` dependency of `check`, and `test-reproducibility` now explicitly forwards `REPO` as `SOURCE_REPO`. `make -n check test-reproducibility` still omits R14 and R16–R23. Named targets remain absent for R16, R17, R22 and R23; R18–R21 targets remain outside `check`. The required shared host-evidence certificate is still not consumed: `test_shared.py` runs the migration-ledger test. The retained reproduction receipt still says `complete: false`; ten seal hashes remain stale and `checker_applications.ml` is absent from the seal. These retained artifacts are not R26 acceptance evidence.

The remaining physical/replay boundaries pass their bounded controls:

- One-file Git reproduction completes two fresh OCaml builds/analyses. All 16 negative variants and eight extra replay negatives are refused while preserving the prior receipt. All 67 direct strict-wire controls are refused. Non-Git reproduction input produces neither a traceback nor Git `fatal:` output.
- All three raw walkers exclude extension-payload applications in the five expression/structure/type/class-field/class-type-field controls. The wider source fixtures retain exact semantic extension obligations and non-executable attribute boundaries.
- Poisoning the reviewer copy's producer semantic source, executable, stamp, physical walker and analyzer leaves the baseline independent checker successful. No bytes, size, inode or mtime changes during checking. It reconstructs through its own temporary semantic/raw walkers. Runtime independence is preserved; shared semantic defects remain as described above.
- All ten byte-range controls preserve the preceding valid member call and locate the exact rejected member span, including UTF-8, astral characters and unusual line separators.

Evidence: `reproduction-results.json`, `reproduction-extra-results.json`, `strict-wire-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `r14-results.json`, `r14-outer-results.json`, `r26-red-results.json`, `focused-results.json`, `seal-status.json`, and the report's assertion audit in `final-results.json`. Production evidence was not regenerated or repaired.

**Frozen R27 scope.** Preserve R26 as the rejected base specimen. The next task-qualified package must cover these five bounded obligations:

1. **Red-test integrity.** Add a new paired R27 contract containing the exact retained R25 failures and all new R26 execution, alias, signature and Dune cases above. Run each assertion independently against immutable R26 and record the expected red failure. Check selected declarations, execution/value edges and complete obligation tables against compiler/Dune oracles; producer/checker agreement is insufficient. Positive controls must include the ten authentic adapters, direct/aliased compiler results, concrete/abstract module-type distinctions, valid substitutions/recursive signatures, and correct imported-member fallback. Preserve every existing assertion, especially held R14 and the disputed R18 assertions; do not silently rewrite R26 tests to claim a red history.
2. **Adapter identities and edges.** In `characterize_r8.py` and its source-evidence producer, authenticate runner → selected suite → selected test/helper execution for all six GEN/FC05–06 inputs. Distinguish passing a function from invoking it, dead branches from executable paths, and discarded applications from result dependencies. Authenticate compiler/assertion imports in all ten inputs. Prove writer implementation/channel/bytes/destination, compile argv/installed imports, executable/run/result edges for installed clients. Remove regex, spelling, label, containment and owner-name substitutes from these decisions. Retain all old/new negatives and the value-alias positive.
3. **Complete signature environments.** In the paired source/checker boundary, introduce every namespace declaration in source order, including abstract module types. Preserve scope exit, alias capture and include/open order. Implement destructive substitution and recursive signature views consistently, and apply `with` constraints. The exact three R25 pairs and new abstract/constraint/substitution/recursive cases must pass both complete certificate paths with the correct selected declarations or exact obligations.
4. **Dune and shared-certificate dependency.** Implement the admitted quoted/unquoted expansion and ordered-set grammar with source-located unsupported formula/flag obligations independent of application count. Resolve flags/opens through authenticated imported signatures with actual member lookup and fallback. Close required includes/support, generated/copy and installed command contexts. The work order must name the accepted shared host-evidence tool version, authority profile, certificate and context inputs consumed by the lane. `test_shared.py` must exercise that boundary, not the migration-ledger test. If that shared acceptance/input is unavailable, record it as an explicit dependency and keep M2/context acceptance blocked; retained legacy source graphs cannot substitute for it.
5. **Durable driver and preservation.** Add self-documenting named R16/R17/R22/R23/R27 targets and wire every required focused R18–R27 gate into the driver, with the held R14 gate visible and separately classified. Preserve explicit `SOURCE_REPO`, the 67 strict-wire controls, tiny reproduction/receipt preservation, checker independence, raw extension boundaries, byte ranges, candidate/source hashes and the protected ledger. Run only the smallest authorized checks in reviewer/candidate copies. No production regeneration or heavy lease follows from green local tests alone.

The controller must freeze the R27 work order and exact write ACL around those source/checker, adapter, new-test and Make/shared-boundary seams. This report does not authorize existing-test edits or shared-foundation acceptance. Obtain a fresh independent immutable Astra review before requesting any heavy lease.
This report grants no integration, M2/Stage 0 closure, later-stage qualification, assertion-change approval, push or deployment authority.

**Commands and preservation.** The retained collectors ran through `replay_queue.py` under `timeout 1500`; each collector has `timeout 55`, and individual compiler/Dune calls have their own 10–20 second limits. All collectors complete with exit 0 while recording the refusals and defects above. Aggregate timeouts in focused, adapter and source collections resumed from saved cases; no individual timeout remains unresolved. Exact sources, argv, diagnostics and receipts remain in the evidence directory. Python probes set `PYTHONDONTWRITEBYTECODE=1`.

Additional bounded commands:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 1500 python3 -u /tmp/karda-r26-astra-review-20260918/replay_queue.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r26-astra-review-20260918/red_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r26-astra-review-20260918/source_r26_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r26-astra-review-20260918/dune_r26_open_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r26-astra-review-20260918/r8_r26_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 -u /tmp/karda-r26-astra-review-20260918/r8_r26_alias_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 -u /tmp/karda-r26-astra-review-20260918/r8_r26_assertion_controls.py
git diff --check 0bb03e3..2320a2e
make -n check test-reproducibility
```

No Dune build, production census/regeneration/reproduction/full checker, full mutation/corpus/integration gate, frontend build, Lean or Blaster job ran. No heavy lease was requested or used. The preceding source collections are bounded standalone compiler fixtures, not the product corpus.

All **275 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status remain unchanged. Held R14 is byte-identical with SHA-256 `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e`. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither edited nor staged. Both pre-existing untracked Cardano corpus goal/plan files retain their bytes and metadata. Preservation records are `before.json` and `preservation-results.json`.

Only this report is committed on the controller branch with `git commit --only`. Nothing was pushed.
