# Family contract coverage census (C32)

This report is generated from the compact census and checker-owned semantic law.

## Boundary

Declared implementation levels are derived from recorded evidence, not asserted: 36 L3. Every level above L0 requires an independent review entry in `test/family/cell_review.json`; the census cannot raise one on its own.

## Inventory

- Shared corpus (canonical family ports + cross-language shared examples): PasCard 15, AdaBasic 15, Karda 15, CardaLog 15. These must be equal; the checker fails on drift.
- Language showcases (native demos, legitimately unequal): PasCard 44, AdaBasic 15, Karda 5, CardaLog 12.
- Frontend sources total: 60.
- CABOL references: 8; Aiken references: 15; total source rows: 144.
- Equality groups: 0; implementations: 36; cells: 32.

## Semantic kernel

76 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.

## Karda boundary

R5 retired the tabular dialect. The public Karda route -- library and CLI -- rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 has a canonical Karda source again: a 0-of-1 threshold written as immutable array bindings, signer projection/membership, integer conversion, reduction, and `count >= 0`. It is purpose-gated and performs a real on-chain decision.

## Declared cells

- 32 implementations at L3: publication facts missing.
- 4 implementations at L3: publication facts missing (cancel).

Machine facts recorded for 44 sources: 44 reach their policy through a route that rejects malformed and semantically invalid input with a located diagnostic, and each carries an artifact digest and 12 vector outcomes checked against the policy the census owns.

- FC01/AdaBasic/port: compiled and measured, but no declared implementation claims it.
- FC01/CardaLog/port: compiled and measured, but no declared implementation claims it.
- FC01/Karda/port: compiled and measured, but no declared implementation claims it.
- FC01/PasCard/port: compiled and measured, but no declared implementation claims it.
