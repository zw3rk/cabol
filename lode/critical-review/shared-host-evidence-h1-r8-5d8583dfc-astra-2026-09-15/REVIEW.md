**REJECT H1 R8** at `5d8583dfcc962c0d1c66f33cf637debd4782ebc7`.

Reviewed immutable range `df34856960ec3aa9738673430ce35528c17189a9..5d8583dfcc962c0d1c66f33cf637debd4782ebc7`, applicable repository instructions, the frozen shared-host design/work order, and the preserved R7 review and correction work order. This is an H1 contract review. H2/H3 implementation remains deferred. No repository source was edited. The build/test lease is **RELEASED**.

1. **P1 — The revised capability negatives require acceptance of a forged report.**

   `test/family/host_evidence/r4/test_capabilities_r4.py:300–336` changes a declaration name to `wrong_declaration`, catches the guaranteed failure of `assert target["name"] == expected_name`, and then requires Python schema acceptance **and public-checker exit 0**. No semantic decision checker is invoked. The three application-related cases also change the callee, so those are not single-fact negatives.

   Fresh execution confirms that all sixteen committed negatives pass with schema-valid reports accepted by the real public checker. An in-memory adapter that accepts every check also passes all sixteen. An adapter that rejects the forgery makes all sixteen tests fail. These contracts preserve the false acceptance and would reject a correct semantic checker. This directly violates R7 correction item 2; changing a local assertion cannot close the decision contract.

2. **P1 — Exact capability decisions and source-fact oracles remain incomplete and forgeable.**

   `test_capabilities_r4.py:115–140` retains generic `public / compilation_unit / alias=None` records for ten of sixteen cases. The six replacements use strings rather than exact reference occurrences or scope identities. Several select the wrong kind of source declaration:

   | Case | Committed expectation | Source/compiler control |
   |---|---|---|
   | scope entry/exit | reference `loop`, selected outer `loop`, scope `loop_body` | The body references `index`; `loop` is its enclosing declaration. There are no before/within/after decisions. |
   | binding groups | reference `recursive_rhs`, selected outer `recursive` | There is no `recursive_rhs` reference. Recursive RHS calls name `odd` and `even`. Nonrecursive simultaneous RHS decisions remain absent. |
   | ordered defaults | reference string `first`, selected `first` declaration | The selected declaration ID is now correct for the parameter at bytes 230–235. Its use in the second default still has no exact node/span, and the ordinary H1 test still selects outer `ordered`. |
   | modules/opens | value reference `opened`, selected module `Source` | `opened` is a declaration whose RHS references value `value`. A module declaration does not establish that value lookup. |
   | module views | module reference `constrained`, selected `Alias` | `constrained` is a value declaration containing a first-class module pack of `Base`; the record does not describe the actual reference or hidden-member decision. |
   | namespaces | module reference `Base.value`, selected `Base` | There is no `Base.value` occurrence in this fixture. The actual qualified value use is `X.value`. No value/type collision pair is frozen. |

   Alias capture after rebinding, earlier/later/fallback opens, absent members, parameter shadowing and constrained/private decisions have not been added. The tiny fixtures themselves are unchanged in R8. A correct `capability_decision` field is still rejected as unknown by both public schema decoders in every case.

   The ordinary H1 assertions at lines 174–283 compare supplied duplicate records and freeze only one declaration per capability. Fresh in-memory producer adapters demonstrate that **all sixteen ordinary positives pass** after each of these changes: renaming every nonselected declaration; coherently replacing the selected owner span by 0–0; or coherently replacing all node/reference spans by 0–0. The adapters recompute child IDs, and these reports pass Python schema decoding. All sixteen owner-span forgeries and all sixteen declaration-name forgeries also pass the public checker. Most all-span reports are rejected by independent binder coverage; these checker rejections do not rescue the positive test oracle.

   Nine additional one-occurrence application/callee/argument span mutations, across direct, projection and optional cases, pass both the ordinary positive and public checker. Three fixtures/capability views still pass after every labelled argument is changed to `~wrong`. Supplying only the expected pending decision record in memory also makes the full positive pass for the baseline and those declaration/span controls. These are explicitly labelled reviewer adapters, not emitted product evidence.

   `check_application_vectors` is still never called. The optional fixture and exact assertion still use `~flag`, and OCaml 5.3.0 confirms `Labelled "flag"`, not `Optional "flag"`. Partial/callback/labelled vectors and metadata-versus-executable source facts remain insufficiently frozen. The separate partial fixture has only an argument-count existence check. R7 correction items 2–3 remain open.

3. **P1 — Dune dictionaries are now locally satisfiable, but remain neither schema-valid complete certificates nor provenance tests.**

   The R8 change to `test/family/host_evidence/r3/test_future_contracts.py:57–103` fixes the earlier equality/type contradiction: `assert_dune_context(complete_context(expected), expected)` now passes for all seven cases. The ordinary certificate test also passes. This is useful but does not establish schema validity. Every complete positive report carrying `dune_context` is rejected as an unknown field by both decoders.

   The resulting expectations still omit authenticated unit/stanza/support-input identities and command derivations. There are also concrete inaccurate values:

   - The collision-A fixture has Dune's default wrapping, and its expectation says `wrapped=True`, but the helper reads `wrapper` and produces `wrapper=False` and `ownership.wrapper=False`.
   - The private-module context has `ownership.unit=None` and no private-module status. Its `exported=[visible] / hidden=[hidden]` describes `.mli` visibility, not the separate Dune private boundary.
   - Generated origin remains a sparse input/output/recipe string, not authenticated copy and action derivations; the prior physical-input distinction is overwritten by the `generated` dictionary.
   - `standard=True` plus `[-w, -27]` is not the effective compiler flags.
   - The installed command's `input` is boolean `True`, not the physical input or input derivation; no command occurrence or argument derivation is represented.

   Lines 142–184 still validate only the original context-free report. All **42 committed provenance mutations** add the unsupported field and are rejected with exactly `host-evidence: unknown field dune_context`. No mutated report reaches schema-valid provenance checking. The installed-command mutation also changes its shape from dictionary to list. Private/wrapper status and generated-output identity still have no committed paired mutation. The new local mutation-sensitivity test adds an unknown `forged` key and checks dictionary inequality; it cannot substitute for the requested one-fact valid-schema cases.

   A deliberately bogus future-shape adapter passes all seven raw checker contracts when it accepts the initial `bundle.json` by filename and rejects every mutation with any of three unrelated diagnostics: unknown field, no host, or unsupported context (**21/21 passes**). This adapter projects the currently unsupported context field out only for the existing schema call; it is an oracle-isolation experiment, not a claim of public schema acceptance. It demonstrates that no required provenance diagnostic or semantic decision is checked. R7 correction items 4–5 remain open.

