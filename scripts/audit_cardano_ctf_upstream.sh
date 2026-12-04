#!/usr/bin/env bash
# Fetch the public Invariant-0 Cardano CTF corpus and run the CABOL
# transcription audit against that upstream folder list.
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

CARDANO_CTF_REPO=${CARDANO_CTF_REPO:-https://github.com/Invariant-0/cardano-ctf.git}
CARDANO_CTF_REF=${CARDANO_CTF_REF:-}
CARDANO_CTF_KEEP_TMP=${CARDANO_CTF_KEEP_TMP:-0}
GIT=${GIT:-$(command -v git 2>/dev/null || true)}

if [ -z "$GIT" ]; then
  echo -e "${RED}git not found; cannot fetch Cardano CTF upstream corpus${NC}" >&2
  exit 1
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-cardano-ctf.XXXXXX")
cleanup() {
  if [ "$CARDANO_CTF_KEEP_TMP" = "1" ] || [ "$CARDANO_CTF_KEEP_TMP" = "true" ]; then
    echo -e "${YELLOW}kept Cardano CTF checkout:${NC} $tmpdir" >&2
  else
    rm -rf "$tmpdir"
  fi
}
trap cleanup EXIT

checkout="$tmpdir/cardano-ctf"

if [ -n "$CARDANO_CTF_REF" ]; then
  GIT_TERMINAL_PROMPT=0 "$GIT" clone "$CARDANO_CTF_REPO" "$checkout"
  "$GIT" -C "$checkout" checkout "$CARDANO_CTF_REF"
else
  GIT_TERMINAL_PROMPT=0 "$GIT" clone --depth 1 "$CARDANO_CTF_REPO" "$checkout"
fi

CARDANO_CTF_DIR="$checkout" "$REPO_ROOT/scripts/audit_cardano_ctf_corpus.sh"

echo -e "${GREEN}✓ audited CABOL CTF transcriptions against upstream:${NC} $CARDANO_CTF_REPO"
