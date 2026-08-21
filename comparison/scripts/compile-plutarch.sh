#!/usr/bin/env bash
#
# Compile Plutarch (.hs) files to UPLC
# 
# This script compiles Plutarch Haskell files to UPLC format.
# Plutarch requires a wrapper program to compile contracts.
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/plutarch"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutarch"
COMPILER_DIR="${PROJECT_ROOT}/comparison/compilers/plutarch"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Function to compile a single Plutarch file
compile_plutarch_file() {
    local input_file="$1"
    local filename=$(basename "$input_file" .hs)
    local output_file="$OUTPUT_DIR/${filename}.uplc"
    
    echo "Compiling: $input_file"
    
    # Create a temporary Haskell file that imports and compiles the Plutarch contract
    cat > "$OUTPUT_DIR/_compile_${filename}.hs" << EOF
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TemplateHaskell #-}

module Main where

import qualified Plutarch
import qualified Plutarch.Prelude as P
import Plutus.V2.Ledger.Api
import qualified Data.ByteString.Short as SBS
import qualified Data.Text as T
import System.Environment (getArgs)

-- Import the contract module
import $(echo "$filename" | sed 's/\b\(.\)/\U\1/g')

main :: IO ()
main = do
    args <- getArgs
    case args of
        [outputPath] -> do
            -- Compile the validator to UPLC
            let compiled = Plutarch.compile def validator
            case compiled of
                Left err -> error $ "Compilation failed: " ++ T.unpack err
                Right script -> do
                    -- Extract UPLC from the script
                    let uplc = unScript script
                    writeFile outputPath (show uplc)
        _ -> putStrLn "Usage: compile-plutarch <output-file>"
EOF

    # Try to compile and run the wrapper
    cd "$COMPILER_DIR/plutarch-plutus"
    
    if cabal run "$OUTPUT_DIR/_compile_${filename}.hs" -- "$output_file" 2>/dev/null; then
        echo "  ✓ Generated: $output_file"
        rm -f "$OUTPUT_DIR/_compile_${filename}.hs"
        return 0
    else
        echo "  ✗ Failed to compile $filename"
        rm -f "$OUTPUT_DIR/_compile_${filename}.hs"
        return 1
    fi
}

# Main compilation loop
echo "=== Plutarch Compilation ==="
echo "Input directory: $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo

if [ ! -d "$INPUT_DIR" ]; then
    echo "No Plutarch examples found at $INPUT_DIR"
    exit 0
fi

# Check if Plutarch is built
if [ ! -d "$COMPILER_DIR/plutarch-plutus/dist-newstyle" ]; then
    echo "Plutarch not built. Please build it first in: $COMPILER_DIR"
    exit 1
fi

# Find all Plutarch files
files=$(find "$INPUT_DIR" -name "*.hs" -type f 2>/dev/null | sort)

if [ -z "$files" ]; then
    echo "No Plutarch (.hs) files found"
    exit 0
fi

success=0
failed=0

for file in $files; do
    if compile_plutarch_file "$file"; then
        ((success++))
    else
        ((failed++))
    fi
    echo
done

echo "=== Compilation Summary ==="
echo "Successful: $success"
echo "Failed: $failed"
echo "Total: $((success + failed))"