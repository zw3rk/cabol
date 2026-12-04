#!/usr/bin/env bash
# Execute a prepared-CEK matrix using only explicit, sealed inputs.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ "$#" -ge 3 ] && [ "$#" -le 4 ] ||
  fail "usage: $0 MATRIX_TSV DRIVER REPO_ROOT [DRIVER_RECORD]"

matrix=$1
driver=$2
repo_root=$3
driver_record=${4:-}

[ -r "$matrix" ] || fail "matrix TSV is not readable: $matrix"
[ -x "$driver" ] || fail "matrix driver is not executable: $driver"
[ -x "$repo_root/_build/default/src/cabol.exe" ] ||
  fail "local cabol executable is missing: $repo_root/_build/default/src/cabol.exe"
[ -x "$repo_root/scripts/run_blaster_manifest.sh" ] ||
  fail "committed manifest runner is missing"
[ -n "${BLASTER_NIX_DEPS:-}" ] || fail "BLASTER_NIX_DEPS is required"
[ -n "${LAKE:-}" ] || fail "LAKE is required"
# Every matrix row targets CabolBlaster.Theorems, so every row is
# evidence-bearing: the pinned proof-tool identity must be present and its
# Lake must be the matching one (run_blaster_manifest.sh resolve_blaster_proof_tool).
[ -n "${BLASTER_NIX_PROOF_TOOLS:-}" ] || fail "BLASTER_NIX_PROOF_TOOLS is required"
[ "$LAKE" = "$BLASTER_NIX_PROOF_TOOLS/bin/lake" ] ||
  fail "LAKE must be \$BLASTER_NIX_PROOF_TOOLS/bin/lake for evidence-bearing matrix rows"

run_case() {
  local label=$1
  local profile=$2
  local cap=$3
  local started
  local finished
  local status
  local -a profile_env
  local -a driver_args

  case "$profile" in
    plain) profile_env=() ;;
    legacy-list)
      profile_env=(BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1)
      ;;
    legacy-list-data-only)
      profile_env=(
        BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1
        BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY=1
      )
      ;;
    *) fail "unknown prepared-CEK matrix profile: $profile" ;;
  esac
  case "$cap" in
    1200 | 3600) ;;
    *) fail "invalid prepared-CEK Lake cap for $label: $cap" ;;
  esac

  driver_args=()
  [ -z "$driver_record" ] || driver_args=("$driver_record")

  started=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  printf 'prepared-CEK matrix start: case=%s profile=%s cap=%ss at=%s\n' \
    "$label" "$profile" "$cap" "$started" >&2

  set +e
  env -i \
    PATH="$PATH" \
    HOME="${HOME:-/nonexistent}" \
    TMPDIR="${TMPDIR:-/tmp}" \
    BLASTER_NIX_DEPS="$BLASTER_NIX_DEPS" \
    BLASTER_NIX_PROOF_TOOLS="$BLASTER_NIX_PROOF_TOOLS" \
    LAKE="$LAKE" \
    CABOL="$repo_root/_build/default/src/cabol.exe" \
    BLASTER_MANIFEST_RUNNER="$repo_root/scripts/run_blaster_manifest.sh" \
    BLASTER_CTF_CASES="$label" \
    BLASTER_CTF_TARGETS=CabolBlaster.Prepared,CabolBlaster.Obligations,CabolBlaster.Theorems,CabolBlaster.Diagnostics \
    BLASTER_CTF_OPTIMIZATION_LEVEL=3 \
    BLASTER_CTF_PREP_FUEL=10000 \
    BLASTER_CTF_SOLVER_TIMEOUT=10 \
    BLASTER_CTF_KEEP_WORKDIR=0 \
    BLASTER_LAKE_REUSE=0 \
    BLASTER_LAKE_PREP_CEK=1 \
    BLASTER_LAKE_TIMEOUT_SECONDS="$cap" \
    "${profile_env[@]}" \
    "$driver" "${driver_args[@]}"
  status=$?
  set -e

  finished=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  printf 'prepared-CEK matrix finish: case=%s profile=%s cap=%ss status=%s at=%s\n' \
    "$label" "$profile" "$cap" "$status" "$finished" >&2
  [ "$status" -eq 0 ] || exit "$status"
}

rows=0
while IFS=$'\t' read -r label profile cap extra; do
  [ -n "$label" ] || continue
  [ -z "${extra:-}" ] || fail "matrix row has more than three columns: $label"
  run_case "$label" "$profile" "$cap"
  rows=$((rows + 1))
done < "$matrix"

[ "$rows" -eq 24 ] || fail "prepared-CEK matrix executed $rows rows, expected 24"
