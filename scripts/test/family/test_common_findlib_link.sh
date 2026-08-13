#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_FINDLIB_LINK_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-common-findlib.XXXXXX")"
trap 'rm -rf "$workdir"' EXIT
base_ocamlpath="${OCAMLPATH-}"

prefix="$workdir/prefix"
consumer="$workdir/consumer.ml"
bytecode="$workdir/consumer.byte"
native="$workdir/consumer.native"

run_bounded() {
  timeout "$command_timeout" "$@"
}

printf '%s\n' 'let () = print_endline (Cabol_common.Sha256.hex_string "receipt-findlib-prerequisite")' > "$consumer"

echo "Building the live tree for installation..."
run_bounded env -u OCAMLFIND_DESTDIR dune build @install
echo "Installing cabol into fresh prefix: $prefix"
run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$prefix"

findlib_path="$prefix/lib"
consumer_ocamlpath="$findlib_path${base_ocamlpath:+:$base_ocamlpath}"
common_path="$(OCAMLPATH="$consumer_ocamlpath" ocamlfind query cabol.common)"
meta="$(dirname "$common_path")/META"
test -f "$meta"
common_requires_line="$(awk '
  /^package "common" \(/ { in_common=1; next }
  in_common && /^[[:space:]]*requires[[:space:]]*=/ { print; exit }
  in_common && /^package / { exit }
' "$meta")"
test -n "$common_requires_line"
echo "Installed cabol.common META dependency: $common_requires_line"

echo "Compiling and linking external bytecode consumer..."
run_bounded env OCAMLPATH="$consumer_ocamlpath" ocamlfind ocamlc \
  -package cabol.common -linkpkg -o "$bytecode" "$consumer"
bytecode_output="$(run_bounded "$bytecode")"
echo "Bytecode consumer output: $bytecode_output"
test "$bytecode_output" = d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73

echo "Compiling and linking external native consumer..."
run_bounded env OCAMLPATH="$consumer_ocamlpath" ocamlfind ocamlopt \
  -package cabol.common -linkpkg -o "$native" "$consumer"
native_output="$(run_bounded "$native")"
echo "Native consumer output: $native_output"
test "$native_output" = d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73

requires="$(printf '%s\n' "$common_requires_line" | awk -F '"' '{print $2}')"
test "$requires" = digestif.ocaml
if grep -Eq '^[[:space:]]*requires[[:space:]]*=[[:space:]]*"digestif"[[:space:]]*$' "$meta"; then
  echo 'Installed cabol.common META still names the empty digestif umbrella package' >&2
  exit 1
fi

echo 'cabol.common findlib bytecode/native link check passed.'
