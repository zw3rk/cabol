**REJECT H1 R4** at `cc48c2a3baf63794705370909656e34e7c0e7a3d`.

Reviewed immutable range `3766124db4c8cd16fe6a58adc7385b99e484a1f8..cc48c2a3baf63794705370909656e34e7c0e7a3d`, applicable instructions, frozen work order/design, and preserved H1 rejections. No repository edits were made. HEAD remains exact and the worktree is clean. **The build/test lease is released.**

1. **P1 — Public schema validation skips integrity checks in unselected hosts.**

   [source_bindings.ml:106](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:106) decodes every host, then performs reference, uniqueness, bounds, and position checks only on the host selected at line 109.

   A valid two-host report was generated from physical `applications_and_metadata.ml` and `complete_surface.ml`. Eleven independent mutations to the second host were accepted publicly when checking the first host:

   - Duplicate declaration, obligation, occurrence, child edge, syntax node, or application.
   - Orphan logical binding or obligation-node reference.
   - Forged obligation-reference constructor.
   - Obligation span beyond source bounds.
   - Noncontiguous argument position.

   Every invocation returned **exit 0, `ok`**. Python rejected every report with `ValueError`. Selecting the malformed second host made public checking reject the same report.

   These are bundle-schema integrity defects. Fixing them does not require H3 source reconstruction.

2. **P1 — Public decoding still accepts an empty node constructor.**

   Changing the root syntax node’s `constructor` to `""` produces Python `ValueError`, but public `check` returns **exit 0, `ok`**.

   [wire.ml:68](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/wire.ml:68) accepts any constructor string. The public decoder needs the nonempty constraint already enforced by [contract.py:194](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:194).

3. **P1 — The 30 capability tests still do not freeze exact paired contracts.**

   All **15 expected failures execute as separate test methods**. However, seven negative methods stop at [test_capabilities_r4.py:115](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r4/test_capabilities_r4.py:115), with **zero Python-validator and zero public-checker calls**: binding groups, Dune contexts, externals/signatures, module views, modules/opens, ordered defaults, and scope entry/exit.

   The green negative methods delete a syntax node and leave dangling references. They do not test the required wrong declaration, visibility, argument, or provenance decisions.

   The positive methods check constructor presence and generic host/path/span properties. An independent test-adapter control replaced **every declaration’s ID, name, namespace, and binding group** with false values. All seven currently green positive methods still passed.

   Application checks compare sets of position/label shapes without fixing their callee or argument-expression identities. Optional application vectors are absent. The `modules_opens` fixture itself contains no opens. H1 still needs compiler-controlled, exact executable expectations across the frozen design matrix.

4. **P1 — Deferred Dune and validator contracts remain incomplete or coupled.**

   The six Dune methods now independently generate existing physical fixtures. That fixes the earlier loop short-circuit and nonexistent-source problem. Remaining contract defects include:

   - [Copy-origin:39](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_future_contracts.py:39) and [installed-client:58](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_future_contracts.py:58) demand **different exact dictionaries from the same deterministic field for the same source**. No single report can satisfy both.
   - Collision B is no longer tested. The existing collision fixtures also have different unit basenames, `a.ml` and `b.ml`.
   - No private-module stanza, paired ownership mutation, authenticated copy/generated-output derivation, or installed-client command harness is tested.
   - The flags fixture is nonempty, but the assertion freezes only `["-w", "-27"]`; it does not account for the fixture’s `:standard` expansion.
   - All six Dune methods make zero checker calls.

   Both new negative-pattern methods execute today. However, [test_negative_patterns_future.py:31](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r4/test_negative_patterns_future.py:31) requires producer success before invoking the checker. An independent adapter control returning the intended producer refusal makes this checker test become an expected failure **without checking anything**.

   The unchanged [H3 suite](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_h3_future.py) still makes **zero public-checker calls across all four methods**. Each stops at its Python assertion. These observations need independent contracts; H3 implementation may remain deferred.

The R4 corrections do close the enumerated Boolean/container, digest-case, and public-declaration defects. All **39 R3 mutations and 12 R4 mutations** pass. Independent replay of the preserved probe script produced **150 observations**, including **140 H1 rejections** with `ValueError` and public rejection. Four positive controls passed.

The new probe script produced **165 observations**. Python rejected all 164 malformed reports with `ValueError`; public checking accepted the twelve defects described above. Every public probe ran twice with identical results and preserved the submitted report bytes.

Independent H3 observations remain separate from this rejection:

| Mutation | Python | Public |
|---|---|---|
| Delete all applications | Accepts | Rejects |
| Delete labelled arguments and renumber | Accepts | Accepts |
| Substitute an existing application node | Accepts | Accepts |
| Delete obligations and replace resolutions consistently | Accepts | Accepts |

Focused Make gates ran through bounded `nix develop`, using **OCaml 5.3.0 / Dune 3.18.2**. Every build used `-j1`.

| Command | Outcome |
|---|---|
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | Exit 0; A: 13 tests, two expected failures; B: four tests |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | Exit 0; one test |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | Exit 0; 14 tests |
| Same bounded command for `r2/test_capability_contracts.py` | Exit 0; four tests |
| Same bounded command for `r3/test_h1_r3_mutations.py` | Exit 0; 39 mutation cases |
| Same bounded command for `r4/test_h1_r4_mutations.py` | Exit 0; 12 mutation cases |
| Same bounded command for `r4/test_capabilities_r4.py` | Exit 0; 30 tests, 15 expected failures |
| Same bounded command for `r3/test_future_contracts.py` | Exit 0; six expected failures |
| Same bounded command for `r3/test_h3_future.py` | Exit 0; four expected failures |
| Same bounded command for `r4/test_negative_patterns_future.py` | Exit 0; two expected failures |
| `timeout --kill-after=10s 180 python3 -B …/new_probes.py` | Exit 0; 165 observations |
| Same bounded command for `prior_probes.py` | Exit 0; 150 observations |
| Same bounded command for `audit_tests.py` | Exit 0; independent call audit |
| `git diff --check 3766124db..cc48c2a3b` | Exit 0 |

Exact commands, logs, reports, and results are retained in the [review directory](/tmp/host-evidence-h1-r4-astra-cc48c2a3b-review), including [gate results](/tmp/host-evidence-h1-r4-astra-cc48c2a3b-review/gate-results.json), [new schema probes](/tmp/host-evidence-h1-r4-astra-cc48c2a3b-review/new-results.json), [prior replay](/tmp/host-evidence-h1-r4-astra-cc48c2a3b-review/mutation-results.json), and [test-execution audit](/tmp/host-evidence-h1-r4-astra-cc48c2a3b-review/test-execution-audit.json).

**H1 remains partial. This review grants no H2/H3 progression, A–B acceptance, or later milestone progression.**
