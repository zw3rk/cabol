# Karda Stage 0 R25 — independent immutable review

**REJECT. Approval is not the sole blocker. Do not integrate this candidate or grant a heavy regeneration/reproduction lease.** R25 repairs the exact R24 signature-open/include cases and several Dune string/subtraction cases. All ten OCaml adapter/input combinations still accept false relationships. Three nearby signature cases expose hidden members with zero blockers. Dune parsing, expansion, context obligations and imported declaration selection remain incomplete. The held R14 assertion does not explain these defects.

Reviewed worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna`, branch `family/karda-stage0-r25-luna`, immutable HEAD `0bb03e380db00fd1429cfdd61f67f08d1dac01eb`, base `57ef606b506d9bb7b0735bd9707bae83aef46198`. Ancestry and `git diff --check 57ef606..0bb03e3` pass. Reviewed commits:

```text
374b410 test: characterize Karda Stage 0 R25 blockers
52c3c63 fix: authenticate Karda Stage 0 R25 edges
0bb03e3 fix: keep local helper ownership in R25 reachability
```

Authority: global/project instructions, the locked five-language migration goal, Phase 8 authority, Stage 0 work orders, the shared OCaml host-evidence design, and the complete [R24 rejection](../karda-stage0-r24-astra-2026-09-18/REVIEW.md). No applicable `CONTEXT.md` was found. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller entry HEAD was `d842c269cf31c1130f699716d2d57cb79450bec8` on `integration/four-language-completion-20260908`.

Every executable probe ran in reviewer-owned copies under `/tmp/karda-r25-astra-review-20260918`, using Nix-provided OCaml `5.3.0` and Dune `3.18.2`. Preserved collectors were inspected, copied, retargeted and rerun. New compiler/Dune controls test adjacent syntax independently. The candidate has no workspace root; Dune results below come from tiny isolated projects with explicit `dune-project` files. No result from a missing candidate workspace is counted as a product failure or success.

**1. All ten adapters still accept false execution or import relationships.** The authentic runner exits 0 with `PASS source-bound R8 controls=9`. All ten authentic OCaml metadata controls pass. The 130-case metadata matrix retains exactly 12 acceptances: ten authentic controls and harmless reversals of empty/single-element module lists. Missing metadata, substituted declarations, wrong hashes and wrong suite values remain refused.

All 110 preserved comment/string/local-fake-module substitutions are refused. The exact 43-case R24 adapter matrix is now refused, as are the 19 exact R22 relationship cases. This does not establish the required relationships. Moving the required terms from a suite label into an assertion message makes new dead branches and unused helpers pass. The new 37-case matrix has 35 acceptances, and three further compiler-valid cases cover the two located-client adapters and migration. Together they prove false acceptance in every combination:

| Adapter/input | Confirmed false relationship |
| --- | --- |
| Located client, `mode-and-local-call-control` | Separately compiled no-op `Cabol_karda.Surface`; unrelated helper and declaration names satisfy the control |
| Located client, `located-client-exact-bytes` | Same no-op imported implementation accepted |
| GEN3 | No runner; constant-false branch; unused same-named local helper; external fake assertion; disconnected compiler result |
| GEN5, GEN7, GEN10, GEN11 | No runner; constant-false branch; unused same-named local helper; external fake assertion |
| Installed source-truth client | No-op writer and no-op command helper; raw client string never written, compiled or run |
| Migration | Separately compiled no-op `Cabol_karda.Karda.Surface`; identity `compile` accepted |
| FC05/06 | No runner; constant-false branch; unused same-named local helper |

The following exact selected source is accepted. Its sequential OUnit executable exits 0 with one passing test while the mock compiler raises if called:

```ocaml
open OUnit2
module Surface = Cabol_karda.Surface
let other () = let test () = assert_equal ~msg:"gen3 compile assert" () (Surface.compile_auto "x") in ignore test
let test _ = ()
let suite = "gen3 compile assert" >::: ["test" >:: test]
let () = run_test_tt_main suite
```

Thirteen additional controls pass the **same complete source bytes**, including the runner, to both the adapter and executable oracle: dead branches and same-named dead helpers in all six GEN/FC05–06 inputs, plus the installed-client specimen. All 13 are accepted, compile, and exit 0 under `-runner sequential` without calling the compiler. This does not depend on omitting the runner from the checked source.

[AST ownership](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/independent_scope.ml:587) records a function name, not a declaration identity. At [characterize_r8.py:514](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/characterize_r8.py:514), same-spelled owners share one call bucket across lexical scopes. Every suite constructor supplies roots without proof that the runner selects it. Branch truth is not tracked. A line/indentation fallback also remains. The special compiler/assertion relationship gate still applies only to GEN3.

The newly called [result-flow helper](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/characterize_r8.py:607) uses a multiline regular expression that can cross later definitions. `let unrelated = true`, followed by an unused compiler helper, is sufficient for a later `assert_bool ... unrelated` to claim compiler-result flow. Public import trust still terminates at `Cabol_karda.`, `Cabol_backend.` and `Cabol_kernel.` spellings. `Fake.assert_equal` from a separately compiled no-op module remains accepted. Neither imported declaration identity nor assertion identity is authenticated.

The installed adapter now accepts `let write_text _ _ _ = ()` and `let run_capture _ = ()`. Its selected test calls `write_text "source" "source" client_source`, `run_capture compile_cmd` and `run_capture out_exe`, where both command values are `"true"`. The raw client text contains the expected two source names and compiler spellings. The complete program with a real OUnit runner passes the adapter and execution oracle and creates no client. [The new check](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/characterize_r8.py:634) tests those identifier/literal spellings; it does not establish writer implementation, channel, bytes, destination, compiler argv, installed imports, executable or command-result edges.

The unchanged Dune R8 adapter also still accepts `(tests (names fake))`, a nonexistent copy input and an unrelated generation action.

Direct replacement-source adapters isolate the claimed semantic relationship. They do not claim to bypass the complete runner's frozen source hash. A correct host hash does not establish these missing relationships.

Evidence: `r8-r22-results.json`, `r8-new-results.json`, `r8-r23-results.json`, `r8-r24-results.json`, `r8-r25-results.json`, `r8-r25b-results.json`, `r8-r25c-results.json`, `r8-r25d-results.json`, `r8-metadata-results.json`, `r8-extra-results.json`, `r8-adjacent-results.json`, `r8-module-results.json`, `r8-runner-results.json`. Replacement sources, assertions, compiler argv/diagnostics and executable outcomes are retained in those records.

**2. Signature environments still select older outer declarations.** All twelve R24 signature-open/include, structure-open/include and alias controls now have the correct paired resolutions. All 104 preserved source fixtures completed; only the two earlier `open struct` cases changed their application resolutions, correctly. Their checker invocations all exit 0; that records acceptance of the supplied evidence, not absence of semantic obligations. R25 puts concrete module-type declarations into the declaration table. It does not complete the source-ordered signature namespace.

Both complete certificate paths accept this program with zero blocking obligations:

```ocaml
module M = struct module type S = sig val hidden : int -> int end end
module X : sig
  module M : sig module type S = sig val f : int -> int end end
  open M
  module N : S
