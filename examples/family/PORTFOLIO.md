# Family contract portfolio (Wave 11)

**Layout:** `examples/family/contracts/FC*/`  
**Expose:** [`EXPOSE.md`](./EXPOSE.md)  
**Defects:** [`DEFECTS.md`](./DEFECTS.md)

| ID | Policy | Tier | CABOL seed | PasCard | AdaBasic | CardaLog | Karda |
|----|--------|------|------------|---------|----------|----------|-------|
| FC00 | Always accept | T0 | `cabol/ref.cabol` | port | port | port | port |
| FC01 | Vesting claim + refund | T1 | aiken vesting | 2 residual SC programs | 2 residual SC programs | 2 residual SC programs | 2 residual SC programs |
| FC02 | Hello owner | T1 | aiken hello | N/A + partial signer | same | same | same |
| FC03 | Multisig 2-of-3 | T2 | aiken multisig | residual SC | residual SC | residual SC | residual SC |
| FC04 | NFT mint | T3 | aiken nft | N/A | N/A | N/A | N/A |
| FC05 | Vault claim/cancel | T2 | W9 residual | residual SC | residual SC | residual SC | residual SC |
| FC06 | HTLC | T3 | scalus/complex | N/A | N/A | N/A | N/A |
| FC07 | Gift | T1 | opshin gift | residual SC | residual SC | residual SC | residual SC |

**Legend:** residual SC = product residual surface; N/A = NOT-APPLICABLE + defect row.

FC01 claim and refund are separate residual programs in every FE, not one UPLC
program with redeemer-tag dispatch. FC03 has positive and negative 2-of-3
observational coverage in every FE.

W10-D002 and the FC03 W11 flagship are **closed**. The hardened matrix is
green: backend 46/46; PasCard 285/285; AdaBasic 200/200; Karda 199/199;
CardaLog 163/163; family portfolio 13/13 after a PasCard fixture comment fix;
optional C01 agreement 16/16.

## Observational harness

`make test-family-portfolio` → `test/family/test_portfolio.ml`

The residual route is a privileged line route. These flagship results do not
claim a complete normal-parser/AST pipeline for every FE residual form.

Adversarial hardening is closed: routing is order-independent and fail-closed,
duplicate validity and payment clauses are rejected, backend N-of-M
preconditions are enforced, and PasCard/CardaLog signer-count tokens are
strictly validated. Textual character caps are the only cost measurements;
ExUnits CPU and memory remain unmeasured.
