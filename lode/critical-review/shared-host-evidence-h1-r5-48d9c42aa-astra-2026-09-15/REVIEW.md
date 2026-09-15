**REJECT H1 R5** at `48d9c42aacd77192dd170c1b08246f7c5d97c5f4`.

Reviewed immutable range `cc48c2a3baf63794705370909656e34e7c0e7a3d..48d9c42aacd77192dd170c1b08246f7c5d97c5f4`, the applicable instructions, frozen work order/design, and preserved R4 rejection. No repository edits were made. The exact HEAD is unchanged and the worktree is clean. All 16 changed paths are within the work order ACL. **The exclusive build/test lease is released.**

R5 closes the reviewed all-host schema-integrity and empty-constructor defects. This rejection concerns the required executable H1 contracts. It does not require H2/H3 implementation completion.

1. **P1 — The replacement capability contracts still contain impossible expectations and do not freeze the required visibility decisions.**

   [test_capabilities_r4.py:78](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r4/test_capabilities_r4.py:78) freezes the `module_views` binding group as `4d4acb098d322c422ce6ff5c171bf88dcce52bed38ed192c6ec4c86e51754ab`: **63 hexadecimal characters**. The strict wire contract requires 64. No schema-valid report can satisfy this positive test. Its expected failure stops at line 146, before visibility or module-view assertions.

   The `modules_opens` case at line 44 still demands `Pexp_open` and `Pstr_open` from `modules_and_signatures.ml`, which has no opens. Independent OCaml 5.3 parsing reports **zero of both constructors**. Correct exhaustive source records cannot satisfy this expectation.

   All other 14 positives stop at line 149, the same `{"decision":"public"}` expectation. This does not identify any reference, selected declaration, or scope. The optional-default case freezes only the outer `ordered` declaration, for example; it does not fix what `first` resolves to in the second default. The positive suite makes no Python/public validator calls, so it does not catch its invalid digest expectation.

   All 15 negative methods now reach both validators, which fixes the R4 call omission. Their scope remains inadequate: 13 only rename one declaration. The other two also alter `applications[0]`; the projection negative does not select the projection application checked by its positive partner. No paired wrong-scope, alias capture, namespace lookup, private visibility, or Dune ownership decision is encoded. The labelled-vector helper at line 124 is unused; the executed positive application assertions cover the direct and projection examples only. There is no optional application fixture.

   **Repair:** replace the invalid frozen digest with an independently derived full identity; add actual compiler-controlled open/visibility cases; assert exact reference-to-declaration decisions and callee/argument identities for each required capability. Make each paired attack target that same fact. Keep future implementation failures explicit, but separate independent assertions so missing generic metadata cannot hide malformed expectations.

2. **P1 — The Dune positive contracts are not backed by valid physical copy/command fixtures or paired provenance attacks.**

   Exact fixture copies were tested in isolated tiny projects with Dune 3.18.2 and `-j 1`:

   - [copy_origin/dune:1](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/dune/copy_origin/dune:1) contains `(copy_files# source.ml)`. Dune exits **1**: `Cannot copy files onto themselves.` The expected destination `context/source.ml` in `test_future_contracts.py:31` has no corresponding physical rule.
   - [installed_harness/dune:2](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/dune/installed_harness/dune:2) declares `installed_client.cmo`, but `ocamlc -c client.ml` produces `client.cmo`. Dune exits **1**: `Rule failed to generate the following targets: installed_client.cmo`.
   - The new private-module fixture also fails the default tiny-project build on warning 32 for `hidden`. Collision A, collision B, and flags fixtures build successfully.

   The rewritten seven producer and seven checker methods all execute. Collision B now has the same `a.ml` basename as A, and the previous copy/installed exact-dictionary collision is removed. However, the checker methods at [test_future_contracts.py:76](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_future_contracts.py:76) only repeat positive generation, require exit 0, and inspect a small dictionary. None mutates ownership, interface/private visibility, copy source, rule recipe, generated output, or command provenance. None calls Python validation. An independent adapter supplying the expected dictionary, forged source provenance, and an always-accepting checker satisfies **all seven** checker contracts.

   `generated_input` still tests only the physical input, not authenticated generated output or recipe. `standard: true` records a marker rather than freezing the actual expanded compiler flags. The private contract does not distinguish interface member export from the private module's public import visibility.

   **Repair:** make the physical copy and command harnesses executable and consistent with their expected paths/outputs; provide valid positive controls and independent negative checker contracts for exact ownership, private/interface visibility, authenticated copy/generated derivations, effective flags, and command provenance. This is contract work; Dune analysis implementation can remain deferred.

