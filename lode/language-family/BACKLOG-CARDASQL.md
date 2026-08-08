# Backlog: CardaSQL / RelCarda (post–Wave 8 research)

**Status:** backlog only — **not** Wave 8 product residual  
**Created:** 2026-08-08 (W8-005)  
**Authority:** Gemini W8 blueprint; Karda remains K/APL vector on-chain

## Concept

A dedicated **relational / SQL-flavored DSL** for Cardano UTXO **off-chain** work:

- indexing and multi-UTXO queries  
- batch transaction building (CIP-57 / CIP-112 adjacent)  
- complex joins / aggregations that are **not** single-script UPLC-bounded  

## Why not Karda primary

UTXO validation sees **1D vectors** (inputs, outputs, signers, assets). True SQL (JOIN, GROUP BY, dynamic tables) implies relational algebra and heap patterns that **exceed** honest single-script residual cost bounds. W7 tabular SCHEMA/ROW residual folds remain a valid **bounded residual** teaching path, but **identity** for on-chain Karda in W8+ is **K/APL vector**, not SQL.

## Separation

| Track | Role |
|-------|------|
| **Karda (on-chain)** | Vector ops over SC lists → residual single-pass folds |
| **CardaSQL (off-chain, future)** | SQL surface for indexers / builders — separate package |

## Non-claims

- Not scheduled for W8 gating.  
- No product residual SC claim until a separate goal with cost model exists.
