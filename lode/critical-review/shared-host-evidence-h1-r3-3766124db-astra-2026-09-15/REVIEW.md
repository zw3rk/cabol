**REJECT H1 R3** at `3766124db4c8cd16fe6a58adc7385b99e484a1f8`.

Reviewed the immutable range `59ff7ea98e80f2e13582a557773a97492f336e81..3766124db4c8cd16fe6a58adc7385b99e484a1f8`, applicable instructions, frozen work order, design authority, and preserved A–B/H1/R2 rejections. No repository edits were made. HEAD remains exact and the worktree is clean. The build/test lease is released.

1. **P1 — Required executable capability and Dune contracts remain incomplete.**

   The fifteen-entry capability matrix and seven broad R2 constructor-presence tests remain unchanged. They do not freeze the required exact declaration identities, visibility decisions, argument vectors, and paired negative contracts across the design matrix. See [test_host_evidence.py](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/test_host_evidence.py) and [test_capability_contracts.py](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r2/test_capability_contracts.py).

   The new [Dune test:57](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_future_contracts.py:57) places all five fixtures inside one `expectedFailure` test. Instrumentation confirms that only `dir_collision_a/a.ml` executes. Its first failed assertion prevents all later fixtures from running.

   Independently exercising every fixture exposes additional contract defects:

   - `context/installed_client.ml` does not exist in the physical source tree. Generation exits 2 with `No such file or directory`. The copy source is `dune/installed_client.ml`; the copied file requires an authenticated derivation.
   - `context/generated_input.ml` is an input to the rule producing `generated.ml`, but the expected record marks that input itself as generated.
   - Every flags expectation is `[]`; no nonempty compiler-flag case exists.
   - There are no paired executable ownership, private-module, copy-origin, or installed-command mutations.

   The compiler test now exercises `negative_patterns.ml` and correctly observes rejection. Its required producer/checker contract remains absent. H2 implementation may remain red, but H1 must contain the exact executable contract.

2. **P1 — Python still accepts Boolean numeric fields and raises uncontrolled type errors.**

   Independent probes demonstrate Python acceptance of:

   - `start_byte=false` in declaration-type, obligation-node, and `needs_value.expression` references.
   - `index=false` in an imported-signature structural path.

   [contract.py:167](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:167) and [contract.py:189](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:189) still use `isinstance(..., int)`, which admits Python Booleans. Public OCaml correctly rejects these reports.

   Malformed `logical_binding=[]` or `{}`, namespace lists, and an obligation-kind object raise `TypeError: unhashable type`, rather than the contract’s `ValueError`. Membership checks run before validating these values’ types; see [contract.py:379](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:379).

3. **P1 — Digest spelling permits duplicate full identities in both validators.**

   Both validators accept:

   - A declaration duplicated with its existing digest changed only to uppercase.
   - An obligation duplicated in the same way.
   - Two distinct occurrence sites assigned the same digest using lowercase and uppercase spellings.

   Public `check` returns **exit 0, `ok`** for all three. The decoders admit both hex cases, while uniqueness checks compare raw strings. The two spellings denote the same SHA-256 bytes.

   Enforce one canonical digest spelling or normalize before uniqueness and membership checks. This is an H1 identity-decoding defect; reproducing it requires no source reconstruction.

4. **P1 — Public declaration decoding still disagrees with the frozen Python contract.**

   Public `check` accepts an empty declaration name and an empty source-origin `name_occurrences` list. Python rejects both with `ValueError`.

   [wire.ml:91](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/wire.ml:91) accepts an empty list, and [wire.ml:103](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/wire.ml:103) accepts an empty declaration name. Neither receives the corresponding public validation.

The submitted correction does close the **39 enumerated mutations**. All are permanent tests, and independent replay confirms rejection by both validators. Their tested variants, required fields, nonhexadecimal digests, bounds, membership, reference facts, duplicate IDs, and argument positions now reject.

The additional investigation comprised **151 probes**: four positive controls, 141 H1 probes, two separately retained identity-reconstruction probes, and four H3 attacks. Among the H1 probes, Python accepted eight and raised five `TypeError`s; public OCaml accepted five. All **58 required-field deletion probes** produced Python `ValueError` and deterministic public rejection. Every public probe ran twice with identical results and preserved the submitted report’s bytes.

The four H3 results remain separate:

| H3 attack | Python | Public OCaml |
|---|---|---|
| Delete all applications | Accepts | Rejects: `supplied=0 raw=9` |
| Delete a labelled argument and renumber positions | Accepts | Accepts |
| Substitute another existing node for an application node | Accepts | Accepts |
| Delete obligations and consistently replace resolutions | Accepts | Accepts |

The permanent [H3 tests:40](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r3/test_h3_future.py:40) record four expected failures, but **make zero public-checker calls**: each stops at its preceding Python assertion. These outcomes must be tested independently so one validator cannot hide the other’s result. The H3 implementation failures are not grounds for demanding H3 completion within this review.

Positive controls remain sound: the object-expression, class, and partial-application fixtures type-check; `negative_patterns.ml` fails typing for incompatible or-pattern binders. All ten host targets resist same-named files, `host-evidence-seal` still exits 2, and bare `make` selects help. The six changed paths remain within the ACL.

Commands ran under the exclusive lease in OCaml **5.3.0** / Dune **3.18.2**, entered with bounded `nix develop -c`. Every Dune build used `-j1`.

| Command | Result |
|---|---|
| `timeout --kill-after=10s 240 nix develop -c make -j1 host-evidence-build` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | Exit 0; A: 13 tests, two expected failures; B: four tests |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | Exit 0; one test |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | Exit 0; 14 tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_capability_contracts.py -v` | Exit 0; four tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h1_r3_mutations.py -v` | Exit 0; 39 mutation subtests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_future_contracts.py -v` | Exit 0; one expected failure |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h3_future.py -v` | Exit 0; four expected failures |
| `git diff --check 59ff7ea98e80f2e13582a557773a97492f336e81..3766124db4c8cd16fe6a58adc7385b99e484a1f8` | Exit 0 |

TDD history is verified. An isolated replay of test checkpoint `06a438a253e0ba6951164c6bb2efd7a1cc2499fc`, using its own files, builds successfully with `timeout --kill-after=10s 180 dune build -j1 scripts/host_evidence/host_evidence_main.exe`. Its mutation suite exits 1 with **21 failures and three errors**. The final submitted suite passes.

Evidence: [review directory](/tmp/host-evidence-h1-r3-astra-3766124db-review), [mutation results](/tmp/host-evidence-h1-r3-astra-3766124db-review/mutation-results.json), [gate results](/tmp/host-evidence-h1-r3-astra-3766124db-review/gate-results.json), [fixture/phony controls](/tmp/host-evidence-h1-r3-astra-3766124db-review/control-results.json), and [TDD replay](/tmp/host-evidence-h1-r3-astra-3766124db-review/checkpoint-results.json).

**H1 remains partial. No H1 acceptance, H2/H3 progression, A–B acceptance, or later milestone progression follows.**