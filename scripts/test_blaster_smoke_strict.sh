#!/usr/bin/env bash
# Strict Blaster smoke proof: generate a small validator-backed
# predicate theorem project and require Lake to prove it through the
# repository flake.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

if [ -n "${CABOL:-}" ]; then
  :
elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
  CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
  CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
else
  echo -e "${RED}cabol exe not found; run 'dune build' first${NC}" >&2
  exit 1
fi

if [ ! -x "$CABOL" ]; then
  echo -e "${RED}cabol exe not executable at $CABOL${NC}" >&2
  exit 1
fi

LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}
BLASTER_LAKE_TIMEOUT_SECONDS=${BLASTER_LAKE_TIMEOUT_SECONDS:-1200}
BLASTER_SMOKE_CASES=${BLASTER_SMOKE_CASES:-all}
LAKE_CMD=()
if [ -n "$LAKE" ]; then
  if [ ! -x "$LAKE" ] && ! command -v "$LAKE" >/dev/null 2>&1; then
    echo -e "${RED}lake executable not found:${NC} $LAKE" >&2
    exit 1
  fi
  LAKE_CMD=("$LAKE")
elif command -v nix >/dev/null 2>&1; then
  LAKE_CMD=(nix develop "$REPO_ROOT" --command lake)
  echo -e "${YELLOW}lake not found on PATH; using flake dev shell via nix develop${NC}" >&2
else
  echo -e "${RED}lake not found and nix fallback unavailable; strict Blaster smoke proof cannot run${NC}" >&2
  exit 1
fi

run_lake() {
  local label=$1
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "${BLASTER_LAKE_TIMEOUT_SECONDS}s" "$@"
    local status=$?
    if [ "$status" -eq 124 ]; then
      echo -e "${RED}Blaster Lake ${label} timed out after ${BLASTER_LAKE_TIMEOUT_SECONDS}s:${NC} $*" >&2
    fi
    return "$status"
  fi

  echo -e "${YELLOW}timeout not found; running Blaster Lake ${label} without wall-clock limit${NC}" >&2
  "$@"
}

case_requested() {
  local label=$1
  local requested
  local requested_case

  if [ "$BLASTER_SMOKE_CASES" = "all" ]; then
    return 0
  fi

  IFS=',' read -r -a requested <<< "$BLASTER_SMOKE_CASES"
  for requested_case in "${requested[@]}"; do
    if [ "$requested_case" = "$label" ]; then
      return 0
    fi
  done

  return 1
}

ran_case=0

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

build_smoke() {
  local label=$1
  local src=$2
  local artifact=$3
  local project=$4

  if ! case_requested "$label"; then
    return 0
  fi
  ran_case=1

  "$CABOL" compile "$src" -o "$TMPDIR/$artifact.uplc" \
    --blaster "$project" \
    --blaster-prep-fuel 10000 \
    --blaster-solver-timeout 3 >/dev/null

  (
    cd "$project"
    run_lake "$label update" "${LAKE_CMD[@]}" update
    run_lake "$label build CabolBlaster.Prepared" "${LAKE_CMD[@]}" build CabolBlaster.Prepared
    run_lake "$label build CabolBlaster.Obligations" "${LAKE_CMD[@]}" build CabolBlaster.Obligations
    run_lake "$label build CabolBlaster.Theorems" "${LAKE_CMD[@]}" build CabolBlaster.Theorems
    run_lake "$label build CabolBlaster.Diagnostics" "${LAKE_CMD[@]}" build CabolBlaster.Diagnostics
  )
}

build_smoke \
  "deadline-accepts" \
  "$REPO_ROOT/test/contracts/blaster_deadline_accepts_theorem_test.cabol" \
  "blaster_deadline_accepts_theorem_test" \
  "$TMPDIR/blaster-deadline-smoke"

build_smoke \
  "redeemer-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol" \
  "blaster_redeemer_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-tag-smoke"

build_smoke \
  "redeemer-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-tag-smoke"

build_smoke \
  "redeemer-field-equals-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_equals_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_equals_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-equals-smoke"

if [ "$ran_case" -eq 0 ]; then
  echo -e "${RED}no strict Blaster smoke cases matched:${NC} $BLASTER_SMOKE_CASES" >&2
  echo "known cases: deadline-accepts,redeemer-tag-accepts,redeemer-field-tag-accepts,redeemer-field-equals-accepts" >&2
  exit 1
fi

echo -e "${GREEN}✓ strict Blaster predicate theorem proof builds${NC}"
