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
RUN_DIR=$(mktemp -d "${TMPDIR:-/tmp}/cabol-sourcemap-golden.XXXXXX")
# UPDATE=1 re-pins the *.golden files from a fresh compile instead of
# comparing. Never run silently: every re-pin must land as a commit with a
# recorded rationale (campaign law — never silently regenerate).
UPDATE=${UPDATE:-0}
UPDATED_TESTS=0
trap 'rm -rf "$RUN_DIR"' EXIT
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
NO_GOLDEN=0

echo -e "${BLUE}Running Sourcemap Golden Tests${NC}"
echo "=================================="

# Compare one variant of UPLC + sourcemap against its goldens.
# Args: test_name variant_label cli_flags suffix
#   suffix is "" for the legacy single-line variant, ".pretty" for
#   the pretty-printed variant.
compare_variant() {
    local test_name="$1"
    local label="$2"
    local cli_flag="$3"   # extra flag passed to cabol compile
    local suffix="$4"     # e.g. "" or ".pretty"
    local test_dir="$GOLDEN_DIR/$test_name"
    local cabol_file="$test_dir/${test_name}.cabol"
    # A verification target must not overwrite the checked-in candidate files.
    # Compile into an isolated run directory and compare those fresh artifacts
    # with the immutable *.golden files beside the source fixture.
    local uplc_file="$RUN_DIR/${test_name}${suffix}.uplc"
    local map_file="${uplc_file}.map"
    local golden_uplc="$test_dir/${test_name}${suffix}.uplc.golden"
    local golden_map="$test_dir/${test_name}${suffix}.uplc.map.golden"
    local tag="$test_name [$label]"

    # The v3 [file] member names the generated UPLC artifact. Candidates live
    # in RUN_DIR so the gate cannot dirty tracked files; compare the semantic
    # map after replacing only that expected path-dependent member.
    normalized_map() {
        sed -E 's/^  "file": ".*",$/  "file": "<generated-output>",/' "$1"
    }

    TOTAL_TESTS=$((TOTAL_TESTS + 1))

    if [[ ! -f "$cabol_file" ]]; then
        echo -e "${RED}✗ $tag:${NC} Missing source file"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return
    fi
    if [[ ! -f "$golden_map" || ! -f "$golden_uplc" ]]; then
        echo -e "${YELLOW}⚠ $tag:${NC} No golden file"
        NO_GOLDEN=$((NO_GOLDEN + 1))
        return
    fi

    # shellcheck disable=SC2086
    # C1 made COPY resolution fail closed, so fixtures exercising COPY
    # need the copybook directory passed explicitly.
    if ! "$CABOL_BIN" compile "$cabol_file" \
        -I copybooks -o "$uplc_file" --source-map $cli_flag 2>/dev/null; then
        echo -e "${RED}✗ $tag:${NC} Compilation failed"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return
    fi

    local fail=0
    if ! diff -q "$uplc_file" "$golden_uplc" >/dev/null; then
        fail=1
        echo -e "${RED}✗ $tag:${NC} UPLC differs from golden"
        if [[ "$SHOW_DIFF" == "1" ]]; then
            diff -u "$golden_uplc" "$uplc_file" | head -20
        fi
    fi
    if ! diff -q <(normalized_map "$map_file") <(normalized_map "$golden_map") >/dev/null; then
        fail=1
        echo -e "${RED}✗ $tag:${NC} Sourcemap differs from golden"
        if [[ "$SHOW_DIFF" == "1" ]]; then
            diff -u <(normalized_map "$golden_map") <(normalized_map "$map_file") | head -20
        fi
    fi
    if [[ "$UPDATE" == "1" ]]; then
        cp "$uplc_file" "$golden_uplc"
        # The v3 file member identifies the adjacent checked-in executable.
        # Avoid embedding a temporary build path in either tracked copy.
        sed -E "s|^  \"file\": \".*\",$|  \"file\": \"${test_name}${suffix}.uplc\",|" \
            "$map_file" > "$golden_map"
        # The range producer test pins its adjacent compact pair at O1.
        # Preserve the separate O3 comparison in *.golden for both forms.
        if [[ "$test_name" == evaluate_range_test && -z "$suffix" ]]; then
            if ! "$CABOL_BIN" compile "$cabol_file" -O1 -I copybooks \
                    -o "$uplc_file" --source-map 2>/dev/null; then
                echo "Failed to generate O1 range fixture" >&2
                FAILED_TESTS=$((FAILED_TESTS + 1))
                return
            fi
            cp "$uplc_file" "${golden_uplc%.golden}"
            sed -E "s|^  \"file\": \".*\",$|  \"file\": \"${test_name}.uplc\",|" \
                "$map_file" > "${golden_map%.golden}"
        else
            cp "$golden_uplc" "${golden_uplc%.golden}"
            cp "$golden_map" "${golden_map%.golden}"
        fi
        echo -e "${YELLOW}↻ $tag${NC} re-pinned"
        UPDATED_TESTS=$((UPDATED_TESTS + 1))
        return
    fi
    if [[ $fail -eq 0 ]]; then
        echo -e "${GREEN}✓ $tag${NC}"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
}

# Run both variants for a contract.
compare_sourcemaps() {
    local test_name="$1"
    compare_variant "$test_name" "single-line" ""        ""
    compare_variant "$test_name" "pretty"      "--pretty" ".pretty"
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

# A caller comparing a specific build can pin the executable.
if [[ -z "${CABOL_BIN:-}" ]]; then
    timeout 900 dune build -j 1 src/cabol.exe
    CABOL_BIN=_build/default/src/cabol.exe
fi
if [[ ! -x "$CABOL_BIN" ]]; then
    echo "Missing CABOL compiler $CABOL_BIN" >&2
    exit 1
fi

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
