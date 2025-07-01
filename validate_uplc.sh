#!/bin/bash
# Simple UPLC validation script
# Checks that generated UPLC files have proper structure

echo "Validating UPLC output files..."
echo "=============================="

# Counter
VALID=0
INVALID=0

# Find all .uplc files
for uplc_file in $(find . -name "*.uplc" -type f | grep -v "_build" | sort); do
    # Check if file starts with "(program"
    if head -1 "$uplc_file" | grep -q "^(program"; then
        # Check for basic structure
        if grep -q "(lam.*CONTRACT_DATUM" "$uplc_file" || grep -q "(lam.*DATUM" "$uplc_file" || grep -q "(lam CONTRACT_DATUM" "$uplc_file"; then
            echo "✓ $uplc_file"
            VALID=$((VALID + 1))
        else
            echo "✗ $uplc_file - Missing expected parameter structure"
            INVALID=$((INVALID + 1))
        fi
    else
        echo "✗ $uplc_file - Invalid UPLC format"
        INVALID=$((INVALID + 1))
    fi
done

echo ""
echo "Summary:"
echo "Valid UPLC files: $VALID"
echo "Invalid UPLC files: $INVALID"