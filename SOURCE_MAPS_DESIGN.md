# Source Maps Design for CABOL to UPLC

## Overview

Source maps will enable debugging UPLC code by mapping execution points back to original CABOL source locations. This is crucial for developers to understand where errors occur in their CABOL contracts.

## Requirements

1. **Location Tracking**: Track file, line, column through compilation
2. **Identifier Mapping**: Map UPLC variables back to CABOL identifiers
3. **Statement Mapping**: Map UPLC terms to CABOL statements
4. **Minimal Overhead**: Don't significantly increase UPLC size
5. **Debugger Integration**: Format suitable for UPLC debugger consumption

## Design Options

### Option 1: Embedded Metadata (Not Recommended)
- Embed source info directly in UPLC as metadata nodes
- Pros: Self-contained UPLC files
- Cons: Increases script size and execution cost on-chain

### Option 2: Separate Source Map Files (Recommended)
- Generate `.uplc.map` files alongside `.uplc` files
- Similar to JavaScript source maps
- Pros: No on-chain overhead, rich debugging info
- Cons: Requires managing separate files

### Option 3: Hybrid Approach
- Minimal markers in UPLC (e.g., unique IDs)
- Detailed mapping in separate file
- Pros: Balance between self-documentation and efficiency
- Cons: More complex implementation

## Proposed Implementation (Option 2)

### 1. Source Location Type
```ocaml
type source_loc = {
  file: string;
  start_line: int;
  start_col: int;
  end_line: int;
  end_col: int;
}

type source_info = {
  loc: source_loc;
  original_name: string option;  (* CABOL identifier *)
  context: string option;         (* e.g., "IF statement", "COMPUTE" *)
}
```

### 2. Threaded Through Compilation

#### AST Level
- Already has location info in `node` type
- Preserve through transformations

#### CPS Level
```ocaml
type 'a annotated = {
  term: 'a;
  source: source_info option;
}

(* Annotate CPS terms *)
type cps_term = cps_term_desc annotated
and cps_term_desc = 
  | TVar of var
  | TLet of var * cps_term * cps_term
  (* ... rest of CPS terms ... *)
```

#### UPLC Level
```ocaml
type uplc_term = uplc_term_desc annotated
and uplc_term_desc =
  | Var of name
  | Lambda of name * uplc_term
  (* ... rest of UPLC terms ... *)
```

### 3. Source Map Format

Use JSON format similar to JavaScript source maps:

```json
{
  "version": 1,
  "file": "contract.uplc",
  "sourceRoot": "",
  "sources": ["contract.cabol"],
  "names": ["PRICE", "TAX-RATE", "TOTAL-PRICE"],
  "mappings": [
    {
      "generated": { "line": 5, "column": 10 },
      "source": { "file": 0, "line": 21, "column": 5 },
      "name": 2,
      "context": "COMPUTE statement"
    }
  ]
}
```

### 4. Implementation Steps

#### Phase 1: Annotation Infrastructure
1. Add source_info to CPS AST types
2. Update CPS transformer to preserve locations
3. Add source_info to UPLC AST types
4. Update UPLC codegen to preserve locations

#### Phase 2: Source Map Generation
1. Create source_map module
2. Collect mappings during UPLC generation
3. Implement JSON serialization
4. Generate .uplc.map files

#### Phase 3: Debugger Integration
1. Define debugger API for source lookups
2. Implement reverse mapping (UPLC pos -> CABOL pos)
3. Support for breakpoints by CABOL line
4. Variable inspection with original names

### 5. Example Usage

```bash
# Compile with source maps
cabol compile --source-maps contract.cabol

# Generates:
# - contract.uplc (the compiled code)
# - contract.uplc.map (source mappings)

# Debug with source mapping
uplc-debug --source-map contract.uplc.map contract.uplc
```

### 6. Variable Name Preservation

Special handling for CABOL identifiers:
- Preserve original names like "TOTAL-PRICE"
- Map generated names (e.g., "total_price_1") back to originals
- Track variable scopes and shadowing

### 7. Statement-Level Mapping

Map CABOL statements to UPLC regions:
- IF statement -> IfThenElse term + condition
- COMPUTE -> Let bindings + arithmetic
- VALIDATE -> Assertion + error terms
- GOBACK -> Final return value

## Benefits

1. **Developer Experience**: Clear error messages with CABOL context
2. **Debugging**: Step through CABOL code, not UPLC
3. **Profiling**: Performance analysis at CABOL level
4. **Education**: Understand compilation process

## Challenges

1. **CPS Transformation**: Continuations obscure control flow
2. **Optimization**: May reorder or eliminate code
3. **Name Mangling**: Generated names need reverse mapping
4. **Complex Expressions**: One CABOL expr -> many UPLC terms

## Future Extensions

1. **Inline Source**: Option to embed CABOL source in map
2. **Multi-file**: Support for included CABOL modules
3. **Optimization Maps**: Track what optimizations were applied
4. **Coverage**: Use maps for test coverage reporting

## Alternatives Considered

### Assembly-Style Comments
```
; SOURCE: contract.cabol:21:5 COMPUTE TOTAL-PRICE
(lam price 
  (lam tax_rate
    ...))
```
Rejected: Increases UPLC size, hard to parse

### Debug Symbols Table
Similar to ELF debug symbols, separate section in UPLC.
Rejected: Would require UPLC format changes

## Conclusion

The separate source map file approach provides the best balance of functionality and efficiency. It enables rich debugging without impacting on-chain performance, following established patterns from other compiled languages.