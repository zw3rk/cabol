#!/bin/bash
# Script to fix VALIDATE paragraph names in CABOL contracts

set -e

echo "Fixing VALIDATE paragraph names in contracts..."
echo "============================================="

# Counter
FIXED_COUNT=0

# Process each CABOL file
for cabol_file in test/contracts/*.cabol; do
    if [ -f "$cabol_file" ]; then
        base_name=$(basename "$cabol_file")
        
        # Check if file contains VALIDATE. paragraph
        if grep -q "^VALIDATE\.$" "$cabol_file"; then
            echo "Fixing $base_name..."
            
            # Create backup
            cp "$cabol_file" "${cabol_file}.backup"
            
            # Replace VALIDATE. with MAIN-LOGIC.
            sed -i.bak 's/^VALIDATE\.$/MAIN-LOGIC./' "$cabol_file"
            rm -f "${cabol_file}.bak"
            
            ((FIXED_COUNT++))
        fi
    fi
done

echo "============================================="
echo "Fixed $FIXED_COUNT contracts"