# Vested Vault — staged multi-FE showcase (W6-050)

## Requirements

1. Datum: `beneficiary_pkh`, `custodian_pkh`, `deadline_ms`, `min_payout`
2. Claim: beneficiary signed, validity lower ≥ deadline, valuePaidTo(ben) ≥ min_payout
3. Cancel: custodian signed anytime

## Stages

| Stage | Mode | Honesty |
|-------|------|---------|
| **S1 Teaching host-fold** | host-fold | Constants/flags; residual_mode host-fold |
| **S2 Fixture-residual** | fixture-residual | Flat inject + residual compares; warn |
| **S3 Residual SC** | residual | Sc_predicates + Residual_sc_pred on SC Data (6A) |

Gemini full-surface vault = S3 + FE SC library sugar (later).

## Substrate (6A done)

- `Sc_predicates.has_signed_by`
- `project_validity_lower_from_ctx`
- `value_paid_to`
- `project_vault_datum` / `data_vault_datum`
- Residual CEK: `Residual_sc_pred.*`
