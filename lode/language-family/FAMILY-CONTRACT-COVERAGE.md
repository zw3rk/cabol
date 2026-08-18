# Family contract coverage census (C32)

This report is generated from the compact census and checker-owned semantic law.

## Boundary

All 32 family cells remain declared L0. This census does not prove source review, compilation, semantic equivalence, artifact identity, or promotion.

## Inventory

- Shared corpus (canonical family ports + cross-language shared examples): PasCard 18, AdaBasic 18, Karda 18, CardaLog 18. These must be equal; the checker fails on drift.
- Language showcases (native demos, legitimately unequal): PasCard 37, AdaBasic 10, Karda 2, CardaLog 5.
- Frontend sources total: 126.
- CABOL references: 8; Aiken references: 10; total source rows: 134.
- Equality groups: 8; implementations: 36; cells: 32.

## Semantic kernel

76 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.

## Karda boundary

R5 retired the tabular dialect. The public Karda route -- library and CLI -- rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 has a Karda source again: the tabular one was removed and replaced by the array-language empty and-reduction.

## Declared cells

All FC00–FC07 × PasCard/AdaBasic/Karda/CardaLog cells are L0.
