# ADR-038 provisional — schema lock identity (M2b residual)

**Updated:** 2026-08-06  
**Status:** Provisional policy (not identity-bearing for deployment locks).

## Policy

1. **Content fingerprint** of schema declaration (`Schema.content_fingerprint`) is the **provisional identity** for host/tests.
2. **Script hash** may appear in artifact manifests but is **not** identity-bearing for schema locks until ADR-038 is finalized.
3. Field order is **as-given** (not sorted) — reorder changes fingerprint (kernel tests).
4. Reversal of this provisional policy before M5 requires ADR-031 compatibility note.

## Implementation

- `Cabol_kernel.Schema` provides fingerprint; locks remain non-deploying until final ADR-038.
