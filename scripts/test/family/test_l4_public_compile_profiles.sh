#!/usr/bin/env bash
set -euo pipefail

# Preflight for the exact D1 compile profile shared by the forty enrolled
# family routes. This is intentionally an installed-command test. D1/D2/D3
# integration consumes the same argv after every frontend satisfies this gate.

repo_root=${CABOL_REPO_ROOT:-$(git rev-parse --show-toplevel)}
bin_root="$repo_root/_build/install/default/bin"
work_root=$(mktemp -d "${TMPDIR:-/tmp}/cabol-l4-public-compile.XXXXXX")

cleanup() {
  case "$work_root" in
    "${TMPDIR:-/tmp}"/cabol-l4-public-compile.*)
      rm -rf -- "$work_root"
      ;;
    *)
      printf 'refusing unsafe cleanup path: %s\n' "$work_root" >&2
      return 1
      ;;
  esac
}
trap cleanup EXIT HUP INT TERM

fail() {
  printf 'L4-PUBLIC-COMPILE: %s\n' "$*" >&2
  exit 1
}

require_file() {
  local label=$1
  local path=$2
  test -f "$path" || fail "$label missing regular artifact: $path"
  test -s "$path" || fail "$label empty artifact: $path"
}

assert_no_artifacts() {
  local label=$1
  local out_dir=$2
  local name
  for name in out.uplc out.compact.uplc out.uplc.map out.fingerprint out.blueprint; do
    test ! -e "$out_dir/$name" || fail "$label invalid route left artifact: $name"
  done
  if find "$out_dir" -mindepth 1 -maxdepth 1 -type f \
      ! -name stdout ! -name stderr ! -name invalid-source -print -quit \
      | grep -q .; then
    fail "$label invalid route left temporary residue"
  fi
}

validate_blueprint() {
  local label=$1
  local blueprint=$2
  local fingerprint=$3
  python3 - "$label" "$blueprint" "$fingerprint" <<'PY'
import json
import pathlib
import sys

label, blueprint_path, fingerprint_path = sys.argv[1:]
try:
    blueprint = json.loads(pathlib.Path(blueprint_path).read_text())
except Exception as exc:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} invalid blueprint JSON: {exc}")

validators = blueprint.get("validators")
if not isinstance(validators, list) or len(validators) != 1:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} blueprint needs one validator")
compiled = validators[0].get("compiledCode")
if not isinstance(compiled, str) or not compiled:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} blueprint compiledCode is absent")
if any(key.endswith("Stub") and value is True for key, value in blueprint.items()):
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} blueprint is a stub")
expected = pathlib.Path(fingerprint_path).read_text().strip()
if blueprint.get("buildFingerprint") != expected:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} blueprint fingerprint mismatch")
PY
}

validate_diagnostic() {
  local label=$1
  local expected_code=$2
  local stderr_path=$3
  python3 - "$label" "$expected_code" "$stderr_path" <<'PY'
import json
import pathlib
import sys

label, expected_code, stderr_path = sys.argv[1:4]
expected_coordinates = tuple(map(int, sys.argv[4:]))
if expected_coordinates and len(expected_coordinates) != 4:
    raise SystemExit(
        f"L4-PUBLIC-COMPILE: {label} expected span needs four coordinates"
    )
raw = pathlib.Path(stderr_path).read_bytes()
if not raw.endswith(b"\n") or raw.count(b"\n") != 1:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} diagnostic is not one LF line")
try:
    value = json.loads(raw)
except Exception as exc:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} invalid diagnostic JSON: {exc}")
if value.get("schema") != "cabol.family.diagnostic/v1":
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} wrong diagnostic schema")
if set(value) != {"schema", "code", "span"}:
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} diagnostic schema is not closed")
if value.get("code") != expected_code:
    raise SystemExit(
        f"L4-PUBLIC-COMPILE: {label} code {value.get('code')!r}, expected {expected_code!r}"
    )
