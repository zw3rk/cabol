#!/usr/bin/env bash
#
# Test script for GHC 9.6 environment
# This checks if we can use GHC 9.6 for PlutusTx compilation
#

set -euo pipefail

echo "=== Testing GHC 9.6 Environment ==="
echo

# Check current GHC version
echo "Current GHC version:"
ghc --version || echo "GHC not found"
echo

# Check if we can find GHC 9.6
echo "Looking for GHC 9.6..."
if command -v ghc-9.6.4 >/dev/null 2>&1; then
    echo "Found: $(ghc-9.6.4 --version)"
    GHC_96="ghc-9.6.4"
elif command -v ghc-9.6.3 >/dev/null 2>&1; then
    echo "Found: $(ghc-9.6.3 --version)"
    GHC_96="ghc-9.6.3"
elif command -v ghc-9.6.2 >/dev/null 2>&1; then
    echo "Found: $(ghc-9.6.2 --version)"
    GHC_96="ghc-9.6.2"
else
    echo "GHC 9.6.x not found in PATH"
    echo
    echo "To use GHC 9.6 for PlutusTx compilation, you need to:"
    echo "1. Install GHC 9.6.x using ghcup:"
    echo "   ghcup install ghc 9.6.4"
    echo "   ghcup set ghc 9.6.4"
    echo
    echo "2. Or use nix with the custom flake:"
    echo "   nix develop -f flake-ghc96.nix"
    echo
    echo "3. Or use the IOHK binary cache:"
    echo "   Add to /etc/nix/nix.conf:"
    echo "   substituters = https://cache.iog.io https://cache.nixos.org"
    echo "   trusted-public-keys = hydra.iohk.io:f/Ea+s+dFdN+3Y/G+FDgSq+a5NEWhJGzdjvKNGv0/EQ= cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    exit 1
fi

echo
echo "Testing PlutusTx compatibility..."

# Create a minimal test
cat > /tmp/test-plutustx.hs << 'EOF'
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NoImplicitPrelude #-}
{-# OPTIONS_GHC -fplugin PlutusTx.Plugin #-}

module Test where

import PlutusTx
import PlutusTx.Prelude

{-# INLINABLE test #-}
test :: Integer -> Integer
test x = x + 1
EOF

echo "Attempting to compile test file..."
if $GHC_96 -package plutus-tx -package plutus-tx-plugin /tmp/test-plutustx.hs -c 2>&1; then
    echo "✓ Successfully compiled with PlutusTx plugin!"
    rm -f /tmp/test-plutustx.hi /tmp/test-plutustx.o
else
    echo "✗ Compilation failed - PlutusTx packages may not be available"
fi

rm -f /tmp/test-plutustx.hs