#!/usr/bin/env bash
#
# Set up GHC 9.6.4 using ghcup for Plinth/PlutusTx compilation
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"

echo "=== Setting up GHC 9.6.4 with ghcup ==="
echo

# Check if ghcup is installed
if ! command -v ghcup &> /dev/null; then
    echo "✗ ghcup not found. Installing ghcup..."
    curl --proto '=https' --tlsv1.2 -sSf https://get-ghcup.haskell.org | sh
    source ~/.ghcup/env
fi

echo "Current GHC versions:"
ghcup list ghc | grep -E "9\.[68]" | head -10

echo
echo "Installing GHC 9.6.4..."
if ghcup install ghc 9.6.4; then
    echo "✓ GHC 9.6.4 installed successfully"
else
    echo "✗ Failed to install GHC 9.6.4"
    exit 1
fi

echo
echo "Setting GHC 9.6.4 as active..."
ghcup set ghc 9.6.4

echo
echo "Current GHC version:"
ghc --version

# Create a compilation script for PlutusTx with GHC 9.6.4
cat > "$PLUTUS_DIR/compile-with-ghc96.sh" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

echo "=== Compiling PlutusTx/Plinth with GHC 9.6.4 ==="
echo "GHC version: $(ghc --version)"
echo

# Set up CHaP repository
mkdir -p ~/.cabal
if ! grep -q "cardano-haskell-packages" ~/.cabal/config 2>/dev/null; then
    echo "Adding CHaP repository to cabal config..."
    cat >> ~/.cabal/config << 'EOCABAL'

repository cardano-haskell-packages
  url: https://chap.intersectmbo.org/
  secure: True
EOCABAL
fi

echo "Updating cabal package list..."
cabal update

cd "$SCRIPT_DIR"

# Try building a simple PlutusTx validator
cat > SimpleValidator.hs << 'EOHS'
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# LANGUAGE TemplateHaskell #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}

module SimpleValidator where

import PlutusTx.Prelude
import qualified PlutusTx

-- Simple always-succeeds validator
{-# INLINABLE alwaysSucceeds #-}
alwaysSucceeds :: BuiltinData -> BuiltinData -> BuiltinData -> ()
alwaysSucceeds _ _ _ = ()

validator :: PlutusTx.CompiledCode (BuiltinData -> BuiltinData -> BuiltinData -> ())
validator = $$(PlutusTx.compile [|| alwaysSucceeds ||])
EOHS

# Create minimal cabal file
cat > plinth-test.cabal << 'EOCABAL'
cabal-version: 3.0
name: plinth-test
version: 0.1.0.0

executable plinth-test
  main-is: Main.hs
  other-modules: SimpleValidator
  build-depends:
    base >=4.16,
    plutus-tx,
    plutus-tx-plugin,
    plutus-core,
    plutus-ledger-api,
    bytestring,
    base16-bytestring
  default-language: Haskell2010
  ghc-options: -Wall
EOCABAL

# Create main file that exports the validator
cat > Main.hs << 'EOHS'
{-# LANGUAGE OverloadedStrings #-}

module Main where

import SimpleValidator
import qualified PlutusTx
import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import qualified UntypedPlutusCore as UPLC
import qualified PlutusLedgerApi.V2 as V2

main :: IO ()
main = do
    putStrLn "Compiling SimpleValidator..."
    let script = PlutusTx.getPlcNoAnn validator
        (UPLC.Program _ _ term) = UPLC.deBruijnProgram script
        uplcBytes = V2.serialiseUPLC term
        hexString = Base16.encode uplcBytes
    putStrLn $ "Generated UPLC: " ++ show (BS.length uplcBytes) ++ " bytes"
    BS.writeFile "simple.uplc" hexString
    putStrLn "✓ Saved to simple.uplc"
EOHS

echo "Building with GHC 9.6.4..."
if cabal build -v0; then
    echo "✓ Build successful!"
    echo "Running to generate UPLC..."
    if cabal run -v0; then
        echo "✓ UPLC generated successfully!"
        if [ -f simple.uplc ]; then
            echo "UPLC size: $(wc -c < simple.uplc) bytes"
        fi
    else
        echo "✗ Failed to generate UPLC"
    fi
else
    echo "✗ Build failed"
fi
EOF

chmod +x "$PLUTUS_DIR/compile-with-ghc96.sh"

echo
echo "✓ Setup complete!"
echo
echo "To compile PlutusTx/Plinth validators:"
echo "1. cd $PLUTUS_DIR"
echo "2. ./compile-with-ghc96.sh"
echo
echo "Note: Make sure ghcup's GHC 9.6.4 is in your PATH"