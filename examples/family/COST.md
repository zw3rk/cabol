# Residual textual-size cost envelope

Measured at compiler commit `cc15ee29` on `audit/2026-06-17-findings`.
Every artifact below is compiled through the shipped
`Residual_sc_pred` API and has `residual_mode = Some Residual`.

| Artifact | Exact API and fixture arguments | UPLC text chars | Hard cap | Headroom |
|---|---|---:|---:|---:|
| Single residual signer | `compile_signer_member ~pkh:"ben" ()` | 4,831 | 5,500 | 669 (13.85%) |
| Vesting claim | `compile_vesting_claim ~beneficiary:"ben" ~deadline:1000 ()` | 11,258 | 12,500 | 1,242 (11.03%) |
| Vesting refund | `compile_vesting_refund ~custodian:"cust" ()` | 4,833 | 5,500 | 667 (13.80%) |
| 2-of-3 signer count | `compile_signer_count_ge ~authorized:["a1";"a2";"a3"] ~threshold:2 ()` | 13,993 | 15,500 | 1,507 (10.77%) |
| Vault S3 claim | `compile_vault_s3_claim ~beneficiary:"ben" ~deadline:1000 ~min_payout:40 ()` | 22,694 | 25,000 | 2,306 (10.16%) |

The measured metric is the character length of rendered UPLC text
(`String.length artifacts.uplc_text`), **not serialized on-chain bytes**.
ExUnits CPU and memory are **UNMEASURED** unless an actually pinned `pluc`
run succeeds. No flaky or unpinned `pluc` result is used, and CPU/memory are
not inferred from textual size.
