# Family contract portfolio (Wave 10)

**Layout:** `examples/family/contracts/FC*/`  
**Expose:** [`EXPOSE.md`](./EXPOSE.md)  
**Defects:** [`DEFECTS.md`](./DEFECTS.md)

| ID | Policy | Tier | CABOL seed | PasCard | AdaBasic | CardaLog | Karda |
|----|--------|------|------------|---------|----------|----------|-------|
| FC00 | Always accept | T0 | `cabol/ref.cabol` | port | port | port | port |
| FC01 | Vesting | T1 | aiken vesting | residual SC | residual SC | residual SC | residual SC |
| FC02 | Hello owner | T1 | aiken hello | N/A + partial signer | same | same | same |
| FC03 | Multisig N-of-M | T2 | aiken multisig | N/A | N/A | N/A | N/A |
| FC04 | NFT mint | T3 | aiken nft | N/A | N/A | N/A | N/A |
| FC05 | Vault claim/cancel | T2 | W9 residual | residual SC | residual SC | residual SC | residual SC |
| FC06 | HTLC | T3 | scalus/complex | N/A | N/A | N/A | N/A |
| FC07 | Gift | T1 | opshin gift | residual SC | residual SC | residual SC | residual SC |

**Legend:** residual SC = product residual surface; N/A = NOT-APPLICABLE + defect row.

## Observational harness

`make test-family-portfolio` → `test/family/test_portfolio.ml`
