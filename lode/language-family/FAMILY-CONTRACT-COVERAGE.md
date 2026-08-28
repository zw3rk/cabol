# Family contract coverage census (C32)

This report is generated from the compact census and checker-owned semantic law.

## Boundary

Declared implementation levels are derived from recorded evidence, not asserted: 12 L0, 28 L2. Every level above L0 requires an independent review entry in `test/family/cell_review.json`; the census cannot raise one on its own.

## Inventory

- Shared corpus (canonical family ports + cross-language shared examples): PasCard 15, AdaBasic 15, Karda 15, CardaLog 15. These must be equal; the checker fails on drift.
- Language showcases (native demos, legitimately unequal): PasCard 45, AdaBasic 16, Karda 7, CardaLog 15.
- Frontend sources total: 60.
- CABOL references: 8; Aiken references: 15; total source rows: 151.
- Equality groups: 0; implementations: 40; cells: 32.

## Semantic kernel

76 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.

## Karda boundary

R5 retired the tabular dialect. The public Karda route — library and CLI — rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 uses the enrolled unconditional always-accept route (`require_always_accept`); it must accept materially different valid Spending contexts and reject malformed and wrong-purpose inputs through the shared ABI boundary.

## Declared cells

- 8 implementations at L0: no accepted source review.
- 4 implementations at L2: semantic outcome mismatch (fc01-claim-accept).
- 4 implementations at L2: semantic outcome mismatch (fc01-refund-accept).
- 4 implementations at L2: semantic outcome mismatch (fc02-accept).
- 4 implementations at L2: semantic outcome mismatch (fc03-accept).
- 4 implementations at L2: semantic outcome mismatch (fc04-accept).
- 4 implementations at L2: semantic outcome mismatch (fc07-accept).
- 3 implementations at L2: abi outcome mismatch (abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field).
- 2 implementations at L0: no accepted source review (refund).
- 1 implementations at L0: no accepted source review (cancel).
- 1 implementations at L2: semantic outcome mismatch (fc06-claim-accept).
- 1 implementations at L0: no accepted source review (port).

Machine facts recorded for 51 sources: 51 reach their policy through a route that rejects malformed and semantically invalid input with a located diagnostic, and each carries an artifact digest and 12 vector outcomes checked against the policy the census owns.

- FC05/CardaLog/cancel: compiled and measured, but no declared implementation claims it.
- FC05/CardaLog/claim: compiled and measured, but no declared implementation claims it.
- FC05/Karda/cancel: compiled and measured, but no declared implementation claims it.
- FC05/Karda/claim: compiled and measured, but no declared implementation claims it.
- FC05/PasCard/cancel: compiled and measured, but no declared implementation claims it.
- FC05/PasCard/claim: compiled and measured, but no declared implementation claims it.
- FC06/CardaLog/claim: compiled and measured, but no declared implementation claims it.
