# Family portfolio defects (Wave 10)

Living matrix. **Documenting a gap is success.**

| ID | Sev | Lang | Contract | Symptom | Evidence | Workaround | Status |
|----|-----|------|----------|---------|----------|------------|--------|
| W10-D001 | HIGH | all FE | FC02 | Redeemer message string eq not residual-ported on FE residual_sc_surface | SPEC + NOT-APPLICABLE | Partial signer-only ports | **open** |
| W10-D002 | HIGH | all FE | FC03 | Multi-signer threshold count residual fold not product FE surface | aiken multisig seed; no port | CABOL ref only | **open** |
| W10-D003 | HIGH | all FE | FC04 | Minting purpose residual SC portfolio port missing | aiken nft_minting | CABOL ref only | **open** |
| W10-D004 | HIGH | all FE | FC06 | Hash preimage residual not exposed on FE residual SC wrappers | htlc seed | CABOL ref only | **open** |
| W10-D005 | MED | cardalog | FC00 | Always-accept via FACT/THRESHOLD residual fold, not pure unit | port.clog | acceptable teaching residual | **open** (honesty) |
| W10-D006 | MED | karda | FC00 | Always-accept via TABLE THRESHOLD 0 residual | port.karda | acceptable teaching residual | **open** (honesty) |
| W10-D007 | LOW | pascard | FC00 | Line-oriented `accept` host path (not residual SC) | port.pascard | T0 teaching | **open** (honesty) |
| W10-D008 | MED | substrate | FC01 | Deadline constant in FE surface not residual datum project (W9-004 wontfix) | vesting ports | teaching constants | **open** |
| **W10-D009** | **CRIT** | all FE residual_sc_surface | general | Line scanners ignore unknown/malformed lines yet may still residual-compile | ChatGPT expose review; `residual_sc_surface.ml` | full parse first | **open** |
| **W10-D010** | **CRIT** | adabasic | general | Residual scanner treats `REJECT` as ignorable | ChatGPT; `adabasic/residual_sc_surface.ml` ACCEPT/REJECT arms | must error or lower reject | **open** |
| **W10-D011** | **CRIT** | all FE + Residual_sc_pred | general | Multi `SignedBy` collapsed (`find_map` / overwrite) — silent drop of conjuncts | ChatGPT; `compile_legs` / `compile_residual_sc_legs` | And of N signers | **open** |
| **W10-D012** | HIGH | cardalog | general | Residual route can fire without `:- residual_sc` / ignore RULE body | ChatGPT; cardalog residual_sc_surface | require goal / full resolve | **open** |

## Notes

- T3 blocks (D002–D004) are **expected** Wave 10 expose outcomes.
- Residual SC composite vault (FC05) closed W9 product-hard — no defect for claim/cancel residual path.
- **D009–D012** accepted from ChatGPT 2026-08-08 review as **P0 residual-path integrity** (see `lode/language-family/critical-review/EXTERNAL-REVIEW-SYNTHESIS-2026-08-08.md`).

## Offload notes (DeepSeek flash review 2026-08-08)

DeepSeek suggested elevating D002/D004 to CRITICAL and splitting datum-schema rows.
Controller keeps **HIGH** for portfolio product gaps (FE residual surface missing) —
not full on-chain security rating of Aiken production scripts. FC05 residual path is
**shipped** (W9); no FC05 residual defect. Teaching constant (D008) remains MEDIUM honesty.

Priority for *portfolio unlock* (controller): D001 message residual → D002 signer-count
residual → D004 hash residual → D003 mint residual → D008 datum project.