end = struct
  module M = struct module type S = sig val f : int -> int end end
  module N = struct let f x = x let hidden x = x end
end
let v = X.N.hidden 1
```

OCaml rejects specifically `X.N.hidden`. The paired `X.N.f` program compiles, but both certificate paths leave that call unresolved. Replacing `open M; module N : S` with `module N : M.S` has the same wrong positive/negative result. The signature's `Psig_module` registers exports but returns the unchanged environment at [semantic.ml:425](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/semantic.ml:425); the independent walker repeats this error. Later lookups select the earlier outer `M`.

A third pair uses `module type S := sig val f : int -> int end` inside a signature while an outer `S` exposes `hidden`. Both paths again accept `X.N.hidden` with zero blockers and leave valid `X.N.f` unresolved. `Psig_modtypesubst` is still discarded. Moving the signature module into an `include sig ... end` repairs the local-module pair, which independently confirms the missing declaration-introduction edge. Empty named/structure opens also retain a spurious semantic open obligation despite being valid OCaml.

Evidence: `source-r24-results.json`, `source-r25-results.json`, and the preserved `source-results.json`. The new ten compiler-paired fixtures include the three exact false-positive/false-negative pairs, the include pair, and empty opens. The hidden-member errors occur at the final reference, not at an invalid earlier duplicate declaration.

**3. Dune contexts still disagree with Dune and the OCaml compiler.** Decimal `\010` now decodes correctly, quoted flag subtraction works, and the reported longer single-subtraction sequences are repaired. Exact bare unknown-variable formulas now disable compilation. Other forms remain unsound:

| Input | Dune/OCaml oracle | Producer/checker |
| --- | --- | --- |
| Bare or quoted `true` / `false` | Valid Boolean conditions | Complete context rejected by checker |
| `(<> "%{profile}" dev)` | Disabled | Enabled, zero blockers |
| Quoted or embedded `%{unknown}` compared with itself | Located unknown-variable error | Enabled, zero blockers |
| `"a\10"` / `"a\1"` | Unterminated decimal escape error | Decoded as valid decimal bytes; equality accepted with zero blockers |
| `"a\x0a"` or backslash-newline continuation | Valid decoded strings | Valid enabled equality treated as invalid/disabled |
| Invalid or unknown-variable formula with no source application | Located Dune error | Checker accepts zero blocking obligations |
| Unknown variable in flags | Located Dune error | Dropped or kept as a literal, enabled with zero blockers |
| Flat `(flags -nopervasives -w -32)` | All three tokens retained | Producer retains only the last; checker rejects context |
| `(:standard \ -nopervasives \ -w A)` | Valid; inherited `-nopervasives` removed | Falls back to inherited flags and retains `-nopervasives` |
| `-open List -open Option` | `compare` selects `Stdlib.Option.compare` | `prelude:compare`, zero blockers |
| `-open Option -open List` | `compare` selects `Stdlib.List.compare` | Same incorrect prelude binding |
| `-nopervasives -open Stdlib` | `ignore` available | Disabled-prelude obligation |

The independent `_forms` parser still drops top-level atoms. Quoted and embedded variable expansion is absent. The decoder accepts fewer than three decimal digits and does not cover admitted hexadecimal/continued strings. Unsupported flags and formula errors do not reliably enter the graph's blocking-obligation table. Multiple subtraction operators are still rejected internally despite being accepted by the installed Dune parser. The actual [producer resolution path](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r25-luna/scope_graph.py:327) and checker still use a prelude-name table instead of applying ordered opens to authenticated selected declarations.

The `compilation_enabled` provenance guard is a useful refusal boundary, not support-closure completion. Included and nested-included `-nopervasives` environments still leave `ignore` bound to the prelude, with only generic include obligations. Included compilation stanzas and copied compilation units remain unclosed. The valid existing-source fallback case now passes checking but remains disabled with two blockers; the valid absent generated-output case still raises a generation traceback. Existing generated-target conflicts remain blocked. Ancestor/local inheritance, empty-first-profile and the previously repaired single-subtraction controls retain their tested behavior. None proves the required generated/copied/installed command closure.

Evidence: `dune-results.json`, `dune-oracle-results.json`, `dune-closure-results.json`, `dune-r23-oracle-results.json`, `dune-r23-closure-results.json`, `dune-r24-closure-results.json`, `dune-r24-open-results.json`, `dune-r24-atom-results.json`, and `dune-r25-results.json`. Every Dune oracle uses only `dune describe rules -j 1 --root <tiny-project>`. Compiler oracles use actual ordered flags with `ocamlc -dtypedtree -i`.

**4. Focused gates, preserved boundaries and held assertions.** R18–R25 has **36 passes out of 38 tests**: R18 5/7; R19 6/6; R20 5/5; R21 5/5; R22 4/4; R23 4/4; R24 3/3; R25 4/4. The wider focused selection has **58 passes and three failures**.

Two pre-existing R18 assertions newly fail. `test_r18_red.py:55` requires that the declaration table contain no `S`; R25 now records module-type declarations as requested. Its separate scope-resolution assertions need to remain preserved. `test_r18_red.py:108` expects an unauthenticated generated-source context to have compilation enabled; R25's provenance guard disables it. That synthetic fixture also contains an invalid standalone `enabled_if` stanza and is not a valid Dune oracle. These observations do not authorize expectation edits or convert the failing gates into passes. Present any proposed expectation correction separately with compiler-valid paired controls.

The held `test_r14_red.py:49` assertion remains unchanged. Its `val f` is an instance variable; the compiler/executable control establishes method result `2` versus outer-function result `1`. The implementation's instance-variable binding is correct. The proposed expectation edit remains unapplied and unapproved.

R25 adds documented R24/R25 Make targets and connects both to `check`. `make -n check test-reproducibility` still omits R14 and R16–R23 focused gates. Named targets remain absent for R16, R17, R22 and R23; existing R18–R21 targets are not dependencies of `check`. Reproduction still does not forward `REPO` as `SOURCE_REPO`.

The required shared host-evidence certificate is still not consumed: `test_shared.py` runs the migration-ledger test. The retained production reproduction receipt still says `complete: false`. Ten seal hashes remain stale and `checker_applications.ml` is absent from the seal. Historical artifacts are not R25 acceptance evidence.

All remaining physical/replay boundaries pass their bounded controls:

- One-file Git reproduction completes two fresh OCaml builds/analyses. All 16 negative variants preserve the prior receipt. Eight extra replay negatives and all 67 direct strict-wire controls are refused. Non-Git input produces neither a traceback nor Git `fatal:` output.
- All three raw walkers exclude executable extension payload applications in five expression/structure/type/class-field/class-type-field controls. The wider source corpus retains semantic extension obligations and non-executable attribute boundaries.
- Poisoning the reviewer copy's producer semantic source, executable and stamp, physical walker and analyzer leaves the baseline independent checker successful. No bytes, size, inode or mtime changes during checking. It reconstructs through its own temporary semantic/raw walkers. Runtime independence is preserved; agreement still contains the shared semantic defects above.
- All ten byte-range controls preserve the preceding valid member call and locate the exact rejected member span, including UTF-8, astral characters and unusual line separators.

Evidence: `reproduction-results.json`, `reproduction-extra-results.json`, `strict-wire-results.json`, `raw-extension-results.json`, `independence-results.json`, `byte-results.json`, `r14-results.json`, `source-r24-comparison.json`, and `final-results.json`. Production evidence was not regenerated or repaired.

**Smallest R26 package.** Freeze one bounded package that:

1. Uses authenticated selected declaration identities and real AST control/value edges in all ten adapters. Prove runner-to-suite-to-test/helper execution, compiler input/result/assertion flow, and writer/bytes/file/installed compile/run/result edges. Remove owner-name collisions, regex flow, label substitutes, public-module spelling trust and indentation fallback. Preserve authentic controls and all old/new relationship negatives.
2. Introduces every signature namespace declaration in source order; handles opens, includes, aliases, substitutions, constraints and scope exit. Add the three compiler-paired signature counterexamples, preserve repaired R24 cases and do not drop module-type declaration records to satisfy the old absence assertion.
3. Implements the admitted Dune lexical/expansion/ordered-set semantics and counted unsupported-context obligations, then applies effective flags to authenticated imported declarations. Complete required support/generated/copied/installed contexts before claiming that dependency closed. Keep the exact tiny Dune and typed-tree oracles.
4. Wires durable focused Make targets and explicit source-repository reproduction, preserves independent checker/raw/replay boundaries, and leaves held assertions unchanged pending any separately approved correction.

Obtain a fresh immutable Astra review before requesting a heavy lease. This report grants no integration, M2/Stage 0 closure, later-stage qualification, assertion-change approval, push or deployment authority.

**Commands and preservation.** The bounded preserved collectors ran through `replay_queue.py` under `timeout 1500`; each collector has `timeout 55`, and individual compiler/Dune calls have their own 10–20 second limits. Completed cases survive aggregate timeouts and only unfinished cases resume. Every preserved collector completes with exit 0 while recording the refusals and defects above. Aggregate timeouts in the focused/source/adapter collectors resumed from saved cases; no individual timeout remains unresolved. Exact argv, exit statuses, sources, diagnostics and receipts are retained in the evidence directory. All Python calls set `PYTHONDONTWRITEBYTECODE=1`.

Additional commands include:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r25-astra-review-20260918/source_r25_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r25-astra-review-20260918/dune_r25_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r25-astra-review-20260918/r8_r25_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r25-astra-review-20260918/r8_r25b_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r25-astra-review-20260918/r8_r25b_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 25 python3 -u /tmp/karda-r25-astra-review-20260918/r8_r25c_controls.py
PYTHONDONTWRITEBYTECODE=1 timeout 55 python3 -u /tmp/karda-r25-astra-review-20260918/r8_r25d_controls.py
git diff --check 57ef606..0bb03e3
make -n check test-reproducibility
```

No Dune build, production census/regeneration/reproduction/full checker, full mutation/corpus/integration gate, frontend build, Lean or Blaster job ran. No heavy lease was requested or used. No candidate assertion was edited.

All **274 candidate files** retain identical bytes, sizes, inodes and mtimes; no file was added. Candidate HEAD and clean status remain unchanged. The held R14 test is byte-identical. The protected ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size `11628007`, inode `233350408` and mtime_ns `1789392383807807861`. It was neither edited nor staged. Both pre-existing untracked Cardano corpus goal/plan files retain their bytes and metadata. Preservation records are `before.json` and `preservation-results.json`.

Only this report is committed on the controller branch with `git commit --only`. Nothing was pushed.
