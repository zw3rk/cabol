# Source Maps and Debugging in CABOL

## Current State

The CABOL compiler generates source maps that map variable references in the generated UPLC code back to their definitions in the CABOL source. This provides:

- **Variable tracking**: See where variables are defined in the original source
- **Name preservation**: Variable names are preserved through compilation
- **Basic code understanding**: Helps understand which UPLC code corresponds to which variables

Example source map entry:
```json
{
  "generated": { "line": 2, "column": 14 },
  "source": {
    "file": 0,
    "line": 10, 
    "column": 0
  },
  "name": 0  // References "RESULT" in names array
}
```

## Limitations

The current implementation does **not** support:

1. **Statement-level debugging**: Cannot set breakpoints on CABOL statements
2. **Step-through debugging**: Cannot step through CABOL code line by line
3. **Execution mapping**: No mapping between UPLC execution and CABOL statements
4. **Expression tracking**: Arithmetic operations and function calls are not mapped

## Why Full Debugging is Challenging

CABOL compiles to UPLC through several transformations:
1. **CPS transformation**: Converts to continuation-passing style
2. **Optimization**: May reorder or eliminate code
3. **Functional compilation**: Imperative statements become functional expressions

This means:
- One CABOL statement may generate many UPLC terms
- UPLC execution order may differ from CABOL source order
- Some CABOL constructs have no direct UPLC equivalent

## Path to Full Debugging Support

To enable breakpoint debugging, we would need:

### 1. Statement Boundary Markers
Insert special markers in UPLC at statement boundaries:
```uplc
[(lam _stmt_move_15 
  [(lam X 5) _stmt_move_15])]
```

### 2. Enhanced Source Maps
Map these markers to source locations:
```json
{
  "statements": [
    {
      "id": "_stmt_move_15",
      "source": { "line": 15, "column": 4 },
      "type": "MOVE"
    }
  ]
}
```

### 3. Instrumented UPLC Interpreter
An interpreter that:
- Recognizes statement markers
- Can pause execution at markers
- Reports current position to debugger

### 4. Debug Adapter Protocol
Implement DAP (Debug Adapter Protocol) for IDE integration:
- Set/clear breakpoints
- Step over/into/out
- Inspect variables
- Evaluate expressions

## Recommended Approach

For now, developers can:
1. Use `DISPLAY` statements for printf-style debugging
2. Use the CPS output (`cabol cps`) to understand execution flow
3. Use current source maps to understand variable usage

For future full debugging support:
1. Start with statement markers in CPS
2. Preserve markers through UPLC generation
3. Build a debug-aware UPLC interpreter
4. Implement DAP for IDE integration