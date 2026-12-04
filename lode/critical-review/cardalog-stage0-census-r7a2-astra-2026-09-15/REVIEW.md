REJECT.

CardaLog R7a2 improves the physical inventory, several lexical cases, cold build order and mutation checks, but it does not establish the required foundation. It still omits source declarations, resolves some bindings incorrectly, trusts supplied declaration/scope/argument evidence, and permits false evidence. These are R7a defects; this review does not require R7b value-flow or R7c semantic outcome/product implementation.

Candidate: `/tmp/cardalog-stage0-r7a2.WYclsc`. Pinned source: `e6827f7ef3aca40b685f08f7de10c36af280540e`. Evidence: `/tmp/cardalog-r7a2-acceptance-bp83omb8`.

All four claimed SHA-256 values matched before and after review:

| File | SHA-256 |
|---|---|
| `out/foundation.json` | `aee1ad6b05cc5d3513ab77faf701e089e466c521cbe545e65247816c9dcca19b` |
| `out/inventory.lines` | `1b58c15b5a5b7503c4ec5c0f2a071661fe08e6934d7b38781eb9d34d2211444d` |
| `out/scope.json` | `a87bf12d8afe4cdc3d3683cf0b30705bb6b9efe995eec57a8f13d1bcc4a6d32a` |
| `out/dune-ownership.json` | `acc4310bec33305c53ee74f4660d4853b05c848886f341e9ec5278204fec2b7e` |

The full non-source package hash manifest and all 171 selected source files remained unchanged. Repository and candidate files were not edited. Only scratch review copies and test outputs were written. No writer contact, commits, or frontend builds occurred.

Verified improvements and limits:

