# W9 residual SC composite claim API

**Wave:** 9  
**Updated:** 2026-08-08

## Product vs observational

| API | Kind | Use |
|-----|------|-----|
| `compile_vault_s3_claim` / `eval_vault_s3_claim_composite` | **Product** single residual UPLC | Multi-leg vault S3 demos; FE multi-leg surfaces |
| `eval_vault_s3_claim` / `vault_s3_claim_ok` | **Observational** multi-blob (3 residual CEKs, host ∧) | Leg isolation / W8 matrix |
| `compile_residual_sc_legs` | Product multi-leg router | FE surfaces (1–3 legs) |
| `compile_vault_s3_cancel` / `eval_vault_s3_cancel` | Product cancel | Custodian signer residual |

## Composite semantics

```
signer_member(ben)
  → on success → validity_lower ≥ deadline
    → on success → value_paid_to(ben) ≥ min
      → halt unit
```

Each leg is a full residual SC Data walk. Failure at any leg → residual error (one artifact).

## residual_mode / stamp

| Mode | Stamp |
|------|-------|
| Residual | `[RESIDUAL-SC]` |
| Fixture_residual | `[FIXTURE-RESIDUAL]` |
| Host_fold | `[HOST-FOLD]` |

## FE routing

| FE | Multi-leg entry |
|----|-----------------|
| PasCard | `Residual_sc_surface` / `Smoke.compile_source` |
| AdaBasic | `Residual_sc_surface` / `Surface.parse_and_compile` |
| CardaLog | `Residual_sc_surface` / `Surface.compile` |
| Karda | `Surface.compile_auto` → `compile_vector_sc_legs` |

## Deferred

LINQ, CardaSQL — not this API.