4. **The import regression is fixed; ordinary checks and physical controls are retained.**

   The missing `node_identity` import is present. All sixteen new ordinary `test_implemented_*` methods pass. Direct invocation of every capability positive reaches line 297 and fails because `capability_decision` is absent; none fails with `NameError`. The seven Dune producer and seven checker tests reach the missing-context equality at line 59. Every committed checker method runs all six negative checks first. Full per-test traces are preserved in `execution-audit.json` and `expected-failures.json`.

   The independent negative-pattern positive control still performs its own generate/check calls and passes. The two negative-pattern tests remain expected failures because product generation/checking accepts the bad pattern; the isolated compiler rejects it with `Variable "x" must occur on both sides of this "|" pattern`. The four H3 probes are unchanged, execute independently, and remain deferred. They do not require H3 implementation in this correction.

   Exact copied Dune fixtures build in an isolated tiny project, including `(private_modules private)`. The copied/generated outputs, SHA-256 output and installed command target also build. These R7 fixes remain closed.

Only one R8 commit, `5d8583dfcc962c0d1c66f33cf637debd4782ebc7`, is in the reviewed range. It changes two Python test files inside `test/family/host_evidence/**`, within the ACL. It adds no product implementation. No tests-first product implementation cycle is claimed; the newly green negative tests are not semantic TDD evidence because they require the known false acceptance. No push occurred.

Verification used the matching existing Nix shell: **OCaml 5.3.0 / Dune 3.18.2**. All builds were serialized with Dune `-j1`; no frontend/full-repository/Lean build ran. Complete commands, working directories, return codes and logs are in `gate-results.json`. The `@all` invocation below is confined to the copied tiny fixture project, not CABOL.

| Exact command | Working directory | Outcome |
|---|---|---|
| `timeout --kill-after=10s 10 ocamlc -version` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 10 dune --version` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 host-evidence-build` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-syntax` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 180 make -j1 test-host-evidence-checker` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_r2_red.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r2/test_capability_contracts.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h1_r3_mutations.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_h1_r4_mutations.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r5/test_h1_r5_bundle_integrity.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_capabilities_r4.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_future_contracts.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r4/test_negative_patterns_future.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 120 python3 -B test/family/host_evidence/r3/test_h3_future.py -v` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 90 dune build -j1 @all` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/physical-dune-controls` | Exit 0 |
| `timeout --kill-after=10s 90 dune build -j1 fixtures/copy_origin/copied.ml fixtures/context/generated.ml fixtures/context/generated.sha256 fixtures/installed_harness/client.cmo` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/physical-dune-controls` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing open_cases.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-open_cases.ml` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing optional_application.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-optional_application.ml` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing pattern_matrix.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-pattern_matrix.ml` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing negative_patterns.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-negative_patterns.ml` | Exit 2; expected incompatible-or-pattern compiler refusal |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing bindings_and_scopes.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-bindings_and_scopes.ml` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing modules_and_signatures.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-modules_and_signatures.ml` | Exit 0 |
| `timeout --kill-after=10s 10 ocamlc -dparsetree -stop-after typing applications_and_metadata.ml` | `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review/compiler-applications_and_metadata.ml` | Exit 0 |
| `timeout --kill-after=10s 10 git diff --check df34856960ec3aa9738673430ce35528c17189a9..5d8583dfcc962c0d1c66f33cf637debd4782ebc7` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 10 git status --short` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 10 git rev-parse HEAD` | `reviewed worktree` | Exit 0 |
| `timeout --kill-after=10s 240 python3 -B /tmp/host-evidence-h1-r8-astra-5d8583dfc-review/execution_audit.py > /tmp/host-evidence-h1-r8-astra-5d8583dfc-review/execution-audit.log 2>&1` | reviewed worktree | Exit 0; 70 methods, 172 positive-adapter observations, 32 capability checker controls, 21 future-shape checker controls |

The capability suite reports 48 tests with 16 expected failures; Dune reports 15 tests with 14 expected failures; negative patterns reports three tests with two expected failures; H3 reports four expected failures. The named syntax gate passes 13 A tests (two expected failures) and four B tests. The named checker gate passes its independent test. R2/R3/R4/R5 structural/schema guards also pass.

All evidence is under `/tmp/host-evidence-h1-r8-astra-5d8583dfc-review`, including scripts, complete logs, individual submitted reports, schema results, source-fact comparisons and isolated fixtures. The R7 orchestration/instrumentation helpers were adapted for R8; every observation reported here was freshly executed against the reviewed R8 SHA. Reviewer adapters changed imported module globals only. Their outcomes are separated from actual public-checker outcomes.

**H1 remains partial. No A–B acceptance or H2/H3/lane/milestone progression follows. The build/test lease is RELEASED.**
