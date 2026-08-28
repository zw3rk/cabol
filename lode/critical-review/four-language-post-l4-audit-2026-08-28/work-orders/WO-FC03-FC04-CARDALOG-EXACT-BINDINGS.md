# WORK ORDER — FC03/FC04 exact bindings (CardaLog)

**Lane:** cardalog
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-cardalog`
**Branch:** `family/cardalog-dev`
**ACL (write only):** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`,
`examples/family/contracts/FC03-multisig-threshold/cardalog/`,
`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/`
**Test:** `make test-cardalog`; public-route evidence for FC03/FC04 frozen cases
**Controller baseline:** `4500117c8`

## Law (user-approved clean-break)

- Frozen ledger corpus and expected outcomes are **unchanged**.
- Exact aliases: `a1`/`a2`/`a3` = approved 56-hex → 28-byte PaymentKeyHash;
  FC04 authority TxId = `11`×32 bytes, index `0` (64-hex → 32 bytes).
- Native typed source-to-byte extraction only. **No** hidden label resolver,
  **no** `sha256(label)`, **no** `a1`/`auth-tx` compatibility magic.
- FC04: authority exactly once; exactly one token-name under **current**
  Minting ScriptInfo policy at quantity 1; alternate token names accept;
  unrelated policies ignored; duplicate authority / extra zero-qty reject.
- Retain artifacts; public-route evidence; lane tests green.

## Non-goals

L4 rebuild; controller substrate edits; other policies; trailers.

## Handoff

Commit on lane tip with hash. Do not claim causation until public routes pass
unchanged frozen FC03/FC04 vectors.
