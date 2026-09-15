**REJECT H1 R2** at `59ff7ea98e80f2e13582a557773a97492f336e81`.

Reviewed the immutable range `5d930a6c2ad85bf186b08524347cad8754a2d4e9..59ff7ea98e80f2e13582a557773a97492f336e81`, applicable instructions, frozen work order, design authority, original A–B rejection, and preserved H1 rejection. No repository edits were made. HEAD remains exact and the worktree is clean. The build/test lease is released.

1. **P1 — Reference integrity remains incomplete in both validators.**

   Both Python and public OCaml `check` accept:

   - `needs_value.references=["ffffffff…"]` pointing to an absent ID.
   - An obligation node with its original path but an invented constructor.
   - An obligation node ending beyond the source byte length.

   Public `check` additionally accepts an orphan `context_obligation`, forged `needs_value.expression`, orphan `analysis_blocker.occurrence`, orphan obligation path, foreign-host occurrence, forged occurrence constructor, and orphan occurrence `logical_binding`.

   [contract.py:432](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:432) checks reference digest syntax without membership. [contract.py:454](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:454) checks obligation path membership without complete identity or bounds. [source_bindings.ml:127](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:127) checks occurrence paths alone; the application loop does not validate resolution references, and obligations receive no reference-integrity pass.

   These are outstanding H1 schema defects, independent of H3 source reconstruction.

2. **P1 — Python still accepts malformed nested variants and digest fields.**

   Verified Python acceptance includes:

   - `package={"complete":true}` and imported-signature fields inside a `source` origin.
   - Nonhexadecimal occurrence IDs, binding-group IDs, and declaration IDs with consistently updated occurrence links.
   - An unreferenced obligation with a nonhexadecimal ID.
   - An imported-signature `package="not-a-digest"`.
   - Boolean `argument.position=false`.

   [contract.py:329](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:329) still admits the union of origin fields. Several IDs retain length-only checks. Removing syntax `children`, occurrence `role`, or obligation `detail` raises an unhandled `KeyError`, rather than the contract’s `ValueError`.

   Public OCaml rejects these tested malformed values. That does not close the required Python contract.

3. **P1 — Public duplicate and argument-position validation remains incomplete.**

   Public `check` returns **exit 0, `ok`** when:

   - Two different occurrences share one occurrence ID.
   - An obligation is duplicated with the same ID.
   - Two arguments have position `0`.

   Python rejects all three. The public checker collects declaration/application identities, but does not enforce occurrence/obligation ID uniqueness or contiguous argument positions. See [source_bindings.ml:128](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:128).

4. **P1 — The required executable capability contracts are still incomplete.**

   The new [capability suite](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/r2/test_capability_contracts.py:11) exercises seven broad constructor-presence cases and application deletion. It does not provide the required exact identity assertions and paired negative contracts across the frozen matrix.

   The original fifteen-entry capability table remains descriptive. Only `scope_entry_exit` receives a generated future contract. The negative matrix remains strings; its labelled-argument deletion case is not executed. The Dune test still asks every fixture for the same generic `dune_context` constructor instead of freezing ownership, visibility, wrapper, flags, and installed-client assertions.

   `negative_patterns.ml` remains skipped by the submitted tests. Independently running OCaml typing rejects it because the variable must occur on both or-pattern arms. Future implementation may remain red, but its exact executable contract must exist.

The correction does close several specific defects:

- Root/host schema checks, tested resolution variants, required application environment, missing `declared_type`, duplicate declarations/children, application-node membership, callee identity, declared-type identity, and argument bounds reject the tested attacks.
- The new partial-application fixture contains a valid partial `List.iter` application.
- The object-expression fixture and retained class fixture both type-check. The prior ordinary object-fixture failure is fixed.
- All ten host targets resist same-named files. `host-evidence-seal` still exits 2 with such a file present. Bare `make` selects help.
- Changes remain within the write ACL.

Application deletion now fails publicly with `source application coverage mismatch supplied=0 raw=9`. This is a narrow source-coverage improvement. **H3 remains open:** deleting an argument, substituting another existing node for an application node, and deleting obligations while consistently replacing resolutions all remain accepted by both validators. These H3 findings are separate from the H1 rejection.

All commands ran in the matching OCaml **5.3.0** / Dune **3.18.2** shell:

| Command | Result |
|---|---|
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | Exit 0; target uses Dune `-j1` |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | Exit 0; A: 13 tests, 2 expected failures; B: 4 tests |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | Exit 0; 1 test |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | Exit 0; 14 tests |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_capability_contracts.py -v` | Exit 0; 4 tests |
| `timeout --kill-after=10s 120 python3 -B /tmp/host-evidence-h1-r2-astra-59ff7ea98-review/additional.py` | Exit 0; 45 probes, with 10-second subprocess bounds |
| `timeout --kill-after=10s 120 python3 -B /tmp/host-evidence-h1-r2-astra-59ff7ea98-review/verify_controls.py` | Exit 0; 10 shadow-target checks, 3 positive compiler controls, 1 negative compiler control |
| `git diff --check 5d930a6c2ad85bf186b08524347cad8754a2d4e9..59ff7ea98e80f2e13582a557773a97492f336e81` | Exit 0 |

The 45 probes comprise two valid controls, 39 H1 mutations, and four H3 checks. Of the H1 mutations, **11 were accepted by Python, 13 by public OCaml, and three by both**. Every public invocation preserved its submitted report bytes.

TDD history is real but incomplete. An isolated replay of `61c4dac0f304efa0e1e5acab92029e87d45f425e`, using its own files, builds with `timeout --kill-after=10s 180 dune build -j1 scripts/host_evidence/host_evidence_main.exe`. Its eight R2 tests produce **six failures, one error, and one pass**. The final matrix passes, but omits the defects reproduced above.

Evidence: [review directory](/tmp/host-evidence-h1-r2-astra-59ff7ea98-review), [mutation results](/tmp/host-evidence-h1-r2-astra-59ff7ea98-review/mutation-results.json), [gate results](/tmp/host-evidence-h1-r2-astra-59ff7ea98-review/gate-results.json), and [checkpoint replay](/tmp/host-evidence-h1-r2-astra-59ff7ea98-review/checkpoint-results.json).

The six prior H1 findings are **not fully closed**: findings 1–4 remain partial; findings 5–6 are fixed. No H1 acceptance, H2/H3 progression, A–B acceptance, or later milestone progression follows.
