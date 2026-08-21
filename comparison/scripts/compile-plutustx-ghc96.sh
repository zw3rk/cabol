#!/usr/bin/env bash
#
# Compile PlutusTx/Plinth validators using GHC 9.6.4
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutustx"

echo "=== PlutusTx/Plinth Compilation with GHC 9.6.4 ==="

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

cd "$PLUTUS_DIR"

# Create a simple test validator
cat > SimpleValidator.hs << 'EOF'
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}

module SimpleValidator where

import PlutusTx.Prelude
import qualified PlutusTx

-- Always succeeds validator
{-# INLINABLE alwaysSucceeds #-}
alwaysSucceeds :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysSucceeds _ _ _ = ()

validator :: PlutusTx.CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(PlutusTx.compile [|| alwaysSucceeds ||])

-- Always fails validator
{-# INLINABLE alwaysFails #-}
alwaysFails :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysFails _ _ _ = error ()

failValidator :: PlutusTx.CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
failValidator = $$(PlutusTx.compile [|| alwaysFails ||])
EOF

# Create main exporter
cat > Main.hs << 'EOF'
{-# LANGUAGE OverloadedStrings #-}

module Main where

import SimpleValidator
import qualified PlutusTx
import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import qualified UntypedPlutusCore as UPLC
import qualified PlutusLedgerApi.V2 as V2

saveValidator :: String -> PlutusTx.CompiledCode a -> IO ()
saveValidator name code = do
    let script = PlutusTx.getPlcNoAnn code
        (UPLC.Program _ _ term) = UPLC.deBruijnProgram script
        uplcBytes = V2.serialiseUPLC term
        hexString = Base16.encode uplcBytes
        filename = "../../../output/uplc/plutustx/" ++ name ++ ".uplc"
    BS.writeFile filename hexString
    putStrLn $ "✓ Saved " ++ name ++ ".uplc (" ++ show (BS.length uplcBytes) ++ " bytes)"

main :: IO ()
main = do
    putStrLn "Compiling PlutusTx validators..."
    saveValidator "AlwaysSucceeds" validator
    saveValidator "AlwaysFails" failValidator
    putStrLn "✓ Compilation complete!"
EOF

# Create cabal file
cat > plutustx-compile.cabal << 'EOF'
cabal-version: 3.0
name: plutustx-compile
version: 0.1.0.0

executable plutustx-compile
  main-is: Main.hs
  other-modules: SimpleValidator
  build-depends:
    base >=4.16 && <4.20,
    plutus-tx,
    plutus-tx-plugin,
    plutus-core,
    plutus-ledger-api,
    bytestring,
    base16-bytestring
  default-language: Haskell2010
  ghc-options: -Wall -O2
EOF

echo "Using GHC 9.6.4 environment..."

# Run in the GHC 9.6.4 Nix shell
nix develop "$PROJECT_ROOT/ghc96-env" --command bash -c "
    echo 'GHC version:' && ghc --version
    echo
    echo 'Updating cabal package list...'
    cabal update
    echo
    echo 'Building PlutusTx validators...'
    if cabal build -v0; then
        echo '✓ Build successful!'
        echo 'Generating UPLC files...'
        if cabal run -v0; then
            echo '✓ UPLC generation complete!'
        else
            echo '✗ Failed to generate UPLC'
            exit 1
        fi
    else
        echo '✗ Build failed'
        exit 1
    fi
"

# Check results
if ls "$OUTPUT_DIR"/*.uplc 2>/dev/null; then
    echo
    echo "Generated UPLC files:"
    ls -la "$OUTPUT_DIR"/*.uplc
else
    echo "✗ No UPLC files generated"
    exit 1
fi