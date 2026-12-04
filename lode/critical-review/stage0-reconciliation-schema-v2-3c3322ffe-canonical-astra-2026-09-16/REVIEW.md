**ACCEPT — the bounded correction closes the e89 P1 and P2 findings.**

Reviewed clean, immutable HEAD `3c3322ffebe615a4c706db1c902b5c3938a4a643`, exact range `e89ca6206e107e38343123626ca33e235aa593f1..3c3322ffebe615a4c706db1c902b5c3938a4a643`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. I found the prior counterexamples and did not implement this correction. The [e89 rejection](../stage0-reconciliation-schema-v2-e89ca6206-final-cumulative-astra-2026-09-16/REVIEW.md), applicable instructions, complete two-file correction, changed helpers and all four new tests were reviewed. No remaining finding in this bounded scope.

This acceptance qualifies the correction. It does not replace the full gate at this commit or the required final cumulative acceptance, and does not authorize a Stage 0 or language-census completion claim.

1. **Canonical product registry: corrected.** `_product_registry` explicitly rejects the presence of `typed_products`, including null, malformed values and an equal duplicate of the canonical registry. It validates `products` through `_ids` before consumers iterate it. `_context_records` no longer enrolls the alternate spelling, and the semantic digest uses only `products`. No compatibility fallback or new alias was added.

   Independent complete-enrollment probes use the same source-backed two-authority cycle and source-rewritten DAG as the prior review. The canonical cycle returns the exact namespaced-cycle diagnostic through all seven routes; both CLI statuses are integer 1. The canonical DAG returns exactly zero errors/status. The alternate-spelling cycle and DAG both return `authority uses unsupported product registry spelling typed_products; use products` through all seven routes. Neither negative relies on a semantic-registry digest mismatch. Both starting authorities are checked through direct validation and the real catalog loader.

2. **Malformed product/sidecar values: corrected.** `products: true` and `products: 1` now return `authority products must be a list` through all seven routes. Additional null/map/false/string controls are structured rejections. Alternate-registry shapes are explicitly refused.

   Each of the four virtual sidecar fields—proof `origin_host`, proof `output_host`, producer `host_ref`, and producer `output_host`—independently rejects list/object values with `derivation proof proof-1 has malformed host identifiers` through all seven routes. The producer binding compares validated identifiers directly with the canonical origin/output host. The unsafe set construction and membership operations are gone. Valid sidecar controls succeed, and independently altered input/output hashes retain their original diagnostics.

3. **Catalog enum: corrected.** List/object `required_reconciliation_schema` values now produce the unsupported-schema diagnostic through the catalog loader, document validation and both CLI flags. The three authority-only routes remain successful because those inputs are unchanged. The enum helper excludes non-strings before set membership. No broad exception handler was introduced.

The independent collector records **35 cases and 245 public-route outcomes**, all meeting their specific expected result. Every API result is a list of strings; accepted controls have exactly `[]`. CLI statuses are ordinary integers, with zero/empty stderr for accepted controls and nonzero/specific diagnostics for rejected controls. No exception marker or missing status counts as rejection.

Each public call was also surrounded by hashes of all non-Git files in its temporary enrollment: physical source, authority, catalog, preflight and scratch ledger files. **All 253 route snapshots were unchanged.** The count exceeds 245 because each of four graph variants checks both authorities through two routes. Each of the 35 fixture runs separately passes the retained ledger-byte assertion. The collector does not replace production validation, graph logic, the catalog loader or expected-document construction. It observes calls and patches only temporary fixture catalog pins and instrumentation.

Later diagnostics remain reachable. A malformed product registry still reports a later invalid sink on every route. A malformed sidecar identifier still reports a later virtual-copy byte mismatch and a later invalid sink on every route. A malformed catalog schema still reports a subsequent malformed catalog entry. The permanent later-diagnostic test additionally covers eight shapes across basic/runtime/sidecar authorities and all four sidecar fields.

**The original 7,104-case sweep was rerun unchanged and has zero exceptions.** Its source SHA-256 remains `5e194802d32844d9c46f06c7683be979fd581d4f64ef458100fde4ab90345c9c`. It independently mutates the same selected fields with the same eight values in the same three fixtures as the e89 sweep. The run completes in 1.996 seconds; no cases were removed to obtain the result.

