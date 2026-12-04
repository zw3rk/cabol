verdict: ACCEPT
# CardaLog identical-matrix lane — narrow fourth review
reviewer: gpt-6.1-sol (codex CLI; fourth round, narrow); author: grok-4.7

## scope

The sole R3 finding is resolved by the allowed conservative fallback. Reviewed exactly `git diff 037fab75f..HEAD` on `family/eq-cardalog`, HEAD `4b8c2f94eac2e7d4a7d0fbb6a9f39b7febe6ce41`: one commit, “share a record only when the prefix map is unchanged.” Its three files are `src/cardalog/locked_lower.ml`, `test/cardalog/boundary_id/cross_alias.clog`, and `test/cardalog/test_locked_fixture.ml`. Read `REVIEW-ID-R3.md`, the supplied author's report and relevant evidence, and the affected lowering code. Accepted points were not reopened. Rulings 9 and 16 remain applicable: each language retains its registered law beyond the fixture, and validity closure accepts only `Constr 0 []` or `Constr 1 []`.

Paths used below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cardalog-id4-probes"
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
O="$T/eq/cardalog/id2/bin-id1/cardalog"
N="$P/bin-final/cardalog"
B3="$T/eq/cardalog/id4/bin-id3/cardalog"
E=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

`N` is a byte-for-byte copy of the already-built final compiler at `$R/_build/install/default/bin/cardalog`. Every fresh script value check, matrix, trace, and cost result in this review uses **fixed evaluator `E` explicitly**. The defective historical PATH evaluator was not used. Fresh SHA256 provenance is in `P/provenance.json`:

| Artifact | SHA256 |
|---|---|
| Final compiler `N` | `1d169c2eed4fbaf3fa588bfbd728289b372b07148258a5f345e8e84c8fa18493` |
| Before-sharing compiler `O` | `06f6f139e2ce8c8dc05a3875b11daa4a0a38914fb3b4afbad1b2ad26c578f16a` |
| Round-3 compiler `B3` | `33e5c012920123706d31140bc3db671fbbbda652fe6d2c46f2deaa8c70cc4b14` |
| Fixed evaluator `E` | `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8` |

## the gate

At `locked_lower.ml:402–418`, `StringMap.equal binding_equal` compares map contents, including exact alias targets and binding representations/structural CPS terms; physical map identity is irrelevant, and any different or extra entry makes the gate fail. Line 523 then returns `None`, selecting ordinary clause-by-clause lowering at `:640–657`, whose `inline_clause` keeps `prefix.bound`, prefix tests, body, suffix, and continuation (`:659–672`). When the maps agree, the existing post-substitution checks still require the same scrutinee, constructor spine, common literals and typed variable sites, with exactly one zero-field fork and distinct tags (`:525–572`; shape comparison `:242–288`); each branch's `unify_var` retains repeated-variable equalities (`:593–616`). Each branch overlays the shared field bindings on that clause's prefix map (`:623–626`) and retains its prefix failure tests, body, suffix and continuation (`:595–603`), so no clause's literal, equality, binding or alias is discarded. In particular, `cross_alias` adds the `M -> N` alias during head unification (`locked_lower_common.ml:1341–1350`, `:1284–1289`) and now takes the ordinary path.

## probes

Ran `python3 -u "$P/adversarial.py"` and `python3 -u "$P/new_probes.py"`, each exit 0. These rerun the original six R2 and five R3 programs through the public compile route with `O` and `N`. All eleven compile exit 0 with both compilers; **all 226 verdict/kind pairs match under fixed `E`**, with no experiment errors. Raw compile argv, contexts, evaluator identity and results are in `P/adversarial-results.json` and `P/new-probes-results.json`.

| Earlier program | Equal pairs, fixed `E` |
|---|---:|
| `literal_endpoint` | 6 |
| `bindings` | 13 |
| `prefix_failure` | 13 |
| `shadow_values` | 16 |
| `different_shapes` | 15 |
| `backtracking` | 18 |
| `second_literal` | 29 |
| `cross_alias` | 29 |
| `three_alternatives` | 29 |
| `body_outputs` | 29 |
| `negated_prefix` | 29 |

`cross_alias` has 10 accept/unit and 19 reject/check rows with both compilers under fixed `E`, including both closure paths, unequal integer fields, closure tags 2/7/126, and malformed controls. Its previous final-compiler refusal is gone.

Tried exactly three new programs, all in `P/gate`:

