#!/usr/bin/env bash
# Generate a CIP-0171 source-verification manifest and sanity-check
# both the JSON surface and uplx compatibility when uplx is available.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

CABOL=${CABOL:-_build/install/default/bin/cabol}
if [ ! -x "$CABOL" ]; then
  echo -e "${RED}cabol exe not found at $CABOL; run 'dune build' first${NC}" >&2
  exit 1
fi

UPLX=${UPLX:-}
if [ -z "$UPLX" ]; then
  if [ -x ../pluc-claude-code/bin/uplx ]; then
    UPLX=../pluc-claude-code/bin/uplx
  elif [ -x ../pluc-claude-code/uplx ]; then
    UPLX=../pluc-claude-code/uplx
  elif [ -x ../pluc-claude-code/result/bin/uplx ]; then
    UPLX=../pluc-claude-code/result/bin/uplx
  else
    UPLX=$(command -v uplx 2>/dev/null || true)
  fi
fi

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

src="test/contracts/always_accept.cabol"
manifest="$TMPDIR/always_accept.cip171.json"
metadata="$TMPDIR/always_accept.metadata.cbor.hex"
inspect="$TMPDIR/always_accept.inspect.json"

commit_hash="0123456789abcdef0123456789abcdef01234567"
source_url="https://github.com/zw3rk/cabol"
source_path="test/contracts/always_accept.cabol"
compiler_version="cabol-test-0.1.0"

"$CABOL" cip171 "$src" \
  --source-url "$source_url" \
  --commit-hash "$commit_hash" \
  --source-path "$source_path" \
  --compiler-version "$compiler_version" \
  -o "$manifest"

for expected in \
  '"constructorId": 6' \
  '"compiler": "CABOL"' \
  "\"sourceUrl\": \"$source_url\"" \
  "\"commitHash\": \"$commit_hash\"" \
  "\"sourcePath\": \"$source_path\"" \
  "\"compilerVersion\": \"$compiler_version\""
do
  if ! grep -q "$expected" "$manifest"; then
    echo -e "${RED}missing manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ manifest JSON${NC}"

if [ -z "$UPLX" ]; then
  echo -e "${YELLOW}⚠ uplx not found; skipped CIP-0171 metadata encode compatibility${NC}"
  exit 0
fi

"$UPLX" cip171 encode "$manifest" --out "$metadata"

metadata_hex=$(tr -d '[:space:]' < "$metadata")
case "$metadata_hex" in
  a11907c0*) ;;
  *)
    echo -e "${RED}encoded metadata does not start with label-1984 CBOR map${NC}" >&2
    echo "$metadata_hex" >&2
    exit 1
    ;;
esac

"$UPLX" cip171 inspect "$metadata" --out "$inspect"

for expected in \
  '"constructor":6' \
  '"bytes":"68747470733a2f2f6769746875622e636f6d2f7a7733726b2f6361626f6c"' \
  '"bytes":"6361626f6c2d746573742d302e312e30"'
do
  if ! grep -q "$expected" "$inspect"; then
    echo -e "${RED}missing inspected CIP-0171 datum field:${NC} $expected" >&2
    sed 's/^/  /' "$inspect" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ uplx cip171 encode/inspect${NC}"
