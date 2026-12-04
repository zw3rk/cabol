You are writing examples/family/EXPOSE.md for the CABOL language family (Wave 10).

Context (facts only — do not invent shipping features):
- CABOL: COBOL-inspired host → UPLC; rich example corpus from Aiken/OpShin/etc.
- PasCard: Pascal-ish FE; residual SC via require-tx-signed-by, require-tx-lower-bound, require-tx-value-paid-to; Wirth dual-parse.
- AdaBasic: QBasic/BASIC; HAS_SIGNER / TX_LOWER_BOUND / VALUE_PAID_TO residual SC; FOR EACH residual.
- CardaLog: finite Horn/Datalog; tx_signed_by / tx_lower_bound / tx_paid_to residual SC; FACT/THRESHOLD residual; no unbounded Prolog.
- Karda: K/APL vector residual (ASSERT IN SIGNERS, VALID-LOWER, PAID-TO); SCHEMA dual-parse; JOIN refused as residual product.
- Wave 9: single residual UPLC vault claim (signer∧validity∧paid); cancel residual.
- Deferred: AdaBasic LINQ, CardaSQL package.
- Portfolio FC00–FC07: vesting+gift+vault residual multi-lang; hello partial (message residual missing); multisig/nft/htlc NOT-APPLICABLE with HIGH defects.

Write EXPOSE.md with sections:
1. Executive summary for a language reviewer
2. Per-language strengths / pain / residual honesty (PasCard, AdaBasic, CardaLog, Karda, CABOL)
3. Cross-language comparison table (same policies, different idioms)
4. Where the family still hurts (cite W10-D001…D004 style)
5. Recommended next ports post-W10

Tone: honest engineering review, not marketing. Markdown only. No Co-authored-by.
