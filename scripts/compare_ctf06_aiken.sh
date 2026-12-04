#!/usr/bin/env bash
# Compare CABOL CTF-06 UPLC metrics against the upstream Aiken validator.
#
# Real mode:
#   scripts/compare_ctf06_aiken.sh
#   CARDANO_CTF_DIR=/path/to/cardano-ctf scripts/compare_ctf06_aiken.sh
#   OUTPUT_DIR=comparison/ctf06 scripts/compare_ctf06_aiken.sh
#   AIKEN_SKIP_BUILD=1 CARDANO_CTF_DIR=/path/to/cardano-ctf \
#     scripts/compare_ctf06_aiken.sh
#
# Fixture mode for tests:
#   CABOL_UPLC=/path/cabol.uplc AIKEN_UPLC=/path/aiken.uplc \
#     scripts/compare_ctf06_aiken.sh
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

CTF06_LOCAL=${CTF06_LOCAL:-"$REPO_ROOT/test/contracts/ctf_06_tipjar_v2_token_bloat_defect.cabol"}
TMP_ROOT=${TMPDIR:-/tmp}
OUTPUT_DIR=${OUTPUT_DIR:-"${TMP_ROOT%/}/cabol-ctf06-compare"}
CARDANO_CTF_URL=${CARDANO_CTF_URL:-"https://github.com/Invariant-0/cardano-ctf.git"}
CARDANO_CTF_REF=${CARDANO_CTF_REF:-"main"}
AIKEN=${AIKEN:-"nix run nixpkgs#aiken --"}
AIKEN_VALIDATOR_TITLE=${AIKEN_VALIDATOR_TITLE:-"tipjar.tipjar"}
PLUC=${PLUC:-$(command -v pluc 2>/dev/null || true)}

fail() {
  echo -e "${RED}$*${NC}" >&2
  exit 1
}

truthy() {
  case "${1:-}" in
    1|true|TRUE|yes|YES|on|ON) return 0 ;;
    *) return 1 ;;
  esac
}

metric_bytes() {
  wc -c < "$1" | tr -d ' '
}

metric_lines() {
  awk 'END { print NR }' "$1"
}

metric_builtins() {
  awk '
    {
      line = $0
      while (match(line, /builtin [A-Za-z0-9_]*/)) {
        count++
        line = substr(line, RSTART + RLENGTH)
      }
    }
    END { print count + 0 }
  ' "$1"
}

metric_flat_bytes() {
  if [ -z "$PLUC" ]; then
    printf 'n/a\n'
    return 0
  fi

  local bytes
  if bytes=$("$PLUC" --echo --output-format flat "$1" 2>/dev/null | wc -c | tr -d ' '); then
    printf '%s\n' "$bytes"
  else
    printf 'n/a\n'
  fi
}

print_metric_row() {
  local label=$1
  local path=$2
  [ -s "$path" ] || fail "UPLC artifact missing or empty: $path"
  printf '%-14s %10s %8s %9s %11s  %s\n' \
    "$label" \
    "$(metric_bytes "$path")" \
    "$(metric_lines "$path")" \
    "$(metric_builtins "$path")" \
    "$(metric_flat_bytes "$path")" \
    "$path"
}

print_metrics() {
  local cabol_uplc=$1
  local aiken_uplc=$2
  printf '%-14s %10s %8s %9s %11s  %s\n' \
    "artifact" "text_bytes" "lines" "builtins" "flat_bytes" "path"
  print_metric_row "CABOL-CTF-06" "$cabol_uplc"
  print_metric_row "Aiken-CTF-06" "$aiken_uplc"
}

