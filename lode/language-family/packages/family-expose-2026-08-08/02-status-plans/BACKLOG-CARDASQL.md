# Backlog: CardaSQL / RelCarda (post–Wave 8 research)

**Status:** **DEFERRED** — backlog / research only; **do not implement in Wave 8, 9, or 10**  
**Created:** 2026-08-08 (W8-005 doc deliverable only)  
**Authority:** Gemini W8 blueprint; Karda remains K/APL vector on-chain  
**Sister deferred note:** AdaBasic LINQ — [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md) (also not W8–W10 impl)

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

## Non-claims / freeze

- **Wave 8:** documentation only (`W8-005`). No parser, no package, no FE work.  
- **Wave 9:** still deferred (composite residual SC / vault single-script claim only).  
- **Wave 10:** still deferred (family multi-language contract corpus + expose only).  
- No product residual SC claim until a **separate future goal** with cost model exists.  
- Not a substitute for Karda on-chain identity.
