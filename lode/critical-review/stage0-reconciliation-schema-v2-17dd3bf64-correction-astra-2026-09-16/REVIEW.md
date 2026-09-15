**ACCEPT the bounded correction `17dd3bf6413a8a84aab35d9c6137ecd6e2087253`. The cumulative schema-v2 tranche remains unapproved. A separate live-v2 canonicalization package is required.**

Reviewed immutable candidate `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against `42dfacefc5335a1580f64179d63eeb4e102578ac`. The red commit is `ecb724f1e7e137dfa273b61710ee89cb969002c1`. Authority is the preserved [42d cumulative rejection](../stage0-reconciliation-schema-v2-42dfacefc-final-cumulative-astra-2026-09-16/REVIEW.md) and the user's current direction that nothing has been released and compatibility must not be retained. Historical design compatibility instructions do not authorize live-v2 aliases under that direction.

The two-commit correction changes exactly the authorized schema and schema-test files: 140 insertions and 8 deletions. The red commit changes tests only; the following commit changes the three production guards only. No existing test method was removed or renamed: the distinct method count increases from 101 to 104, with no duplicates. This is a review of those three corrections and their regression evidence, not a fresh acceptance of the complete 63-commit tranche.

1. **Canonical occurrence arguments — accepted.** At schema lines 1558–1560, the presence of `argument_roles` produces an explicit unsupported-spelling error, regardless of value or equality with `arguments`. Only `arguments` supplies the occurrence inventory. The namespaced ordinary graph still consumes canonical `arguments` at line 1705; the correction adds no fallback or normalization to that graph. Its existing product-output, declared-dependency, qualified identity and constructor traversal remain intact.

   The new permanent test exercises canonical cycle/DAG, alternate-only, equal duplicate, null, list and object spellings through all seven public routes. Both starting authorities participate in authority and loader validation. Cyclic and DAG Stage 0 cases use honestly unobserved execution with owned open dependencies. The canonical cycle gets the cycle diagnostic; the canonical DAG succeeds exactly at Stage 0 and fails final audit for its unobserved execution. An observed canonical DAG succeeds exactly through all seven routes. Thus unrelated final-open or receipt failures cannot substitute for the required alias or cycle diagnostic.

2. **Runtime argument indexes — accepted.** At lines 889–892, every submitted runtime-vector element must be a dictionary whose index satisfies `_integer` before the unchanged exact vector equality check. `_integer` admits integers and excludes Boolean values; floats, missing values and containers fail. The existing ordered namespace, kind, reference, type, hash and artifact/result checks remain active.

   Permanent paired tests cover both positions with canonical integers, Boolean and float equivalents, null, missing, list/object indexes, negative/out-of-bounds/duplicate indexes, and malformed whole records. They require structured diagnostic lists, exact successful integer controls, ordinary integer CLI return values and explicit final API/CLI rejection. Standalone final `validate_outcomes` is also checked. Authority validation and the catalog loader remain exactly successful for otherwise-valid authorities containing malformed runtime-vector positions: the specified outcome-validation routes own this runtime contract. The retained zero/multiple-input, proof-reference and artifact/vector controls passed in the owner's nine-test receipt; this reviewer also checked that the correction does not alter their code.

3. **Dependent malformed closure subjects — accepted.** At lines 1808–1814, `_string` checks the dependency subject before the occurrence dictionary lookup. A malformed subject adds a closure diagnostic and sets the occurrence to `None`; it is not stringified, caught by a broad exception handler, or used to stop the outer closure traversal. Existing binding errors remain. Later closure checks continue.

   The permanent test mutates the enrolled dependency, outcome stage and submitted closure together. It covers valid/unknown/empty strings, null, integer, list and object values through all seven routes. The list/object cases with a later changed closure domain require that later diagnostic on every document/CLI route. Valid controls return exact empty error lists and successful CLIs. Unknown-string and malformed controls return structured errors and ordinary nonzero CLI statuses. This reaches the dependent failure seam identified in the rejection.

Independent verification and sensitivity:

- Ran the three new permanent methods plus `test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes`, `test_multi_argument_source_and_product_resolutions_remain_distinct`, and `test_constructor_proof_valid_controls` in one `python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py …` argument vector under `subprocess.run(..., timeout=60)`: **exit 0; 6 tests passed in 42.813 seconds**. Exact argv and output are retained below. This is focused verification, not the full gate.
- Read the owner's public collector, all five emitted mutant diffs, permanent assertion helper, enrollment helpers, command receipts and red/green evidence. The owner records nine focused tests passing in 36.871 seconds and a test-only red command exiting 1. No new claim is made that this reviewer reran that exact nine-test command or the exact historical red checkout.
- Copied the reviewed collector into a new evidence directory and independently reran `python3 -B <evidence>/probe.py baseline`, with a 60-second subprocess timeout. **Exit 0; all three methods pass; 322 public route results, 46 unchanged scratch ledgers and 138 fresh `checker.expected_document(repo)` derivations.** The wrapper replaces only the expected-document argument with the real independently derived document. Catalog pins are fixture enrollment pins; production admission and audit decisions remain active. This independently closes the permanent helpers' limitation that their direct document API calls otherwise use fixture-derived expected data. Both CLIs use the real checker routes.

The same copied collector reran each reviewed scratch mutant separately under a 60-second subprocess timeout. Each collector exited 0 because the exact expected sensitivity failures occurred:

| Scratch mutation | Intended assertion failures | Stage 0 CLI failures | Final CLI failures |
|---|---:|---:|---:|
| Remove only the `argument_roles` presence rejection | 70 | 10 | 10 |
| Restore the legacy occurrence-inventory fallback | 70 | 10 | 10 |
| Remove only the integer predicate from runtime records | 24 | 4 | 4 |
| Restore the unguarded dependency-subject lookup | 30 | 6 | 6 |
| Drop canonical ordinary graph argument edges | 7 | 1 | 1 |

All mutant runs have zero unittest harness errors. This does not mean the closure mutant is exception-free: its restored list/object exceptions are captured by the public fixture and correctly fail the structured-result and CLI assertions. Runtime type sensitivity includes the standalone outcome assertions. The failing labels match the intended negative cases; the canonical successful controls remain successful. The graph-edge mutant specifically loses the canonical cycle diagnostic on all seven routes. No candidate file was mutated for sensitivity.

**Required next package: canonical live-v2 field names and layouts.**

The saved `remaining-alternate-field-inventory.json` has 69 syntax occurrences and 16 distinct name pairs. It is a useful starting point, not a complete semantic inventory. Fourteen pairs are alternate names for the same field in the same live-v2 record:

| Current primary spelling | Alternate spelling to reject in that record |
|---|---|
| `local_id` | `id` |
| `sinks` | `sink_registry` |
| `evidence` | `evidence_registry` |
| `reasons` | `reason_registry` |
| `semantic_registry_sha256` | `registry_sha256` |
| `reconciliation` | `consumer_reconciliation` |
| sink `resolved` | sink `resolved_callee` |
| virtual host `origin` | virtual host `origin_host` |
| product `type` | product `result_type` |
| product `producer` | product `producer_occurrence_id` |
| `host_ref` | `host_id` |
| `sink_ref` | `sink_id` |
| `product_ref` | `product_id` |
| `source_ref` | `source_id` |

These fallbacks operate inside the live v2 validator. Rejecting unequal duplicates alone is not canonical-only admission. Independent coherent duplicate-field probes return exactly `[]` from `validate_authority` for the applicable basic/runtime fixtures, including registry, identifier, sink, product, occurrence and resolution aliases; results are retained below. The `origin` and row-reconciliation cases were classified by their direct same-object fallback sites, not claimed as independently executed alias probes.

The two same-name inventory entries are `obligation.predicate_ref` versus `obligation.expectation.predicate_ref` and the corresponding `guard_ref` pair at lines 654 and 658. They are not different spellings, but the code substitutes the nested value for the same trusted constraint. They are alternate layouts, not evidence of two independently checked semantic values. An independent probe moves both obligations' predicate references into nested expectations and gets exactly `[]` from authority and outcome validation. The next package must select the canonical authority-obligation layout and reject the alternate location, including equal/conflicting duplicates. Submitted outcome expectations remain a distinct contract and retain their own `predicate_ref` and `guard_ref` fields.

The syntax inventory misses `dependencies`/`obligations`: `_dependency_registry` chooses between them through local variables at lines 471–477. This is also a live compatibility alias; an equal duplicate is independently accepted. It must be included. The next inventory must also inspect `_obligation_map`'s authority-wide `outcome_obligations` versus occurrence-local `stages` fallback and define one unambiguous trusted-obligation representation. Do not mistake explicit occurrence coverage or submitted outcome stages for compatibility merely because both describe stages.

Canonicalization must be record-specific. An outcome stage's `id` is semantically distinct from a registry record's `local_id`. A sink's `result_type` is its return contract and remains distinct from a product's `type`. A derivation proof's `origin_host` is its own explicit proof link, distinct from the alternate name admitted in a virtual-host record. Evidence `source_ref` and `product_ref` denote different input kinds. Dependencies and `outcome_obligations` serve different contracts even though the unsupported authority field `obligations` aliases dependencies. None of those distinct fields should be deleted by a global name replacement.

The next bounded work order should enumerate paths, select canonical spellings/layouts, remove live fallback consumers, and reject unsupported fields by presence, including alternate-only, equal/conflicting duplicate, null and malformed values. Preserve namespace resolution, graph edges, receipts, diagnostic continuation, exact positive controls, paired seven-route regressions and sensitivity. Do not introduce compatibility normalization or use old live-v2 tests to authorize it. Any retained historical reader or migration path requires its own explicitly authorized scope; this review grants no new compatibility exception. This required package is separate from acceptance of the three fixes above and must precede cumulative tranche acceptance.

Evidence and integrity:

```text
Owner evidence, read without modification:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-canonical-arguments-fix-pc5g6h3l

Independent focused command/output and remaining-alias probes:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-17d-review-g6lgwn5h

Independent collector, full public results, fresh derivations,
five exact mutants, sensitivity results and command receipts:
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-17d-replay-yof3rexz

Candidate tree:
0f6570dc8e255a09f11ecf1dfff085c75fdb6273
Schema SHA-256:
e03662e31c0f5d32371e2dbc554427eba2bdc287d5f9ea146bd35bed2fdce02d
Tests SHA-256:
34dfb4f4ce25eb233f5576a402a4eca8bd9e5d60a8c1f26d81894b6d487e595c
Checker SHA-256:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
Candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
Protected controller ledger SHA-256:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Independently recomputed hashes match the owner's receipt. Base ancestry, exact two-file ACL, distinct test inventory, bounded `git diff --check`, unchanged candidate HEAD/tree and clean candidate status pass. The controller ledger was already modified before review and remains byte-identical. Only this report is written and committed in the controller. No full gate, candidate edit, integration, push, deployment, language acceptance or Stage 0 advancement occurred. After the required canonicalization work, obtain fresh review, the controller-scheduled official full gate, and final cumulative review.
