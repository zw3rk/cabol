#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_DRIVER_D3_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-driver-d3-api.XXXXXX")"
prefix="$workdir/prefix"
consumer="$workdir/consumer.ml"

cleanup() { rm -rf -- "$workdir"; }
trap cleanup EXIT
run_bounded() { timeout "$command_timeout" "$@"; }

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
(
  cd -- "$repo_root"
  run_bounded env -u OCAMLFIND_DESTDIR dune build @install
  run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$prefix"
)

prefix_real="$(cd -- "$prefix" && pwd -P)"
ambient_ocamlpath="${OCAMLPATH-}"
system_ocamlpath="$({
  run_bounded env -u OCAMLPATH ocamlfind printconf path
  printf '%s\n' "$ambient_ocamlpath" | tr ':' '\n'
} | awk '/^\/nix\/store\/.*\/site-lib/ { print }' | paste -sd: -)"
test -n "$system_ocamlpath"
consumer_ocamlpath="$prefix_real/lib:$system_ocamlpath"
consumer_ldpath="$prefix_real/lib/stublibs:${CAML_LD_LIBRARY_PATH-}"

package_path="$(run_bounded env OCAMLPATH="$consumer_ocamlpath" ocamlfind query cabol.family_driver)"
package_real="$(cd -- "$package_path" && pwd -P)"
case "$package_real/" in "$prefix_real"/*) ;; *) exit 41 ;; esac

resolved="$workdir/resolved-files"
scanned="$workdir/scanned-files"
find -L "$package_real" -type f -print | sort > "$resolved"
rg -L -uu --files "$package_real" | sort > "$scanned"
test -s "$resolved"
test -s "$scanned"
comm -3 "$resolved" "$scanned" > "$workdir/file-difference"
test ! -s "$workdir/file-difference"
test "$(wc -l < "$resolved" | tr -d '[:space:]')" = 26

if rg -L -uu --files "$package_real" \
    | rg 'driver_d[123]_core|d2_helper|test_profiles|test_driver_d3'; then
  echo 'a private D1-D3 implementation or test module was installed' >&2
  exit 1
fi
if rg -L -uu -a -n 'test\.publish|Synthetic_evidence|Driver_d3_core_testable' "$package_real"; then
  echo 'synthetic D3 authority or core was installed' >&2
  exit 1
fi

printf '%s\n' \
  'module D3 = Cabol_family_driver.Driver_d3' \
  'let () =' \
  '  ignore D3.publish;' \
  '  ignore D3.validate_against;' \
  '  ignore D3.Publication.directory;' \
  '  ignore D3.Publication.receipt_path;' \
  '  ignore D3.Publication.receipt_bytes;' \
  '  ignore D3.Publication.receipt_sha256;' \
  '  ignore D3.Publication.content_sha256;' \
  '  ignore D3.Publication.durability;' \
  '  ignore D3.error_code;' \
  '  ignore D3.error_location;' \
  '  ignore D3.error_message;' \
  '  ignore D3.Durable;' \
  '  ignore D3.Parent_sync_uncertain;' \
  '  print_endline "driver-d3-api"' \
  > "$consumer"

run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" \
  ocamlfind ocamlc -package cabol.family_driver -linkpkg \
  -o "$workdir/consumer.byte" "$consumer"
test "$(run_bounded env CAML_LD_LIBRARY_PATH="$consumer_ldpath" "$workdir/consumer.byte")" \
  = driver-d3-api
run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" \
  ocamlfind ocamlopt -package cabol.family_driver -linkpkg \
  -o "$workdir/consumer.native" "$consumer"
test "$(run_bounded "$workdir/consumer.native")" = driver-d3-api

assert_unbound() {
  local name="$1" source_line="$2" expected="$3" source="$workdir/$name.ml"
  printf '%s\n' "$source_line" > "$source"
  set +e
  run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" \
    ocamlfind ocamlc -package cabol.family_driver -c "$source" \
    > "$workdir/$name.log" 2>&1
  status=$?
  set -e
  test "$status" -gt 0
  test "$status" -ne 124
  grep -F "$expected" "$workdir/$name.log" >/dev/null
}

assert_unbound core \
  'let _ = Cabol_family_driver.Driver_d3_core.no_hooks' \
  'Unbound module "Cabol_family_driver.Driver_d3_core"'
assert_unbound publish_with \
  'let _ = Cabol_family_driver.Driver_d3.publish_with' \
  'Unbound value "Cabol_family_driver.Driver_d3.publish_with"'
assert_unbound validate_with \
  'let _ = Cabol_family_driver.Driver_d3.validate_with' \
  'Unbound value "Cabol_family_driver.Driver_d3.validate_with"'
assert_unbound hooks \
  'let _ = Cabol_family_driver.Driver_d3.no_hooks' \
  'Unbound value "Cabol_family_driver.Driver_d3.no_hooks"'
assert_unbound production_evidence \
  'let _ = Cabol_family_driver.Driver_d3.Production_evidence.model' \
  'Unbound module "Cabol_family_driver.Driver_d3.Production_evidence"'
assert_unbound publication_constructor \
  'let _ = Cabol_family_driver.Driver_d3.Publication.create' \
  'Unbound value "Cabol_family_driver.Driver_d3.Publication.create"'
assert_unbound publication_projection \
  'let project (value : Cabol_family_driver.Driver_d3.Publication.t) = value.receipt_bytes' \
  'Unbound record field "receipt_bytes"'
assert_unbound synthetic \
  'let _ = Test_profiles.publish' \
  'Unbound module "Test_profiles"'

echo "D3 installed API boundary PASS: files=26, bytecode/native=2, negative=8"
