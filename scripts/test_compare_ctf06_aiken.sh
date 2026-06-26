#!/usr/bin/env bash
# Validate CTF-06 CABOL/Aiken comparison script without network or Aiken.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRIPT="$REPO_ROOT/scripts/compare_ctf06_aiken.sh"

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

assert_file() {
  local path=$1
  [ -s "$path" ] || fail "expected non-empty file: $path"
}

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

cabol_fixture="$tmpdir/cabol.uplc"
aiken_fixture="$tmpdir/aiken.uplc"
cat > "$cabol_fixture" <<'UPLC'
(program 1.0.0
  [(builtin addInteger) (con integer 1) (con integer 2)])
UPLC
cat > "$aiken_fixture" <<'UPLC'
(program 1.0.0
  [(builtin equalsInteger) (con integer 1) (con integer 1)])
UPLC

fixture_output=$(CABOL_UPLC="$cabol_fixture" AIKEN_UPLC="$aiken_fixture" "$SCRIPT")
assert_contains "$fixture_output" "artifact"
assert_contains "$fixture_output" "CABOL-CTF-06"
assert_contains "$fixture_output" "Aiken-CTF-06"
assert_contains "$fixture_output" "$cabol_fixture"
assert_contains "$fixture_output" "$aiken_fixture"

ctf_dir="$tmpdir/cardano-ctf"
mkdir -p "$ctf_dir/06_tipjar_v2"

fake_cabol="$tmpdir/cabol"
cat > "$fake_cabol" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[ "${1:-}" = "compile" ] || { echo "expected compile" >&2; exit 2; }
shift
src=
out=
optimization=
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o)
      out=$2
      shift 2
      ;;
    -O)
      optimization=$2
      shift 2
      ;;
    *)
      if [ -z "$src" ]; then
        src=$1
        shift
      else
        echo "unexpected argument: $1" >&2
        exit 2
      fi
      ;;
  esac
done
[ -s "$src" ] || { echo "missing source" >&2; exit 2; }
[ -n "$out" ] || { echo "missing output" >&2; exit 2; }
[ "$optimization" = "3" ] || { echo "expected -O 3" >&2; exit 2; }
cat > "$out" <<'UPLC'
(program 1.0.0
  [(builtin addInteger) (con integer 3) (con integer 4)])
UPLC
SH
chmod +x "$fake_cabol"

fake_aiken="$tmpdir/aiken"
cat > "$fake_aiken" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  build)
    cat > plutus.json <<'JSON'
{
  "validators": [
    {
      "title": "tipjar.tipjar",
      "compiledCode": "4d010000"
    }
  ]
}
JSON
    ;;
  uplc)
    [ "${2:-}" = "decode" ] || exit 2
    [ "${3:-}" = "--cbor" ] || exit 2
    [ "${4:-}" = "--hex" ] || exit 2
    [ -s "${5:-}" ] || exit 2
    cat <<'UPLC'
(program 1.0.0
  [(builtin equalsInteger) (con integer 5) (con integer 5)])
UPLC
    ;;
  *)
    echo "unexpected aiken command: $*" >&2
    exit 2
    ;;
esac
SH
chmod +x "$fake_aiken"

output_dir="$tmpdir/out"
build_output=$(CARDANO_CTF_DIR="$ctf_dir" \
  CABOL="$fake_cabol" \
  AIKEN="$fake_aiken" \
  OUTPUT_DIR="$output_dir" \
  "$SCRIPT")
assert_contains "$build_output" "CTF-06 CABOL/Aiken comparison complete"
assert_contains "$build_output" "CABOL-CTF-06"
assert_contains "$build_output" "Aiken-CTF-06"
assert_file "$output_dir/ctf_06_tipjar_v2_cabol.uplc"
assert_file "$output_dir/ctf_06_tipjar_v2_aiken.uplc"

echo -e "${GREEN}✓ CTF-06 CABOL/Aiken comparison script${NC}"
