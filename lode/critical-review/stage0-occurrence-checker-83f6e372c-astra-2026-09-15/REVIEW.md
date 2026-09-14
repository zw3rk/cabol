# Stage 0 occurrence checker `83f6e372c` — Astra review

**REQUEST CHANGES** for `83f6e372c` against `5bea0bb23`.

The focused command passes **38 tests**:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py
```

Independent probes used immutable `git show 83f6e372c:…` checker source and synthetic authorities with matching digests. No repository files were edited.

1. **Bounded open occurrences still fail validation** — checker lines 967–974 and 1069–1074.

   Probe: `expected={"kind":"open","dependency_id":"dep-1"}` with the exact copied occurrence and a complete matching `row.open_dependencies` record. `validate_document` reports **“names an unknown open dependency.”** The loader supplies no row dependencies.

   **Fix:** Have `_load_occurrence_authority` validate structure only. Defer program, assembly, product and dependency target checks to `validate_document`, where the selected row exists. Distinguish “context unavailable” from an explicitly empty registry.

2. **Open dependencies can pass final closure** — lines 719–759 and 1416–1428.

   Reproduction from `reconciliation_row()`:
   - Keep its valid reconciliation manifest.
   - Set assemblies/programs to `[]`.
   - Set the consumer resolution to `{"kind":"open","dependency_id":"dep-1"}`.
   - Supply a complete dependency and all required final row evidence.

   `audit_document(document, final=True)` returns **`[]`**. Manifest auditing hardcodes `False`; the row loop then skips that reconciliation.

   Also, replacing the complete dependency with only `{"id":"dep-1"}` passes Stage 0 when `baseline_status="measured"`. Dependency metadata is checked only for an open baseline.

   **Fix:** Propagate `final` through manifest auditing. Validate every referenced dependency’s bounded metadata regardless of baseline status. Final auditing must reject unresolved occurrence mappings as well as generic consumers.

3. **Typed-product provenance remains unchecked** — lines 798–836 and 1619–1658.

   Both validators return **zero errors** for:
   - A non-source occurrence consuming `product-1`, whose `producer_occurrence_id` names that same consuming occurrence.
   - Authority registry: `product-1`, type `Checked.program`, direct evidence `pinned-host:1`; row registry: the same ID, type `Other.type`, direct evidence `different-host:99`.

   Unknown producer IDs now reject, but existence alone does not establish production.

   **Fix:** Bind producer references to an explicit production relationship and exact output type. Compare retained row products with the authority’s product records when provided. Reject changed identity/type/provenance and self-producing consumption.

4. **A newly introduced null-manifest crash remains** — lines 1210–1214.

   `audit_document({...valid document..., "reconciliation_manifest": None})` raises:

   ```text
   TypeError: 'NoneType' object is not iterable
   ```

   **Fix:** Normalize/validate the manifest once before constructing `manifest_ids`. Preserve the helper’s current absent/null behavior or reject null explicitly without throwing.

All earlier malformed occurrence-ID, malformed kind, malformed row-ID, null/non-list occurrence collection, mixed/missing additional IDs, duplicate/malformed sink registry, malformed span, unknown sink, missing target and exact-record drift probes now reject cleanly. Both occurrence mapping fields and both reconciliation fields reject conflicting aliases and non-list mappings; equal aliases pass. Valid assembly replay passes under either reconciliation alias; missing resulting programs, wrong program bytes and broken replay reject.

Diagnostics are duplicated because mapping/structural audits run repeatedly. Cache validated mappings and keep structural authority checks separate from row-dependent checks; this is secondary to the defects above.

For the authority schema, recommend canonical `expected.kind` values **`open-dependency`** and **`non-source-product`**, matching the candidate reports and making their meaning explicit. Use `dependency_id` and `product_id`/`product_ids` respectively. The current checker rejects both names. Document any adapter from the older generic reconciliation `resolution.kind="open"` explicitly; do not silently reinterpret `external` as unresolved. The stale tracked authority is **not** a rejection reason.
