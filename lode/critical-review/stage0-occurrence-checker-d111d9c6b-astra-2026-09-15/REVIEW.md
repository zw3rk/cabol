# Stage 0 occurrence checker `d111d9c6b` — Astra review

**REQUEST CHANGES** for `d111d9c6b` against `f344da636`.

The prior row/host mismatch, out-of-host expression, unknown sink, missing program IDs, and ordinary extra-occurrence escapes are fixed. The focused suite passes **32 tests**. Independent probes found these remaining defects:

1. **Occurrence mappings still hide extras** — checker lines 1345–1355 and 1364–1369. Both probes return **zero validation and Stage 0 audit errors**:
   - Add `consumer_reconciliation.occurrence_ids = {"extra": <invented occurrence>}` to a row absent from the authority.
   - Keep the correct `occurrence_ids` list but add an invented record in the same object’s `sink_occurrences` list.

   Non-list mappings are silently ignored, and aliases use first-field precedence. Require a list whenever a mapping field exists. Reject conflicting aliases or validate their equality. Apply the same rule to `reconciliation` versus `consumer_reconciliation`.

2. **Expected IDs need actual targets** — lines 754–778 and 1390–1394. A well-formed synthetic authority and matching row records pass both validators with:
   - `{"kind":"program","program_ids":["p1"]}` and no program `p1`;
   - `{"kind":"assembly","assembly_id":"not-real"}` and no assembly;
   - `{"kind":"non-source","product_id":"not-real"}` and no product.

   Validate program IDs against `row.embedded_programs[*].local_id`. Validate assembly IDs against the selected reconciliation’s `assemblies[*].id`, including replay and resulting-program links already supported by `_audit_reconciliation`. Define and validate an explicit typed-product registry: product identity, exact type, and producer/direct-construction provenance. `consumer_reconciliation` currently bypasses `_audit_reconciliation` entirely.

3. **Bounded open dependencies cannot pass** — line 752. `expected.kind="open"` is rejected even with an identified dependency, owner, question, reference, and next command. The generic reconciliation validator also rejects every open resolution.

   Stage 0 expressly permits exact open dependencies. Add an explicit unresolved form linked to `row.open_dependencies`; permit bounded records at Stage 0 and reject unresolved records at final closure. Keep external input contracts distinct. Exact programs, assemblies, and products have nominal representations now, but their existence is unchecked as described above.

4. **Malformed JSON values cause uncaught exceptions**:
   - `occurrence_id=[]` → `TypeError: unhashable type: 'list'` at line 819.
   - `expected.kind=[]` → the same exception at line 752.
   - `row_id={}` → `TypeError: unhashable type: 'dict'` at line 1363.
   - `occurrences=null` → iteration exception at line 1356.
   - An additional occurrence with a missing/null ID → mixed-type sorting exception at line 1384.

   Check scalar/container types before hashing, lookup, membership, and sorting. Do not run mapping checks on structurally invalid authority records. Add paired malformed/valid regression cases.

5. **Registry and span validation remain permissive**:
   - Two conflicting registry entries with the same `sink_id` pass; line 673 silently chooses the last.
   - Malformed additional registry entries are discarded without errors.
   - `source_argument={"kind":"expression","span":[]}` passes because line 724 checks only dictionary spans.

   Reject duplicate/malformed sink entries. If a span field exists, require a valid span object; preserve any intentionally supported spanless argument representation explicitly.

The explicit-repository loader uses `repo` correctly for both authority loading and pinned Git lookup. Its existing positive test passes. The known stale retained authority is **not** a rejection reason here.

Verification used immutable checker source obtained with `git show d111d9c6b:…`, in-memory synthetic authorities with matching test digests, and:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py
```

No files were edited or heavyweight commands run.
