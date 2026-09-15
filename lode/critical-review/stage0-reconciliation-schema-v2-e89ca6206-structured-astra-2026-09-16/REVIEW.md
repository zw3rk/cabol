**ACCEPT — both bounded structured-rejection corrections resolve the two P2 findings.**

Fresh independent review of immutable clean HEAD `e89ca6206e107e38343123626ca33e235aa593f1` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Reviewed correction range `ef5ec35107254d1f8c40541c9626b70f9c168c07..e89ca6206e107e38343123626ca33e235aa593f1` against the [ef5 rejection](../stage0-reconciliation-schema-v2-ef5ec3510-cumulative-astra-2026-09-16/REVIEW.md). I did not implement this correction. No remaining finding in this bounded scope.

The correction contains two commits and exactly the authorized schema and test files. Production changes are two `continue` statements; tests add 83 lines. The complete tranche from `6a7a180681c753c20078cd24215f36893d1d6674` contains 57 commits and still changes exactly those two files. This review accepts the structured-rejection correction. It does not replace the required final cumulative review or the full gate at the current commit.

1. **Invalid classification evidence references now return the intended error.** At [schema line 753](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:753), the new continuation advances to the next evidence reference after rejecting a non-string or unenrolled key. It prevents the later classification check from indexing that invalid key. The valid enrolled classification reference succeeds. Independent unknown-string, list and object mutations produce `outcomes stage parse has untrusted evidence reference ...` through all five affected routes. Both authority-only routes remain successful because their authority is unchanged. Direct `audit_reconciliation(..., final=True)` also returns the expected list for each of the four controls.

2. **Invalid virtual-host origins now return the intended error.** At [schema line 1131](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1131), the new continuation rejects a non-string or unenrolled origin before any dependent membership, lookup or derivation operation. Exact-copy controls succeed. Independent list, object and unknown-string origins produce `virtual host virtual-copy lacks an exact origin` through all seven routes. Independently changed copy bytes, wrong derivation origin binding, and a self-cycle retain their specific rejections through all seven routes.

The public-route results are:

| Route | Valid classification and exact copy | Classification unknown string / list / object | Virtual-copy list / object / unknown origin |
|---|---|---|---|
| `schema.validate_authority` | `[]` | `[]` — unchanged authority | List of error strings with origin diagnostic |
| `checker._load_catalog_authority` | `[]` | `[]` — unchanged authority | List of error strings with origin diagnostic |
| `checker.validate_document` | `[]` | List of error strings with evidence diagnostic | List of error strings with origin diagnostic |
| `schema.audit_document(final=False)` | `[]` | List of error strings with evidence diagnostic | List of error strings with origin diagnostic |
| `schema.audit_document(final=True)` | `[]` | List of error strings with evidence diagnostic | List of error strings with origin diagnostic |
| `checker.main --stage0-audit` | Integer `0`, empty stderr | Integer `1`, evidence diagnostic | Integer `1`, origin diagnostic |
| `checker.main --audit` | Integer `0`, empty stderr | Integer `1`, evidence diagnostic | Integer `1`, origin diagnostic |

The independent collector records **77 public-route results**: four classification variants and seven virtual-copy variants, each through seven routes. It refreshes registry digests and enrolls complete temporary Git/catalog authorities. Each negative starts from a fresh copy of its accepted control. None of these outcomes depends on a stale digest or unrelated metadata rejection. CLI assertions use `type(status) is int`, require ordinary nonzero status for negatives, and reject exception markers. API assertions require lists whose members are strings. No Python exception is treated as rejection success.

The existing test collector catches exceptions only to expose them as a wrong result shape or a null CLI status. The new assertions fail on those representations. **No production exception handler was added or broadened.**

The two continuations preserve the required validation flow:

