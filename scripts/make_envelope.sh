#!/usr/bin/env bash
# make_envelope.sh — Convert flat-encoded UPLC to cardano-cli JSON text envelope
#
# Usage: make_envelope.sh <file.flat> [description] [plutus-version]
#
# Takes flat-encoded UPLC bytes (from `pluc --echo --output-format flat`) and
# produces a JSON text envelope suitable for cardano-cli on stdout.
#
# The output format matches what cardano-cli expects:
#   {
#     "type": "PlutusScriptV3",
#     "description": "<description>",
#     "cborHex": "<double-cbor-wrapped-hex>"
#   }
#
# Arguments:
#   file.flat        Flat-encoded UPLC binary file
#   description      Optional description (default: empty string)
#   plutus-version   Plutus version: 1, 2, or 3 (default: 3)
#
# The cborHex is double-CBOR wrapped: the flat bytes are encoded as a CBOR
# bytestring, then that entire encoding is wrapped in another CBOR bytestring.
# This is the format cardano-cli / cardano-node expects for script envelopes.
#
# Example:
#   pluc --echo --output-format flat vesting.uplc > vesting.flat
#   ./scripts/make_envelope.sh vesting.flat "SIMPLE-VESTING" 3 > vesting.plutus
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

# --- Argument parsing ---

if [ $# -lt 1 ] || [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
  echo "Usage: make_envelope.sh <file.flat> [description] [plutus-version]" >&2
  echo "" >&2
  echo "  file.flat        Flat-encoded UPLC binary file" >&2
  echo "  description      Optional description (default: \"\")" >&2
  echo "  plutus-version   1, 2, or 3 (default: 3)" >&2
  echo "" >&2
  echo "Outputs JSON text envelope to stdout." >&2
  exit 1
fi

FLAT_FILE="$1"
DESCRIPTION="${2:-}"
PLUTUS_VERSION="${3:-3}"

if [ ! -f "$FLAT_FILE" ]; then
  echo "Error: file not found: $FLAT_FILE" >&2
  exit 1
fi

case "$PLUTUS_VERSION" in
  1) TYPE="PlutusScriptV1" ;;
  2) TYPE="PlutusScriptV2" ;;
  3) TYPE="PlutusScriptV3" ;;
  *)
    echo "Error: plutus-version must be 1, 2, or 3 (got: $PLUTUS_VERSION)" >&2
    exit 1
    ;;
esac

# --- CBOR bytestring encoding ---
#
# CBOR major type 2 (byte string) encoding:
#   len < 24:         single byte  0x40 | len
#   24 <= len < 256:  two bytes    0x58, len (1 byte)
#   256 <= len < 64K: three bytes  0x59, len (2 bytes, big-endian)
#   64K <= len < 4G:  five bytes   0x5a, len (4 bytes, big-endian)
#
# Returns the CBOR header as hex string.
cbor_bs_header() {
  local len=$1
  if [ "$len" -lt 24 ]; then
    printf '%02x' $((0x40 + len))
  elif [ "$len" -lt 256 ]; then
    printf '58%02x' "$len"
  elif [ "$len" -lt 65536 ]; then
    printf '59%04x' "$len"
  else
    printf '5a%08x' "$len"
  fi
}

# --- Build the double-CBOR wrapped hex ---

# Read the flat binary as hex (single line, no whitespace)
FLAT_HEX=$(xxd -p -c 99999 "$FLAT_FILE" | tr -d '\n')
FLAT_LEN=$(wc -c < "$FLAT_FILE" | tr -d ' ')

# Inner wrapping: CBOR bytestring of the flat bytes
INNER_HEADER=$(cbor_bs_header "$FLAT_LEN")
INNER_HEX="${INNER_HEADER}${FLAT_HEX}"

# Calculate inner byte length (hex chars / 2)
INNER_BYTE_LEN=$(( ${#INNER_HEX} / 2 ))

# Outer wrapping: CBOR bytestring of the inner encoding
OUTER_HEADER=$(cbor_bs_header "$INNER_BYTE_LEN")
CBOR_HEX="${OUTER_HEADER}${INNER_HEX}"

# --- Output JSON text envelope ---

# Use printf to avoid jq dependency for this simple structure.
# DEF-G-11: the description comes from argv, so escape the two characters
# JSON requires and reject control characters rather than emitting a
# malformed envelope.
if printf '%s' "$DESCRIPTION" | LC_ALL=C grep -q '[^ -~]'; then
  echo "make_envelope.sh: description contains control or non-ASCII characters; refusing" >&2
  exit 1
fi
DESCRIPTION_JSON=$(printf '%s' "$DESCRIPTION" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
printf '{\n'
printf '    "type": "%s",\n' "$TYPE"
printf '    "description": "%s",\n' "$DESCRIPTION_JSON"
printf '    "cborHex": "%s"\n' "$CBOR_HEX"
printf '}\n'
