#!/usr/bin/env bash
#
# Set up Plinth/PlutusTx environment using input-output-hk/devx
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"

echo "=== Setting up Plinth/PlutusTx with devx ==="
echo

# Create a .envrc file for devx integration
cat > "$PLUTUS_DIR/.envrc" << 'EOF'
# Use devx for GHC 9.6.x with IOG libraries
if ! has nix_direnv_version || ! nix_direnv_version 2.3.0; then
  source_url "https://raw.githubusercontent.com/nix-community/nix-direnv/2.3.0/direnvrc" "sha256-Dmd+j63L84wuzgyjITIfSxSD57Tx7v51DMxVZOsiUD8="
fi

# Use ghc96-iog flavor which includes IOG-specific libraries
use flake "github:input-output-hk/devx#ghc96-iog"
EOF

echo "Created .envrc file for devx integration"

# Create a simple test to verify GHC 9.6 is available
cat > "$PLUTUS_DIR/test-ghc96.sh" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail

echo "Testing GHC version in devx environment..."
ghc --version

echo
echo "Testing cabal version..."
cabal --version

echo
echo "Checking for plutus-tx availability..."
if cabal list plutus-tx --simple-output | grep -q "plutus-tx"; then
    echo "✓ plutus-tx is available in package index"
else
    echo "✗ plutus-tx not found in package index"
fi

echo
echo "Environment ready for Plinth/PlutusTx development!"
EOF

chmod +x "$PLUTUS_DIR/test-ghc96.sh"

echo "To use this environment:"
echo "1. cd $PLUTUS_DIR"
echo "2. direnv allow"
echo "3. Wait for the environment to load"
echo "4. Run ./test-ghc96.sh to verify"
echo
echo "Alternative (without direnv):"
echo "nix develop github:input-output-hk/devx#ghc96-iog --no-write-lock-file --refresh"