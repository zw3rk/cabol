**REJECT — two retained P2 structured-rejection defects remain in the cumulative schema.**

Reviewed immutable clean HEAD `ef5ec35107254d1f8c40541c9626b70f9c168c07`, cumulative range `6a7a180681c753c20078cd24215f36893d1d6674..ef5ec35107254d1f8c40541c9626b70f9c168c07`: **55 commits, exactly the two authorized schema/test files**. I did not implement this schema. The review covered the full 2,092-line production validator. A separate fresh Astra xhigh agent audited the complete 6,968-line test file and all 93 methods, and reviewed all 35 preserved schema-v2 reports for findings, corrections and scope decisions. The latest retained-fixture correction and exact ef5 full-gate receipt were checked.

1. **P2 — an invalid classification evidence reference escapes validation as `KeyError` or `TypeError`.**

   At [schema line 909](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:909), `validate_outcomes` dereferences `evidence[ref]` for an observed `not-applicable` result even after the preceding branch has already rejected an unknown or malformed reference.

   Minimal mutation of the accepted non-invocation control:

   ```python
   row["reconciliation"]["outcomes"]["stages"][0]["observation"]["evidence_refs"] = ["absent"]
   ```

   The trusted authority remains unchanged. `audit_reconciliation(row, authority, final=True)` raises `KeyError: 'absent'`. Substituting `[[]]` or `[{}]` instead raises `TypeError: unhashable type: 'list'` or `'dict'`. These are valid JSON shapes supplied to an existing public validation path; an error must be returned instead of escaping.

   The same three candidate-row mutations raise through document validation, both schema document audits, and both actual CLI functions: **15 exceptions across five routes**. The authority validator and catalog loader correctly remain successful because this mutation changes the submitted outcome, not the enrolled authority.

   **Required bounded correction:** only inspect classification evidence after its reference has passed the string/enrollment checks. Preserve the intended untrusted-evidence diagnostic and require classification evidence for resolved references. Add fresh paired controls for a valid classification reference, an unknown string, a list and an object. Require structured API errors and integer nonzero CLI results through all five affected routes; retain successful authority/catalog controls. Do not use a broad exception handler as proof of rejection.

   The current classification tests at [test lines 4235–4443](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:4235) do not mutate these references. The malformed reference at line 5178 reaches the runtime branch instead. This missing seam explains why the full gate passes.

2. **P2 — a malformed virtual-host origin reaches dictionary membership before its type is guarded.**

   At [schema line 1134](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1134), the virtual/generated-host path evaluates `origin in hosts` after recording that the origin is invalid. A copy derivation with `origin=[]` or `origin={}` therefore raises `TypeError` instead of returning the existing origin diagnostic.

   Start from an accepted exact copy host:

   ```python
   virtual = deepcopy(authority["hosts"][0])
   virtual.update(
       local_id="virtual-copy", kind="virtual",
       origin=authority["hosts"][0]["local_id"],
       derivation={"op": "copy",
                   "host_ref": authority["hosts"][0]["local_id"],
                   "input_sha256": authority["hosts"][0]["sha256"]})
   authority["hosts"].append(virtual)
   # Positive: refresh registry digest and enroll; all seven routes succeed.
   authority["hosts"][-1]["origin"] = []  # paired variant: {}
   # Refresh registry digest and enrollment without changing any other fact.
   ```

   Both variants raise through **all seven routes: 14 exceptions**. The public probe uses a complete temporary Git/catalog enrollment, so a stale digest or unrelated metadata error is not the result. This demonstrates malformed authority-package handling; it does not claim a submitted ledger can replace the production catalog.

   **Required bounded correction:** validate the origin's type and resolved host before dependent membership, lookup and derivation checks. Continue returning structured errors for invalid origins without executing operations that assume a valid key. Add paired exact-copy/list-origin/object-origin controls through all seven routes, requiring the intended diagnostic and ordinary nonzero CLI status. Preserve valid copy bytes, origin ownership and cycle checks.

   Existing coverage at [test line 1726](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:1726) tests a string self-cycle; line 4002 tests ownership of a foreign physical origin. Neither covers these list/object origins.

The exact public-route matrix is:

| Route | Both valid controls | Classification `"absent"` / list / object reference | Virtual-copy list / object origin |
|---|---|---|---|
| `schema.validate_authority` | `[]` | `[]` — authority unchanged | `TypeError` |
| `checker._load_catalog_authority` | `[]` | `[]` — authority unchanged | `TypeError` |
| `checker.validate_document` | `[]` | `KeyError` / `TypeError` | `TypeError` |
| `schema.audit_document(final=False)` | `[]` | `KeyError` / `TypeError` | `TypeError` |
| `schema.audit_document(final=True)` | `[]` | `KeyError` / `TypeError` | `TypeError` |
| `checker.main --stage0-audit` | Integer 0; empty stderr | Raises; no integer return | Raises; no integer return |
| `checker.main --audit` | Integer 0; empty stderr | Raises; no integer return | Raises; no integer return |

