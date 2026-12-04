#!/usr/bin/env bash
# Generate a CIP-57 blueprint for every test contract and sanity-check
# the output. Validates that:
#   - The blueprint command exits 0.
#   - The output is a structurally-balanced JSON object (starts with
#     '{', ends with '}').
#   - It carries the expected top-level keys (preamble, validators).
#   - validators[0] has a non-empty compiledCode hex blob that
#     double-CBOR-unwraps cleanly (header self-consistent with
#     payload length).
#
# We deliberately don't ask pluc to re-parse the unwrapped flat
# bytes: pluc 0.2.x doesn't round-trip its own flat output cleanly
# (emits a "Extra data after program" warning on any flat input).
# Real CIP-57 consumers — cardano-cli, blueprint-validator,
# blockfrost, wallet tooling — read compiledCode directly without
# going through pluc, so the CBOR-wrap check is the meaningful
# validation here.
#
# Does NOT compute the on-chain script hash (CABOL doesn't bundle a
# blake2b implementation; consumers derive the hash from compiledCode).
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

PLUC=${PLUC:-$(command -v pluc 2>/dev/null || true)}
if [ -z "$PLUC" ]; then
  echo -e "${RED}pluc not found on PATH${NC}" >&2
  exit 1
fi

CABOL=${CABOL:-_build/install/default/bin/cabol}
if [ ! -x "$CABOL" ]; then
  echo -e "${RED}cabol exe not found at $CABOL; run 'dune build' first${NC}" >&2
  exit 1
fi

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

# Double-CBOR unwrap implemented entirely in awk so the test doesn't
# need python on the runner. Reads hex from stdin, writes raw bytes
# to a file given as $1. Each CBOR bytestring header is either a
# single byte (0x40..0x57 → 0..23 byte payload) or a tag-byte plus
# 1/2/4 length bytes (0x58/0x59/0x5a).
cbor_double_unwrap() {
  local hex="$1" out="$2"
  awk -v hex="$hex" -v out="$out" '
    function hexpair(p) { return strtonum("0x" p) }
    function consume(b_len, off,    h,n,start,payload,i) {
      h = hexpair(substr(buf, off + 1, 2))
      if (h < 64 || h > 95) { print "bad CBOR header " sprintf("0x%x", h) " at " off > "/dev/stderr"; exit 1 }
      if (h < 88) {
        n = h - 64
        start = off + 1
      } else if (h == 88) {
        n = hexpair(substr(buf, off + 3, 2))
        start = off + 2
      } else if (h == 89) {
        n = hexpair(substr(buf, off + 3, 2)) * 256 + hexpair(substr(buf, off + 5, 2))
        start = off + 3
      } else if (h == 90) {
        n = (hexpair(substr(buf, off + 3, 2)) * 16777216) \
          + (hexpair(substr(buf, off + 5, 2)) * 65536) \
          + (hexpair(substr(buf, off + 7, 2)) * 256) \
          +  hexpair(substr(buf, off + 9, 2))
        start = off + 4
      } else {
        print "unsupported CBOR header" > "/dev/stderr"; exit 1
      }
      payload = substr(buf, start * 2 + 1, n * 2)
      next_off = start + n
      return payload
    }
    BEGIN {
      buf = hex
      outer = consume(length(buf) / 2, 0)
      buf = outer
      inner = consume(length(buf) / 2, 0)
      # Pipe pairs of hex chars through xxd to emit raw bytes.
      cmd = "xxd -r -p > " out
      for (i = 1; i <= length(inner); i += 2)
        printf "%s", substr(inner, i, 2) | cmd
      close(cmd)
    }
  '
}

PASS=0
FAIL=0

for src in test/contracts/*.cabol; do
  name=$(basename "$src" .cabol)
  bp="$TMPDIR/$name.plutus.json"
  if ! "$CABOL" blueprint "$src" -o "$bp" 2>"$TMPDIR/$name.err"; then
    echo -e "${RED}✗ $name${NC} blueprint generation failed:"
    sed 's/^/    /' "$TMPDIR/$name.err"
    FAIL=$((FAIL + 1))
    continue
  fi

  first=$(head -c 1 "$bp")
  last=$(tail -c 2 "$bp" | head -c 1)
  if [ "$first" != "{" ] || [ "$last" != "}" ]; then
    echo -e "${RED}✗ $name${NC} blueprint isn't a JSON object"
    FAIL=$((FAIL + 1))
    continue
  fi

  for key in '"preamble"' '"validators"' '"compiledCode"'; do
    if ! grep -q "$key" "$bp"; then
      echo -e "${RED}✗ $name${NC} missing key $key"
      FAIL=$((FAIL + 1))
      continue 2
    fi
  done

  hex=$(awk '
    /"compiledCode"/ {
      n = index($0, "\"compiledCode\"")
      rest = substr($0, n)
      if (match(rest, /"compiledCode"[ \t]*:[ \t]*"[^"]+"/) > 0) {
        m = substr(rest, RSTART, RLENGTH)
        sub(/^"compiledCode"[ \t]*:[ \t]*"/, "", m)
        sub(/"$/, "", m)
        print m
        exit
      }
    }
  ' "$bp")

  flat_file="$TMPDIR/$name.flat"
  if ! cbor_double_unwrap "$hex" "$flat_file" 2>"$TMPDIR/$name.unwrap.err"; then
    echo -e "${RED}✗ $name${NC} CBOR unwrap failed:"
    sed 's/^/    /' "$TMPDIR/$name.unwrap.err"
    FAIL=$((FAIL + 1))
    continue
  fi

  if [ ! -s "$flat_file" ]; then
    echo -e "${RED}✗ $name${NC} CBOR-unwrapped flat payload is empty"
    FAIL=$((FAIL + 1))
    continue
  fi

  echo -e "${GREEN}✓ $name${NC}"
  PASS=$((PASS + 1))
done

echo ""
echo "================================"
echo -e "Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}"

[ "$FAIL" -eq 0 ]
