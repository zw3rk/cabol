#!/usr/bin/env bash
#
# Compile PlutusTx (.hs) files to UPLC
# 
# This script compiles PlutusTx Haskell files to UPLC format.
# PlutusTx uses Template Haskell and the plutus-tx-plugin.
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/plutustx"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutustx"
COMPILER_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Function to compile a single PlutusTx file
compile_plutustx_file() {
    local input_file="$1"
    local filename=$(basename "$input_file" .hs)
    local output_file="$OUTPUT_DIR/${filename}.uplc"
    
    echo "Compiling: $input_file"
    
    # Create a temporary Haskell file that compiles the PlutusTx contract
    cat > "$OUTPUT_DIR/_compile_${filename}.hs" << EOF
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TemplateHaskell #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}
{-# OPTIONS_GHC -fplugin-opt PlutusTx.Plugin:target-version=1.1.0 #-}

module Main where

import PlutusTx.Prelude
import qualified PlutusTx
import qualified PlutusCore.Pretty as PLC
import qualified PlutusCore.Default as PLC
import qualified UntypedPlutusCore as UPLC
import System.Environment (getArgs)
import qualified Data.Text.IO as T

-- Import the contract module
import $(echo "$filename" | sed 's/\b\(.\)/\U\1/g')

main :: IO ()
main = do
    args <- getArgs
    case args of
        [outputPath] -> do
            -- Compile the validator to UPLC
            let compiledCode = \$\$(PlutusTx.compile [|| validator ||])
                script = PlutusTx.getPlcNoAnn compiledCode
                uplc = UPLC._progTerm $ UPLC.deBruijnProgram script
                prettyUplc = PLC.prettyPlcReadableDebug uplc
            T.writeFile outputPath (PLC.render prettyUplc)
        _ -> putStrLn "Usage: compile-plutustx <output-file>"
EOF

    # Try to compile and run the wrapper
    cd "$COMPILER_DIR"
    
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
echo "=== PlutusTx Compilation ==="
echo "Input directory: $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo

if [ ! -d "$INPUT_DIR" ]; then
    echo "No PlutusTx examples found at $INPUT_DIR"
    exit 0
fi

# Check if PlutusTx is built
if [ ! -d "$COMPILER_DIR/dist-newstyle" ]; then
    echo "PlutusTx not built. Please build it first in: $COMPILER_DIR"
    exit 1
fi

# Find all PlutusTx files
files=$(find "$INPUT_DIR" -name "*.hs" -type f 2>/dev/null | sort)

if [ -z "$files" ]; then
    echo "No PlutusTx (.hs) files found"
    exit 0
fi

success=0
failed=0

for file in $files; do
    if compile_plutustx_file "$file"; then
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