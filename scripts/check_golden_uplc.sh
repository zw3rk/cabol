#!/usr/bin/env bash
# Recompile every CABOL source that has a matching test/golden/*.uplc and
# fail on the first corpus mismatch. This is the H6 gate: the 114-file
# golden UPLC set is not covered by sourcemap goldens or dune @runtest.
#
# Sources are resolved as:
#   1. test/contracts/<name>.cabol
#   2. the first examples/**/<name>.cabol
# Goldens without a source are reported as SKIP (they cannot be recompiled).
# A compile failure of a sourced golden, or a UPLC diff, is FAIL.
#
# Optional: CABOL_GOLDEN_LIMIT=N compiles at most N sourced goldens (still
# fails on any mismatch in that prefix). Default is the full corpus.
# Optional: CABOL_GOLDEN_UPDATE=1 rewrites mismatched goldens after a
# successful compile (does not write on compile failure).

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

GOLDEN_DIR="test/golden"
CABOL_BIN="${CABOL_BIN:-_build/default/src/cabol.exe}"

if [ ! -x "$CABOL_BIN" ]; then
  echo "Building CABOL compiler..."
  dune build src/cabol.exe
  CABOL_BIN="_build/default/src/cabol.exe"
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cabol-golden-uplc.XXXXXX")"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

find_source() {
  local name="$1"
  if [ -f "test/contracts/${name}.cabol" ]; then
    printf '%s\n' "test/contracts/${name}.cabol"
    return 0
  fi
  local found
  found="$(find examples -name "${name}.cabol" 2>/dev/null | head -n 1 || true)"
  if [ -n "$found" ]; then
    printf '%s\n' "$found"
    return 0
  fi
  return 1
}

TOTAL=0
PASSED=0
FAILED=0
SKIPPED=0
COMPILED=0
LIMIT="${CABOL_GOLDEN_LIMIT:-}"

echo
echo "Golden UPLC recompile+diff"
echo "=========================="
echo

for golden in "$GOLDEN_DIR"/*.uplc; do
  [ -f "$golden" ] || continue
  TOTAL=$((TOTAL + 1))
  name="$(basename "$golden" .uplc)"

  src=""
  if src="$(find_source "$name")"; then
    :
  else
    echo -e "${YELLOW}SKIP${NC} $name - no matching .cabol source"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  if [ -n "$LIMIT" ] && [ "$COMPILED" -ge "$LIMIT" ]; then
    echo -e "${YELLOW}SKIP${NC} $name - CABOL_GOLDEN_LIMIT=$LIMIT reached"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  COMPILED=$((COMPILED + 1))
  out="$TMP_DIR/${name}.uplc"
  err="$TMP_DIR/${name}.err"
  if ! "$CABOL_BIN" compile -I copybooks -o "$out" "$src" \
       >"$TMP_DIR/${name}.stdout" 2>"$err"; then
    echo -e "${RED}FAIL${NC} $name - compilation failed (golden exists)"
    echo "  source: $src"
    sed -n '1,12p' "$err" | sed 's/^/  /'
    FAILED=$((FAILED + 1))
    continue
  fi

  if [ ! -f "$out" ]; then
    echo -e "${RED}FAIL${NC} $name - compile exited 0 but wrote no UPLC"
    FAILED=$((FAILED + 1))
    continue
  fi

  if diff -q "$out" "$golden" >/dev/null; then
    echo -e "${GREEN}PASS${NC} $name"
    PASSED=$((PASSED + 1))
  elif [ "${CABOL_GOLDEN_UPDATE:-}" = "1" ]; then
    cp "$out" "$golden"
    echo -e "${GREEN}UPDATE${NC} $name"
    PASSED=$((PASSED + 1))
  else
    echo -e "${RED}FAIL${NC} $name - UPLC differs from golden"
    echo "  source: $src"
    echo "  golden: $golden"
    diff -u "$golden" "$out" | head -n 20 | sed 's/^/  /' || true
    FAILED=$((FAILED + 1))
  fi
done

echo
echo "=========================="
echo "Golden UPLC summary:"
echo "  Goldens: $TOTAL"
echo -e "  Passed:  ${GREEN}$PASSED${NC}"
echo -e "  Failed:  ${RED}$FAILED${NC}"
echo -e "  Skipped: ${YELLOW}$SKIPPED${NC}"
echo

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
if [ "$PASSED" -eq 0 ]; then
  echo "error: golden UPLC gate compiled nothing" >&2
  exit 1
fi
exit 0
