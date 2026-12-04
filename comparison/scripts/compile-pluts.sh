#!/usr/bin/env bash
# Wrapper script for plu-ts compilation

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PLUTS_DIR="$PROJECT_ROOT/comparison/compilers/pluts/plu-ts"

# Check if plu-ts is built
if [ ! -d "$PLUTS_DIR/node_modules" ]; then
    echo "Error: plu-ts dependencies not found"
    echo "Please build plu-ts first by running:"
    echo "  cd $PLUTS_DIR && npm install && npm run build"
    exit 1
fi

# Run the compilation wrapper script
cd "$PROJECT_ROOT"
node "$SCRIPT_DIR/compile-pluts-wrapper.js"