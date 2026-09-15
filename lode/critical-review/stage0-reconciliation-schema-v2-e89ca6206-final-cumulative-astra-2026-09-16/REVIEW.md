**REJECT — the tranche still admits a cyclic product graph and has three malformed-value exception paths.**

Reviewed immutable clean HEAD `e89ca6206e107e38343123626ca33e235aa593f1` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, cumulative range `6a7a180681c753c20078cd24215f36893d1d6674..e89ca6206e107e38343123626ca33e235aa593f1`: **57 commits, exactly the two authorized schema/test files**. This report does **not** authorize integration.

1. **P1 — the admitted `typed_products` registry spelling bypasses the namespaced cycle check.**

   Local authority validation selects `products` with a `typed_products` fallback, and `_context_records` enrolls both spellings. However, [_validate_context_graph](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1682) uses `_records(authority, "products")`. When both authorities use only `typed_products`, their product nodes and producer maps disappear from that graph.

   The existing source-backed `namespaced_ordinary_cycle_fixture()` contains `A.plan → B.plan → A.plan`. Start with that fixture and, independently in each authority, make this sole registry change:

   ```python
   authority["typed_products"] = authority.pop("products")
   ```

   Preserve the schema's normalized semantic digest. Source bytes, expression/argument spans, types, cross-authority declarations, products, producers and receipt identities do not change. Enroll the exact changed authority bytes under a freshly pinned temporary catalog.

   | Variant | Five API routes | Both CLI routes |
   |---|---|---|
   | Canonical `products` cycle | Exact namespaced-cycle diagnostic | Integer status 1 |
   | Same cycle under `typed_products` | **All `[]` — false acceptance** | **Integer status 0, empty stderr** |
   | Actual source-rewritten canonical DAG | All `[]` | Integer status 0 |
   | Same DAG under `typed_products` | All `[]` | Integer status 0 |

   All **28 route results** were recorded. The authority and loader routes check both starting authorities; these are not isolated-root probes. Each source variant uses its own temporary Git census and complete catalog enrollment. Document expectations are produced by the real `checker.expected_document`. Every scratch ledger remains unchanged. The alias cycle has seven false accepts, including final audit.

   The probe overrides only the test fixture's digest refresher to use the same registry selection already used by production validation. It does not patch a production validator, graph, loader, catalog decision, or expected-document constructor. The original test refresher assumes the canonical key and would otherwise manufacture an unrelated digest mismatch. The exact override and four input authorities are preserved in the evidence directory.

   **Required correction:** make product registry admission and graph construction use one consistent contract. A spelling accepted during authority validation must not remove nodes or edges later. Given the unreleased policy, explicitly refusing the alternate spelling is a valid design choice; there is no requirement to preserve it. Alternatively, if it remains admitted, resolve it once and use the resolved registry consistently. Do not add new aliases, compatibility adapters, or graph-only exceptions. Keep ordinary, direct-construction, declared and qualified edges, every output, and exact namespace identities intact. Retain canonical cycle/DAG controls and the alternate-spelling case through all seven routes; if the alternate spelling stays supported, its DAG must pass and its cycle must report the cycle diagnostic. If it is removed, both uses must give the explicit unsupported-spelling diagnostic.

2. **P2 — malformed authority/catalog values still escape as Python exceptions.**

   An independent recursive shape sweep starts from three accepted fixtures: the basic authority, runtime authority, and runtime authority with a valid virtual sidecar derivation. It independently replaces each selected registry/record/field with `null`, `true`, `false`, `1`, `[]`, `{}`, `""`, or `"absent"`, then refreshes its semantic digest. It covers **7,104 cases** in **2.004s**. It records exactly **14 exceptions**, all in these two authority families:

   - At [_evidence_map line 215](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:215), `products: true` and `products: 1` are iterated after the authority has already recorded that the registry must be a list. This raises `TypeError: 'bool'/'int' object is not iterable` in all three fixtures: six sweep exceptions.
   - At [virtual derivation producer binding line 1166](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1166), list/object values for proof `origin_host`, proof `output_host`, producer `host_ref`, or producer `output_host` reach set construction or membership. The eight variants raise `TypeError: unhashable type: 'list'/'dict'`. The proof's earlier string/binding diagnostic does not prevent this later operation.

   Separately, [validate_catalog](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1985) records a missing/malformed `required_reconciliation_schema`, then tests its list/object value against a set. Both values raise `TypeError`. A valid v2 schema value is the paired accepted control.

   The full public-route checks confirm the consequences:

   | Mutation family | Authority validation / schema audits | Catalog loader / document validation | Both CLI flags |
   |---|---|---|---|
   | `products: true` or `1` | Exceptions | Exceptions | Exception escapes; no integer status |
   | Four virtual proof/producer host fields, each `[]`/`{}` | Exceptions | Exceptions | Exception escapes; no integer status |
   | Catalog reconciliation schema `[]`/`{}` | `[]`, because authority is unchanged | Exceptions | Exception escapes; no integer status |

   There are **70 authority-family public exceptions**: ten malformed cases × seven routes. Catalog cases add **eight public exceptions** on their four affected routes. Authority controls and catalog controls pass their applicable routes with exactly zero errors/status. Additional `products` null/map/empty-list/false cases return structured errors; separately changed virtual proof input/output hashes retain their intended rejections. The authority collector has **126 route results**, and the catalog collector has **21**. All scratch ledger byte checks pass. The public helper keeps the OCaml physical source at the CABOL-owned `src/cabol.ml` path. Every negative starts from a fresh copy of its accepted authority; catalog pins and expected metadata are recomputed coherently.

   These failures concern structural admission of separately enrolled malformed authorities/catalogs. They do **not** demonstrate that a submitted migration ledger can replace the production trust root. Collector status 0 means collection completed; captured exceptions and CLI `status: null` are failures, not rejection successes.

   **Required correction:** guard registry types before iteration, and validate/resolve host identifiers before dependent lookup or membership. Use a string-safe enum check for the catalog field. Return specific error strings while continuing independent validation where safe. Do not swallow exceptions broadly, skip complete authority validation, or weaken digest/host/receipt checks. Add independent paired malformed controls through each affected public route, asserting lists of strings for APIs and ordinary integer nonzero CLI statuses. Preserve later-record diagnostics and the existing exact-copy, sidecar, hash and cycle checks.

