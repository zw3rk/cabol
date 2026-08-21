#!/usr/bin/env bash
#
# Compile Plutarch validators using inline compilation
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTARCH_DIR="${PROJECT_ROOT}/comparison/compilers/plutarch/plutarch-plutus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutarch"

echo "=== Plutarch Inline Compilation ==="

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

cd "$PLUTARCH_DIR"

# Create a simple test module
cat > SimpleValidators.hs << 'EOF'
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}

module Main where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Evaluate (evalScript)
import PlutusLedgerApi.V2 (serialiseUPLC)
import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import qualified Data.Text as T
import qualified Data.Text.IO as TIO

-- Simple always succeeds validator
alwaysSucceeds :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysSucceeds = plam $ \_ _ _ -> pconstant ()

-- Compile and print result
main :: IO ()
main = do
  let validator = phoistAcyclic $ plam $ \d r c -> alwaysSucceeds # d # r # c
  case evalScript (compile validator) of
    Left err -> putStrLn $ "Compilation failed: " ++ T.unpack err
    Right script -> do
      let uplcBytes = serialiseUPLC script
          hexString = Base16.encode uplcBytes
      BS.writeFile "simple.uplc" hexString
      putStrLn $ "Generated UPLC: " ++ show (BS.length uplcBytes) ++ " bytes"
EOF

echo "Building with local plutarch..."

# Try to build using the local plutarch
if cabal build SimpleValidators.hs -v0 2>/dev/null; then
    echo "✓ Build successful!"
    if cabal run SimpleValidators.hs -v0 2>/dev/null && [ -f simple.uplc ]; then
        mv simple.uplc "$OUTPUT_DIR/AlwaysSucceeds.uplc"
        echo "✓ Generated AlwaysSucceeds.uplc"
    fi
else
    echo "✗ Direct build failed"
    echo
    echo "Trying alternative: manual build with plutarch package path..."
    
    # Get the package database path
    PKG_DB=$(find dist-newstyle -name "package.conf.d" -type d | grep "ghc-" | head -1)
    
    if [ -n "$PKG_DB" ]; then
        echo "Found package DB: $PKG_DB"
        
        # Try ghc directly with package DB
        if ghc -package-db "$PKG_DB" -package plutarch SimpleValidators.hs -o validator 2>/dev/null; then
            echo "✓ GHC build successful!"
            if ./validator && [ -f simple.uplc ]; then
                mv simple.uplc "$OUTPUT_DIR/AlwaysSucceeds.uplc"
                echo "✓ Generated AlwaysSucceeds.uplc"
            fi
        else
            echo "✗ GHC build also failed"
        fi
    fi
fi

# Clean up
rm -f SimpleValidators.hs SimpleValidators.hi SimpleValidators.o validator simple.uplc

# Check if we have any output
echo
if ls "$OUTPUT_DIR"/*.uplc 2>/dev/null; then
    echo "Generated UPLC files:"
    ls -la "$OUTPUT_DIR"/*.uplc
else
    echo "No UPLC files generated"
    echo
    echo "Note: Plutarch requires complex build setup with Template Haskell"
    echo "Consider using the plutarch nix shell environment:"
    echo "  cd $PLUTARCH_DIR"
    echo "  nix develop"
fi