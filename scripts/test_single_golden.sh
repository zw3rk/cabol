#!/bin/bash
# Test a single golden sourcemap

set -e

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <test-directory>"
    echo "Example: $0 test/golden/sourcemaps/tiny"
    exit 1
fi

TEST_DIR="$1"
TEST_NAME=$(basename "$TEST_DIR")

if [[ ! -d "$TEST_DIR" ]]; then
    echo -e "${RED}Error: Directory not found: $TEST_DIR${NC}"
    exit 1
fi

echo -e "${BLUE}Testing sourcemap for: $TEST_NAME${NC}"
echo "=============================="

# Files
CABOL_FILE="$TEST_DIR/${TEST_NAME}.cabol"
GOLDEN_FILE="$TEST_DIR/${TEST_NAME}.uplc.map.golden"

# Check files exist
if [[ ! -f "$CABOL_FILE" ]]; then
    echo -e "${RED}Missing source file: $CABOL_FILE${NC}"
    exit 1
fi

# Build compiler
echo -e "${BLUE}Building compiler...${NC}"
make build > /dev/null 2>&1 || {
    echo -e "${RED}Failed to build compiler${NC}"
    exit 1
}

# Compile with sourcemap — DEF-G-11: emit into a scratch directory so the
# run never overwrites the fixture's checked-in .uplc/.map files.
TMP_OUT=$(mktemp -d "${TMPDIR:-/tmp}/test-single-golden.XXXXXX")
trap 'rm -rf "$TMP_OUT"' EXIT

echo -e "${BLUE}Compiling $TEST_NAME...${NC}"
if _build/default/src/cabol.exe compile "$CABOL_FILE" -o "$TMP_OUT/${TEST_NAME}.uplc" --source-map; then
    echo -e "${GREEN}✓ Compilation successful${NC}"
else
    echo -e "${RED}✗ Compilation failed${NC}"
    exit 1
fi

# Check if sourcemap was generated
MAP_FILE="$TMP_OUT/${TEST_NAME}.uplc.map"
if [[ ! -f "$MAP_FILE" ]]; then
    echo -e "${RED}✗ No sourcemap generated${NC}"
    exit 1
fi

echo -e "\n${BLUE}Generated sourcemap:${NC}"
cat "$MAP_FILE" | jq . || cat "$MAP_FILE"

# Visualize the sourcemap
if [[ -f "scripts/visualize_sourcemap.py" ]]; then
    echo -e "\n${BLUE}Sourcemap visualization:${NC}"
    nix run nixpkgs#python3 -- scripts/visualize_sourcemap.py "$MAP_FILE" 2>/dev/null || true
fi

# Compare with golden if it exists
if [[ -f "$GOLDEN_FILE" ]]; then
    echo -e "\n${BLUE}Comparing with golden file...${NC}"
    
    if diff -q "$MAP_FILE" "$GOLDEN_FILE" > /dev/null; then
        echo -e "${GREEN}✓ Matches golden file${NC}"
    else
        echo -e "${RED}✗ Differs from golden file${NC}"
        echo -e "\n${BLUE}Differences:${NC}"
        diff -u "$GOLDEN_FILE" "$MAP_FILE" || true

        echo -e "\n${BLUE}Golden sourcemap:${NC}"
        cat "$GOLDEN_FILE" | jq . || cat "$GOLDEN_FILE"

        if [[ -f "scripts/visualize_sourcemap.py" ]]; then
            echo -e "\n${BLUE}Golden visualization:${NC}"
            nix run nixpkgs#python3 -- scripts/visualize_sourcemap.py "$GOLDEN_FILE" 2>/dev/null || true
        fi
        # DEF-G-11: a golden mismatch is a failure, not an observation.
        exit 1
    fi
else
    echo -e "\n${YELLOW}No golden file found at: $GOLDEN_FILE${NC}"
    echo "To create a golden file, manually adjust the sourcemap and save as:"
    echo "  $GOLDEN_FILE"
fi