#!/bin/bash
# Setup golden test infrastructure

set -e

# Make all scripts executable
chmod +x scripts/test_golden_sourcemaps.sh
chmod +x scripts/update_all_sourcemaps.sh  
chmod +x scripts/test_single_golden.sh
chmod +x scripts/prepare_sourcemap_tests.sh
chmod +x scripts/visualize_sourcemap.py

echo "Golden test infrastructure setup complete!"
echo ""
echo "Available commands:"
echo "  make test-golden-sourcemaps     - Run all golden tests"
echo "  make update-golden-sourcemaps   - Update all sourcemaps"
echo "  ./scripts/test_single_golden.sh <dir> - Test single golden file"
echo ""
echo "To use the Claude command:"
echo "  Type: /project:fix-sourcemaps"
echo ""
echo "Workflow:"
echo "  1. Manually adjust .uplc.map files in test/golden/sourcemaps/"
echo "  2. Save adjusted files as .uplc.map.golden"
echo "  3. Run 'make test-golden-sourcemaps' to test"
echo "  4. Use Claude command to iteratively fix the generator"