- The evidence continuation skips only the unresolved reference. An independent combined probe places an unknown reference before an enrolled reference with the wrong evidence kind. Both the untrusted-reference and classification-evidence diagnostics remain. The same probe also confirms final expectation disagreement and an invalid reference in the next stage remain diagnosed. Valid references still receive identity, input and classification checks.
- The origin continuation skips derivation checks for a host whose origin cannot be resolved. That host is already rejected. Its content validation runs before the continuation. A combined probe retains the malformed host's content-hash diagnostic, its exact-origin diagnostic, a later host's changed-copy-bytes diagnostic, a later valid-origin host's missing-derivation diagnostic, the host-cycle diagnostic, and a later sink-identity diagnostic. The continuation does not leave the host loop or bypass the rest of authority validation. For valid origins, the copy/proof branches are unchanged; the focused retained sidecar-proof test also passes.

All five non-Git scratch inputs — physical source, authority JSON, catalog JSON, preflight JSON and ledger JSON — were hashed immediately before and after each public validation route. **All 77 snapshots were unchanged.** The collector separately confirmed the helper's ledger-preservation assertion for all 11 variant runs. The two real migration ledgers were hashed only and remain unchanged.

Independent sensitivity checks removed each exact new production continuation separately in a fresh in-memory schema module. Each mutant was used by both the schema API and checker; candidate files were never edited. The actual retained regression methods were then run:

| Removed guard | Regression method | Result |
|---|---|---|
| Evidence-reference continuation only | `test_authority_backed_non_invocation_is_a_real_positive` | **15 failing subtests**: unknown string, list and object, each across the five affected routes; no test-runner errors |
| Virtual-origin continuation only | `test_virtual_copy_origins_return_structured_errors_on_all_routes` | **14 failing subtests**: list and object, each across all seven routes; no test-runner errors |

The failures occur at the structured-result and integer-status assertions for the intended variants. Valid controls and unaffected routes do not fail. These are isolated removals of production control flow, not mocks that merely delete returned diagnostics.

Bounded verification from the candidate root:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_authority_backed_non_invocation_is_a_real_positive
  OccurrenceSchemaV2Test.test_virtual_copy_origins_return_structured_errors_on_all_routes
  OccurrenceSchemaV2Test.test_classification_dependency_closure_is_limited_to_non_invocation
  OccurrenceSchemaV2Test.test_virtual_host_requires_content_and_acyclic_origin
  OccurrenceSchemaV2Test.test_virtual_host_accepts_only_exact_enrolled_sidecar_proof
  OccurrenceSchemaV2Test.test_malformed_candidate_shapes_return_errors_without_exceptions
  OccurrenceSchemaV2Test.test_malformed_authority_identifiers_return_structured_errors_without_exceptions
```

Executed as one argument vector with an outer `subprocess.run(..., timeout=45)`: **7 tests passed**, exit **0**, unittest time **5.245s**, process time **5.511s**.

```text
python3 -B /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e89-structured-review-v8ah542_/review_probes.py
```

Outer 45-second bound: exit **0**, **10.303s**. This command performs the public matrix, direct reconciliation controls, scratch integrity checks, continuation probes, and both guard-removal sensitivity runs. No full/heavy gate was run, as instructed. The next gate is the official full schema target at this immutable commit, followed by final cumulative acceptance.

Integrity checks pass: exact correction and cumulative ACLs, correction and cumulative `git diff --check`, unchanged HEAD/tree, and clean candidate status. AST inspection finds **94 distinct test methods**; all 93 prior methods and all 74 cumulative-base methods remain. One new method was added; the other regression extends the existing non-invocation positive. No method was removed or duplicated.

```text
HEAD:
e89ca6206e107e38343123626ca33e235aa593f1
tree:
24f27467b9e97adf01c58fe69f298bb3082f013d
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

Evidence is retained at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-e89-structured-review-v8ah542_`: replay script, preserved original classification control, all public results, 77 scratch snapshots, continuation diagnostics, both sensitivity logs and subtest identities, exact command outcomes, before/after integrity records, and a SHA-256 manifest. No candidate edits, integration, full gate, push, deployment or stage advancement occurred. Only this requested report was written in the controller repository.
