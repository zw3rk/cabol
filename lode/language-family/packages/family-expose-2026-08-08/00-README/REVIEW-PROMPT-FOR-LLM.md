# Review prompt (paste into Gemini / ChatGPT)

You are reviewing the **CABOL language family** for Cardano smart contracts.
This zip is a self-contained expose: documentation + sample sources.

## Your job

1. **Language identity** — Does each FE (PasCard, AdaBasic, CardaLog, Karda)
   have a distinctive, authentic mental model, or is it a thin rename of CABOL?
2. **Residual honesty** — Where residual SC (on-chain Data walk) is claimed,
   does the sample source look like it could lower to real SC projectors
   (signers, validity, valuePaidTo), or does it look like host-fold theater?
3. **Portfolio comparison** — Using `03-portfolio/`, compare FC01 vesting,
   FC07 gift, FC05 vault across languages. Are idioms natural?
4. **Defect severity** — Critique `01-expose/DEFECTS.md`. Are the HIGH gaps
   (message residual, multisig count, mint, hash) correctly prioritized?
5. **Gaps & risks** — What would you fix first for a real multi-language product?
6. **Out of scope check** — Call out any place the docs over-claim full SQL,
   full Prolog, ISO Pascal, or LINQ/CardaSQL as product.

## Deliverable format

- Executive summary (½ page)
- Per-language scorecard (identity / residual depth / sample quality / risks)
- Portfolio table: contract × language (strong / partial / blocked)
- Prioritized fix list (P0–P2)
- Optional: suggested sample contracts missing from the portfolio

## Constraints

- Treat NOT-APPLICABLE + defect rows as **honest**, not as failures of packaging.
- Do not require Aiken byte-identical UPLC.
- Deferred by project policy: AdaBasic LINQ, CardaSQL package.
