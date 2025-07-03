---
description: Iteratively fix sourcemap generation based on golden tests
---

# Fix Sourcemap Generation

This command automates the iterative process of improving sourcemap generation by comparing against manually-adjusted golden test files.

## Overview

The workflow:
1. Runs golden tests to identify mismatches
2. Analyzes which golden tests have been manually updated
3. Adjusts the sourcemap generator based on patterns
4. Re-runs tests until all pass
5. Updates all sourcemaps once generator is fixed
6. Creates commits at key milestones

## Process Steps

### 1. Run Golden Tests
```bash
make test-golden-sourcemaps
```
This compares expected (.uplc.map.golden) with actual (.uplc.map) files.

### 2. Analyze Updated Golden Tests
- Use `git status` to identify .golden files that have been created/modified
- Focus on these files to understand expected mapping patterns
- The visualization tool helps: `python3 scripts/visualize_sourcemap.py <file>`

### 3. Fix Sourcemap Generator
Key files to modify:
- `src/uplc/span_final_complete.ml` - Main sourcemap generation
- `src/uplc/position_tracker.ml` - Position tracking during compilation
- `src/uplc/source_map_v3.ml` - V3 format implementation

Common fixes:
- Adjust line/column tracking for CABOL → UPLC mappings
- Fix off-by-one errors in position calculations
- Ensure proper handling of multi-line constructs
- Track source positions through CPS transformation

### 4. Iterate Until Tests Pass
After each change:
1. Rebuild: `make build`
2. Re-run golden tests: `make test-golden-sourcemaps`
3. Check specific test: `./scripts/test_single_golden.sh test/golden/sourcemaps/tiny`
4. Continue until all manually-updated golden tests pass

### 5. Update All Sourcemaps
Once the generator produces correct mappings:
```bash
make update-golden-sourcemaps
```
This regenerates all .uplc.map files with the fixed generator.

### 6. Commit Progress
Create two commits:
1. **First commit**: Fixed sourcemap generator
   ```bash
   git add src/uplc/*.ml
   git commit -m "fix: Improve sourcemap generation accuracy

   - Fixed line/column tracking for [specific issues]
   - Adjusted position calculations for [constructs]
   - Now passes golden tests for [which files]"
   ```

2. **Second commit**: Updated all sourcemap files
   ```bash
   git add '*.uplc.map'
   git commit -m "chore: Update all sourcemaps with fixed generator

   Regenerated all sourcemap files using the corrected generator.
   These now accurately track source positions in generated UPLC."
   ```

### 7. Request Review
Ask the user to review updated .map files and adjust any that need refinement.

## Tips for Success

1. **Start Simple**: Begin with `tiny` test - just one REJECT statement
2. **Use Visualization**: The Python tool shows decoded mappings
3. **Check Incrementally**: Test after each small change
4. **Track Patterns**: Similar constructs should map similarly
5. **Document Changes**: Note what each fix addresses

## Common Issues and Solutions

### Off-by-one errors
- CABOL uses 1-based line numbers, sourcemaps use 0-based
- Check conversions in position_tracker.ml

### Missing mappings
- Ensure all AST nodes carry location information
- Check CPS transformation preserves locations

### Incorrect column positions
- CABOL columns start at specific positions (e.g., column 8)
- Account for indentation in mappings

### Multi-line constructs
- Track start and end positions separately
- Map each significant token/construct