3. **P1 — The negative-pattern checker contract reaches public `check` with the wrong source report.**

   [test_negative_patterns_future.py:31](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r4/test_negative_patterns_future.py:31) generates a report for `applications_and_metadata.ml`, then selects `negative_patterns.ml`. The actual public call exits **2**, `host-evidence: no host`. Source selection rejects before the intended typing check. Requiring `typing` in that unrelated error does not freeze a valid typing-refusal contract. The producer partner accepts any nonzero exit without checking its cause.

   **Repair:** supply an independent candidate for the exact negative source, with a valid source identity and schema, so public checking reaches the intended typing decision even after the producer correctly refuses that source. Assert the intended refusal in both independent tests and retain a matching valid-source control.

The corrected execution behavior is confirmed: all **15 capability negatives**, **seven Dune checker methods**, and **four H3 methods** invoke their intended public checker calls. Each capability negative and each H3 method also invokes Python before asserting the combined result. The earlier zero-call H3 defect is closed. Current H3 semantic acceptances remain explicitly deferred and are not grounds for this rejection.

The schema/TDD evidence is positive:

- R5's **13 tests are 12 malformed cases plus one valid two-host control**. All pass at R5. Rebuilding the exact `cc48c2a3b` tool from Git in an isolated temporary project and applying the same R5 suite gives **12 failures, zero errors, one positive pass**.
- The test-first commit `4f1d52df3` precedes the checker/decoder fix `8a54d908d`; the final visibility-contract adjustment is `48d9c42aa`.
- All **39 R3** and **12 R4** permanent mutations pass.
- Preserved probe replays produce **150** and **165** observations. Every H1 malformed report rejects in Python with `ValueError` and in public checking. The earlier R4 twelve public false acceptances are gone.
- Extra replay produces **164 observations**, including **155 H1 malformed reports**, with no unexpected acceptance. These lift prior malformed single hosts into three-host bundles and add foreign-host owner/name/type/application/argument/obligation/resolution references and empty constructors. Valid controls check all three sources under all six host permutations and both same-basename sources in both orders. A source absent from the bundle rejects.
- Every public probe is repeated with identical results and unchanged report bytes.

All focused gates ran through bounded `nix develop`, OCaml **5.3.0**, Dune **3.18.2**, and explicit `-j1` builds:

| Exact command inside the bounded Nix shell | Outcome |
|---|---|
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | Exit 0; A: 13 tests, two expected failures; B: four tests |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | Exit 0; one test |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | Exit 0; 14 tests |
| Same bound for `r2/test_capability_contracts.py` | Exit 0; four tests |
| Same bound for `r3/test_h1_r3_mutations.py` and `r4/test_h1_r4_mutations.py` | Exit 0; 39 and 12 mutation cases |
| Same bound for `r5/test_h1_r5_bundle_integrity.py` | Exit 0; 13 tests |
| Same bound for `r4/test_capabilities_r4.py` | Exit 0; 30 expected failures |
| Same bound for `r3/test_future_contracts.py` | Exit 0; 14 expected failures |
| Same bound for `r3/test_h3_future.py` | Exit 0; four expected failures |
| Same bound for `r4/test_negative_patterns_future.py` | Exit 0; two expected failures |
| `git diff --check cc48c2a3b..48d9c42aa` | Exit 0 |

Exact commands, results, reports and logs are retained in [the review directory](/tmp/host-evidence-h1-r5-astra-48d9c42aa-review): `gate-results.json`, `probe-gates.json`, `fixture-controls.json`, `test-execution-audit.json`, `extra-contract-audit.json`, `extra-schema-results.json`, and `r5-red-replay.json`. The first extra-schema reviewer harness run stopped on a deliberately missing `hosts` field; its failure log is preserved. The harness was corrected to preserve root mutations, and the complete replay passed. No product check was weakened.

**H1 remains partial. This review grants no H2/H3 progression, A–B acceptance, or later milestone progression.**
