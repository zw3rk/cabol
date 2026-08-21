#!/usr/bin/env bash
#
# Compile Scalus validators to UPLC using direct extraction
#

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
SCALUS_DIR="${PROJECT_ROOT}/comparison/compilers/scalus/scalus"
OUTPUT_DIR="${PROJECT_ROOT}/comparison/output/uplc/scalus"

echo "=== Scalus Compilation (Direct Extraction) ==="

# Ensure output directory exists
mkdir -p "$OUTPUT_DIR"

# Check if extraction program exists
EXTRACTOR="${SCALUS_DIR}/scalus-examples/jvm/src/main/scala/scalus/examples/ExtractValidators.scala"
if [ ! -f "$EXTRACTOR" ]; then
    echo "✗ Extractor not found. Please run the setup first."
    exit 1
fi

# Navigate to Scalus directory
cd "$SCALUS_DIR"

echo "Running validator extraction..."

# Run the extraction
if sbt "project scalusExamplesJVM" "runMain scalus.examples.ExtractValidators" 2>&1 | grep -E "✓|✗|⚠|Extraction complete"; then
    echo
    echo "✓ Extraction completed"
    
    # Count successful extractions
    EXTRACTED=$(ls -1 "$OUTPUT_DIR"/*.uplc 2>/dev/null | grep -v '\.json$' | wc -l)
    echo "✓ Generated $EXTRACTED UPLC files"
    
    # Show sizes
    echo
    echo "UPLC file sizes:"
    ls -la "$OUTPUT_DIR"/*.uplc | grep -v '\.json$' | awk '{print $9 ": " $5 " bytes"}'
else
    echo "✗ Extraction failed"
    exit 1
fi

echo
echo "✓ Scalus compilation complete!"