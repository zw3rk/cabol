**REJECT — the constructor/direct-proof tranche remains incomplete. No later tranche may proceed.**

Candidate: `f169423b00a2ab558254c981a49563473465a26d`.
Range: `e5516537cc311ddc203eb357642ce347f078579d..f169423b00a2ab558254c981a49563473465a26d`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence: `/tmp/schema-v2-f169-independent-8efw1k5f`.

The exact preserved e551 review, applicable instructions, frozen constructor/direct-proof work order, and full two-file correction were consulted. The candidate was clean and immutable throughout. This is a correction review for this tranche only.

1. **P1 — nullary classification is still a self-asserted argument-erasure path.** At `locked_surface_occurrence_schema.py:1343–1371`, the new rule resolves a classification from the same authority's evidence registry and compares outer subject/source/host/span/constructor fields. It accepts `argument_spans=[]` without an independent admitted constructor-input inventory. The general evidence validator at lines 170–205 checks `trusted is True`, a nonempty tool label, basic identity enums, and content/hash integrity. Canonical payload-to-outer-fact agreement applies only to `kind="receipt"`, not this classification. No independently enrolled classifier, tool authority, signature, accepted constructor-input declaration, or authenticated classification result is consulted by the new path. A label such as `constructor-admission` does not establish that the tool ran.

The independent public collector preserves four false classifications, each accepted with exactly zero errors/status through all seven paths:

- Erase the known argument from the unchanged `Fixture.Data.Int 0` producer and add matching outer classification fields with `argument_spans=[]`, `trusted=true`, and arbitrary content bytes.
- First encode canonical classification content with the real nonempty argument span; then set the outer `argument_spans=[]` while retaining those original bytes/hash. The producer's argument inventory is emptied. The content and outer facts contradict each other, yet every path accepts.
- Recompute canonical content after making the same false empty-inventory assertion. Every path still accepts; self-consistent hashes do not independently establish the claim.
- Give that false classification an arbitrary unregistered tool label. Every path still accepts.

All source/host/expression bytes remain exact; the expression still contains the known `0`. Semantic registry digests, authority/catalog hashes, fixture pins, expected documents, and unrelated runtime receipts are coherent. These are 28 false accepts. The unchanged literal and the same literal with an honest nonempty classification both pass. Erasing the argument while retaining the honest nonempty outer classification rejects with the intended diagnostic. The permanent negative at `test_locked_surface_occurrence_schema.py:4281–4288` covers only that last, self-contradictory outer inventory; it does not establish independent nullary admission.

**Trust boundary:** the whole authority package remains protected by the separately pinned catalog. A submitted production ledger cannot silently replace those fixed bytes. These probes deliberately enroll controlled malformed packages, as required by the frozen structural-admission matrix. The defect is the new structural closure rule treating candidate-local assertions and arbitrary bytes as sufficient nullary evidence, not a demonstrated bypass of production catalog pins. The retained fixed-catalog test still rejects unrepinned proof substitution through the real loader and both CLI flags.

2. **P1 — permanent malformed-result assertions still accept exceptions and do not independently prove each CLI refusal.** The helper now returns structured values and records ledger immutability. However, `_public_result_text` at lines 4471–4479 converts exception records into nonempty strings and CLI results into nonempty `status=...` strings. Shape/hash/span assertions at lines 4347–4379 use only truthiness. Restoring the former constructor-kind membership operation narrowly, so list/map kinds raise `TypeError`, leaves the complete permanent `test_constructor_proof_public_matrix` passing: one test, zero failures, zero errors. Both test-schema and checker-schema copies were mutated; hashes, pins, unrelated semantic guards, and public loader/audit implementations were preserved. `malformed-kind-exception-mutant.py`, its full test log, and `sensitivity-results.json` retain the exact experiment. Negative cases must explicitly reject exception records, require the intended diagnostic, and assert an integer nonzero status for each CLI independently.

3. **P1 — expected metadata remains stale in the public helper, and required adjacent/control coverage was not restored.** The unchanged helper baseline now correctly passes all seven paths. But `run(candidate)` updates candidate authority/catalog hashes while `checker.validate_document(expected, candidate_document, ...)` still receives the original expected metadata at lines 4578–4595. Two independent valid controls—consistently renaming the output identity and consistently renaming the literal-source identity—pass the other six paths and fail only document validation, with exactly three frozen authority/catalog-metadata drift errors. Ledger bytes stay unchanged. `helper-controls-results.json` preserves these results. Thus the helper is coherent for its unchanged baseline but not for separately repinned candidates.

The 15 named adjacent cases and four alternate original valid controls removed across e3-to-e551 remain absent from the replacement constructor methods; this delta does not restore their mapping. The valid-controls method still performs three direct validations only, including a sidecar relabel and the self-asserted nullary fixture. The required faithful source-plus-typed-input constructor/sidecar chain, full public valid-control coverage, fixed-catalog constructor substitution regression, and complete faithful constructor graph matrix remain unfinished. Broader shape families also still lack the frozen intended-diagnostic assertions. These are outstanding prior requirements, not new tranche scope.

The prior correction has verified gains:

- All four previously surviving literal/source mutations now reject through all seven public paths: wrong enrolled source, contradictory source alias, foreign source qualifier, and wrong token span. The new byte check uses the explicitly selected enrolled source. A same-byte program record cannot stand in for a literal record. An explicit coherent rename of the literal record and its argument reference passes the independent public collector; renaming the record without changing the reference rejects. This distinguishes identity resolution from equal content without hardcoding a local ID.
- Explicit `type=null` on output content now rejects through all seven public paths. Wrong non-null output type remains rejected.
- The unchanged permanent helper baseline passes all seven paths, returns structured results, and verifies ledger bytes. That closes the original baseline failure, but not its repinned-control metadata issue or exception assertions.
- The old `direct-occurrence-proof-cycle` now has a canonical constructor/proof and an actual typed argument span, and explicitly requires a namespaced cycle diagnostic. Pruning only edges incident to `direct-plan` now causes one intended permanent-test failure with zero test errors. The remaining local self-cycle diagnostics do not satisfy the required namespaced assertion. The old false-positive cycle test is repaired.
- The faithful mixed qualified cycle still rejects through direct context validation and the real catalog loader, from either authority, while its paired DAG passes exactly.