The collector records escaped CLI exceptions with `status: null`; this is not a successful CLI exit. All **49 public-route results** are retained, and every temporary ledger stayed unchanged during validation. Each negative starts independently from its corresponding accepted control.

Neither defect is explicitly deferred or accepted in the preserved reviews. These are newly discovered retained defects, not regressions introduced by the ef5 test-only correction. The [d10 review](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/stage0-reconciliation-schema-v2-d10d86658-astra-2026-09-15/REVIEW.md:54), [96c review](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/stage0-reconciliation-schema-v2-96c11b0b6-astra-2026-09-15/REVIEW.md:55), and [frozen constructor work order](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md:228) require guards before dictionary/set operations and structured errors rather than Python exceptions.

The earlier repairs remain present within their stated scope:

- Omitted and null authority qualifiers resolve consistently to local identities. Mixed ordinary/constructor/qualified graph checks retain the relevant edges, declared dependencies and every ordinary output. The permanent null/malformed qualifier and source-rewritten DAG test passes.
- Canonical exclusive direct proofs, constructor argument spans, source/host/type/output binding, aliases, foreign declarations and explicit nullary refusal remain enforced. The retained multi-argument helper consumes enrolled bytes and exact positions; its independently derived negatives remain present.
- Evidence inputs retain ordered namespace/kind identities and content hashes. Separate tests cover receipts, artifacts, products, producers, stages, predicates and dependency closures. Unknown expectations remain separate from observations; migration does not self-enroll supplied receipts.
- Trusted catalog enrollment remains separate from submitted reconciliation records. No new circular authority, compiler execution chosen by a candidate, name-based admission, or constructor-graph bypass was found in this review. A matching content hash is not claimed as proof of language semantics.
- The 93 test methods are distinct; all 74 methods present at the cumulative base remain. The prior reviews' isolated production-guard removals establish historical sensitivity; permanent mocks that only alter returned diagnostics are not independent proof of guard sensitivity by themselves.

Important limits remain explicit. Graph compiler probes use typed peer stubs and do not execute cyclic modules. The retained multi-argument fixture clears receipts/stages and supplies no receipt-binding evidence. Older synthetic schema fixtures establish structure/shape handling, not real language-source fidelity. The later real-source, migration-conflict and broader qualification tranches are not accepted by this review.

Bounded verification, from the candidate root:

```text
python3 -B <review-evidence>/public_probes.py
```

Final collector exit **0**, **3.042s**, outer `subprocess.run(..., timeout=45)`. Collector success means the 49 outcomes were recorded; the 29 exceptions above remain failures. An initial reviewer attempt mistakenly wrapped an already decorated context manager and exited 1 before enrollment; that helper error was corrected and retained separately.

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_authority_backed_non_invocation_is_a_real_positive
  OccurrenceSchemaV2Test.test_classification_dependency_closure_is_limited_to_non_invocation
  OccurrenceSchemaV2Test.test_virtual_host_requires_content_and_acyclic_origin
  OccurrenceSchemaV2Test.test_virtual_host_accepts_only_exact_enrolled_sidecar_proof
  OccurrenceSchemaV2Test.test_malformed_candidate_shapes_return_errors_without_exceptions
  OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct
```

Executed as one argument vector: **8 tests passed**, exit **0**, **8.486s**, outer 45-second bound. This retains the prior positive behavior while demonstrating the missing regression cases. No full gate was rerun. The exact ef5 receipt records **48 legacy + 93 schema tests passing**, and its schema/test/checker hashes match this candidate. A passing gate does not discharge the two newly reproduced defects.

Integrity checks pass: base ancestry, 55-commit count, exact two-file ACL, no removed or duplicate test methods, `git diff --check`, and clean candidate status. Final tree: `9c88cd9d85a70c2bb0dea0dca4f0cafd6303a0f7`.

```text
schema:
e64359fa7bc3e544e778ebe034a79e0ba7015a6c67f64fa098ba008b840d2f95
tests:
9a3f712d1c65d708ba5ab3d110101486402798ddef4a26bdd8b32aff882e1e3c
checker:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Evidence directory:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-ef5-cumulative-review-xi9pcpzc`

It contains minimal control data, exact initial tracebacks, the replay script, all public results, command outcomes, focused logs and integrity records including all 35 historical review hashes. Ledger files were hashed only, never parsed or modified. No candidate edits, integration, full/heavy gate, push, deployment or stage advancement occurred. Only this requested report was written in the controller repository.

Correct the two bounded guards and add sensitive paired regressions. Preserve the immutable ef5 evidence, then obtain focused correction review and the required final cumulative acceptance before integration.