Independent sensitivity tests used fresh in-memory copies of the production schema, wired into both the schema API and checker. Candidate files were never edited. Each retained regression method was run against the selected narrow mutant:

| Removed or restored behavior | Permanent regression outcome |
|---|---|
| Remove only the explicit alternate-registry refusal | 14 assertion failures: cycle/DAG alternate spelling × all seven routes |
| Restore only unsafe product iteration in `_evidence_map` | 14 assertion failures: true/integer × all seven routes |
| Remove only the new sidecar field-type guard, retaining safe equality | 56 assertion failures: eight malformed field cases × all seven routes |
| Restore the former unsafe sidecar binding block | 56 assertion failures: eight malformed field cases × all seven routes |
| Restore unsafe catalog enum membership | Eight public assertion failures: list/object × four affected routes; plus two expected direct-catalog TypeErrors |

Every selected production mutant is detected. Both CLI assertions fail separately for each affected shape; an earlier route does not substitute for either CLI. The sidecar type-only mutant confirms the exact diagnostic contract, while the restored old block independently confirms exception sensitivity. The catalog's two direct-call test errors are the deliberately reintroduced TypeErrors, not harness failures. Unaffected routes and valid controls do not fail. These are production control-flow/operation mutations, not mocks that merely delete returned diagnostics.

Bounded verification from the candidate root used this evidence directory:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-3c332-canonical-review-qomn37zk
```

```text
python3 -B <evidence>/sweep.py
  Outer subprocess timeout 45s; exit 0; 7,104 cases, zero exceptions; 1.996s.
python3 -B <evidence>/public_review.py
  Outer subprocess timeout 60s; exit 0; 245 expected outcomes, 253 unchanged snapshots; 13.767s.
python3 -B <evidence>/sensitivity.py
  Outer subprocess timeout 60s; exit 0 collector; all five intended mutants detected; 26.555s.
```

The focused permanent command was executed as one argument vector under `subprocess.run(..., timeout=45)`:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_products_registry_spelling_is_canonical_on_all_routes
  OccurrenceSchemaV2Test.test_product_and_sidecar_shapes_return_structured_errors_on_all_routes
  OccurrenceSchemaV2Test.test_product_and_sidecar_shapes_keep_later_diagnostics
  OccurrenceSchemaV2Test.test_catalog_reconciliation_shapes_return_structured_errors
  OccurrenceSchemaV2Test.test_virtual_copy_origins_return_structured_errors_on_all_routes
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
```

**Exit 0; six tests passed in 43.137 seconds.** Exact argv, results and logs are retained. No full/heavy gate was run. A status-inspection command initially tried to read `focused-command.json` while that bounded test process was still running; it got a reviewer `FileNotFoundError`. The completed test process then wrote the file and passed. No test or candidate was changed in response.

Integrity checks pass: two commits, exact two-file ACL, `git diff --check` over the specified range, base ancestry, unchanged HEAD/tree and empty candidate status. The correction is 198 insertions and 24 deletions. AST inventory is **94 → 98 distinct tests**, with no removed or duplicate test method. The four new methods are the exact bounded regressions above.

```text
HEAD:
3c3322ffebe615a4c706db1c902b5c3938a4a643
tree:
bf15c5efaf53ed050b056d6bb86404fc6e55c2e2
schema SHA-256:
2b20edbdc56faef6fae0efd94facbf694322e373f071eaae5c3841b5d52ed0aa
tests SHA-256:
ea7639f1bbb9f251e788d8ac9636b47adc1846aebe1ebac2ff7312237d0401d8
checker SHA-256:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger SHA-256:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

The real migration ledgers were hashed only and remain unchanged. The evidence directory preserves the unchanged sweep, complete results, snapshots, five exact mutant sources and their failure logs, focused command/results, integrity records and manifest. No candidate edits, integration, full gate, push, deployment or stage advancement occurred. Only this requested report was written in the controller repository. The next required checks are the official full gate at this immutable commit and final cumulative review.
