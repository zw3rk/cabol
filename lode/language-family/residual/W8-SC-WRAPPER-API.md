# W8 residual SC wrapper API (FE → substrate)

**Wave:** 8  
**Updated:** 2026-08-08

## Substrate (shipped)

| Residual_sc_pred | Host Sc_predicates | residual_mode |
|------------------|--------------------|---------------|
| `eval_signer_member ~pkh` | `has_signed_by` | Residual |
| `eval_validity_lower_ok ~deadline` | `project_validity_lower_from_ctx` | Residual |
| `eval_value_paid_to_ge ~addr ~need` | `value_paid_to` | Residual |
| `eval_vault_deadline_eq ~deadline` | vault datum project | Residual |
| `eval_vault_s3_claim ~beneficiary ~deadline ~min_payout` | compose three residual legs | Residual ×3 |
| `eval_vault_s3_cancel ~custodian` | signer membership | Residual |

## FE surface names (W8-001)

| FE | Signer | Validity lower | valuePaidTo ≥ N |
|----|--------|----------------|-----------------|
| **PasCard** | `Residual_sc.eval_signer_member` / surface note `TxSignedBy` | `eval_validity_lower_ok` / `TxLowerBound` | `eval_value_paid_to_ge` / `TxValuePaidTo` |
| **AdaBasic** | `Residual_sc.eval_signer_member` / `HAS_SIGNER` API | `eval_validity_lower_ok` / `TX_LOWER_BOUND` | `eval_value_paid_to_ge` / `VALUE_PAID_TO` (no LINQ) |
| **CardaLog** | `tx_signed_by` residual wrap | `tx_lower_bound` residual wrap | `tx_paid_to` residual wrap |
| **Karda** | `Residual_sc` + vector `IN SIGNERS` dual-parse | `VALID-LOWER` residual | `+/PAID` / paid residual dual-parse |

All FE modules re-export substrate eval with FE `language_id` branding where applicable; BE-009 is always residual CEK on SC Data.

## CLI stamps (W8-004)

| residual_mode | Stamp |
|---------------|-------|
| `Host_fold` / None | `[HOST-FOLD]` |
| `Fixture_residual` | `[FIXTURE-RESIDUAL]` |
| `Residual` | `[RESIDUAL-SC]` |

`Backend_artifacts.cli_stamp_of_option`