Validation results:

- Historical C01–C10, fifteen adjacent cases, five original controls, and the previous focused malformed collector: 336 public calls, no false accepts/rejects, no exceptions, all scratch ledgers unchanged. The 175 historical/adjacent intended-diagnostic assertions pass.
- Additional nullary/type/identity collector: 18 cases, 126 public calls, the four false-accept cases above, no false rejects or exceptions, all scratch ledgers unchanged.
- Complete mandatory-field/span collector: 170 malformed direct cases, zero false accepts and zero exceptions.
- Pure Make: 48 legacy tests in 0.069s and 78 schema tests in 87.112s, both passing.
- Six narrow semantic mutants (source-token bytes, literal kind, source alias agreement, source qualifier, declared output type, and known argument inventory) are killed by the selected permanent case on each of seven independently selected assertion paths: 42 intended failures, zero harness errors. The selector copies the actual permanent mutation and assertions, limits only the unrelated case/shape loops, and runs the real temporary Git helper. Each CLI is independently selected; an earlier direct-path assertion cannot substitute for its result. Exact selected test source and each mutant/log are preserved. For output-type sensitivity, both redundant implementations of declared-type agreement were disabled so one could not mask the other.
- Five additional nullary binding mutants (kind, subject, source, host, span) each turn their corresponding independently enrolled negative into an exact accept on all seven paths: 35 calls, no ledger changes. These establish that the new comparisons are active; they do not authenticate the classification's meaning or supply missing permanent cases.
- The malformed-kind clean-error mutant survives the complete permanent public matrix, as described above. The corrected old cycle regression kills its narrow edge-removal mutant.

The bounded correction remains within:

```
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

Use the existing frozen constructor/direct-proof work order and the controller's nullary design decision. The next work order is:

1. Commit red public cases for all coherent nullary self-assertions, particularly canonical content that contradicts the outer facts, and for the two valid repinned helper controls. Retain all now-passing earlier cases, exact source bytes, and correct cycle diagnostics.
2. **Fail closed for nullary direct-product closure in the present shared schema.** An unsupported or unproved construction remains an exact owned open consumer dependency. Do not invent another candidate-local trust flag, tool label, classification wrapper, or candidate-selected verifier. Do not parse constructor text, count tokens, use a constructor-name whitelist, execute an interpreter, or introduce arity heuristics. The current unit fixture does not provide an independently admitted nullary construction. Represent its lack of admission honestly until a separately approved authority mechanism exists.
3. Repair the public helper so expected-document metadata matches each actual controlled enrollment. Keep coherent malformed repinning separate from unrepinned fixed-catalog refusal. Validate result shape, reject exceptions, assert exact intended diagnostics and each CLI's integer status, and preserve ledger bytes for every call.
4. Restore the 15 adjacent cases, five original controls, faithful source-plus-typed-input constructor/sidecar chain, complete graph matrix and fixed-catalog substitution coverage required by the frozen work order. Preserve exact case IDs or an explicit permanent mapping. Retain canonical local producer/proof resolution, all typed fields, literal/source identities and corrected graph edges. Constructor product-input alias/namespace obligations from the preceding review remain part of the frozen matrix; this review did not expand into further speculative probes.
5. Run the frozen focused commands and bounded pure Make under the controller lease, commit the correction, verify the exact clean SHA and two-file ACL, and stop for a fresh independent review. Repeat public source/nullary/canonical-content controls and narrow predicate sensitivity, including each CLI independently. No pinned-source, migration, full92, final-schema or integration progression belongs to this correction.

Exact executed command arguments and exits for the primary sequential driver are in `baseline-commands.json`. Commands run from the candidate worktree:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 /tmp/schema-v2-f169-independent-8efw1k5f/run_baseline.py
# Sequential timeout-120 public collectors: historical10, adjacent15 --extras,
# controls5 --controls, focused-adjacent; timeout-90 graph, old-cycle,
# complete-shapes/helper and intended-diagnostic/fixed-catalog collectors;
# timeout-180 make test-locked-surface-reconciliation-schema.
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-f169-independent-8efw1k5f/probe_novel.py --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 --output /tmp/schema-v2-f169-independent-8efw1k5f/novel
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 /tmp/schema-v2-f169-independent-8efw1k5f/sensitivity.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-f169-independent-8efw1k5f/nullary_sensitivity.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-f169-independent-8efw1k5f/helper_controls.py
sha256sum -c /tmp/schema-v2-f169-independent-8efw1k5f/immutable-inputs.sha256
git status --short --untracked-files=all
git rev-parse HEAD
```

All collectors/drivers and Make exit 0. Collector exit 0 means collection completed, not qualification; intended mutant failures and surviving mutants are recorded separately. No new red-checkpoint replay or additional tests ran after the controller requested the final bounded verdict. Full SHA-256 input checks for schema, test, checker, Makefile and CLAUDE.md pass. The requested range modifies only the two ACL files: 163 insertions, 32 deletions. The worktree is clean and HEAD remains exact. No repository edit, ledger edit, commit, integration, push, deployment, Dune/Lean build or production generation occurred.

**The serialized campaign build/test lease is explicitly released. No later tranche progression is authorized by this rejected checkpoint.**