| Program | Discriminator and result |
|---|---|
| `content_equal.ml` | Loads the existing production `Cabol_cardalog.Locked_lower` from its prebuilt `.cma` in OCaml 5.3.0. Reconstructs an Alias/Bound map in reverse insertion order with fresh, structurally equal terms; asserts different physical identity, equal content, and `prefix_adds_binding = false`. Changed alias target, term, representation, binding kind, or an added alias each selects fallback. Exit 0. This is a direct production-gate check, not a script value check. |
| `continuation_only.clog` | Both alternatives return a repeated output alias; empty bodies leave its only use in the caller's `M >= 5` continuation. Both compile; 29 equal pairs under fixed `E` (5 accept/unit, 24 reject/check), also matching independent expected outcomes. |
| `nested_gate.clog` | An outer `envelope` alternative adds an output alias and falls back; its inner `box` call has an unchanged prefix map and shares. The inner result grounds the outer alias used by the continuation. Both compile; 129 equal pairs under fixed `E` (14 accept/unit, 115 reject/check), also matching independent expected outcomes. |

The direct gate invocation was `ocaml "$P/gate/content_equal.ml"`, with the existing install library prepended to `OCAMLPATH` and its `stublibs` prepended to `CAML_LD_LIBRARY_PATH`; exact environment, argv and output are in `P/gate-content-equal.json`. Loaded CardaLog `.cma` SHA256: `731b8c9bc356d97b953d03e5fe092bc94025d9487be45fb88006b378d5711550`. Ran `python3 -u "$P/gate_probes.py"`, exit 0, for the two new CardaLog programs; evidence is `P/gate-probes-results.json`.

## the fixture saving

Ran `python3 -u "$P/fixture_checks.py"`, exit 0. Its fresh `guard.py matrix` and `measure.py` invocations each exit 0 and explicitly select `--bindir "$P/bin-final" --pluc "$E" --case locked-fc01-cardalog`, with separate scratch `--out` and `--work` paths. Exact commands and outputs are in `P/matrix-fixed-run.json` and `P/cost-fixed-run.json`.

The fresh final fixture UPLC and fresh `B3` compilation have identical SHA256 **`210442f04de3280ba078e12cdb6232eae6bf93ef0043de7bf8208e6b229ff633`**, also matching both supplied `id4/fixture-id3.uplc` and `id4/fixture-id4.uplc`. The harness fixture source is byte-identical to the worktree fixture. Evidence: `P/fixture-hashes.json` and `P/fixture-id3-compile.json`.

Both accepting closure paths return unit and execute **10 `unConstrData` under fixed `E`**, each constructor site once. Evidence: `P/profiles.json` and `P/trace-{closed,opened}.log`. Trace wrappers affect only scratch UPLC; the cost below uses the uninstrumented product.

| Fixture result, fixed evaluator `E` | CPU | Memory | Witness bytes |
|---|---:|---:|---:|
| Accept/unit | 55,834,283 | 222,620 | 2,041 |

The fresh matrix under fixed `E` is **48 accept / 70 reject**, with **all 70 reject kinds `check`**. It matches the supplied PasCard strict-closure target row by row: equal names, context hashes, verdict/kind pairs, and protocol-parameter hash; **0 differences / 118**. Target `T/eq/target-pascard-matrix.json` SHA256 is `cf4bfcbce193e4f908a9835a27da7093fa63e1309fa5d56fde3e050148dcdfe4`. Evidence: `P/matrix-fixed.json` and `P/matrix-comparison.json`. The target is reused as supplied, not a fresh PasCard evaluation.

Ran `python3 -u "$P/compile_sweep.py"`, exit 0, invoking `python3 "$T/eq/cardalog/id2/uplc_diff.py" "$O" "$N" "$P/compile-sweep"`. All **188 `.clog` sources under `examples/` and `test/family/`** have equal compile exit codes: 78 success, 110 refusal, **0 mismatches**. Evidence: `P/compile-sweep.log` and `P/compile-sweep/summary.json`.

## findings

none. The one remaining R3 finding is closed; no further change is required for this bounded round.

## what I did not check

No compiler build, Dune, Lake, full test suite, whole-tree audit, route sweep, or new register/other-language qualification. No new PasCard compilation or evaluation; the supplied strict-closure target was compared as requested. No accepted points were reopened. No commit, push, or delegation. This dossier is the only worktree modification; probe sources and evidence are confined to the supplied R4 scratch directory.
