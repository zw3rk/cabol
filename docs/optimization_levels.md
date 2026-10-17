# CABOL Compiler Optimization Levels

The CABOL compiler supports multiple optimization levels that control how aggressively the compiler optimizes both CPS (Continuation-Passing Style) intermediate representation and the final UPLC (Untyped Plutus Core) output.

## Usage

```bash
cabol compile -O <level> input.cabol
```

Where `<level>` can be:
- `0` or `O0` - No optimizations
- `1` or `O1` - Basic optimizations
- `2` or `O2` - Standard optimizations
- `3` or `O3` - Aggressive optimizations (default)

The `--no-optimize` flag is equivalent to `-O 0`.

## Optimization Levels

### -O0: No Optimizations

Disables all optimizations. The output preserves the full structure from the CPS transformation.

**Example output:**
```
(program 1.0.0
[(lam X
   [(lam Y
      [(lam RESULT
         [(lam X
            [(lam Y
               [(lam RESULT RESULT)
                 [(lam x [(lam y [(lam z z) [(builtin addInteger) x y]]) Y]) X]])
              (con integer 3)])
           (con integer 5)])
        (con integer 0)])
     (con integer 0)])
  (con integer 0)])
```

### -O1: Basic Optimizations

Applies conservative optimizations that are always safe:

**CPS Optimizations:**
- Beta reduction: Eliminate immediately-applied lambdas
- Constant propagation: Substitute simple values directly
- Dead binding elimination

**UPLC Optimizations:**
- Identity application elimination: Remove `(λx.x) arg` patterns

**Example output:**
```
(program 1.0.0
[(builtin addInteger) (con integer 5) (con integer 3)])
```

### -O2: Aggressive Optimizations

Applies all available optimizations for maximum code reduction:

**CPS Optimizations:**
- All -O1 optimizations
- Fixed-point iteration: Repeatedly apply optimizations until no more changes

**UPLC Optimizations:**
- All -O1 optimizations
- Beta reduction: Full beta reduction for UPLC terms
- Constant folding: Evaluate arithmetic operations at compile time

**Example output:**
```
(program 1.0.0
(con integer 8))
```

## Implementation Details

### CPS Optimizations (`src/cps/optimize.ml`)

1. **Beta Reduction**
   - Transform: `TLet(x, v, body)` where `v` is a simple value
   - Into: `body[x := v]`

2. **Constant Propagation**
   - Propagates constants and variables through the program
   - Eliminates unnecessary bindings

3. **Fixed-point Iteration** (O2 only)
   - Repeatedly applies optimizations until no changes occur
   - Ensures maximum optimization

### UPLC Optimizations (`src/uplc/optimize.ml`)

1. **Identity Elimination**
   - Transform: `[(lam x x) arg]`
   - Into: `arg`

2. **Beta Reduction** (O2 only)
   - Transform: `[(lam x body) arg]`
   - Into: `body[x := arg]`

3. **Constant Folding** (O2 only)
   - Transform: `[(builtin addInteger) (con integer 5) (con integer 3)]`
   - Into: `(con integer 8)`
   - Supports: `addInteger`, `subtractInteger`, `multiplyInteger`

## Performance Impact

- **-O0**: Largest code size, useful for debugging
- **-O1**: Moderate reduction, good balance of optimization and debuggability
- **-O2**: Further reduction (beta reduction, constant folding)
- **-O3**: The default. Smallest of the four levels

## Future Optimizations

Potential optimizations for future implementation:
- Dead code elimination
- Common subexpression elimination
- Tail call optimization
- Inlining of small functions
- Algebraic simplifications