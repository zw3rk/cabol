#!/usr/bin/env bash
# Master compilation script - runs all available compilers

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
OUTPUT_DIR="$PROJECT_ROOT/comparison/output/uplc"

# Color codes for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "SUCCESS") echo -e "${GREEN}✓${NC} $message" ;;
        "WARNING") echo -e "${YELLOW}⚠${NC} $message" ;;
        "ERROR")   echo -e "${RED}✗${NC} $message" ;;
        *)         echo "$message" ;;
    esac
}

# Function to run a compiler script
run_compiler() {
    local name=$1
    local script=$2
    
    echo ""
    echo "=== Running $name Compiler ==="
    
    if [ -f "$script" ] && [ -x "$script" ]; then
        if "$script" 2>&1 | tee "$OUTPUT_DIR/$name-compile.log"; then
            print_status "SUCCESS" "$name compilation completed"
            return 0
        else
            print_status "ERROR" "$name compilation failed (see $OUTPUT_DIR/$name-compile.log)"
            return 1
        fi
    else
        print_status "WARNING" "$name compiler script not found or not executable: $script"
        return 1
    fi
}

# Main execution
echo "=========================================="
echo "Multi-Language UPLC Compilation"
echo "=========================================="
echo "Project root: $PROJECT_ROOT"
echo "Output directory: $OUTPUT_DIR"
echo ""

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Track overall status
TOTAL=0
SUCCESS=0
FAILED=0

# Ensure arithmetic operations don't cause exit
set +e

# Run each compiler
# Aiken
TOTAL=$((TOTAL + 1))
if run_compiler "Aiken" "$SCRIPT_DIR/compile-aiken-direct.sh"; then
    SUCCESS=$((SUCCESS + 1))
else
    FAILED=$((FAILED + 1))
fi

# OpShin
TOTAL=$((TOTAL + 1))
if run_compiler "OpShin" "$SCRIPT_DIR/compile-opshin.py"; then
    SUCCESS=$((SUCCESS + 1))
else
    FAILED=$((FAILED + 1))
fi

# plu-ts
TOTAL=$((TOTAL + 1))
if run_compiler "plu-ts" "$SCRIPT_DIR/compile-pluts.sh"; then
    SUCCESS=$((SUCCESS + 1))
else
    FAILED=$((FAILED + 1))
fi

# Scalus
TOTAL=$((TOTAL + 1))
if run_compiler "Scalus" "$SCRIPT_DIR/compile-scalus-v3.sh"; then
    SUCCESS=$((SUCCESS + 1))
else
    FAILED=$((FAILED + 1))
fi

# Plutarch (if available)
if [ -f "$SCRIPT_DIR/compile-plutarch.sh" ] && [ -x "$SCRIPT_DIR/compile-plutarch.sh" ]; then
    TOTAL=$((TOTAL + 1))
    if run_compiler "Plutarch" "$SCRIPT_DIR/compile-plutarch.sh"; then
        SUCCESS=$((SUCCESS + 1))
    else
        FAILED=$((FAILED + 1))
    fi
else
    print_status "WARNING" "Plutarch compiler script not available (needs libblst dependency)"
fi

# PlutusTx (if available)
if [ -f "$SCRIPT_DIR/compile-plutustx.sh" ] && [ -x "$SCRIPT_DIR/compile-plutustx.sh" ]; then
    TOTAL=$((TOTAL + 1))
    if run_compiler "PlutusTx" "$SCRIPT_DIR/compile-plutustx.sh"; then
        SUCCESS=$((SUCCESS + 1))
    else
        FAILED=$((FAILED + 1))
    fi
else
    print_status "WARNING" "PlutusTx compiler script not available (needs to be built)"
fi

# Summary
echo ""
echo "=========================================="
echo "Compilation Summary"
echo "=========================================="
echo "Total compilers: $TOTAL"
print_status "SUCCESS" "Successful: $SUCCESS"
if [ $FAILED -gt 0 ]; then
    print_status "ERROR" "Failed: $FAILED"
fi

# Generate summary report
SUMMARY_FILE="$OUTPUT_DIR/compilation-summary.json"
cat > "$SUMMARY_FILE" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "total_compilers": $TOTAL,
  "successful": $SUCCESS,
  "failed": $FAILED,
  "output_directory": "$OUTPUT_DIR"
}
EOF

echo ""
echo "Summary report: $SUMMARY_FILE"

# List generated UPLC files
echo ""
echo "Generated UPLC files:"
echo "===================="
for lang_dir in "$OUTPUT_DIR"/*/; do
    if [ -d "$lang_dir" ]; then
        lang_name=$(basename "$lang_dir")
        uplc_count=$(find "$lang_dir" -name "*.uplc" | wc -l)
        if [ $uplc_count -gt 0 ]; then
            echo "$lang_name: $uplc_count UPLC files"
            find "$lang_dir" -name "*.uplc" -exec basename {} \; | sed 's/^/  - /'
        fi
    fi
done

exit $([ $FAILED -eq 0 ] && echo 0 || echo 1)