# Sourcemap Golden Tests

This directory contains test cases for manually creating golden sourcemap tests.

## Directory Structure

Each subdirectory contains:
- `*.cabol` - Original source file
- `*.uplc` - Compiled UPLC output
- `*.uplc.map` - Current sourcemap (to be manually adjusted)

## Creating Golden Tests

1. Choose a test case directory
2. Open the .cabol and .uplc files side by side
3. Manually adjust the .uplc.map file to have correct mappings
4. Save the adjusted sourcemap as `*.uplc.map.golden`

## Sourcemap Format

The sourcemap uses standard v3 format with Base64 VLQ encoding for the mappings.

### Mappings Format

Each group in the mappings string represents:
1. Column in generated file (relative to previous)
2. Source file index
3. Line in source file (relative to previous)
4. Column in source file (relative to previous)
5. (Optional) Name index

### Example Adjustment

Original mapping: `AAAAA,e,O`
- First segment: Column 0, source 0, line 0, column 0, name 0
- Second segment: Advances generated column
- Third segment: Marks end

Adjust based on actual source positions in the CABOL file.
