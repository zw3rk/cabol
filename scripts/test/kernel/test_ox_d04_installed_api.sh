#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_D04_INSTALL_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-d04-installed-api.XXXXXX")"
trap 'rm -rf -- "$workdir"' EXIT

run_bounded() {
  timeout "$command_timeout" "$@"
}

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
install_root="$repo_root/_build/install/default"
findlib_root="$install_root/lib"
installed_stublibs="$install_root/lib/stublibs"

cd -- "$repo_root"
run_bounded dune build @install

kernel_path="$findlib_root/cabol/kernel"
test -f "$kernel_path/plutus_data_cbor.mli"
test -f "$kernel_path/cabol_kernel.cmi"
run_bounded cmp -- src/kernel/plutus_data_cbor.mli \
  "$kernel_path/plutus_data_cbor.mli"

ambient_ocamlpath="${OCAMLPATH-}"
system_ocamlpath="$(run_bounded awk -v path="$ambient_ocamlpath" '
  BEGIN {
    count = split(path, entries, ":")
    for (i = 1; i <= count; i++)
      if (entries[i] ~ /^\/nix\/store\//) {
        printf "%s%s", separator, entries[i]
        separator = ":"
      }
  }
')"
test -n "$system_ocamlpath"
consumer_ocamlpath="$findlib_root:$system_ocamlpath"
resolved_kernel="$(run_bounded env -u OCAMLPATH \
  OCAMLPATH="$consumer_ocamlpath" ocamlfind query cabol.kernel)"
test "$(cd -- "$resolved_kernel" && pwd -P)" = "$(cd -- "$kernel_path" && pwd -P)"

consumer="$workdir/consumer.ml"
bytecode="$workdir/consumer.byte"
printf '%s\n' \
  'let () =' \
  '  match Cabol_kernel.Plutus_data_cbor.decode_hex "00" with' \
  '  | Ok (Cabol_uplc.Uplc_ast.I value) when Z.equal value Z.zero ->' \
  '      print_endline "OX-D04 installed API: OK"' \
  '  | Ok _ -> failwith "installed decoder returned the wrong Plutus Data"' \
  '  | Error error ->' \
  '      failwith (Cabol_kernel.Plutus_data_cbor.error_to_string error)' \
  > "$consumer"

consumer_caml_ld_library_path="$installed_stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" \
  CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" \
  ocamlfind ocamlc -package cabol.kernel -linkpkg -o "$bytecode" "$consumer"
run_bounded env CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" \
  "$bytecode"
