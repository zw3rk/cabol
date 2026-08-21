#\!/usr/bin/env bash
#
# Compile simple PlutusTx validators with current GHC
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
PLUTUS_DIR="${PROJECT_ROOT}/comparison/compilers/plutustx/plutus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutustx"

echo "=== PlutusTx/Plinth Simple Compilation ==="
echo "GHC version: $(ghc --version)"

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

cd "$PLUTUS_DIR"

# Check if we can import PlutusTx
echo "Testing PlutusTx availability..."
cat > TestImport.hs << 'EOFINNER'
import PlutusTx.Prelude
main = putStrLn "PlutusTx imports work\!"
EOFINNER

if ghc -package plutus-tx TestImport.hs -o test-import 2>/dev/null && ./test-import; then
    echo "✓ PlutusTx is available\!"
    rm -f TestImport.hs test-import TestImport.hi TestImport.o
    
    # Try the plutus CLI tool if available
    if command -v plutus &> /dev/null; then
        echo "✓ plutus CLI tool is available"
        plutus --version || true
    else
        echo "⚠ plutus CLI tool not found"
    fi
    
else
    echo "✗ PlutusTx not available with current GHC"
    echo "This is expected - PlutusTx requires GHC 9.6.x"
    rm -f TestImport.hs TestImport.hi TestImport.o
    
    # Let's check what Plutus tools we have available
    echo
    echo "Checking for Plutus-related tools..."
    which plc 2>/dev/null && echo "✓ plc (Plutus Core) tool found" || echo "✗ plc not found"
    which uplc 2>/dev/null && echo "✓ uplc tool found" || echo "✗ uplc not found"
    which pir 2>/dev/null && echo "✓ pir tool found" || echo "✗ pir not found"
    which plutus 2>/dev/null && echo "✓ plutus tool found" || echo "✗ plutus not found"
fi

echo
echo "Note: Full PlutusTx compilation requires GHC 9.6.x"
