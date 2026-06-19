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
    "rootTarget": "CabolBlaster",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ]
  }
}
JSON

output=$(BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$project")
assert_contains "$output" "DRY-RUN update: lake update"
assert_contains "$output" "DRY-RUN build CabolBlaster.Spec: lake build CabolBlaster.Spec"
assert_contains "$output" "DRY-RUN build CabolBlaster.Obligations: lake build CabolBlaster.Obligations"
assert_contains "$output" "DRY-RUN build CabolBlaster.Theorems: lake build CabolBlaster.Theorems"
assert_contains "$output" "DRY-RUN build CabolBlaster.Optimize: lake build CabolBlaster.Optimize"

override_output=$("$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics)
assert_contains "$override_output" "DRY-RUN update: lake update"
assert_contains "$override_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

root_output=$("$RUNNER" --dry-run "$project" CabolBlaster)
assert_contains "$root_output" "DRY-RUN update: lake update"
assert_contains "$root_output" "DRY-RUN build CabolBlaster: lake build CabolBlaster"

fakebin="$tmpdir/fakebin"
mkdir -p "$fakebin"
cat > "$fakebin/nix" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$NIX_LOG"
SH
cat > "$fakebin/lake" <<'SH'
#!/usr/bin/env bash
echo "ambient lake should not be used when USE_NIX_LAKE=1" >&2
exit 42
SH
chmod +x "$fakebin/nix" "$fakebin/lake"

nix_output=$(USE_NIX_LAKE=1 \
  BLASTER_LAKE_REUSE=0 \
  PATH="$fakebin:$PATH" \
  NIX_LOG="$tmpdir/nix.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$nix_output" "using flake dev shell for Blaster Lake via USE_NIX_LAKE"
assert_contains "$nix_output" "Blaster manifest Lake targets complete:"
assert_contains "$nix_output" "CabolBlaster.Diagnostics"
nix_log=$(cat "$tmpdir/nix.log")
assert_contains "$nix_log" "develop $REPO_ROOT --command lake update"
assert_contains "$nix_log" "develop $REPO_ROOT --command lake build CabolBlaster.Diagnostics"
if [[ "$nix_output" == *"ambient lake should not be used"* ]]; then
  fail "runner used ambient lake despite USE_NIX_LAKE=1"
fi

if "$RUNNER" --dry-run "$project" CabolBlaster.Unknown >"$tmpdir/unknown.out" 2>&1; then
  fail "runner accepted an undeclared target override"
fi
unknown_output=$(cat "$tmpdir/unknown.out")
assert_contains "$unknown_output" "Blaster Lake target is not declared by manifest:"
assert_contains "$unknown_output" "CabolBlaster.Unknown"
assert_contains "$unknown_output" "allowed targets: CabolBlaster.Spec CabolBlaster.Obligations CabolBlaster.Theorems CabolBlaster.Diagnostics CabolBlaster.Optimize CabolBlaster"

extra_output=$(BLASTER_ALLOW_EXTRA_TARGETS=1 "$RUNNER" --dry-run "$project" CabolBlaster.Unknown)
assert_contains "$extra_output" "DRY-RUN build CabolBlaster.Unknown: lake build CabolBlaster.Unknown"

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

invalid_project="$tmpdir/invalid-project"
mkdir -p "$invalid_project"
printf '{bad json\n' > "$invalid_project/manifest.json"

if BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$invalid_project" >"$tmpdir/invalid.out" 2>&1; then
  fail "runner accepted invalid manifest JSON"
fi
invalid_output=$(cat "$tmpdir/invalid.out")
assert_contains "$invalid_output" "invalid Blaster manifest JSON:"
if [[ "$invalid_output" == *"Traceback"* ]]; then
  fail "runner printed a Python traceback for invalid manifest JSON"
fi
if [[ "$invalid_output" == *"no Blaster Lake targets selected"* ]]; then
  fail "runner hid invalid manifest JSON behind an empty-target error"
fi

echo -e "${GREEN}✓ CABOL Blaster manifest runner${NC}"
