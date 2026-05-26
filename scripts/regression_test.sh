#!/bin/bash
# Regression test suite for CABOL compiler
# This script compiles all test contracts and compares their UPLC output
# with golden files to detect regressions

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Directories
CONTRACTS_DIR="test/contracts"
GOLDEN_DIR="test/golden"
TEMP_DIR="test/temp_regression"

# Ensure directories exist
mkdir -p "$GOLDEN_DIR"
mkdir -p "$TEMP_DIR"

# Build the compiler
echo "Building CABOL compiler..."
dune build src/cabol.exe
CABOL_BIN="_build/default/src/cabol.exe"

# Counters
TOTAL=0
PASSED=0
FAILED=0
SKIPPED=0

echo
echo "Running CABOL Regression Tests"
echo "=============================="
echo

# Function to compare UPLC output
compare_uplc() {
    local contract_name=$1
    local new_file=$2
    local golden_file="$GOLDEN_DIR/${contract_name}.uplc"
    
    if [ ! -f "$golden_file" ]; then
        echo -e "${YELLOW}SKIP${NC} $contract_name - No golden file"
        SKIPPED=$((SKIPPED + 1))
        return 1
    fi

    if diff -q "$new_file" "$golden_file" > /dev/null; then
        echo -e "${GREEN}PASS${NC} $contract_name"
        PASSED=$((PASSED + 1))
        return 0
    else
        echo -e "${RED}FAIL${NC} $contract_name - Output differs"
        echo "  Diff:"
        diff -u "$golden_file" "$new_file" | head -20
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# Process each CABOL contract
for cabol_file in "$CONTRACTS_DIR"/*.cabol; do
    if [ -f "$cabol_file" ]; then
        TOTAL=$((TOTAL + 1))
        base_name=$(basename "$cabol_file" .cabol)
        temp_uplc="$TEMP_DIR/${base_name}.uplc"

        # Try to compile
        if $CABOL_BIN compile -o "$temp_uplc" "$cabol_file" 2>/dev/null; then
            compare_uplc "$base_name" "$temp_uplc" || true
        else
            # Check if there's a golden file for this contract
            if [ -f "$GOLDEN_DIR/${base_name}.uplc" ]; then
                echo -e "${RED}FAIL${NC} $base_name - Compilation failed (but golden file exists)"
                FAILED=$((FAILED + 1))
            else
                echo -e "${YELLOW}SKIP${NC} $base_name - Compilation failed (expected)"
                SKIPPED=$((SKIPPED + 1))
            fi
        fi
    fi
done

# Summary
echo
echo "=============================="
echo "Regression Test Summary:"
echo "  Total:   $TOTAL"
echo -e "  Passed:  ${GREEN}$PASSED${NC}"
echo -e "  Failed:  ${RED}$FAILED${NC}"
echo -e "  Skipped: ${YELLOW}$SKIPPED${NC}"
echo

# Clean up temp directory
rm -rf "$TEMP_DIR"

# Exit with error if any tests failed
if [ $FAILED -gt 0 ]; then
    exit 1
fi