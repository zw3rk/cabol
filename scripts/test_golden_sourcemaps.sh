#!/bin/bash
# Test sourcemap generation against golden files

set -e

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Directories
GOLDEN_DIR="test/golden/sourcemaps"
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
NO_GOLDEN=0

echo -e "${BLUE}Running Sourcemap Golden Tests${NC}"
echo "=================================="

# Function to compare sourcemaps
compare_sourcemaps() {
    local test_name="$1"
    local test_dir="$GOLDEN_DIR/$test_name"
    local actual_map="$test_dir/${test_name}.uplc.map"
    local golden_map="$test_dir/${test_name}.uplc.map.golden"
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    if [[ ! -f "$golden_map" ]]; then
        echo -e "${YELLOW}⚠ $test_name:${NC} No golden file (${golden_map})"
        NO_GOLDEN=$((NO_GOLDEN + 1))
        return
    fi
    
    if [[ ! -f "$actual_map" ]]; then
        echo -e "${RED}✗ $test_name:${NC} No generated sourcemap"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return
    fi
    
    # First regenerate the sourcemap to ensure it's current
    local cabol_file="$test_dir/${test_name}.cabol"
    local uplc_file="$test_dir/${test_name}.uplc"
    
    if [[ -f "$cabol_file" ]]; then
        # Compile with sourcemap generation
        if _build/default/src/cabol.exe compile "$cabol_file" -o "$uplc_file" --source-map 2>/dev/null; then
            # Compare the files
            if diff -q "$actual_map" "$golden_map" > /dev/null; then
                echo -e "${GREEN}✓ $test_name${NC}"
                PASSED_TESTS=$((PASSED_TESTS + 1))
            else
                echo -e "${RED}✗ $test_name:${NC} Sourcemap differs from golden"
                FAILED_TESTS=$((FAILED_TESTS + 1))
                
                # Show diff if requested
                if [[ "$SHOW_DIFF" == "1" ]]; then
                    echo "  Differences:"
                    diff -u "$golden_map" "$actual_map" | head -20
                fi
            fi
        else
            echo -e "${RED}✗ $test_name:${NC} Compilation failed"
            FAILED_TESTS=$((FAILED_TESTS + 1))
        fi
    else
        echo -e "${RED}✗ $test_name:${NC} Missing source file"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
}

# Function to check which golden files are new/modified
check_golden_status() {
    echo -e "\n${BLUE}Golden File Status:${NC}"
    echo "-------------------"
    
    local modified_count=0
    local new_count=0
    
    for golden in $(find "$GOLDEN_DIR" -name "*.uplc.map.golden" -type f | sort); do
        local status=$(git status --porcelain "$golden" 2>/dev/null | cut -c1-2)
        local basename=$(basename "$golden")
        local dirname=$(basename $(dirname "$golden"))
        
        case "$status" in
            "??")
                echo -e "${GREEN}+ $dirname/$basename${NC} (new)"
                new_count=$((new_count + 1))
                ;;
            " M"|"M ")
                echo -e "${YELLOW}~ $dirname/$basename${NC} (modified)"
                modified_count=$((modified_count + 1))
                ;;
        esac
    done
    
    if [[ $new_count -eq 0 && $modified_count -eq 0 ]]; then
        echo "  No golden files have been added or modified"
    else
        echo -e "\nSummary: ${GREEN}$new_count new${NC}, ${YELLOW}$modified_count modified${NC}"
    fi
}

# Build the compiler first
echo -e "${BLUE}Building compiler...${NC}"
make build > /dev/null 2>&1 || {
    echo -e "${RED}Failed to build compiler${NC}"
    exit 1
}

# Run tests for each directory in golden/sourcemaps
for test_dir in "$GOLDEN_DIR"/*; do
    if [[ -d "$test_dir" ]]; then
        test_name=$(basename "$test_dir")
        compare_sourcemaps "$test_name"
    fi
done

# Show summary
echo -e "\n${BLUE}Summary:${NC}"
echo "--------"
echo -e "Total tests: $TOTAL_TESTS"
echo -e "Passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "Failed: ${RED}$FAILED_TESTS${NC}"
echo -e "No golden: ${YELLOW}$NO_GOLDEN${NC}"

# Check golden file status
check_golden_status

# Exit with appropriate code
if [[ $FAILED_TESTS -gt 0 ]]; then
    echo -e "\n${RED}Some tests failed!${NC}"
    echo "To see differences, run: SHOW_DIFF=1 make test-golden-sourcemaps"
    exit 1
else
    echo -e "\n${GREEN}All tests with golden files passed!${NC}"
    exit 0
fi