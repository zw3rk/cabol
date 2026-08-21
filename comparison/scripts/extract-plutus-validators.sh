#!/usr/bin/env bash
#
# Extract real validator examples from Plutus benchmark data
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutustx"

echo "=== Extracting Plutus Validator Examples ==="

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

# Remove text format files
rm -f "$OUTPUT_DIR"/*.uplc

# Copy and convert flat files to hex
echo "Converting Plutus validators to hex format..."

convert_flat_to_hex() {
    local flat_file="$1"
    local output_name="$2"
    local hex_file="$OUTPUT_DIR/${output_name}.uplc"
    
    if [ -f "$flat_file" ]; then
        # Convert binary flat file to hex
        xxd -p -c 1000000 "$flat_file" | tr -d '\n' > "$hex_file"
        local size=$(wc -c < "$hex_file")
        echo "✓ Generated ${output_name}.uplc (${size} bytes)"
    else
        echo "✗ Source file not found: $flat_file"
    fi
}

# Convert various validators
convert_flat_to_hex "$PLUTUS_DIR/plutus-benchmark/validation/data/auction_1-2.flat" "auction"
convert_flat_to_hex "$PLUTUS_DIR/plutus-benchmark/validation/data/escrow-redeem_1-2.flat" "escrow"
convert_flat_to_hex "$PLUTUS_DIR/plutus-benchmark/validation/data/game-sm-success_1-1.flat" "game"
convert_flat_to_hex "$PLUTUS_DIR/plutus-benchmark/validation/data/multisig-sm-5.flat" "multisig"
convert_flat_to_hex "$PLUTUS_DIR/plutus-benchmark/validation/data/stablecoin_1-5.flat" "stablecoin"

echo
echo "Generated UPLC files:"
ls -la "$OUTPUT_DIR"/*.uplc 2>/dev/null || echo "No UPLC files found"

echo
echo "✓ Successfully extracted PlutusTx validators from benchmark data!"
echo "Note: These are pre-compiled validators from the Plutus test suite."