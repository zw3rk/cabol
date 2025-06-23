# Understanding CABOL Source Maps v3

## Current Implementation

The CABOL compiler now generates standard JavaScript Source Map v3 format:

```json
{
  "version": 3,
  "file": "_test.uplc",
  "sourceRoot": "",
  "sources": ["_test.cabol"],
  "names": [],
  "mappings": "OASA,OAAA,8BAMI"
}
```

## What the Mappings Mean

For the example CABOL program:
```cabol
14      MOVE 5 TO X.
15      MOVE 3 TO Y.
16      COMPUTE RESULT = X + Y.
17      GOBACK RETURNING RESULT.
```

Which compiles to UPLC:
```uplc
(program 1.0.0
[(lam RESULT RESULT) [(lam z z) [[(builtin addInteger) (con integer 5)] (con integer 3)]]])
```

The mappings "OASA,OAAA,8BAMI" decode to approximately 3 mapping points:
1. RESULT variable reference → line 10 (where RESULT is declared)
2. addInteger builtin → line 16 (the COMPUTE statement)
3. Another RESULT reference → line 10

## Limitations and Explanations

### 1. Limited Mapping Points
Only a few positions in the UPLC are mapped because:
- Constants (5, 3) have no source location - they're literals
- Intermediate variables (z) are compiler-generated
- Most syntax (parentheses, brackets) is UPLC structure, not from source

### 2. Empty Names Array
The names array is empty because:
- X and Y are optimized away (replaced with constants 5 and 3)
- RESULT appears directly in the UPLC, so no name index is needed
- We filter out UPLC builtins like "addInteger"

### 3. Optimization Impact
The CPS transformation and optimization passes:
- Eliminate variables that hold constant values
- Inline simple expressions
- Remove unreferenced variables

This means the final UPLC may have very few identifiers from the original source.

## What This Means for Debugging

With these source maps, a debugger can:
- Show that the `addInteger` operation comes from line 16
- Track RESULT variable references back to its declaration
- But cannot track X and Y because they've been optimized away

For better debugging support, you would need:
1. A debug build mode that preserves more variables
2. Statement-level mappings (not just token mappings)
3. A way to track optimized-away variables

## Future Improvements

To make source maps more useful for debugging:
1. Add a `--debug` flag that disables optimizations
2. Track statement boundaries in the UPLC
3. Generate synthetic mappings for constants that came from variables
4. Include more metadata about transformations