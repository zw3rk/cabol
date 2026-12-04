#!/bin/bash
# CABOL Integration Test Suite
# Tests compilation, UPLC generation, and source map creation

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Test result arrays
declare -a FAILED_TESTS_LIST
declare -a PASSED_TESTS_LIST

# Create temp directory for test outputs
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

echo -e "${BLUE}CABOL Integration Test Suite${NC}"
echo "============================"
echo ""

# Function to run a single test
run_test() {
    local test_name="$1"
    local cabol_file="$2"
    local expected_behavior="$3"  # "accept", "reject", or "compile-only"
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    echo -n "Testing $test_name ... "
    
    local output_file="$TEST_DIR/$(basename $cabol_file .cabol).uplc"
    local map_file="$TEST_DIR/$(basename $cabol_file .cabol).uplc.map"
    
    # Try to compile
    if ../../cabol compile --source-map -o "$output_file" "$cabol_file" 2>"$TEST_DIR/error.log"; then
        # Compilation succeeded
        
        # Check if output files exist
        if [[ ! -f "$output_file" ]]; then
            echo -e "${RED}FAILED${NC} - No UPLC output generated"
            FAILED_TESTS=$((FAILED_TESTS + 1))
            FAILED_TESTS_LIST+=("$test_name: No UPLC output")
            return
        fi
        
        if [[ ! -f "$map_file" ]]; then
            echo -e "${RED}FAILED${NC} - No source map generated"
            FAILED_TESTS=$((FAILED_TESTS + 1))
            FAILED_TESTS_LIST+=("$test_name: No source map")
            return
        fi
        
        # Verify UPLC structure
        if ! grep -q "^(program" "$output_file"; then
            echo -e "${RED}FAILED${NC} - Invalid UPLC format"
            FAILED_TESTS=$((FAILED_TESTS + 1))
            FAILED_TESTS_LIST+=("$test_name: Invalid UPLC format")
            return
        fi
        
        # Check expected behavior in UPLC
        case "$expected_behavior" in
            "accept")
                if grep -q "(con ? )" "$output_file"; then
                    echo -e "${GREEN}PASSED${NC}"
                    PASSED_TESTS=$((PASSED_TESTS + 1))
                    PASSED_TESTS_LIST+=("$test_name")
                else
                    echo -e "${RED}FAILED${NC} - Expected accept behavior not found"
                    FAILED_TESTS=$((FAILED_TESTS + 1))
                    FAILED_TESTS_LIST+=("$test_name: Wrong behavior")
                fi
                ;;
            "reject")
                if grep -q "(error)" "$output_file"; then
                    echo -e "${GREEN}PASSED${NC}"
                    PASSED_TESTS=$((PASSED_TESTS + 1))
                    PASSED_TESTS_LIST+=("$test_name")
                else
                    echo -e "${RED}FAILED${NC} - Expected reject behavior not found"
                    FAILED_TESTS=$((FAILED_TESTS + 1))
                    FAILED_TESTS_LIST+=("$test_name: Wrong behavior")
                fi
                ;;
            "compile-only")
                echo -e "${GREEN}PASSED${NC}"
                PASSED_TESTS=$((PASSED_TESTS + 1))
                PASSED_TESTS_LIST+=("$test_name")
                ;;
        esac
        
    else
        # Compilation failed
        echo -e "${RED}FAILED${NC} - Compilation error"
        echo "  Error: $(head -n 1 $TEST_DIR/error.log)"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        FAILED_TESTS_LIST+=("$test_name: $(head -n 1 $TEST_DIR/error.log)")
    fi
}

# Test basic contracts
echo -e "${YELLOW}Basic Contract Tests${NC}"
echo "-------------------"
run_test "Always Accept" "../contracts/always_accept.cabol" "accept"
run_test "Minimal Reject" "../contracts/minimal.cabol" "reject"
run_test "Simple Accept" "../contracts/test_simple_accept.cabol" "accept"
echo ""

# Test arithmetic contracts
echo -e "${YELLOW}Arithmetic Tests${NC}"
echo "---------------"
run_test "Arithmetic Check" "../contracts/arithmetic_check.cabol" "compile-only"
run_test "Arithmetic Proper" "../contracts/arithmetic_proper.cabol" "compile-only"
echo ""

# Test loop contracts
echo -e "${YELLOW}Loop Tests${NC}"
echo "---------"
run_test "Simple Loop" "../contracts/simple_loop.cabol" "compile-only"
run_test "Loop Test" "../contracts/loop_test.cabol" "compile-only"
echo ""

# Test array contracts
echo -e "${YELLOW}Array Tests${NC}"
echo "----------"
run_test "Simple Array" "../contracts/simple_array.cabol" "compile-only"
run_test "Array Test" "../contracts/array_test.cabol" "compile-only"
echo ""

# Test blockchain-specific contracts
echo -e "${YELLOW}Blockchain Tests${NC}"
echo "---------------"
run_test "Fortuna" "../../examples/aiken/fortuna.cabol" "compile-only"
run_test "Time Validation" "../contracts/time_validation_test.cabol" "compile-only"
echo ""

# Summary
echo -e "${BLUE}Test Summary${NC}"
echo "============"
echo -e "Total tests:  $TOTAL_TESTS"
echo -e "Passed:       ${GREEN}$PASSED_TESTS${NC}"
echo -e "Failed:       ${RED}$FAILED_TESTS${NC}"
echo ""

# List failures if any
if [[ $FAILED_TESTS -gt 0 ]]; then
    echo -e "${RED}Failed Tests:${NC}"
    for failure in "${FAILED_TESTS_LIST[@]}"; do
        echo "  - $failure"
    done
    exit 1
else
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
fi