# Stage 0 occurrence checker `160fc5c75` — Astra review

**REQUEST CHANGES** for `160fc5c75` against `8ac8d4e4e`.

Verification:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py
```

**43 tests pass.** Independent Python probes loaded immutable checker source with `git show 160fc5c75:scripts/test/family/check_locked_surface_migration_ledger.py` and used temporary synthetic authorities with matching digests.

Remaining blockers:

1. **Final closure still accepts unresolved occurrence mappings.**  
   Checker line 1681 hardcodes `final=False`. `audit_document(final=True)` audits generic consumers but never validates the retained authority occurrence records.

   A complete fixture containing `expected={"kind":"open-dependency","dependency_id":"dep-1"}`, an exact copied mapping, a complete dependency, and valid final evidence returns:

   ```text
   loader: []
   validation: []
   final audit: []
   ```

   This reproduces with a valid reconciliation manifest. The separate generic consumer `resolution.kind="open"` now correctly fails final closure.

2. **Missing/null row context bypasses target validation.**  
   Line 977 treats `None` as unavailable context, but line 1680 also passes `None` for an absent/null row dependency registry.

   Starting from the bounded open fixture:

   - `open_dependencies=[]`: rejects unknown dependency.
   - `open_dependencies=None` or deleted field: **validation and Stage 0 audit both return `[]`.**
   - `[{"id":"dep-1"}]`: Stage 0 correctly rejects malformed metadata.

   Likewise, replacing valid `embedded_programs` with `None` makes both validators return `[]` despite authority and assembly references to `program-1`. An empty list correctly rejects.

   Use a distinct sentinel for unavailable structural context. Once a row exists, absent/null registries must not suppress target checks.

3. **Typed-product production remains unchecked beyond ID existence and self-consumption.**  
   Line 833 checks producer existence. Line 1005 rejects only direct self-consumption.

   These both return zero loader, validation, and final-audit errors:

   - Product type `Invented.WrongOutputType`, naming another existing, unrelated occurrence as producer.
   - Two occurrences consuming products produced by each other.

   Minimal schema guidance: give each registered producer sink an exact `result_type`; require the referenced producer’s sink result type to equal `product.type`. Validate producer relationships as a graph and reject self-edges and cycles. Direct construction must provide the alternative provenance root.

4. **Malformed document rows still throw before validation.**  
   At line 730:

   ```python
   audit_document({"rows": None, "reconciliation_manifest": []})
   ```

   raises `TypeError: 'NoneType' object is not iterable`. Integer and Boolean `rows` also throw. Check the row container before invoking manifest auditing.

The null-manifest fix, canonical kind names, authority/row product mismatch rejection, and self-producer rejection work. The prior malformed-ID/kind/collection, alias, registry, span, unknown-target, exact-record drift, assembly replay, and byte-mismatch probes reject cleanly. Equal aliases and valid assembly replay under either reconciliation alias pass. The focused matrix ran **112 probes: 111 matched expectations; null program registry was the exception**.

Duplicate diagnostics remain: one reconciliation-alias conflict produced four identical validation errors. Product targets are still checked inside the loader, so structural and row-dependent validation remain only partly separated.

No repository files were edited. The stale tracked authority was excluded from the verdict.
