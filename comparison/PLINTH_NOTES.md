# Plinth (formerly PlutusTx) Notes

## Key Discovery

**Plinth is the new name for PlutusTx** - they are the same technology with a rebranding for clarity.

## Why the Name Change?

- The term "Plutus" was ambiguous - it could mean:
  - Plutus Tx (the Haskell eDSL)
  - Plutus Core (the on-chain language)
  
- The new naming clarifies:
  - **Plinth**: The Haskell subset/eDSL that developers write
  - **UPLC**: What actually runs on-chain (Untyped Plutus Core)

## Technical Details

- All code still uses `PlutusTx` module names
- Same packages: `plutus-tx`, `plutus-tx-plugin`
- Same compiler plugin and workflow
- Same GHC 9.6.x requirement

## Usage

```haskell
-- Still imported as PlutusTx
import PlutusTx.Prelude
import PlutusTx.TH

-- Code is identical
myValidator :: BuiltinData -> BuiltinData -> BuiltinData -> ()
myValidator datum redeemer context = check datum redeemer context
```

## Implications for This Project

1. Our PlutusTx examples and setup remain valid
2. The GHC version mismatch (9.6 required, 9.8 available) is still the main blocker
3. Documentation should note that Plinth = PlutusTx
4. No code changes needed - just understanding

## Resources

- Official docs now use "Plinth": https://plutus.cardano.intersectmbo.org/docs/
- plinth-template repository for project setup
- `plutus` CLI tool for UPLC manipulation