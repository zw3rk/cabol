**REJECT — malformed runtime constructor proof references still escape as exceptions.**

Reviewed clean, immutable HEAD `3c3322ffebe615a4c706db1c902b5c3938a4a643` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, cumulative range `6a7a180681c753c20078cd24215f36893d1d6674..3c3322ffebe615a4c706db1c902b5c3938a4a643`: **59 commits, exactly the authorized schema and test files**. This report does **not** authorize integration of that tranche.

1. **P2 — the runtime outcome validator uses a malformed `proof_ref` as a dictionary key after authority validation has already rejected it.**

   At [schema line 870](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:870), the runtime vector builder reads `product["direct_construction"]["proof_ref"]`. Its namespaced lookup stringifies the value. When that lookup misses, [line 873](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:873) passes the original value to `_records(authority, "product_proofs").get(proof_ref)` without a string check. A JSON array or object raises `TypeError: unhashable type: 'list'/'dict'`.

   The counterexample starts from the existing accepted `runtime_authority_fixture()`. Independently change the `data-zero` product's `direct_construction.proof_ref` to `[]` or `{}`, then refresh the semantic digest and enroll the changed authority bytes under the temporary catalog's exact hash. No other semantic fact changes. Both normal authority validation and the catalog loader correctly report:

   ```text
   product data-zero direct construction proof_ref is malformed
   product data-zero direct construction has no trusted proof
   ```

   The later outcome traversal nevertheless crashes. The complete public results are:

   | Case | Authority validation and real catalog loader | Document validation and both schema audits | Both CLI flags |
   |---|---|---|---|
   | Valid `"datum-proof"` | Exactly `[]` | Exactly `[]` | Integer status 0, empty stderr |
   | `[]` | Structured proof diagnostics | `TypeError` | Exception escapes; status is null |
   | `{}` | Structured proof diagnostics | `TypeError` | Exception escapes; status is null |
   | Null, integer 1, unknown string | Structured proof diagnostics | Structured rejection | Integer status 1 |

   This is **10 public exceptions**: two malformed cases × five affected routes. The collector records **six cases and 42 route results**. Every scratch ledger remains byte-identical across validation. The helper retains the OCaml source at the CABOL-owned `src/cabol.ml` path. The independent wrapper recomputes `checker.expected_document(repo)` at every document-validation entry, including both CLI invocations: **18 fresh expected-document calls**. It does not replace a production validator, catalog loader, graph, or authority decision.

   A compact nested proof-reference sweep confirms the same boundary. It uses the accepted single-input runtime fixture and each of the two distinct Data products in the accepted two-input fixture. For each target, it starts fresh and exercises the valid reference plus 17 missing/scalar/container shapes. Across **54 cases and 162 calls**, authority validation always returns structured results. `validate_outcomes` and final `audit_reconciliation` produce **48 exceptions**, confined to eight array/object shapes × three target products × those two routes. All nine valid-control calls return exactly `[]`. The cases include empty and nonempty arrays/objects, with nested arrays/objects; no broader mutation family was explored after confirmation.

   These results concern separately enrolled malformed authority records. They do not show that a migration ledger can replace the production trust root. A collector exit code of 0 means collection completed. Captured exceptions and a CLI status of null are failures, not successful refusals.

**Required bounded correction.** Keep the existing two-file ACL. Validate the runtime proof identifier before either the qualified lookup or local fallback. Resolve only admitted nonempty string identifiers; do not stringify malformed JSON into an identity. Keep the original structured authority diagnostics and continue independent outcome/vector validation where safe. Do not add a broad exception handler, skip whole authority/outcome validation, weaken receipt/hash/namespace bindings, or add compatibility behavior.

Add permanent paired regressions for `[]` and `{}` at this exact nested path, using fresh accepted runtime fixtures and all seven public routes. Require lists of strings for API failures and ordinary integer nonzero statuses for both CLI flags. Keep exact zero-error/status valid controls and null/integer/unknown-string controls. Cover the standalone `validate_outcomes` entry and both Data positions in the multiple-input fixture. A later independent malformed fact should still receive its diagnostic. Restore only the unsafe runtime proof lookup in an in-memory mutation and demonstrate that the intended permanent assertions detect it, including each CLI assertion separately. Freeze the correction, obtain fresh Astra review, rerun the official full gate under the controller's lease, and resume final cumulative review.

Verification and limits:

- The complete **2,099-line production validator** was read, together with the relevant checker loading/context/document routes, runtime factories, public helper, constructor matrix and affected regression bodies. The e89 rejection, 3c correction acceptance and exact 3c full-gate receipt were inspected. All **45** preserved schema review/receipt documents were inventoried and hashed. After this counterexample was confirmed, the controller explicitly directed the review to stop broad exploration and finish this bounded report. A complete fresh reading of every historical report and all 98 test bodies was therefore **not completed**. This rejection does not accept the unaudited remainder.
- Three retained focused tests pass: runtime receipt/product/artifact/vector binding, zero/multiple runtime inputs, and malformed constructor inputs through all public routes. Their current cases omit the nested runtime `direct_construction.proof_ref` array/object values. No production guard-removal sensitivity test was run in this review; that remains part of the required correction acceptance.
- The exact 3c full-gate receipt matches the current schema/test/checker hashes. It records **48 legacy tests and 98 schema tests passing**, with schema time **117.246 seconds**, under the controller's fixed 150-second bound. I did not rerun the full gate. Its success does not discharge this counterexample.
- The latest products-only, sidecar-identifier and catalog-enum corrections remain present. This finding is in the dependent runtime proof traversal. No new graph, compiler-semantic or self-authentication finding is claimed. Pinned-source semantics, remaining migration work and all Stage 0/language completion claims remain separate obligations.

Exact bounded commands ran from the candidate root. Evidence prefix:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-3c-final-cumulative-_ac_xp8x
```

```text
python3 -B <evidence>/public_probes.py
  Outer subprocess timeout 45s; collector exit 0; 42 routes; 10 exceptions; 5.443s.
python3 -B <evidence>/nested_proof_sweep.py
  Outer subprocess timeout 20s; collector exit 0; 162 calls; 48 exceptions; 0.767s.
```

The focused command was one argument vector under `subprocess.run(..., timeout=45)`:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_runtime_rejection_positive_binds_product_artifact_vector_and_receipt
  OccurrenceSchemaV2Test.test_runtime_vectors_support_zero_and_multiple_typed_inputs
  OccurrenceSchemaV2Test.test_malformed_constructor_inputs_return_structured_errors_on_all_routes
```

**Exit 0; three tests passed in 3.384 seconds** (3.912 seconds process time). Exact argv, logs, structured results, exception tracebacks and integrity records are retained in the evidence directory. The first direct two-shape reproduction completed successfully and was followed by the bounded collectors; no failed reviewer harness was used as finding evidence.

Integrity checks pass: base ancestry, 59-commit count, exact two-file diff, `git diff --check`, unchanged HEAD/tree and empty candidate status. AST inventory is **74 → 98 distinct tests**, with no removed or duplicate method. Tree remains `bf15c5efaf53ed050b056d6bb86404fc6e55c2e2`.

```text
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

The real migration ledgers were hashed only and remain unchanged. No candidate edit, integration, full/heavy gate, push, deployment or stage advancement occurred. Only this requested report was written in the controller repository. **The 59-commit tranche remains unapproved for integration; Stage 0 and every language census remain open.**