- An independent Git tree selector reconstructs exactly 171 rows: 97 `.ml`, 27 `.mli`, 40 `.clog`, four Markdown files, one HTML file and two Dune files. Mode, blob ID, SHA-256, length and selected archive bytes all match Git. Sorted LF path SHA-256: `1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.
- An independently written compiler-libs walker confirms all 124 OCaml hosts, all 36,198 application spans, 42,402 pattern nodes, and the 15,648 reported form categories. Application-span differences are zero. Counts of syntax nodes do not prove binder/declaration coverage.
- The candidate's 22,824 bindings, 405 interface declarations and 704 module-scope records are internally reproducible, but are not exhaustive. Independent source-derived counts and exact omissions are below.
- The supplied build, checker, 19 mutation tests and six red tests all return exit 0. The checker now rejects the prior coherent Git path/blob substitution, false Dune owner, application deletion, duplicate application, false file mode, module-scope report deletion, embedded-scope deletion and explicit R7b/R7c completion forgery.
- A clean package copy with exact pinned source inputs and no prior outputs passes `make -j1 check`, exit 0. All four generated hashes equal the frozen candidate. Two fresh full Git archives also reproduce the inventory and foundation hashes. The previous missing-evidence cold-order failure is fixed. The recorded source/tool hashes in `hashes-counts-opens.json` match the frozen package. No rejected-package or rejected-ledger dependency was found in the current generator/tests.
- The baseline has no semantic program, outcome, consumer-invocation or typed-product census. Its R7b and R7c blockers are explicit. Deferral of those later analyses is appropriate.

Material findings:

1. **The declaration denominator is incomplete.** A separate AST binder walk finds **22,911 value binders**, not 22,824: **87 are omitted**, comprising polymorphic-variant pattern binders and the `for` binder. `pattern_names` at `ast_inventory.ml:18` does not descend through `Ppat_variant`, and no `Pexp_for` binding rule exists. Examples include `name` at pinned `src/cardalog/fc01_live_plan.ml:98`, `name` at `src/cardalog/fc05_cancel_plan.ml:72`, `index` at `src/cardalog/fc03_fixture_plan.ml:137`, and JSON/source binders throughout tooling and tests. A separate recursive signature walk finds **414 declarations**, not 405. The nine omitted declarations are the values inside `Cardalog_tooling.For_test` in `src/cardalog/cardalog_tooling.mli`; the producer's top-level-only signature loop at `ast_inventory.ml:211` drops them. A module walk finds **315 module declarations**, not the reported 305 underlying the 704 module-scope records. Ten `Map.Make`/`Set.Make` declarations are omitted in `checked.ml`, `fact_catalog.ml`, `planner.ml`, `planner_aggregate.ml`, and `planner_schedule.ml`. The report needs explicit declaration records even when a functor's resulting members remain unresolved. Exact missing names and byte ranges are in `binding-declaration-differences.json`.

2. **Source-order lexical semantics remain wrong.** The prior declaration-level suite now has **15 passes and three failures**: later-open shadowing, external declaration binding, and nested interface declaration coverage. The passing cases include local modules, module-body exit, top-level recursion, optional-default parameter visibility, branch isolation, nonrecursive source order, and the formerly invented open/alias members. Additional source probes expose further failures: a polymorphic-variant binder fails to shadow an outer function; a constrained module fails to shadow its predecessor, so an unavailable `M.f` is reported resolved; only the last open is searched; include exports are not introduced; a local alias to an existing module is unresolved; and nested qualified module paths are unresolved. `interface_members` at `ast_inventory.ml:30` mixes type and value namespaces, so `module M = List; M.t 1` is marked resolved although `t` is a type. OCaml compilation controls confirm the valid positive hosts and refuse the constrained-module/type-as-value calls that the analyzer calls resolved. The missing binders are also present in the real corpus, not just synthetic probes.

3. **Independent checking stops before the critical provenance facts.** The separate `independent_inventory.ml` is an improvement, but `validate_foundation.py:92-102` compares only application origins, selected forms, patterns, and a limited top-level module list. It does not independently compare value binders, their scopes, signature declarations, local module declarations, opens/includes, argument lists or argument labels. At `:157`, binding validity means only that the supplied binding ID exists somewhere in the supplied host inventory; the actual declaration name, scope and source order are not proved. At `:169-178`, declarations and scopes are checked only against other supplied views. Resolved strings with a `module:` prefix do not require a real declaration ID. The checker accepts a binder invented at bytes 0–1 with a recomputed ID, a link to a different declaration, an impossible scope, deleting all interface/module declarations, and a fabricated module resolution. It also accepts removal of an application's entire argument list and forged argument labels/positions. These are material static-provenance failures even without R7b value interpretation.

4. **Dune and interface evidence do not establish API identity.** The checker now reconstructs directory-qualified owners, but `dune_ownership.py` still produces ownership through a global lowercase-basename table. The actual candidate's rows happen to agree with the directory check. Private/wrapped stanza fields are emitted but not connected to the AST resolver; pinned project interfaces are not used to resolve module members. All **11,126 resolved sites** in the actual report are bare `binding:` references; **25,072 sites** are unresolved, and no site has a proved module-member resolution. This does not satisfy the required declaration-backed Dune/interface foundation. Forged Dune stanza `dune_path` and `dune_sha256` metadata pass, even though direct alteration of the archived Dune source is correctly refused with exit 1. A directory-owner check alone does not authenticate every stanza's source or a member's owning declaration.

5. **Coherent false evidence passes despite the supplied 19 green mutation results.** Replaying all 13 previous coherent attacks gives **10 correct refusals and three false acceptances**: forged stanza source metadata, false derived counts plus nested semantic claims, and a coherently changed row identity. Nineteen additional coherent attacks give **two correct refusals and 17 false acceptances**. All reports have recomputed content hashes and matching changed views. The full results are below. Several supplied tests mutate only one view, so they establish drift detection rather than rejection of coherent false provenance. A separate positive control adding the nine source-supported nested signature declarations is accepted, exit 0; corrections need not preserve the wrong frozen 405 count.

6. **The 25,076 gaps are explicit but do not prove foundation closure.** The baseline contains 25,072 lexical gaps, two Dune ownership gaps, and the two later-stage blockers. Lexical gaps now have host ownership and three reasons, and direct later-stage completion forgery is rejected. However, omitted binders/declarations have no corresponding foundation gaps. Known local declarations lost by the analyzer are reported as unavailable, rather than as unsupported analyzer forms. The checker derives Dune gaps from the supplied `dune.gaps`; deleting both Dune gaps and matching report entries succeeds while the two unresolved ownership rows remain. It also accepts a resolved binding being changed coherently to unresolved. Counts other than the physical/OCaml-host counts remain unchecked, and nested semantic claims are not rejected. The gap list must be reconstructed from verified facts, with R7a omissions kept separate from legitimate R7b/R7c work.

7. **`make verify` mutates the evidence it is supposed to verify.** `verify: analyze` reruns the generator and overwrites the submitted scope, inventory, report and evidence. In a scratch copy, a coherently hashed report with one host removed is refused by the direct checker (exit 1). Running `make -j1 verify` on the same copy restores the baseline report and exits 0. This is not immutable verification. The report hashes were baseline `aee1ad6b05cc5d3513ab77faf701e089e466c521cbe545e65247816c9dcca19b`, tampered `cb345a56f1365d3794feac20f91caefba9ee76ef06290a37ccf0d058cf109f81`, and post-verification baseline again. Keep generation and immutable checking as separate targets; a cold `check` may invoke both explicitly in order.

Prior coherent attacks, rerun against R7a2:

| Attack | Checker exit |
|---|---:|
| Application deletion with matching inventory/report | 1 |
| Invented resolved callee with matching inventory/report | 1 |
| Invented Dune module owner | 1 |
| Forged Dune stanza path and SHA-256 | 0 |
| Delete report module scopes and update count | 1 |
| Forged gap host/reason/duplicate IDs | 1 |
| Claim R7b/R7c completion | 1 |
| False counts and nested semantic claims | 0 |
| Empty embedded scope | 1 |
| Forged file mode | 1 |
| Coherent forged row ID | 0 |
| Duplicate application and updated count | 1 |
| Coherent Git path/blob substitution | 1 |

Additional independent coherent attacks:

| Attack | Checker exit |
|---|---:|
| Bind call to wrong declaration | 0 |
| Invent binder with recomputed ID | 0 |
| Forge binding scope | 0 |
| Delete unreferenced binder | 0 |
| Delete all interface declarations | 0 |
| Forge interface declaration name/span | 0 |
| Delete all module declarations | 0 |
| Forge module declaration | 0 |
| Forge open | 0 |
| Forge include | 0 |
| Change resolved binder to unresolved | 0 |
| Remove application arguments | 0 |
| Forge argument label and position | 0 |
| Duplicate report form | 0 |
| Duplicate report pattern | 0 |
| Coherent form deletion | 1 |
| Whole-host deletion | 1 |
| Delete Dune gaps while owners remain unresolved | 0 |
| Invent `module:` resolution identity | 0 |

Additional controls: directly forged Dune archive bytes are rejected, exit 1; source-supported nested signature correction is accepted, exit 0; the verifier-regeneration test gives direct-checker exit 1 followed by Make-verifier exit 0 after overwriting the report.

Exact commands and outcomes:

```sh
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/run_checks.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/probe_inventory.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/check_declarations.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/check_lexical_expectations.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/extra_lexical.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/mutate.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/additional_mutations.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/correction_and_source.py
python3 /tmp/cardalog-r7a2-acceptance-bp83omb8/verify_immutable.py
```

`run_checks.py` ran these commands from the audit `snapshot` directory; each returned 0:

```sh
make -j1 build
python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol
python3 test_foundation.py
python3 red_tests.py
python3 reproduce_foundation.py
```

The independent declaration and syntax scripts return 0 after writing differences; their exit code is not an acceptance assertion. `check_lexical_expectations.py` returns 1 for 15 passing and three failing checks. Mutation drivers return 0 after recording the checker results; that does not mean the false candidates were rejected. `cold_and_verifier.py` performed `make -j1 check` in a fresh `cold-package` directory (exit 0), then direct checker and `make -j1 verify` in `verifier-copy` (exits 1 and 0 respectively). It is a one-shot setup script; its results are preserved rather than relying on reuse of its populated directories. All compilation, individual source probes, checker invocations and reproduction have subprocess bounds. Individual OCaml controls use 10 seconds, checker mutation calls 60 seconds, combined tests/reproduction 120 seconds, and the cold Make gate 300 seconds. No full frontend, runtime or Dune build gate was required or run.

Primary evidence files:

- `independent-denominator.json`, `independent-inventory.jsonl`, `independent-inventory-summary.json`;
- `independent_bindings.ml`, `independent-bindings.jsonl`, `binding-declaration-differences.json`;
- `lexical-probes.json`, `lexical-expectations.json`, `extra-lexical-results.json`;
- `command-results.json`, `mutation-results.json`, `additional-mutation-results.json`;
- `correction-results.json`, `dune-source-forgery-result.json`;
- `cold-verifier-results.json`, `cold-hashes.json`, `verifier-regeneration.json`;
- `candidate-hashes-before.json`, `candidate-hashes-after.json`, `immutability-result.json`.

Coherent mutants are preserved as compressed JSON/JSONL under `mutations/`, `additional-mutants/`, and `correction-mutants/`. Decompress before replaying their recorded exact checker commands. Source probes, independent OCaml walkers, and scratch source copies are retained. The old reviews supplied regression cases only; no rejected census output is a source/declaration authority.

Required next boundary: repair the R7a declaration walk and scoped resolver, prove Dune/interface/member identities or record precise foundation limitations, extend the independent checker to every emitted declaration/scope/argument/gap field, and separate generation from immutable verification. Preserve correct cold reproduction and later-stage deferrals. Submit a new frozen candidate for focused acceptance before treating the foundation as complete.

Final immutability check returned exit 0. Final repository status preserves the pre-existing dirt:

```text
 M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json
```
