# Family contract coverage census (C32)

This report is generated from the compact census and checker-owned semantic law.

## Boundary

Declared implementation levels are derived from recorded evidence, not asserted: 40 L0. Every level above L0 requires an independent review entry in `test/family/cell_review.json`; the census cannot raise one on its own.

## Inventory

- Frontend sources by language (canonical family ports and current public samples): PasCard 21, AdaBasic 20, Karda 15, CardaLog 15.
- Language showcases (native demos and historical sources): PasCard 45, AdaBasic 17, Karda 7, CardaLog 17.
- Frontend sources total: 71.
- CABOL references: 8; Aiken references: 15; total source rows: 165.
- Frontend sources by language (canonical family ports and current public samples): PasCard 15, AdaBasic 14, Karda 15, CardaLog 22.
- Frontend sources total: 66.
- CABOL references: 8; Aiken references: 15; total source rows: 160.
- Equality groups: 0; implementations: 40; cells: 32.

## Semantic kernel

77 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.

## Karda boundary

R5 retired the tabular dialect. The public Karda route — library and CLI — rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 uses the enrolled unconditional always-accept route (`require_always_accept`); it must accept materially different valid Spending contexts and reject malformed and wrong-purpose inputs through the shared ABI boundary.

## Declared cells

- 29 implementations at L0: root mismatch.
- 11 implementations at L0: no accepted source review.

Machine facts recorded for 53 sources: 53 reach their policy through a route that rejects malformed and semantically invalid input with a located diagnostic, and each carries an artifact digest and 12 vector outcomes checked against the policy the census owns.

- FC05/AdaBasic/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/AdaBasic/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/CardaLog/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/CardaLog/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/Karda/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/Karda/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/PasCard/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/PasCard/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/AdaBasic/refund: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/port: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/refund: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/Karda/refund: compiled and measured, but is not selected as qualifying implementation evidence.
