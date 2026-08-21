#!/usr/bin/env bash
# Aiken compilation script - compiles .ak files to UPLC

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
AIKEN_BIN="$PROJECT_ROOT/comparison/compilers/aiken/aiken/target/release/aiken"
EXAMPLES_DIR="$PROJECT_ROOT/comparison/examples/aiken"
OUTPUT_DIR="$PROJECT_ROOT/comparison/output/uplc/aiken"

# Check if Aiken binary exists
if [ ! -f "$AIKEN_BIN" ]; then
    echo "Error: Aiken binary not found at $AIKEN_BIN"
    echo "Please build Aiken first by running:"
    echo "  cd $PROJECT_ROOT/comparison/compilers/aiken/aiken && cargo build --release"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

echo "Compiling Aiken examples to UPLC..."
echo "=================================="

# Create temporary Aiken project
TEMP_PROJECT=$(mktemp -d)
trap "rm -rf $TEMP_PROJECT" EXIT

cd "$TEMP_PROJECT"

# Initialize Aiken project with owner/project format
"$AIKEN_BIN" new test/temp_project 2>/dev/null || true

# Find the created project directory
PROJECT_DIR=""
if [ -d "temp_project" ]; then
    PROJECT_DIR="temp_project"
elif [ -d "project" ]; then
    PROJECT_DIR="project"
else
    echo "Error: Failed to create Aiken project"
    exit 1
fi

cd "$PROJECT_DIR"

# Copy all .ak files to the validators directory
mkdir -p validators
cp "$EXAMPLES_DIR"/*.ak validators/

# Build the project
echo "Building Aiken project..."
"$AIKEN_BIN" check || true
"$AIKEN_BIN" build || true

# Debug: Show project structure
echo "Project structure:"
ls -la
echo "Validators directory:"
ls -la validators/
echo "Build output directory:"
ls -la build/ 2>/dev/null || echo "No build directory"
ls -la artifacts/ 2>/dev/null || echo "No artifacts directory"

# Look for plutus.json in different locations
PLUTUS_JSON=""
if [ -f "artifacts/plutus.json" ]; then
    PLUTUS_JSON="artifacts/plutus.json"
elif [ -f "plutus.json" ]; then
    PLUTUS_JSON="plutus.json"
elif [ -f "build/packages/temp_project/plutus.json" ]; then
    PLUTUS_JSON="build/packages/temp_project/plutus.json"
elif [ -f "build/packages/test/temp_project/plutus.json" ]; then
    PLUTUS_JSON="build/packages/test/temp_project/plutus.json"
fi

# Extract UPLC from plutus.json
if [ -n "$PLUTUS_JSON" ]; then
    echo "Found plutus.json at: $PLUTUS_JSON"
    echo "Extracting UPLC from plutus.json..."
    
    # Parse plutus.json and extract UPLC for each validator
    for ak_file in validators/*.ak; do
        if [ -f "$ak_file" ]; then
            base_name=$(basename "$ak_file" .ak)
            echo "Processing $base_name..."
            
            # Extract UPLC using jq
            # The structure is: validators -> validator_name -> compiledCode
            jq -r ".validators.\"${base_name}\".compiledCode // empty" "$PLUTUS_JSON" > "$OUTPUT_DIR/${base_name}.uplc" 2>/dev/null || true
            
            # Check if we got any output
            if [ ! -s "$OUTPUT_DIR/${base_name}.uplc" ]; then
                echo "Warning: No UPLC output for $base_name"
                rm -f "$OUTPUT_DIR/${base_name}.uplc"
            else
                echo "Generated: $OUTPUT_DIR/${base_name}.uplc"
            fi
        fi
    done
else
    echo "Error: plutus.json not found in any expected location"
    echo "Trying to find any .json files:"
    find . -name "*.json" -type f
    exit 1
fi

echo ""
echo "Aiken compilation complete!"
echo "UPLC files written to: $OUTPUT_DIR"