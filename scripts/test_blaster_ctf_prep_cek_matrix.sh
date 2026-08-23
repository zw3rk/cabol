#!/usr/bin/env bash
# Run the recorded 24-case prepared-CEK product matrix with exact profiles.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DRIVER=${BLASTER_CTF_MATRIX_DRIVER:-"$SCRIPT_DIR/test_blaster_ctf_strict.sh"}

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ -x "$DRIVER" ] || fail "CTF matrix driver is not executable: $DRIVER"

run_case() {
  local label=$1
  local profile=$2
  local cap=$3
  local started
  local finished
  local status

  started=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  printf 'prepared-CEK matrix start: case=%s profile=%s cap=%ss at=%s\n' \
    "$label" "$profile" "$cap" "$started" >&2

  set +e
  case "$profile" in
    plain)
      env -u BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES \
          -u BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY \
        BLASTER_CTF_CASES="$label" \
        BLASTER_LAKE_REUSE=0 \
        BLASTER_LAKE_PREP_CEK=1 \
        BLASTER_LAKE_TIMEOUT_SECONDS="$cap" \
        "$DRIVER"
      status=$?
      ;;
    legacy-list)
      env -u BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY \
        BLASTER_CTF_CASES="$label" \
        BLASTER_LAKE_REUSE=0 \
        BLASTER_LAKE_PREP_CEK=1 \
        BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
        BLASTER_LAKE_TIMEOUT_SECONDS="$cap" \
        "$DRIVER"
      status=$?
      ;;
    legacy-list-data-only)
      BLASTER_CTF_CASES="$label" \
      BLASTER_LAKE_REUSE=0 \
      BLASTER_LAKE_PREP_CEK=1 \
      BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
      BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY=1 \
      BLASTER_LAKE_TIMEOUT_SECONDS="$cap" \
        "$DRIVER"
      status=$?
      ;;
    *)
      set -e
      fail "unknown prepared-CEK matrix profile: $profile"
      ;;
  esac
  set -e

  finished=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  printf 'prepared-CEK matrix finish: case=%s profile=%s cap=%ss status=%s at=%s\n' \
    "$label" "$profile" "$cap" "$status" "$finished" >&2
  [ "$status" -eq 0 ] || exit "$status"
}

while IFS='|' read -r label profile cap; do
  [ -n "$label" ] || continue
  run_case "$label" "$profile" "$cap"
done <<'MATRIX'
ctf-01-sell-nft|plain|1200
ctf-02-vesting|plain|1200
ctf-03-multisig-treasury|plain|1200
ctf-04-tipjar|plain|1200
ctf-05-purchase-offer|plain|1200
ctf-06-tipjar-v2|legacy-list|1200
ctf-07-multisig-treasury-v2|legacy-list|3600
ctf-08-lending|plain|1200
ctf-09-multisig-treasury-v3|legacy-list|1200
ctf-10-king-of-cardano|plain|1200
bank-00-core-invariant|plain|1200
bank-01-deposit|plain|1200
bank-02-mutual-exclusion|plain|1200
bank-03-increase-balance|plain|1200
bank-04-lifecycle|legacy-list-data-only|1200
bank-05-misconfiguration|plain|1200
bank-06-free-mint|plain|1200
bank-07-no-mint-no-problem|plain|1200
bank-08-self-collision|plain|1200
bank-09-twin-bank|plain|1200
bank-10-transfer|plain|1200
bank-11-cheques|plain|1200
bank-12-free-pass|plain|1200
bank-13-almost-there|plain|3600
MATRIX

printf '✓ exact 24-case prepared-CEK matrix complete\n'
