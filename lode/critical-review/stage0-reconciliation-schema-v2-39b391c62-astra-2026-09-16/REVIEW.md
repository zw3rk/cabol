# Schema v2 `39b391c62` bounded Astra review

**REJECT. Commit `39b391c6290235bb96f44af90dee164801c79d44` is not ready for the full gate.** The demonstrated receipt mismatch is fixed, but the required permanent coverage remains incomplete.

Reviewed the exact correction from `fbe81b1ad`, its helpers, adjacent comparisons, and the preserved rejection/work-order requirements. No candidate files were edited. No full occurrence gate ran.

1. **Receipt regression omits required assertions and routes.**

   The new test at `scripts/test/family/test_locked_surface_occurrence_schema.py:3300` covers both argument positions, Boolean/float mismatches, different-number controls, integer controls, and existing/absent output protection. However:

   - It does not call standalone `validate_outcomes`.
   - It ignores the collected `checker._catalog_v2_requirements`, both checker audit API results, and `checker.expected_document` result.
   - It leaves `subprocess_cli=False`, so neither actual audit command nor actual write command runs.
   - Negative writes assert preservation but do not assert an ordinary nonzero status or the receipt-identity diagnostic.

   The helper’s collection of a result does not make that result a regression assertion.

2. **The retained graph matrix is still incomplete.**

   The added graph test at `scripts/test/family/test_locked_surface_occurrence_schema.py:3709` calls `_check_cycles` and `_validate_context_graph` directly. It adds no enrolled long-product chain, descendant-first host chain, public unknown-tail case, or enrolled delimiter-collision/control matrix. It covers only ordinary synthetic delimiter edges, not constructor and declared-dependency edges through the required public routes.

   The constructor-reference test at `scripts/test/family/test_locked_surface_occurrence_schema.py:3778` adds malformed `product_ref` cases and useful output-preservation checks. Its rejection assertions accept any error, however. It adds no malformed-qualifier **DAG** matrix, no omitted/null/local qualifier controls in that matrix, no direct derivation assertion, and no actual CLI subprocess coverage. The existing qualifier cases use the mixed-cycle fixture and do not discharge the retained DAG requirement.

3. **One adjacent authority-identity comparison still conflates JSON types.**

   `_enrolled_context` at `scripts/test/family/locked_surface_occurrence_schema.py:1279` still compares the supplied root and enrolled authority with ordinary dictionary equality.

   Independent probe: add admitted top-level metadata `review_extension: 0` to the enrolled authority and `review_extension: false` to its otherwise identical root. `validate_authority(root, trusted_authorities=...)` returns `[]`, although `_typed_equal(root, enrolled)` returns `False`. This is an exact-root-identity gap; it does **not** demonstrate a catalog-pin bypass or changed runtime semantics. Apply the new helper to this comparison as well.

The production receipt correction behaves correctly in the bounded probes:

- `_typed_equal` rejects Boolean/integer and integer/float conflation, including nested values. A 2,000-level list comparison completes without recursive traversal.
- Standalone outcomes reject all four original payload-only type mismatches with the exact receipt-identity diagnostic. Restoring Python equality makes all four pass; the different-number control still rejects.
- One independent enrolled Boolean case rejects through all seven routes, catalog requirements, both checker audit APIs, derivation, and all three actual CLI commands. Derivation produces ordinary errors; write returns status 1 without replacement and preserves bytes, hash, inode and nanosecond mtime. Results: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-39b391-review-ndpopffo/receipt-public.json`.

The focused command was:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_receipt_payload_identity_preserves_json_scalar_types \
  OccurrenceSchemaV2Test.test_graph_matrix_keeps_long_dags_unknown_tails_and_delimiter_cycles \
  OccurrenceSchemaV2Test.test_direct_constructor_malformed_product_refs_preserve_outputs_on_all_routes -v
```

The receipt and graph tests reported `ok`. The constructor-reference test was still running when the bound expired; command exit **124**. Its completion is inconclusive.

The smallest correction work order remains within the existing two-file ACL:

- Use `_typed_equal` for the conflicting-root authority comparison and retain paired scalar-type controls.
- Extend the receipt test to assert every required collected result, standalone outcomes, actual commands, exact refusal statuses/diagnostics, and protected existing/absent writes.
- Add source-faithful enrolled long-chain, unknown-tail, delimiter DAG/control/cycle, and constructor qualifier/reference matrices. Cover ordinary, constructor and declared-dependency edges and every producer output.
- Require exact diagnostics, ordinary result types, no traceback, and explicit derivation/publication assertions. Keep narrow sensitivity checks for restored Python equality, recursive traversal, delimiter joining and removed cycle detection.

Obtain fresh bounded correction review before scheduling the full gate. This review grants no integration approval.
