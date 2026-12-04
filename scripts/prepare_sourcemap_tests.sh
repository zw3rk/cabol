#!/bin/bash
# Script to prepare sourcemap test files for manual adjustment

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Create directory for sourcemap golden tests
GOLDEN_DIR="test/golden/sourcemaps"
mkdir -p "$GOLDEN_DIR"

echo -e "${BLUE}Preparing sourcemap test files for golden test creation...${NC}"

# Function to copy a test set
copy_test_set() {
    local base_path="$1"
    local test_name=$(basename "$base_path")
    
    if [[ -f "${base_path}.cabol" && -f "${base_path}.uplc" && -f "${base_path}.uplc.map" ]]; then
        mkdir -p "$GOLDEN_DIR/$test_name"
        cp "${base_path}.cabol" "$GOLDEN_DIR/$test_name/"
        cp "${base_path}.uplc" "$GOLDEN_DIR/$test_name/"
        cp "${base_path}.uplc.map" "$GOLDEN_DIR/$test_name/"
        echo -e "${GREEN}✓${NC} Copied $test_name"
        return 0
    else
        echo -e "${YELLOW}⚠${NC} Skipping $test_name (missing files)"
        return 1
    fi
}

# Priority test cases for golden tests
PRIORITY_TESTS=(
    "test/contracts/tiny"
    "test/contracts/always_accept"
    "test/contracts/simple"
    "test/contracts/arithmetic_check"
    "test/contracts/array_test"
    "test/contracts/loop_test"
    "test/contracts/multisig_simple"
    "test/minimal_test"
    "test/set_test"
    "test/contracts/test_copy_suppressing"
)

echo -e "\n${BLUE}Copying priority test cases:${NC}"
for test in "${PRIORITY_TESTS[@]}"; do
    copy_test_set "$test"
done

# Create README for the golden test directory
cat > "$GOLDEN_DIR/README.md" << 'EOF'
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
EOF

echo -e "\n${BLUE}Summary:${NC}"
echo "Golden test directory created at: $GOLDEN_DIR"
echo "Priority test cases copied for manual adjustment"
echo "README created with instructions"

echo -e "\n${BLUE}Next steps:${NC}"
echo "1. cd $GOLDEN_DIR"
echo "2. Choose a test case (e.g., tiny/)"
echo "3. Manually adjust the .uplc.map file"
echo "4. Save as .uplc.map.golden"