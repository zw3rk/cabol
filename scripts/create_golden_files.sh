#!/bin/bash
# Create golden files from existing UPLC outputs

set -e

CONTRACTS_DIR="test/contracts"
GOLDEN_DIR="test/golden"

echo "Creating golden files from existing UPLC outputs..."

# Create golden directory
mkdir -p "$GOLDEN_DIR"

# Copy existing UPLC files as golden files
COUNT=0
for uplc_file in "$CONTRACTS_DIR"/*.uplc; do
    if [ -f "$uplc_file" ]; then
        base_name=$(basename "$uplc_file")
        cp "$uplc_file" "$GOLDEN_DIR/$base_name"
        ((COUNT++))
    fi
done

echo "Created $COUNT golden files in $GOLDEN_DIR"