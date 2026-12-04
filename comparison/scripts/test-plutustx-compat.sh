#!/usr/bin/env bash
#
# Test PlutusTx/Plinth compatibility with different approaches
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"

echo "=== Testing PlutusTx/Plinth Compatibility ==="
echo
echo "Current GHC: $(ghc --version)"
echo

# Option 1: Try building with relaxed version bounds
echo "Option 1: Building with --allow-newer..."
cd "$PLUTUS_DIR"

cat > test-build.cabal << 'EOF'
cabal-version: 3.0
name: test-plutustx
version: 0.1.0.0

executable test
  main-is: Main.hs
  build-depends:
    base >=4.16,
    plutus-tx,
    plutus-core,
    plutus-ledger-api,
    bytestring,
    base16-bytestring
  default-language: Haskell2010
EOF

cat > Main.hs << 'EOF'
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}

module Main where

import PlutusTx.Prelude
import qualified PlutusTx
import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import qualified UntypedPlutusCore as UPLC
import qualified PlutusLedgerApi.V2 as V2

-- Simple validator
{-# INLINABLE alwaysSucceeds #-}
alwaysSucceeds :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysSucceeds _ _ _ = ()

-- Compile without plugin
validator :: PlutusTx.CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = PlutusTx.unsafeCompileCode [|| alwaysSucceeds ||]

main :: IO ()
main = do
    putStrLn "Testing PlutusTx/Plinth compilation..."
    let script = PlutusTx.getPlcNoAnn validator
        (UPLC.Program _ _ term) = UPLC.deBruijnProgram script
        uplcBytes = V2.serialiseUPLC term
        hexString = Base16.encode uplcBytes
    putStrLn $ "Generated UPLC: " ++ show (BS.length uplcBytes) ++ " bytes"
    BS.writeFile "test.uplc" hexString
    putStrLn "Success!"
EOF

echo "Attempting build with current GHC..."
if cabal build --allow-newer -v0 2>&1; then
    echo "✓ Build successful!"
    if cabal run --allow-newer -v0 2>&1; then
        echo "✓ Execution successful!"
        if [ -f "test.uplc" ]; then
            echo "✓ UPLC generated: $(wc -c < test.uplc) bytes"
            rm -f test.uplc
        fi
    else
        echo "✗ Execution failed"
    fi
else
    echo "✗ Build failed - checking if it's just the plugin requirement..."
    
    # Option 2: Try without the plugin
    echo
    echo "Option 2: Testing without compiler plugin..."
    
    cat > MainNoPlugin.hs << 'EOF'
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}

module Main where

import PlutusTx.Prelude
import qualified PlutusTx

-- Simple function
myFunction :: Integer -> Integer
myFunction x = x + 1

main :: IO ()
main = do
    putStrLn "Testing basic PlutusTx imports..."
    putStrLn $ "Result: " ++ show (myFunction 41)
    putStrLn "Basic imports work!"
EOF

    if ghc MainNoPlugin.hs -package plutus-tx 2>/dev/null && ./MainNoPlugin 2>/dev/null; then
        echo "✓ Basic PlutusTx imports work without plugin"
        rm -f MainNoPlugin MainNoPlugin.hi MainNoPlugin.o
    else
        echo "✗ Even basic imports fail"
    fi
fi

# Cleanup
rm -f test-build.cabal Main.hs MainNoPlugin.hs test.uplc

echo
echo "Conclusion:"
echo "-----------"
if command -v ghc-9.6.4 >/dev/null 2>&1; then
    echo "GHC 9.6.4 is available - use it for PlutusTx/Plinth compilation"
else
    echo "PlutusTx/Plinth requires GHC 9.6.x for the compiler plugin"
    echo "Options:"
    echo "1. Install GHC 9.6.4 via ghcup"
    echo "2. Use nix with proper configuration"
    echo "3. Use pre-compiled UPLC from the Plutus repository"
fi