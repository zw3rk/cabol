# Backlog: CardaSQL / RelCarda (post–Wave 8 research)

**Status:** **DEFERRED** — backlog / research only; do not implement in the active complete-contract coverage goal
**Created:** 2026-08-08 (W8-005 doc deliverable only)  
**Authority:** Gemini W8 blueprint; Karda remains K/APL vector on-chain  
**Sister deferred note:** AdaBasic LINQ — [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md) (also not W8–W10 impl)

## Concept

A dedicated **relational / SQL-flavored DSL** for Cardano UTXO **off-chain** work:

- indexing and multi-UTXO queries  
- batch transaction building (CIP-57 / CIP-112 adjacent)  
- complex joins / aggregations that are **not** single-script UPLC-bounded  

## Why not Karda primary

UTXO validation sees **1D vectors** (inputs, outputs, signers, assets). True SQL (JOIN, GROUP BY, dynamic tables) implies relational algebra and heap patterns that **exceed** honest single-script residual cost bounds. The old Karda `SCHEMA` / `TABLE` / `ROW` residual fold is deprecated migration evidence, not a current Karda teaching path. **Identity** for on-chain Karda is **K/APL vector**, not SQL.

## Separation

| Track | Role |
|-------|------|
| **Karda (on-chain)** | Vector ops over SC lists → residual single-pass folds |
| **CardaSQL (off-chain, future)** | Possible SQL surface for indexers / builders — separate language and package |

## Non-claims / freeze

- **Active coverage goal:** documentation only. No parser, package, or frontend work.
- Karda's public parser must reject the old tabular dialect with the approved migration diagnostic.
- No product residual SC claim until a **separate future goal** with cost model exists.  
- Not a substitute for Karda on-chain identity.
