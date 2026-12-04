#!/usr/bin/env bash
#
# Simplified Plutarch compilation script
# This script generates a small Haskell program for each Plutarch file and compiles it
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/plutarch"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutarch"
COMPILER_DIR="${PROJECT_ROOT}/comparison/compilers/plutarch/plutarch-plutus"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Function to compile a single Plutarch file
compile_plutarch_file() {
    local input_file="$1"
    local module_name=$(basename "$input_file" .hs)
    local output_file="$OUTPUT_DIR/${module_name}.uplc"
    
    echo "Compiling: $module_name"
    
    # Create a temporary directory for this compilation
    local temp_dir="$OUTPUT_DIR/_build_${module_name}"
    mkdir -p "$temp_dir"
    
    # Copy the source file
    cp "$input_file" "$temp_dir/"
    
    # Create a Main.hs that compiles this specific module
    cat > "$temp_dir/Main.hs" << EOF
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE TypeOperators #-}

module Main where

import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import System.Exit (exitFailure)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Script (Script(..))
import PlutusLedgerApi.V2 (serialiseUPLC)
import UntypedPlutusCore (Program(..))

-- Import the module
import $module_name

main :: IO ()
main = do
    case compile Config {tracingMode = DoTracing} validator of
        Left err -> do
            TIO.putStrLn $ "Compilation failed: " <> err
            exitFailure
        Right (Script (Program _ _ uplc)) -> do
            let serialized = serialiseUPLC uplc
            let hex = Base16.encode serialized
            BS.writeFile "$output_file" hex
            putStrLn "Successfully compiled to UPLC"
EOF

    # Create a cabal file for this specific compilation
    cat > "$temp_dir/compile-${module_name}.cabal" << EOF
cabal-version:      3.0
name:               compile-${module_name}
version:            0.1.0.0
build-type:         Simple

executable compile-${module_name}
    main-is:          Main.hs
    other-modules:    $module_name
    build-depends:    base >=4.16 && <5
                    , plutarch
                    , plutarch-ledger-api
                    , text
                    , bytestring
                    , base16-bytestring
                    , plutus-core
                    , plutus-ledger-api
    hs-source-dirs:   .
    default-language: Haskell2010
    ghc-options:      -Wall
EOF

    # Create a cabal.project
    cat > "$temp_dir/cabal.project" << EOF
repository cardano-haskell-packages
  url: https://chap.intersectmbo.org/
  secure: True

packages: 
    .
    $COMPILER_DIR
    $COMPILER_DIR/plutarch-ledger-api

package plutus-core
  flags: -with-cert

package plutus-ledger-api
  flags: -with-cert
EOF

    # Try to build and run
    cd "$temp_dir"
    if cabal build -j1 &>/dev/null && cabal run &>/dev/null; then
        echo "  ✓ Generated: $output_file"
        cd - >/dev/null
        rm -rf "$temp_dir"
        return 0
    else
        echo "  ✗ Failed to compile $module_name"
        cd - >/dev/null
        rm -rf "$temp_dir"
        return 1
    fi
}

# Main compilation loop
echo "=== Plutarch Compilation (v2) ==="
echo "Input directory: $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo

if [ ! -d "$INPUT_DIR" ]; then
    echo "No Plutarch examples found at $INPUT_DIR"
    exit 0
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