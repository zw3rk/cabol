#!/bin/bash
# Update all sourcemaps after fixing the generator

set -e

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

# Function to update sourcemap for a single file
update_sourcemap() {
    local cabol_file="$1"
    local base_dir=$(dirname "$cabol_file")
    local base_name=$(basename "$cabol_file" .cabol)
    local uplc_file="$base_dir/${base_name}.uplc"
    local map_file="$base_dir/${base_name}.uplc.map"
    
    TOTAL=$((TOTAL + 1))
    
    # Compile with sourcemap generation
    if _build/default/src/cabol.exe compile "$cabol_file" -o "$uplc_file" --source-map 2>/dev/null; then
        if [[ -f "$map_file" ]]; then
            echo -e "${GREEN}✓${NC} Updated: $map_file"
            UPDATED=$((UPDATED + 1))
        else
            echo -e "${YELLOW}⚠${NC} No sourcemap generated for: $cabol_file"
            FAILED=$((FAILED + 1))
        fi
    else
        echo -e "${RED}✗${NC} Failed to compile: $cabol_file"
        FAILED=$((FAILED + 1))
    fi
}

# Update sourcemaps in test/golden/sourcemaps
echo -e "\n${BLUE}Updating golden test sourcemaps...${NC}"
for cabol in test/golden/sourcemaps/*/*.cabol; do
    if [[ -f "$cabol" ]]; then
        update_sourcemap "$cabol"
    fi
done

# Update sourcemaps in test/contracts
echo -e "\n${BLUE}Updating test contract sourcemaps...${NC}"
for cabol in test/contracts/*.cabol; do
    if [[ -f "$cabol" ]]; then
        update_sourcemap "$cabol"
    fi
done

# Update sourcemaps in examples
echo -e "\n${BLUE}Updating example sourcemaps...${NC}"
for cabol in examples/**/*.cabol; do
    if [[ -f "$cabol" ]]; then
        update_sourcemap "$cabol"
    fi
done

# Update sourcemaps in test root
echo -e "\n${BLUE}Updating other test sourcemaps...${NC}"
for cabol in test/*.cabol; do
    if [[ -f "$cabol" ]]; then
        update_sourcemap "$cabol"
    fi
done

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