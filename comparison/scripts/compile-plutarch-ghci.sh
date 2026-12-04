#!/usr/bin/env bash
#
# Plutarch compilation using GHCi
# This approach loads modules in GHCi and compiles them interactively
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
INPUT_DIR="${PROJECT_ROOT}/comparison/examples/plutarch"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/plutarch"
COMPILER_DIR="${PROJECT_ROOT}/comparison/compilers/plutarch/plutarch-plutus"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Function to compile a single Plutarch file using GHCi
compile_plutarch_file() {
    local input_file="$1"
    local module_name=$(basename "$input_file" .hs)
    local output_file="$OUTPUT_DIR/${module_name}.uplc"
    
    echo "Compiling: $module_name"
    
    # Create GHCi script
    cat > "$OUTPUT_DIR/_ghci_script.hs" << EOF
:set -XOverloadedStrings
:set -XTypeApplications
:set -XTypeOperators

import qualified Data.ByteString as BS
import qualified Data.ByteString.Base16 as Base16
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Plutarch
import Plutarch.Prelude
import Plutarch.LedgerApi.V2
import Plutarch.Script (Script(..))
import PlutusLedgerApi.V2 (serialiseUPLC)
import UntypedPlutusCore (Program(..))

-- Load the module
:load $input_file

-- Compile it
case compile Config {tracingMode = DoTracing} validator of
  Left err -> putStrLn $ "Failed: " ++ T.unpack err
  Right (Script (Program _ _ uplc)) -> do
    let serialized = serialiseUPLC uplc
    let hex = Base16.encode serialized
    BS.writeFile "$output_file" hex
    putStrLn "Success"

:quit
EOF

    # Run GHCi with the script
    cd "$COMPILER_DIR"
    if cabal repl --ghci-options="-ghci-script $OUTPUT_DIR/_ghci_script.hs" plutarch 2>/dev/null | grep -q "Success"; then
        echo "  ✓ Generated: $output_file"
        rm -f "$OUTPUT_DIR/_ghci_script.hs"
        return 0
    else
        echo "  ✗ Failed to compile $module_name"
        rm -f "$OUTPUT_DIR/_ghci_script.hs"
        return 1
    fi
}

# Main compilation loop
echo "=== Plutarch Compilation (GHCi) ==="
echo "Input directory: $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo

if [ ! -d "$INPUT_DIR" ]; then
    echo "No Plutarch examples found at $INPUT_DIR"
    exit 0
fi

# Check if Plutarch is built
if [ ! -d "$COMPILER_DIR/dist-newstyle" ]; then
    echo "Plutarch not built. Please build it first in: $COMPILER_DIR"
    exit 1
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