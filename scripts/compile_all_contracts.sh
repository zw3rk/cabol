#!/bin/bash
# Script to compile all CABOL contracts and generate UPLC output

set -e

# Build the compiler first
echo "Building CABOL compiler..."
dune build src/cabol.exe

# Get the compiler path
CABOL_BIN="_build/default/src/cabol.exe"

# Output directory for UPLC files
UPLC_DIR="test/contracts"

# Counter for successful compilations
SUCCESS_COUNT=0
FAIL_COUNT=0

echo "Compiling CABOL contracts..."
echo "=========================="

# Process each CABOL file
for cabol_file in test/contracts/*.cabol; do
    if [ -f "$cabol_file" ]; then
        base_name=$(basename "$cabol_file" .cabol)
        uplc_file="$UPLC_DIR/${base_name}.uplc"
        
        echo -n "Compiling $base_name... "
        
        # Try to compile the contract
        if $CABOL_BIN compile -o "$uplc_file.tmp" "$cabol_file" 2> "$uplc_file.err"; then
            # Success - move the output
            mv "$uplc_file.tmp" "$uplc_file"
            rm -f "$uplc_file.err"
            echo "✓"
            # DEF-G-05: ((COUNT++)) post-increments from 0 → exit status 1,
            # which set -e turns into a silent abort after the first file.
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
        else
            # Failure - save the error
            echo "✗"
            echo "  Error: $(head -n 1 "$uplc_file.err")"
            rm -f "$uplc_file.tmp"
            rm -f "$uplc_file.err"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        fi
    fi
done

echo "=========================="
echo "Compilation complete!"
echo "Successful: $SUCCESS_COUNT"
echo "Failed: $FAIL_COUNT"
echo ""

# List contracts without UPLC output
echo "Contracts missing UPLC output:"
for cabol_file in test/contracts/*.cabol; do
    if [ -f "$cabol_file" ]; then
        base_name=$(basename "$cabol_file" .cabol)
        uplc_file="$UPLC_DIR/${base_name}.uplc"
        if [ ! -f "$uplc_file" ]; then
            echo "  - $base_name"
        fi
    fi
done