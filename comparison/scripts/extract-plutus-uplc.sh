#!/usr/bin/env bash
#
# Extract UPLC examples from Plutus repository
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutustx"

echo "=== Extracting UPLC Examples from Plutus Repository ==="

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

# Copy some representative UPLC examples
echo "Copying UPLC examples..."

# Simple examples
cp "$PLUTUS_DIR/plutus-executables/test/certifier/UPLC/inc.uplc" "$OUTPUT_DIR/increment.uplc" 2>/dev/null && echo "✓ Copied increment.uplc" || echo "✗ Failed to copy increment.uplc"
cp "$PLUTUS_DIR/plutus-executables/test/certifier/UPLC/len.uplc" "$OUTPUT_DIR/length.uplc" 2>/dev/null && echo "✓ Copied length.uplc" || echo "✗ Failed to copy length.uplc"

# More complex examples
cp "$PLUTUS_DIR/plutus-conformance/test-cases/uplc/evaluation/example/factorial/factorial.uplc" "$OUTPUT_DIR/factorial.uplc" 2>/dev/null && echo "✓ Copied factorial.uplc" || echo "✗ Failed to copy factorial.uplc"
cp "$PLUTUS_DIR/plutus-conformance/test-cases/uplc/evaluation/example/evenList/evenList.uplc" "$OUTPUT_DIR/evenList.uplc" 2>/dev/null && echo "✓ Copied evenList.uplc" || echo "✗ Failed to copy evenList.uplc"

# Convert to hex format if they're in text format
echo
echo "Converting to hex format..."

for file in "$OUTPUT_DIR"/*.uplc; do
    if [ -f "$file" ]; then
        # Check if file is already hex or text format
        if head -c 20 "$file" | grep -q "(program"; then
            # It's text format, we need to convert it
            echo "⚠ $file is in text format, would need plutus CLI to convert to hex"
        else
            # Check if it's valid hex
            if head -c 100 "$file" | xxd -r -p >/dev/null 2>&1; then
                echo "✓ $file appears to be in hex format already"
            else
                echo "⚠ $file format unclear"
            fi
        fi
    fi
done

echo
echo "Checking file sizes..."
ls -la "$OUTPUT_DIR"/*.uplc 2>/dev/null || echo "No UPLC files found"

echo
echo "Note: These are example UPLC programs from the Plutus test suite."
echo "For actual PlutusTx validator compilation, GHC 9.6.x is required."