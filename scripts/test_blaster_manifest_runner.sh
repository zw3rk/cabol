#!/usr/bin/env bash
# Validate manifest-driven Blaster Lake runner behavior without requiring Lake.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"

fail() {
  echo -e "${RED}✗ $*${NC}" >&2
  exit 1
}

assert_contains() {
  local haystack=$1
  local needle=$2
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "expected output to contain: $needle"
  fi
}

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

project="$tmpdir/project"
mkdir -p "$project"
cat > "$project/manifest.json" <<'JSON'
{
  "lean": {
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems"
    ]
  }
}
JSON

output=$(BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$project")
assert_contains "$output" "DRY-RUN update: lake update"
assert_contains "$output" "DRY-RUN build CabolBlaster.Spec: lake build CabolBlaster.Spec"
assert_contains "$output" "DRY-RUN build CabolBlaster.Obligations: lake build CabolBlaster.Obligations"
assert_contains "$output" "DRY-RUN build CabolBlaster.Theorems: lake build CabolBlaster.Theorems"

override_output=$("$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics)
assert_contains "$override_output" "DRY-RUN update: lake update"
assert_contains "$override_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

bad_project="$tmpdir/bad-project"
mkdir -p "$bad_project"
cat > "$bad_project/manifest.json" <<'JSON'
{
  "lean": {}
}
JSON

if BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$bad_project" >"$tmpdir/bad.out" 2>&1; then
  fail "runner accepted a manifest without lean.buildTargets"
fi
bad_output=$(cat "$tmpdir/bad.out")
assert_contains "$bad_output" "manifest lean.buildTargets is missing or empty"

echo -e "${GREEN}✓ CABOL Blaster manifest runner${NC}"