**One bounded correction package.** Keep the existing two-file ACL. Resolve the product registry contract and all three exception sites together, with red/green tests for the exact cases above. Retain the 7,104-case sweep result as review evidence; a permanent compact shape matrix may share fixture setup but must keep the cases independent. Include safe alternate-registry shape handling under the chosen admission contract. Independently remove each new production guard/normalization rule and show its intended permanent assertions fail, including both CLI routes separately. Freeze the correction, obtain fresh Astra review, rerun the official full gate under the controller's lease, then resume final cumulative acceptance. No new language syntax, catalog enrollment, migration-ledger edit, or broader evaluator belongs to this correction.

Verification and limits:

- The complete 2,094-line production validator was inspected, together with affected fixture/helper/test bodies, the 94-method AST inventory, original schema design, frozen constructor work order, prior graph/structured-rejection findings, and exact e89 acceptance/full-gate receipt. All **42** preserved schema review/receipt files are inventoried and hashed. After the counterexamples were confirmed, the controller explicitly directed this review to finish the decisive report without further exploration. A fresh line-by-line rereview of every remaining test and every historical report was therefore **not completed**; this rejection must not be read as acceptance of unaudited remainder.
- Nine retained focused tests pass, including the latest non-invocation and virtual-copy repairs, virtual sidecar proof, malformed registries/identifiers, namespaced declared/inferred graph, mixed null-qualifier graph, valid public constructor enrollment, and the repaired multi-argument fixture. The discovered cases are missing from those retained controls. No new product guard was disabled during this review, so no new guard-removal sensitivity acceptance is claimed.
- The latest e89 full-gate receipt matches the current schema/test/checker hashes and records **48 legacy tests + 94 schema tests passing**, schema time **62.313s**. I did not rerun that gate. A passing receipt does not discharge the counterexamples above.
- Source/callee/type compiler qualification, later pinned-source semantics, migration-conflict work, and permanent full92 remain separate acceptance obligations. The graph probes establish provenance-check behavior; they do not execute cyclic modules or claim real language compilation. Hash agreement alone is not treated as proof of a transformation's semantics. No new circular proof or candidate-selected compiler execution was introduced by these probes.

Exact bounded commands, run from the candidate root, use this evidence-directory prefix:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e89-final-cumulative-hh90kn28
```

```text
python3 -B <evidence>/sweep.py
  exit 0; 7,104 cases; 14 captured exceptions; 2.004s
python3 -B <evidence>/public_probes.py
  exit 0; 126 route results; 70 captured exceptions; 2.738s
python3 -B <evidence>/graph_probes.py
  exit 0; 28 route results; seven false accepts; 3.754s
python3 -B <evidence>/catalog_probes.py
  exit 0; 21 route results; eight captured exceptions; 0.580s
```

Each command ran under outer `subprocess.run(..., timeout=45)`; nested Git operations retain their 30-second bounds. One initial extraction of the public helper omitted its module's postponed annotations and stopped with reviewer `NameError: Callable` before validation. The corrected helper preserves `from __future__ import annotations`; the initial script remains as `public_probes.initial.py`. This is a reviewer harness correction, not a candidate finding.

The focused command used the same 45-second outer limit:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_virtual_host_accepts_only_exact_enrolled_sidecar_proof
  OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions
  OccurrenceSchemaV2Test.test_malformed_registries_aliases_and_duplicate_ids_are_rejected
  OccurrenceSchemaV2Test.test_namespaced_graph_includes_declared_and_inferred_edges
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
  OccurrenceSchemaV2Test.test_constructor_proof_public_helper_valid_enrollment
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct
  OccurrenceSchemaV2Test.test_authority_backed_non_invocation_is_a_real_positive
  OccurrenceSchemaV2Test.test_virtual_copy_origins_return_structured_errors_on_all_routes
```

Executed as one argument vector: **exit 0, 9 tests in 15.176s**, process time 15.305s. Exact argv and log are retained in `focused-command.json` and `focused.log`.

Integrity commands all exit 0: `git merge-base --is-ancestor` for the specified base/HEAD; `git diff --check` for the complete range; `git rev-list --count` gives 57; and `git diff --name-only` gives only the authorized schema and test files. Candidate status is empty, HEAD remains e89, and tree remains `24f27467b9e97adf01c58fe69f298bb3082f013d`. AST inventory is **74 → 94 distinct test methods**, with no removed or duplicate method.

```text
schema SHA-256:
a31e984d08e84ba2d1acded9d6f83c755dd9f05a59c75cd0ab543a1d2cd943c2
tests SHA-256:
fe69fd23e7644d97486a84349b7f6fa01ecbf53197c4bec03c2045e5b2882a00
checker SHA-256:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger SHA-256:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Only hashes were read from the real migration ledgers. No candidate edit, integration, full/heavy gate, push, deployment, or stage advancement occurred. The evidence directory retains scripts, structured outcomes, exact graph inputs, focused results, integrity records, and its own manifest. Only this requested report was written in the controller repository. **Stage 0 and every language census remain outside this review's completion claim.**
