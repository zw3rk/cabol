#!/usr/bin/env bash
#
# Compile Plutarch validators directly
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
EXAMPLES_DIR="${PROJECT_ROOT}/comparison/examples/plutarch"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutarch"

echo "=== Plutarch Direct Compilation ==="
echo "GHC version: $(ghc --version)"

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

cd "$EXAMPLES_DIR"

# Create a compilation program that exports validators
cat > CompilePlutarch.hs << 'EOF'
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}

module Main where

import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Evaluate (evalScript)
import PlutusLedgerApi.V2 (serialiseUPLC)
import Data.ByteString qualified as BS
import Data.ByteString.Base16 qualified as Base16
import Data.Text qualified as T
import Data.Text.IO qualified as TIO
import System.FilePath ((</>))
import Control.Monad (forM_)

-- Simple validators
alwaysSucceeds :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysSucceeds = plam $ \_ _ _ -> pconstant ()

alwaysFails :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
alwaysFails = plam $ \_ _ _ -> perror

checkDatum :: Term s (PData :--> PData :--> PScriptContext :--> PUnit)
checkDatum = plam $ \datum _ _ ->
  pif (datum #== pdata (PInteger 42))
      (pconstant ())
      perror

-- Compile and save a validator
saveValidator :: String -> ClosedTerm PValidator -> IO ()
saveValidator name validator = do
  case evalScript (compile validator) of
    Left err -> putStrLn $ "✗ Failed to compile " ++ name ++ ": " ++ T.unpack err
    Right script -> do
      let uplcBytes = serialiseUPLC script
          hexString = Base16.encode uplcBytes
          outputPath = "../../output/uplc/plutarch/" ++ name ++ ".uplc"
      BS.writeFile outputPath hexString
      putStrLn $ "✓ Saved " ++ name ++ ".uplc (" ++ show (BS.length uplcBytes) ++ " bytes)"

-- Convert simple validators to PValidator type
mkValidator :: Term s (PData :--> PData :--> PScriptContext :--> PUnit) -> Term s PValidator
mkValidator logic = phoistAcyclic $ plam $ \datum redeemer ctx ->
  logic # datum # redeemer # ctx

main :: IO ()
main = do
  putStrLn "Compiling Plutarch validators..."
  
  -- Compile validators
  saveValidator "AlwaysSucceeds" (mkValidator alwaysSucceeds)
  saveValidator "AlwaysFails" (mkValidator alwaysFails)
  saveValidator "CheckDatum42" (mkValidator checkDatum)
  
  putStrLn "✓ Compilation complete!"
EOF

# Create a cabal file for the compilation
cat > plutarch-compile.cabal << 'EOF'
cabal-version: 3.0
name: plutarch-compile
version: 0.1.0.0

executable plutarch-compile
  main-is: CompilePlutarch.hs
  build-depends:
    base >=4.16,
    plutarch,
    plutus-core,
    plutus-ledger-api,
    bytestring,
    base16-bytestring,
    text,
    filepath
  default-language: Haskell2010
  ghc-options: -Wall -O2
EOF

echo "Building Plutarch compiler..."
if cabal build -v0; then
    echo "✓ Build successful!"
    echo "Generating UPLC files..."
    if cabal run -v0; then
        echo "✓ UPLC generation complete!"
    else
        echo "✗ Failed to generate UPLC"
        exit 1
    fi
else
    echo "✗ Build failed"
    echo "This might be due to Template Haskell stage restrictions"
    echo "Trying alternative approach..."
    
    # Alternative: Try using ghci to evaluate
    echo
    echo "Attempting GHCi approach..."
    cat > CompileInGHCi.hs << 'EOFGHCI'
{-# LANGUAGE OverloadedStrings #-}
import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Evaluate (evalScript)
import PlutusLedgerApi.V2 (serialiseUPLC)
import Data.ByteString qualified as BS
import Data.ByteString.Base16 qualified as Base16

alwaysSucceeds = plam $ \_ _ _ -> pconstant ()
validator = phoistAcyclic $ plam $ \d r c -> alwaysSucceeds # d # r # c

main = case evalScript (compile validator) of
  Left err -> error "Compilation failed"
  Right script -> BS.writeFile "../../output/uplc/plutarch/AlwaysSucceeds.uplc" (Base16.encode $ serialiseUPLC script)
EOFGHCI
    
    ghci -package plutarch CompileInGHCi.hs -e "main" 2>/dev/null && echo "✓ Generated AlwaysSucceeds.uplc via GHCi" || echo "✗ GHCi approach also failed"
fi

# Check results
echo
if ls "$OUTPUT_DIR"/*.uplc 2>/dev/null; then
    echo "Generated UPLC files:"
    ls -la "$OUTPUT_DIR"/*.uplc
else
    echo "No UPLC files generated"
    echo
    echo "Note: Plutarch compilation requires careful handling of Template Haskell"
    echo "The compilation might need to be split into separate modules or use TH staging"
fi