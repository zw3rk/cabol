#!/usr/bin/env bash
# Direct Aiken compilation script - compiles .ak files to UPLC without project structure

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
AIKEN_BIN="$PROJECT_ROOT/comparison/compilers/aiken/aiken/target/release/aiken"
EXAMPLES_DIR="$PROJECT_ROOT/comparison/examples/aiken"
OUTPUT_DIR="$PROJECT_ROOT/comparison/output/uplc/aiken"

# Check if Aiken binary exists
if [ ! -f "$AIKEN_BIN" ]; then
    echo "Error: Aiken binary not found at $AIKEN_BIN"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

echo "Compiling Aiken examples to UPLC (direct method)..."
echo "================================================="

# For each .ak file, try to compile it directly
for ak_file in "$EXAMPLES_DIR"/*.ak; do
    if [ -f "$ak_file" ]; then
        base_name=$(basename "$ak_file" .ak)
        echo "Processing $base_name.ak..."
        
        # Create a minimal temporary project for this validator
        TEMP_DIR=$(mktemp -d)
        trap "rm -rf $TEMP_DIR" EXIT
        
        cd "$TEMP_DIR"
        
        # Create minimal project structure
        mkdir -p validators lib
        
        # Create aiken.toml
        cat > aiken.toml << EOF
name = "test/temp"
version = "0.0.0"
compiler = "v1.1.17"
plutus = "v3"
license = "Apache-2.0"
description = "Temporary project for compilation"

[repository]
user = "test"
project = "temp"
platform = "github"

[[dependencies]]
name = "aiken-lang/stdlib"
version = "v2.2.0"
source = "github"
EOF
        
        # Copy the validator
        cp "$ak_file" validators/
        
        # First check dependencies
        "$AIKEN_BIN" check || true
        
        # Try to build
        if "$AIKEN_BIN" build 2>&1; then
            # Look for output
            if [ -f "plutus.json" ]; then
                # Check if validators is an array or object
                validator_type=$(jq -r '.validators | type' plutus.json 2>/dev/null)
                echo "Validators type: $validator_type"
                
                uplc=""
                if [ "$validator_type" = "array" ]; then
                    # Handle array of validators
                    validator_count=$(jq '.validators | length' plutus.json 2>/dev/null)
                    echo "Found $validator_count validators"
                    
                    # Get the first validator's compiled code
                    if [ "$validator_count" -gt 0 ]; then
                        uplc=$(jq -r '.validators[0].compiledCode // empty' plutus.json 2>/dev/null)
                        if [ -n "$uplc" ]; then
                            echo "Using first validator from array"
                        fi
                    fi
                else
                    # Original object-based handling
                    echo "Available validators:"
                    jq -r '.validators | keys[]' plutus.json 2>/dev/null || echo "No validators found"
                    
                    # Try different key patterns
                    for key in "$base_name" "test/temp.${base_name}" "validators/${base_name}"; do
                        uplc=$(jq -r ".validators.\"${key}\".compiledCode // empty" plutus.json 2>/dev/null)
                        if [ -n "$uplc" ]; then
                            echo "Found UPLC under key: $key"
                            break
                        fi
                    done
                    
                    # If still not found, try to get the first validator
                    if [ -z "$uplc" ]; then
                        uplc=$(jq -r '.validators | to_entries | .[0].value.compiledCode // empty' plutus.json 2>/dev/null)
                        if [ -n "$uplc" ]; then
                            echo "Using first validator in plutus.json"
                        fi
                    fi
                fi
                
                if [ -n "$uplc" ]; then
                    echo "$uplc" > "$OUTPUT_DIR/${base_name}.uplc"
                    echo "Generated: $OUTPUT_DIR/${base_name}.uplc"
                else
                    echo "Warning: No UPLC found for $base_name"
                fi
            else
                echo "Warning: No plutus.json generated for $base_name"
            fi
        else
            echo "Error: Failed to compile $base_name"
        fi
        
        # Clean up is handled by trap
    fi
done

echo ""
echo "Aiken direct compilation complete!"
echo "UPLC files written to: $OUTPUT_DIR"