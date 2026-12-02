#!/usr/bin/env bash
set -euo pipefail

# RETIRED manual-only diagnostic (USER RULING D1 = Option A, 2026-12-02;
# ADDENDUM 15, lode/SUBSTRATE_OVERVIEW.md:253-256: the OCaml libraries are
# internal; the release surface is the CLI plus the UPLC artifacts it
# writes). NOT part of any gate — `test-ox-d03` no longer invokes this
# script. Still pins September base 5c83d2d5b; do NOT re-attach without a
# D1 re-ruling. Behavior below is intentionally UNCHANGED (history).
base_commit=5c83d2d5b06c2d2a71729e46dda948f44e22d559
command_timeout="${CABOL_OX_D03_COMPAT_COMMAND_TIMEOUT_SECONDS:-600}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-ox-d03-lsp-cmi.XXXXXX")"
base_source="$workdir/base-source"
base_prefix="$workdir/base-prefix"
candidate_prefix="$workdir/candidate-prefix"
consumer_dir="$workdir/consumer"

cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT

run_bounded() {
  timeout "$command_timeout" "$@"
}

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
run_bounded git -C "$repo_root" rev-parse --verify "$base_commit^{commit}" >/dev/null
run_bounded git -C "$repo_root" merge-base --is-ancestor "$base_commit" HEAD
run_bounded mkdir -p "$base_source" "$consumer_dir"
run_bounded sh -c 'git -C "$1" archive --format=tar "$2" | tar -xf - -C "$3"' \
  sh "$repo_root" "$base_commit" "$base_source"

printf '%s\n' \
  'let () =' \
  '  let issue : Cabol_validation.Type_checker.warning =' \
  '    { w_loc = Cabol_common.Ast.dummy_loc;' \
  '      w_code = "TYPE001";' \
  '      w_message = "base-compiled installed LSP client" }' \
  '  in' \
  '  let diagnostic =' \
  '    Cabol_lsp.Diagnostics.diagnostic_of_type_warning issue' \
  '  in' \
  '  match diagnostic.severity with' \
  '  | Some Lsp.Types.DiagnosticSeverity.Error -> print_endline "Error"' \
  '  | _ -> failwith "candidate did not classify the type issue as an error"' \
  > "$consumer_dir/consumer.ml"

echo "Building and installing exact OX-D03 base $base_commit..."
(
  cd -- "$base_source"
  run_bounded env -u OCAMLFIND_DESTDIR dune build @install
  run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$base_prefix"
)

echo 'Building and installing the OX-D03 candidate...'
(
  cd -- "$repo_root"
  run_bounded env -u OCAMLFIND_DESTDIR dune build @install
  run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$candidate_prefix"
)

system_ocamlpath="$(run_bounded awk -v path="${OCAMLPATH-}" '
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

base_prefix_real="$(cd -- "$base_prefix" && pwd -P)"
candidate_prefix_real="$(cd -- "$candidate_prefix" && pwd -P)"
base_ocamlpath="$base_prefix_real/lib:$system_ocamlpath"
candidate_ocamlpath="$candidate_prefix_real/lib:$system_ocamlpath"
candidate_stublibs="$candidate_prefix_real/lib/stublibs"

base_lsp_path="$(run_bounded env -u OCAMLPATH OCAMLPATH="$base_ocamlpath" ocamlfind query cabol.lsp)"
candidate_lsp_path="$(run_bounded env -u OCAMLPATH OCAMLPATH="$candidate_ocamlpath" ocamlfind query cabol.lsp)"
case "$(cd -- "$base_lsp_path" && pwd -P)/" in
  "$base_prefix_real"/*) ;;
  *) echo 'cabol.lsp base package resolved outside the exact base install' >&2; exit 1 ;;
esac
case "$(cd -- "$candidate_lsp_path" && pwd -P)/" in
  "$candidate_prefix_real"/*) ;;
  *) echo 'cabol.lsp candidate package resolved outside the candidate install' >&2; exit 1 ;;
esac

echo 'Compiling real bytecode and native consumers against the base install...'
(
  cd -- "$consumer_dir"
  run_bounded env -u OCAMLPATH OCAMLPATH="$base_ocamlpath" ocamlfind ocamlc \
    -package cabol.lsp -c consumer.ml
  run_bounded env -u OCAMLPATH OCAMLPATH="$base_ocamlpath" ocamlfind ocamlopt \
    -package cabol.lsp -c consumer.ml
)

echo 'Linking and running the base-compiled bytecode consumer against the candidate install...'
run_bounded env -u OCAMLPATH OCAMLPATH="$candidate_ocamlpath" \
  CAML_LD_LIBRARY_PATH="$candidate_stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}" \
  ocamlfind ocamlc -package cabol.lsp -linkpkg \
  -o "$consumer_dir/consumer.byte" "$consumer_dir/consumer.cmo"
bytecode_output="$(run_bounded env \
  CAML_LD_LIBRARY_PATH="$candidate_stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}" \
  "$consumer_dir/consumer.byte")"
echo "Bytecode consumer output: $bytecode_output"
test "$bytecode_output" = Error

echo 'Linking and running the base-compiled native consumer against the candidate install...'
run_bounded env -u OCAMLPATH OCAMLPATH="$candidate_ocamlpath" ocamlfind ocamlopt \
  -package cabol.lsp -linkpkg \
  -o "$consumer_dir/consumer.native" "$consumer_dir/consumer.cmx"
native_output="$(run_bounded "$consumer_dir/consumer.native")"
echo "Native consumer output: $native_output"
test "$native_output" = Error

base_diagnostics_cmi="$base_lsp_path/cabol_lsp__Diagnostics.cmi"
candidate_diagnostics_cmi="$candidate_lsp_path/cabol_lsp__Diagnostics.cmi"
test -f "$base_diagnostics_cmi"
test -f "$candidate_diagnostics_cmi"
run_bounded cmp -- "$base_diagnostics_cmi" "$candidate_diagnostics_cmi"
diagnostics_digest="$(run_bounded shasum -a 256 "$candidate_diagnostics_cmi" | awk '{print $1}')"

echo "Base/candidate Diagnostics.cmi SHA-256: $diagnostics_digest"
echo 'OX-D03 installed cabol.lsp bytecode/native CMI compatibility check passed.'
