#!/bin/bash
# Test script to compile all .cabol files and verify outputs

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Counters
TOTAL=0
SUCCESS=0
FAILED=0
SKIPPED=0

# Arrays to track results
declare -a FAILED_FILES
declare -a SUCCESS_FILES

# Function to compile a single .cabol file
compile_cabol() {
    local cabol_file="$1"
    local base_name="${cabol_file%.cabol}"
    local uplc_file="${base_name}.uplc"
    local map_file="${base_name}.uplc.map"
    
    # Skip files in _build directory
    if [[ "$cabol_file" == *"_build"* ]]; then
        return 2  # Skip
    fi
    
    echo -n "Compiling $cabol_file ... "
    
    # Compile with source map generation
    if ./cabol compile --source-map -o "$uplc_file" "$cabol_file" 2>/tmp/cabol_error.log; then
        # Check if both output files exist
        if [[ -f "$uplc_file" && -f "$map_file" ]]; then
            echo -e "${GREEN}SUCCESS${NC}"
            SUCCESS_FILES+=("$cabol_file")
            return 0
        else
            echo -e "${RED}FAILED${NC} (missing output files)"
            echo "  Expected: $uplc_file and $map_file"
            FAILED_FILES+=("$cabol_file: Missing output files")
            return 1
        fi
    else
        echo -e "${RED}FAILED${NC}"
        echo "  Error: $(cat /tmp/cabol_error.log | head -n 1)"
        FAILED_FILES+=("$cabol_file: $(cat /tmp/cabol_error.log | head -n 1)")
        return 1
    fi
}

# Main script
echo "CABOL Compilation Test Suite"
echo "============================"
echo ""

# Find all .cabol files
echo "Finding all .cabol files..."
CABOL_FILES=($(find . -name "*.cabol" -type f | grep -v "_build" | sort))

echo "Found ${#CABOL_FILES[@]} .cabol files"
echo ""

# Compile each file
for cabol_file in "${CABOL_FILES[@]}"; do
    TOTAL=$((TOTAL + 1))
    compile_cabol "$cabol_file"
    case $? in
        0) SUCCESS=$((SUCCESS + 1)) ;;
        1) FAILED=$((FAILED + 1)) ;;
        2) SKIPPED=$((SKIPPED + 1)) ;;
    esac
done

# Summary
echo ""
echo "Summary"
echo "======="
echo -e "Total files:    $TOTAL"
echo -e "Successful:     ${GREEN}$SUCCESS${NC}"
echo -e "Failed:         ${RED}$FAILED${NC}"
echo -e "Skipped:        ${YELLOW}$SKIPPED${NC}"

# List failures if any
if [[ $FAILED -gt 0 ]]; then
    echo ""
    echo "Failed Files:"
    echo "============="
    for failure in "${FAILED_FILES[@]}"; do
        echo "  - $failure"
    done
fi

# Exit with error if any failures
if [[ $FAILED -gt 0 ]]; then
    exit 1
else
    echo ""
    echo -e "${GREEN}All files compiled successfully!${NC}"
    exit 0
fi