resolve_cabol() {
  if [ -n "${CABOL:-}" ]; then
    command -v "$CABOL" >/dev/null 2>&1 || [ -x "$CABOL" ] ||
      fail "CABOL command not found or executable: $CABOL"
    printf '%s\n' "$CABOL"
    return 0
  fi

  if [ ! -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    (cd "$REPO_ROOT" && dune build src/cabol.exe)
  fi
  printf '%s\n' "$REPO_ROOT/_build/default/src/cabol.exe"
}

ensure_ctf_checkout() {
  if [ -n "${CARDANO_CTF_DIR:-}" ]; then
    [ -d "$CARDANO_CTF_DIR/06_tipjar_v2" ] ||
      fail "CARDANO_CTF_DIR does not contain 06_tipjar_v2: $CARDANO_CTF_DIR"
    printf '%s\n' "$CARDANO_CTF_DIR"
    return 0
  fi

  command -v git >/dev/null 2>&1 || fail "git is required when CARDANO_CTF_DIR is not set"
  local checkout="$OUTPUT_DIR/cardano-ctf"
  if [ ! -d "$checkout/.git" ]; then
    mkdir -p "$OUTPUT_DIR"
    git clone --depth 1 --branch "$CARDANO_CTF_REF" "$CARDANO_CTF_URL" "$checkout"
  else
    (cd "$checkout" && git fetch --depth 1 origin "$CARDANO_CTF_REF" && git checkout FETCH_HEAD)
  fi
  printf '%s\n' "$checkout"
}

compile_cabol() {
  local out=$1
  local cabol
  cabol=$(resolve_cabol)
  [ -s "$CTF06_LOCAL" ] || fail "CABOL CTF-06 source missing: $CTF06_LOCAL"
  "$cabol" compile "$CTF06_LOCAL" -o "$out" -O 3
}

compile_aiken() {
  local ctf_dir=$1
  local out=$2
  local project="$ctf_dir/06_tipjar_v2"
  local blueprint="$project/plutus.json"
  local hex
  local tmp_hex

  [ -d "$project" ] || fail "Aiken CTF-06 project missing: $project"
  command -v jq >/dev/null 2>&1 || fail "jq is required to read Aiken plutus.json"

  if truthy "${AIKEN_SKIP_BUILD:-0}"; then
    echo -e "${YELLOW}AIKEN_SKIP_BUILD=1; using existing plutus.json:${NC} $blueprint" >&2
  else
    (cd "$project" && $AIKEN build)
  fi
  [ -s "$blueprint" ] || fail "Aiken build did not produce plutus.json: $blueprint"

  hex=$(jq -r --arg title "$AIKEN_VALIDATOR_TITLE" \
    '.validators[] | select(.title == $title) | .compiledCode' "$blueprint")
  if [ -z "$hex" ] || [ "$hex" = "null" ]; then
    echo -e "${YELLOW}available Aiken validator titles:${NC}" >&2
    jq -r '.validators[].title' "$blueprint" >&2 || true
    fail "Aiken validator not found in plutus.json: $AIKEN_VALIDATOR_TITLE"
  fi

  tmp_hex=$(mktemp)
  printf '%s\n' "$hex" > "$tmp_hex"
  if ! $AIKEN uplc decode --cbor --hex "$tmp_hex" > "$out"; then
    rm -f "$tmp_hex"
    fail "failed to decode Aiken compiledCode for $AIKEN_VALIDATOR_TITLE"
  fi
  rm -f "$tmp_hex"
}

if [ -n "${CABOL_UPLC:-}" ] || [ -n "${AIKEN_UPLC:-}" ]; then
  [ -n "${CABOL_UPLC:-}" ] && [ -n "${AIKEN_UPLC:-}" ] ||
    fail "CABOL_UPLC and AIKEN_UPLC must be set together"
  print_metrics "$CABOL_UPLC" "$AIKEN_UPLC"
  exit 0
fi

mkdir -p "$OUTPUT_DIR"
CABOL_OUT=${CABOL_OUT:-"$OUTPUT_DIR/ctf_06_tipjar_v2_cabol.uplc"}
AIKEN_OUT=${AIKEN_OUT:-"$OUTPUT_DIR/ctf_06_tipjar_v2_aiken.uplc"}

ctf_dir=$(ensure_ctf_checkout)
compile_cabol "$CABOL_OUT"
compile_aiken "$ctf_dir" "$AIKEN_OUT"

print_metrics "$CABOL_OUT" "$AIKEN_OUT"
echo -e "${GREEN}CTF-06 CABOL/Aiken comparison complete${NC}"
