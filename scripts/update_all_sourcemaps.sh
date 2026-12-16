#!/bin/bash
# Update all sourcemaps after fixing the generator

set -e

SCOPE=${1:-all}
if [[ "$SCOPE" != "all" && "$SCOPE" != "--examples-only" \
    && "$SCOPE" != "--goldens-only" ]]; then
    echo "usage: $0 [--examples-only|--goldens-only]" >&2
    exit 2
fi

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Updating All Sourcemaps${NC}"
echo "======================="

# Build the compiler first
echo -e "${BLUE}Building compiler...${NC}"
make build > /dev/null 2>&1 || {
    echo -e "${RED}Failed to build compiler${NC}"
    exit 1
}

# Counter variables
UPDATED=0
FAILED=0
TOTAL=0

# Update the single-line variant only. Used for examples/ and
# test/contracts/ which keep the legacy single-line layout.
update_sourcemap() {
    local cabol_file="$1"
    local base_dir=$(dirname "$cabol_file")
    local base_name=$(basename "$cabol_file" .cabol)
    local uplc_file="$base_dir/${base_name}.uplc"

    TOTAL=$((TOTAL + 1))

    # C1 made COPY resolution fail closed. Match test_golden_sourcemaps.sh.
    if _build/default/src/cabol.exe compile "$cabol_file" \
        -I copybooks -o "$uplc_file" --source-map 2>/dev/null; then
        if [[ -f "${uplc_file}.map" ]]; then
            # test_example_sourcemaps.sh requires the v3 file member to name
            # the tracked artifact, not the PROGRAM-ID the compiler emits.
            local stamped
            stamped=$(mktemp)
            sed -E "s|^  \"file\": \".*\",$|  \"file\": \"${uplc_file}\",|" \
                "${uplc_file}.map" > "$stamped"
            mv "$stamped" "${uplc_file}.map"
            echo -e "${GREEN}✓${NC} Updated: $uplc_file.map"
            UPDATED=$((UPDATED + 1))
        else
            echo -e "${YELLOW}⚠${NC} Map missing for: $cabol_file"
            FAILED=$((FAILED + 1))
        fi
    else
        echo -e "${RED}✗${NC} Failed to compile: $cabol_file"
        FAILED=$((FAILED + 1))
    fi
}

# Golden-suite contracts get BOTH the single-line and the
# pretty-printed variants. The golden test (scripts/test_golden_sourcemaps.sh)
# verifies both, covering CLI-default and LSP-served layouts.
update_sourcemap_both() {
    local cabol_file="$1"
    local base_dir=$(dirname "$cabol_file")
    local base_name=$(basename "$cabol_file" .cabol)
    local single_uplc="$base_dir/${base_name}.uplc"
    local pretty_uplc="$base_dir/${base_name}.pretty.uplc"

    TOTAL=$((TOTAL + 1))

    # C1 made COPY resolution fail closed. Match test_golden_sourcemaps.sh.
    if _build/default/src/cabol.exe compile "$cabol_file" \
        -I copybooks -o "$single_uplc" --source-map 2>/dev/null \
    && _build/default/src/cabol.exe compile "$cabol_file" \
        -I copybooks -o "$pretty_uplc" --source-map --pretty 2>/dev/null; then
        if [[ -f "${single_uplc}.map" && -f "${pretty_uplc}.map" ]]; then
            echo -e "${GREEN}✓${NC} Updated (single+pretty): $base_dir/$base_name"
            UPDATED=$((UPDATED + 1))
        else
            echo -e "${YELLOW}⚠${NC} Map missing for: $cabol_file"
            FAILED=$((FAILED + 1))
        fi
    else
        echo -e "${RED}✗${NC} Failed to compile: $cabol_file"
        FAILED=$((FAILED + 1))
    fi
}

if [[ "$SCOPE" == "all" || "$SCOPE" == "--goldens-only" ]]; then
    # Update sourcemaps in test/golden/sourcemaps — both variants
    echo -e "\n${BLUE}Updating golden test sourcemaps (single + pretty)...${NC}"
    for cabol in test/golden/sourcemaps/*/*.cabol; do
        # evaluate_range_test pins the O1 lowering in its sidecars
        # (ruling 25; the O1 pin is checked byte-for-byte by
        # test_cps_producer_seams). The CLI-default O3 re-pin must
        # not touch this fixture (round-3 review B2).
        if [[ "$cabol" == */evaluate_range_test/* ]]; then
            echo -e "${YELLOW}skip${NC} (O1 pin): $cabol"
            continue
        fi
        if [[ -f "$cabol" ]]; then
            update_sourcemap_both "$cabol"
        fi
    done

fi

if [[ "$SCOPE" == "all" ]]; then
    # Update sourcemaps in test/contracts
    echo -e "\n${BLUE}Updating test contract sourcemaps...${NC}"
    for cabol in test/contracts/*.cabol; do
        if [[ -f "$cabol" ]]; then
            update_sourcemap "$cabol"
        fi
    done
fi

if [[ "$SCOPE" == "all" || "$SCOPE" == "--examples-only" ]]; then
    # Update the complete published example artifact set. Source-only family
    # and Midnight examples are intentionally excluded: publication is
    # defined by a tracked adjacent .uplc artifact, and Midnight emits a
    # multi-file directory.
    echo -e "\n${BLUE}Updating published example sourcemaps...${NC}"
    while IFS= read -r uplc; do
        cabol="${uplc%.uplc}.cabol"
        if [[ ! -f "$cabol" ]]; then
            echo -e "${RED}✗${NC} Missing source for published artifact: $uplc"
            FAILED=$((FAILED + 1))
            TOTAL=$((TOTAL + 1))
        else
            update_sourcemap "$cabol"
        fi
    done < <(git ls-files | sed -n '/^examples\/.*\.uplc$/p' | sort)
fi

if [[ "$SCOPE" == "all" ]]; then
    # Update sourcemaps in test root
    echo -e "\n${BLUE}Updating other test sourcemaps...${NC}"
    for cabol in test/*.cabol; do
        if [[ -f "$cabol" ]]; then
            update_sourcemap "$cabol"
        fi
    done
fi

# Summary
echo -e "\n${BLUE}Summary:${NC}"
echo "--------"
echo -e "Total files: $TOTAL"
echo -e "Updated: ${GREEN}$UPDATED${NC}"
echo -e "Failed: ${RED}$FAILED${NC}"

# Show git status for updated files
echo -e "\n${BLUE}Modified sourcemap files:${NC}"
git status --porcelain | grep '\.uplc\.map$' | wc -l | xargs -I {} echo "{} sourcemap files modified"

if [[ $FAILED -eq 0 ]]; then
    echo -e "\n${GREEN}All sourcemaps updated successfully!${NC}"
    echo "You can now commit the updated sourcemaps."
    exit 0
else
    echo -e "\n${YELLOW}Some sourcemaps failed to update.${NC}"
    exit 1
fi
