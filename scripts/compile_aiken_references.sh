#!/usr/bin/env bash
# Compile Aiken reference contracts and extract textual UPLC.
#
# Pipeline:
#   1. Build Aiken project → plutus.json
#   2. Extract each validator's compiledCode (hex CBOR)
#   3. Decode to textual UPLC via `aiken uplc decode`
#   4. Save to comparison/compiled/<name>.uplc
#
# Requires: aiken (via `nix run nixpkgs#aiken`), jq
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
AIKEN_DIR="$PROJECT_DIR/comparison/aiken-project"
OUTPUT_DIR="$PROJECT_DIR/comparison/compiled"
AIKEN="${AIKEN:-nix run nixpkgs#aiken --}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

mkdir -p "$OUTPUT_DIR"

echo "Building Aiken project..."
(cd "$AIKEN_DIR" && $AIKEN build)
echo ""

BLUEPRINT="$AIKEN_DIR/plutus.json"
if [ ! -f "$BLUEPRINT" ]; then
  echo -e "${RED}ERROR${NC}: plutus.json not found after build"
  exit 1
fi

# Validators to extract — title suffix matches the Aiken handler (.spend, .mint).
VALIDATORS=(
  "always_accept.always_accept.spend"
  "always_reject.always_reject.spend"
  "multisig.multisig.spend"
  "nft_minting.nft_minting.mint"
  "vesting.vesting.spend"
)

PASS=0
FAIL=0

for validator in "${VALIDATORS[@]}"; do
  # Derive output filename from validator title (e.g. "vesting.vesting.spend" → "vesting")
  name="${validator%%.*}"
  outfile="$OUTPUT_DIR/${name}_aiken.uplc"

  echo -n "  Extracting $name... "

  # Extract compiledCode hex from plutus.json
  hex=$(jq -r ".validators[] | select(.title == \"$validator\") | .compiledCode" "$BLUEPRINT")
  if [ -z "$hex" ] || [ "$hex" = "null" ]; then
    echo -e "${RED}FAIL${NC} (validator not found in blueprint)"
    FAIL=$((FAIL + 1))
    continue
  fi

  # Write hex to temp file and decode via aiken
  tmpfile=$(mktemp)
  echo "$hex" > "$tmpfile"
  if $AIKEN uplc decode --cbor --hex "$tmpfile" > "$outfile" 2>/dev/null; then
    echo -e "${GREEN}OK${NC} → $outfile"
    PASS=$((PASS + 1))
  else
    echo -e "${RED}FAIL${NC} (decode error)"
    FAIL=$((FAIL + 1))
  fi
  rm -f "$tmpfile"
done

echo ""
echo "Results: $PASS extracted, $FAIL failed"
echo "Output directory: $OUTPUT_DIR"

if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
