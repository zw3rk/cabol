#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_DRIVER_D2_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-driver-d2-api.XXXXXX")"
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
    | rg 'driver_d[12]_core|d2_helper|test_profiles|test_driver_d2'; then
  echo 'a private D1/D2 implementation or test module was installed' >&2
  exit 1
fi
if rg -L -uu -a -n 'test\.compile|Driver_d2_core_testable|D2_HELPER' "$package_real"; then
  echo 'synthetic D2 authority was installed' >&2
  exit 1
fi

meta="$(dirname -- "$package_real")/META"
test -f "$meta"
family_driver_stanza="$workdir/family-driver.meta"
awk '
  /^package "family_driver" \(/ { in_stanza=1; print; next }
  in_stanza && /^package / { exit }
  in_stanza { print }
' "$meta" > "$family_driver_stanza"
test "$(grep -Fxc '  requires = "cabol.common cabol.family_evidence unix yojson"' "$family_driver_stanza")" = 1
test "$(grep -Fxc '  archive(byte) = "cabol_family_driver.cma"' "$family_driver_stanza")" = 1
test "$(grep -Fxc '  archive(native) = "cabol_family_driver.cmxa"' "$family_driver_stanza")" = 1

printf '%s\n' \
  'module D1 = Cabol_family_driver.Driver_d1' \
  'module D2 = Cabol_family_driver.Driver_d2' \
  'let status = D2.Exited 0' \
  'let disposition = D2.Success' \
  'let () =' \
  '  ignore D2.execute;' \
  '  ignore D2.Run.observations;' \
  '  ignore D2.Run.release;' \
  '  ignore D2.Run.snapshot;' \
  '  ignore D2.Run.consume;' \
  '  ignore D2.Observation.entry;' \
  '  ignore D2.Observation.status;' \
  '  ignore D2.Observation.disposition;' \
  '  ignore D2.Observation.stdout;' \
  '  ignore D2.Observation.stderr;' \
  '  ignore D2.Observation.outputs;' \
  '  ignore D2.Output.kind;' \
  '  ignore D2.Output.path;' \
  '  ignore D2.Snapshot.observations;' \
  '  ignore D2.Snapshot.Observation.entry;' \
  '  ignore D2.Snapshot.Observation.status;' \
  '  ignore D2.Snapshot.Observation.disposition;' \
  '  ignore D2.Snapshot.Observation.stdout;' \
  '  ignore D2.Snapshot.Observation.stderr;' \
  '  ignore D2.Snapshot.Observation.outputs;' \
  '  ignore D2.Snapshot.Output.kind;' \
  '  ignore D2.Snapshot.Output.path;' \
  '  ignore D2.Snapshot.Output.presence;' \
  '  ignore D2.Snapshot.Output.bytes;' \
  '  ignore D2.Snapshot.Output.length;' \
  '  ignore D2.Snapshot.Output.sha256;' \
  '  let (_ : D1.Entry.t -> string) = D1.Entry.cwd in' \
  '  ignore D1.Entry.logical_source;' \
  '  ignore D1.Entry.source_path;' \
  '  ignore D1.Entry.route_profile_sha256;' \
  '  ignore D2.normalized_exit;' \
  '  match status, disposition with D2.Exited 0, D2.Success -> print_endline "driver-d2-api" | _ -> exit 1' \
  > "$consumer"

run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" ocamlfind ocamlc \
  -package cabol.family_driver -linkpkg -o "$workdir/consumer.byte" "$consumer"
test "$(run_bounded env CAML_LD_LIBRARY_PATH="$consumer_ldpath" \
  "$workdir/consumer.byte")" = driver-d2-api
run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" ocamlfind ocamlopt \
  -package cabol.family_driver -linkpkg -o "$workdir/consumer.native" "$consumer"
test "$(run_bounded "$workdir/consumer.native")" = driver-d2-api

assert_unbound() {
  local name="$1" source_line="$2" expected="$3" source="$workdir/$name.ml"
  printf '%s\n' "$source_line" > "$source"
  set +e
  run_bounded env OCAMLPATH="$consumer_ocamlpath" CAML_LD_LIBRARY_PATH="$consumer_ldpath" ocamlfind ocamlc \
    -package cabol.family_driver -c "$source" > "$workdir/$name.log" 2>&1
  status=$?
  set -e
  test "$status" -gt 0
  test "$status" -ne 124
  grep -F "$expected" "$workdir/$name.log" >/dev/null
}

assert_unbound core \
  'let _ = Cabol_family_driver.Driver_d2_core.production_policy' \
  'Unbound module "Cabol_family_driver.Driver_d2_core"'
assert_unbound execute_with \
  'let _ = Cabol_family_driver.Driver_d2.execute_with' \
  'Unbound value "Cabol_family_driver.Driver_d2.execute_with"'
assert_unbound hooks \
  'let _ = Cabol_family_driver.Driver_d2.no_hooks' \
  'Unbound value "Cabol_family_driver.Driver_d2.no_hooks"'
assert_unbound consume_with \
  'let _ = Cabol_family_driver.Driver_d2.Run.consume_with' \
  'Unbound value "Cabol_family_driver.Driver_d2.Run.consume_with"'
assert_unbound snapshot_with \
  'let _ = Cabol_family_driver.Driver_d2.Run.snapshot_with' \
  'Unbound value "Cabol_family_driver.Driver_d2.Run.snapshot_with"'
assert_unbound snapshot_constructor \
  'let _ = Cabol_family_driver.Driver_d2.Snapshot.Output.create' \
  'Unbound value "Cabol_family_driver.Driver_d2.Snapshot.Output.create"'
assert_unbound snapshot_projection \
  'let project (value : Cabol_family_driver.Driver_d2.Snapshot.Output.t) = value.snapshot_bytes' \
  'Unbound record field "snapshot_bytes"'
assert_unbound synthetic \
  'let _ = Test_profiles.compile' \
  'Unbound module "Test_profiles"'

echo "D2 installed API boundary PASS: files=26, bytecode/native=2, negative=8"