span = value.get("span")
if not isinstance(span, dict):
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} missing diagnostic span")
coordinate_keys = ("line_start", "column_start", "line_end", "column_end")
if set(span) != set(coordinate_keys):
    raise SystemExit(f"L4-PUBLIC-COMPILE: {label} diagnostic span schema is not closed")
for key in coordinate_keys:
    if not isinstance(span.get(key), int) or span[key] < 1:
        raise SystemExit(f"L4-PUBLIC-COMPILE: {label} invalid span field {key}")
if expected_coordinates:
    actual_coordinates = tuple(span[key] for key in coordinate_keys)
    if actual_coordinates != expected_coordinates:
        raise SystemExit(
            f"L4-PUBLIC-COMPILE: {label} span {actual_coordinates!r}, "
            f"expected {expected_coordinates!r}"
        )
PY
}

run_language() {
  local language=$1
  local suffix=$2
  local source=$3
  local expected_code=$4
  local executable="$bin_root/$language"
  local language_root="$work_root/$language"
  local positive="$language_root/positive"
  local invalid="$language_root/invalid"
  local invalid_source="$language_root/invalid-source$suffix"

  test -x "$executable" || fail "$language installed executable missing: $executable"
  mkdir -p "$positive" "$invalid"

  if ! "$executable" compile --family-diagnostic --source "$source" \
      --out "$positive/out.uplc" \
      --compact-out "$positive/out.compact.uplc" \
      --map "$positive/out.uplc.map" \
      --fingerprint "$positive/out.fingerprint" \
      --blueprint "$positive/out.blueprint" \
      >"$positive/stdout" 2>"$positive/stderr"; then
    sed -n '1,8p' "$positive/stderr" >&2
    fail "$language exact positive argv failed"
  fi
  test ! -s "$positive/stdout" || fail "$language positive stdout is not empty"
  test ! -s "$positive/stderr" || fail "$language positive stderr is not empty"
  require_file "$language pretty" "$positive/out.uplc"
  require_file "$language compact" "$positive/out.compact.uplc"
  require_file "$language map" "$positive/out.uplc.map"
  require_file "$language fingerprint" "$positive/out.fingerprint"
  require_file "$language blueprint" "$positive/out.blueprint"
  validate_blueprint "$language" "$positive/out.blueprint" \
    "$positive/out.fingerprint"

  cp -- "$source" "$invalid_source"
  printf '\n@@@\n' >>"$invalid_source"
  set +e
  "$executable" compile --family-diagnostic \
    --source "$invalid_source" \
    --out "$invalid/out.uplc" \
    --compact-out "$invalid/out.compact.uplc" \
    --map "$invalid/out.uplc.map" \
    --fingerprint "$invalid/out.fingerprint" \
    --blueprint "$invalid/out.blueprint" \
    >"$invalid/stdout" 2>"$invalid/stderr"
  local status=$?
  set -e
  test "$status" -eq 2 || fail "$language invalid exit $status, expected 2"
  test ! -s "$invalid/stdout" || fail "$language invalid stdout is not empty"
  validate_diagnostic "$language" "$expected_code" "$invalid/stderr" "${@:5}"
  assert_no_artifacts "$language" "$invalid"
}

# FAM-1 rewrite (lane 88 r16): FC00 port is locked, so appended garbage
# refuses at the locked lex gate (PASC-EP-E001 at the garbage line 16).
run_language pascard .pascard \
  "$repo_root/examples/family/contracts/FC00-always-accept/pascard/port.pascard" \
  PASC-EP-E001 16 1 16 2
run_language adabasic .abas \
  "$repo_root/examples/family/contracts/FC00-always-accept/adabasic/port.abas" \
  ABAS-E-UNSUPPORTED-CHAR
run_language cardalog .clog \
  "$repo_root/examples/family/contracts/FC00-always-accept/cardalog/port.clog" \
  CLOG-LC2-E-PARSE 18 1 18 1
run_language karda .karda \
  "$repo_root/examples/family/contracts/FC00-always-accept/karda/port.karda" \
  KARD-E2800 15 1 15 1

printf 'L4-PUBLIC-COMPILE: four installed profiles passed\n'
