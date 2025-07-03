# Sourcemap Golden Test Infrastructure

This document describes the golden test infrastructure for improving sourcemap generation accuracy.

## Overview

Golden tests compare the compiler's generated sourcemaps against manually-verified "golden" sourcemaps to ensure accurate source position tracking.

## Directory Structure

```
test/golden/sourcemaps/
├── README.md           # Instructions for creating golden tests
├── tiny/              # Simplest test case
│   ├── tiny.cabol
│   ├── tiny.uplc
│   ├── tiny.uplc.map
│   └── tiny.uplc.map.golden  # Manually adjusted golden file
├── always_accept/
├── simple/
├── arithmetic_check/
├── array_test/
├── loop_test/
├── multisig_simple/
├── minimal_test/
├── set_test/
└── test_copy_suppressing/
```

## Workflow

### 1. Create Golden Files

Manually adjust `.uplc.map` files to have correct mappings and save as `.uplc.map.golden`:

```bash
cd test/golden/sourcemaps/tiny
cp tiny.uplc.map tiny.uplc.map.golden
# Edit tiny.uplc.map.golden to have correct mappings
```

### 2. Run Golden Tests

```bash
make test-golden-sourcemaps
```

This will:
- Recompile each test file to generate current sourcemaps
- Compare against golden files
- Report differences
- Show which golden files are new/modified (via git status)

### 3. Fix Sourcemap Generator

Use the Claude command for guided iteration:
```
/project:fix-sourcemaps
```

Or manually fix these files:
- `src/uplc/span_final_complete.ml` - Main sourcemap generation
- `src/uplc/position_tracker.ml` - Position tracking
- `src/uplc/source_map_v3.ml` - V3 format implementation

### 4. Test Individual Files

```bash
./scripts/test_single_golden.sh test/golden/sourcemaps/tiny
```

This shows:
- Current generated sourcemap
- Visualization of mappings
- Comparison with golden file
- Differences if any

### 5. Update All Sourcemaps

Once the generator is fixed:
```bash
make update-golden-sourcemaps
```

This regenerates all sourcemaps project-wide with the fixed generator.

## Tools

### Visualization Tool

```bash
nix run nixpkgs#python3 -- scripts/visualize_sourcemap.py <sourcemap.json>
```

Shows decoded mappings in human-readable format.

### Scripts

- `scripts/test_golden_sourcemaps.sh` - Run all golden tests
- `scripts/update_all_sourcemaps.sh` - Update all sourcemaps
- `scripts/test_single_golden.sh` - Test single golden file
- `scripts/visualize_sourcemap.py` - Decode and visualize mappings

## Creating Golden Tests

1. **Start Simple**: Begin with `tiny` (one REJECT statement)
2. **Understand Format**: Sourcemaps use Base64 VLQ encoding
3. **Track Positions**: Map CABOL source positions to UPLC positions
4. **Test Incrementally**: Verify each change with test script

## Sourcemap Format

```json
{
  "version": 3,
  "file": "output.uplc",
  "sources": ["input.cabol"],
  "names": ["identifier", "names"],
  "mappings": "Base64VLQ encoded position mappings"
}
```

Mappings encode:
1. Generated column (relative)
2. Source file index
3. Source line (relative)
4. Source column (relative)
5. Name index (optional)

## Common Issues

- **Off-by-one**: CABOL uses 1-based lines, sourcemaps use 0-based
- **Missing mappings**: Ensure all AST nodes have locations
- **Wrong columns**: Account for CABOL indentation rules
- **CPS transform**: Preserve locations through transformation