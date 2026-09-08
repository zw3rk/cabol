#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_FINDLIB_LINK_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-common-findlib.XXXXXX")"
workdir_real="$(cd -- "$workdir" && pwd -P)"
ambient_ocamlpath="${OCAMLPATH-}"
prefix="$workdir/prefix"
consumer="$workdir/consumer.ml"
bytecode="$workdir/consumer.byte"
native="$workdir/consumer.native"
private_root="$workdir/source"
meta_backup=""
meta_target=""

cleanup() {
  if test -n "$meta_backup" && test -n "$meta_target" && test -f "$meta_backup"; then
    cp -- "$meta_backup" "$meta_target" || true
  fi
  rm -rf -- "$workdir"
}
trap cleanup EXIT

run_bounded() {
  timeout "$command_timeout" "$@"
}

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
git_common_dir="$(run_bounded git -C "$repo_root" rev-parse --git-common-dir)"
case "$git_common_dir" in
  /*) ;;
  *) git_common_dir="$repo_root/$git_common_dir" ;;
esac
fixture_source="$(cd -- "$(dirname -- "$git_common_dir")" && pwd -P)/dune-project"
fixture_size="$(wc -c < "$fixture_source" | tr -d '[:space:]')"
fixture_sha256="$(shasum -a 256 "$fixture_source" | awk '{print $1}')"
test "$fixture_size" = 590
test "$fixture_sha256" = 9a6558f53bc4714e3427d6df4a6b0e80cb635bf3013df665463ae07a56344526

run_bounded mkdir -p "$private_root"
run_bounded sh -c 'git -C "$1" archive --format=tar HEAD | tar -xf - -C "$2"' \
  sh "$repo_root" "$private_root"
run_bounded cp -- "$repo_root"/src/common/*.ml "$private_root/src/common/"
run_bounded cp -- "$repo_root"/src/common/*.mli "$private_root/src/common/"
run_bounded cp -- "$repo_root/src/common/dune" "$private_root/src/common/dune"
run_bounded cp -- "$repo_root/src/common/secure_os_stubs.c" "$private_root/src/common/secure_os_stubs.c"
run_bounded cp -- "$repo_root"/src/cps/*.ml "$private_root/src/cps/"
run_bounded cp -- "$repo_root"/src/cps/*.mli "$private_root/src/cps/"
run_bounded cp -- "$repo_root/src/cps/dune" "$private_root/src/cps/dune"
run_bounded cp -- "$repo_root"/src/uplc/*.ml "$private_root/src/uplc/"
run_bounded cp -- "$repo_root"/src/uplc/*.mli "$private_root/src/uplc/"
run_bounded cp -- "$repo_root/src/uplc/dune" "$private_root/src/uplc/dune"
run_bounded cp -- "$repo_root"/src/backend/*.mli "$private_root/src/backend/"
run_bounded cp -- "$repo_root/src/backend/pluc_process.ml" "$private_root/src/backend/pluc_process.ml"
run_bounded cp -- "$repo_root/src/backend/pluc_process_contained_core.ml" "$private_root/src/backend/pluc_process_contained_core.ml"
run_bounded cp -- "$repo_root/src/backend/publication_fs.ml" "$private_root/src/backend/publication_fs.ml"
run_bounded cp -- "$repo_root/src/backend/publication_fs_core.ml" "$private_root/src/backend/publication_fs_core.ml"
run_bounded cp -- "$repo_root/src/backend/dune" "$private_root/src/backend/dune"
run_bounded cp -- "$repo_root"/src/midnight/*.mli "$private_root/src/midnight/"
run_bounded cp -- "$repo_root/src/midnight/dune" "$private_root/src/midnight/dune"
run_bounded cp -- "$fixture_source" "$private_root/dune-project"

for public_module in \
  ast ast_pp ast_printer cip171 cip57 ledger_v3 linkage_role \
  optimization_level plutus_v3 secure_os sha256 type_expansion
do
  test -f "$private_root/src/common/${public_module}.mli"
done
for public_module in \
  add_locations_enhanced cps_ast cps_pp cps_validator desugar field_analysis \
  field_resolver optimize redefines_types redefines_utils transform \
  transform_context transform_error transform_evaluate transform_expr \
  transform_perf transform_perform transform_utils transform_v3_helpers \
  transform_validate
do
  test -f "$private_root/src/cps/${public_module}.mli"
done
for public_module in \
  codegen_textual cse list_helpers optimize position_tracker \
  source_map_v3_writer span_final_complete span_flatten_stack \
  span_tree_enhanced structural_validator uplc_ast uplc_pp validator vlq_encoder
do
  test -f "$private_root/src/uplc/${public_module}.mli"
done
for public_module in \
  backend_artifacts backend_config backend_input compile cps_builder diagnostic \
  family_diagnostic_emit \
  eval_reference mock pluc_process publication_fs purpose_gate residual_c01 residual_line_dsl \
  residual_list_rec residual_sc_fragment residual_sc_pred source_map_v3 \
  source_map_v3_reader
do
  test -f "$private_root/src/backend/${public_module}.mli"
done
for public_module in \
  backend cli_summary compact_gen direct_zkir_boundary direct_zkir_comparison \
  direct_zkir_draft direct_zkir_emit direct_zkir_encoder_input direct_zkir_plan \
  direct_zkir_raw_artifact direct_zkir_raw_encoder direct_zkir_raw_preview \
  direct_zkir_raw_text direct_zkir_wire_program field_policy input_adapter \
  midnight_ir official_external_contract replay_file
do
  test -f "$private_root/src/midnight/${public_module}.mli"
done

printf '%s\n' \
  'let () =' \
  '  ignore Cabol_common.Ast_printer.string_of_program;' \
  '  ignore Cabol_common.Cip171.default_constructor_id;' \
  '  ignore (Cabol_common.Cip57.double_cbor_wrap_hex Bytes.empty);' \
  '  ignore Cabol_common.Linkage_role.empty;' \
  '  ignore (Cabol_common.Optimization_level.to_string Cabol_common.Optimization_level.default);' \
  '  ignore Cabol_common.Plutus_v3.TxInfo.mint;' \
  '  ignore (Cabol_common.Secure_os.monotonic_seconds ());' \
  '  ignore Cabol_common.Type_expansion.expand_program;' \
  '  ignore Cabol_cps.Desugar.desugar_program;' \
  '  ignore Cabol_cps.Optimize.optimize_at_level;' \
  '  let cps_loc : Cabol_common.Ast.loc =' \
  '    { filename = "installed-cps-client"; line_start = 3; line_end = 3;' \
  '      col_start = 4; col_end = 5 } in' \
  '  let raw_cps = Cabol_cps.Cps_ast.THalt (Cabol_cps.Cps_ast.TValue Cabol_cps.Cps_ast.VUnit) in' \
  '  let located_cps = Cabol_cps.Cps_ast.located cps_loc raw_cps in' \
  '  let cps_term_tag : Cabol_cps.Cps_ast.term -> int = function' \
  '    | Cabol_cps.Cps_ast.TValue _ -> 0' \
  '    | Cabol_cps.Cps_ast.TVar _ -> 1' \
  '    | Cabol_cps.Cps_ast.TLet _ -> 2' \
  '    | Cabol_cps.Cps_ast.TLetCont _ -> 3' \
  '    | Cabol_cps.Cps_ast.TApp _ -> 4' \
  '    | Cabol_cps.Cps_ast.TContApp _ -> 5' \
  '    | Cabol_cps.Cps_ast.TPrimApp _ -> 6' \
  '    | Cabol_cps.Cps_ast.TIf _ -> 7' \
  '    | Cabol_cps.Cps_ast.TSelect _ -> 8' \
  '    | Cabol_cps.Cps_ast.THalt _ -> 9' \
  '    | Cabol_cps.Cps_ast.TError _ -> 10' \
  '    | Cabol_cps.Cps_ast.TLocated _ -> 11 in' \
  '  assert (cps_term_tag located_cps = 11);' \
  '  assert (Cabol_cps.Cps_ast.nearest_loc raw_cps = None);' \
  '  assert (Cabol_cps.Cps_ast.nearest_loc located_cps = Some cps_loc);' \
  '  assert (Cabol_cps.Cps_ast.strip_locations located_cps = raw_cps);' \
  '  assert (Cabol_cps.Cps_ast.semantic_equal raw_cps located_cps);' \
  '  let (_ : Cabol_cps.Redefines_types.redefines_info option) = None in' \
  '  ignore (Cabol_cps.Redefines_utils.pic_length "9(4)");' \
  '  ignore Cabol_cps.Transform_context.empty_context;' \
  '  ignore Cabol_cps.Transform_evaluate.transform_evaluate;' \
  '  ignore Cabol_cps.Transform_expr.transform_operand;' \
  '  ignore Cabol_cps.Transform_perform.perform_marker_prefix;' \
  '  ignore (Cabol_cps.Transform_v3_helpers.txinfo_field_data_cache_var 0);' \
  '  ignore Cabol_cps.Transform_validate.transform_validate;' \
  '  let unit_term = Cabol_uplc.Uplc_ast.Constant Cabol_uplc.Uplc_ast.Unit in' \
  '  let unit_program = Cabol_uplc.Uplc_ast.mk_program ~version:(1, 1, 0) unit_term in' \
  '  ignore Cabol_uplc.Codegen_textual.plutus_v3_uplc_version;' \
  '  ignore (Cabol_uplc.Cse.apply_cse unit_term);' \
  '  ignore (Cabol_uplc.Optimize.optimize_at_level Cabol_common.Optimization_level.O1 unit_term);' \
  '  ignore (Cabol_uplc.Structural_validator.validate_program_structure unit_program);' \
  '  ignore (Cabol_uplc.Validator.validate_program unit_program);' \
  '  let (_ : Cabol_backend.Source_map_v3.decoded -> Cabol_backend.Source_map_v3_reader.decoded) = Fun.id in' \
  '  ignore Cabol_backend.Source_map_v3.decode;' \
  '  ignore Cabol_backend.Source_map_v3_reader.decode;' \
  '  ignore (Cabol_backend.Family_diagnostic_emit.stderr_line []);' \
  '  let located : Cabol_backend.Diagnostic.loc =' \
  '    { filename = "installed-client"; line_start = 2; line_end = 2;' \
  '      col_start = 3; col_end = 4 } in' \
  '  let unlocated = Cabol_backend.Diagnostic.error ~code:"BE-E000" ~message:"unlocated" () in' \
  '  let invalid = Cabol_backend.Diagnostic.error ~code:"not a code" ~message:"invalid" ~primary:located () in' \
  '  let valid = Cabol_backend.Diagnostic.error ~code:"KARD-E2001" ~message:"valid" ~primary:located () in' \
  '  let expected_diagnostic = "{\"schema\":\"cabol.family.diagnostic/v1\",\"code\":\"KARD-E2001\",\"span\":{\"line_start\":2,\"column_start\":3,\"line_end\":2,\"column_end\":4}}\n" in' \
  '  assert (Cabol_backend.Family_diagnostic_emit.stderr_line [ unlocated; invalid; valid ] = Some expected_diagnostic);' \
  '  ignore Cabol_backend.Pluc_process.contained_failure_message;' \
  '  ignore Cabol_backend.Publication_fs.error_message;' \
  '  ignore Cabol_midnight.Cli_summary.to_string;' \
  '  ignore Cabol_midnight.Compact_gen.render;' \
  '  ignore Cabol_midnight.Backend.midnight_abi_version;' \
  '  ignore Cabol_midnight.Direct_zkir_boundary.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_comparison.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_draft.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_emit.official_format_unimplemented;' \
  '  ignore Cabol_midnight.Direct_zkir_encoder_input.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_plan.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_raw_artifact.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_raw_encoder.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_raw_preview.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_raw_text.string_list_json;' \
  '  ignore Cabol_midnight.Direct_zkir_wire_program.string_list_json;' \
  '  ignore (Cabol_midnight.Field_policy.decimal_string_in_scalar_field_range "0");' \
  '  ignore Cabol_midnight.Input_adapter.string_of_failure_phase;' \
  '  ignore Cabol_midnight.Midnight_ir.map_write_operation_to_string;' \
  '  ignore Cabol_midnight.Official_external_contract.decision_json;' \
  '  ignore Cabol_midnight.Replay_file.artifact_kind_to_string;' \
  '  print_endline (Cabol_common.Sha256.hex_string "receipt-findlib-prerequisite")' \
  > "$consumer"

echo 'Building a private copy of the live tree for installation...'
(
  cd -- "$private_root"
  run_bounded env -u OCAMLFIND_DESTDIR dune build @install
  run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$prefix"
)

prefix_real="$(cd -- "$prefix" && pwd -P)"
findlib_path="$prefix_real/lib"
installed_stublibs="$prefix_real/lib/stublibs"
test -f "$installed_stublibs/dllcabol_common_stubs.so"

# Dune [private_modules] hides a unit from the wrapped facade, but can still
# install that unit below [.private].  Source-sealed implementation helpers
# must not exist anywhere in the installed tree or install manifest.
private_unit_leaks="$workdir/private-unit-leaks"
: > "$private_unit_leaks"
find -L "$prefix_real" -type f -print \
  | awk 'tolower($0) ~ /purpose_gate_names/' >> "$private_unit_leaks"
if test -f "$private_root/_build/default/cabol.install"; then
  rg -n -i 'purpose_gate_names' "$private_root/_build/default/cabol.install" \
    >> "$private_unit_leaks" || true
fi
if test -s "$private_unit_leaks"; then
  cat "$private_unit_leaks" >&2
  echo 'backend private purpose-gate name planner leaked into the install' >&2
  exit 1
fi

# The private cores are preprocessed into production facade objects.  Public
# signatures alone cannot prove that test factories were erased from those
# objects, so scan both OCaml archives/objects and native symbol containers.
installed_objects="$workdir/installed-objects"
installed_native_objects="$workdir/installed-native-objects"
find -L "$prefix_real/lib" -type f \
  \( -name '*.cma' -o -name '*.cmxa' -o -name '*.cmx' -o -name '*.a' -o -name '*.so' \) \
  -print | sort > "$installed_objects"
find -L "$prefix_real/lib" -type f \( -name '*.a' -o -name '*.so' \) \
  -print | sort > "$installed_native_objects"
test -s "$installed_objects"
test -s "$installed_native_objects"
installed_strings="$workdir/installed-object-strings"
installed_symbols="$workdir/installed-native-symbols"
: > "$installed_strings"
: > "$installed_symbols"
while IFS= read -r object; do
  run_bounded strings "$object" >> "$installed_strings"
done < "$installed_objects"
while IFS= read -r object; do
  run_bounded nm -g "$object" >> "$installed_symbols"
done < "$installed_native_objects"
test -s "$installed_strings"
test -s "$installed_symbols"
if rg -n 'testing_(operations|directory|file)|default_stats|testing_info' \
    "$installed_strings" "$installed_symbols"; then
  echo 'a test factory, handle constructor, or fake default was linked into production' >&2
  exit 1
fi
consumer_caml_ld_library_path="$installed_stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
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
consumer_ocamlpath="$findlib_path:$system_ocamlpath"
common_path="$(run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" ocamlfind query cabol.common)"
common_real="$(cd -- "$common_path" && pwd -P)"
case "$common_real/" in
  "$prefix_real"/*) ;;
  *) echo 'cabol.common resolved outside the fresh install prefix' >&2; exit 1 ;;
esac
test "$common_real" != "$prefix_real"
meta="$(dirname "$common_path")/META"
test -f "$meta"
meta_backup="$workdir/META.backup"
meta_target="$meta"
run_bounded cp -- "$meta" "$meta_backup"
common_requires_line="$(awk '
  /^package "common" \(/ { in_common=1; next }
  in_common && /^[[:space:]]*requires[[:space:]]*=/ { print; exit }
  in_common && /^package / { exit }
' "$meta")"
test -n "$common_requires_line"
echo "Installed cabol.common META dependency: $common_requires_line"
requires="$(printf '%s\n' "$common_requires_line" | awk -F '"' '{print $2}')"
test "$requires" = 'digestif.ocaml unix'

fake_lib="$workdir/fake-ambient/lib"
fake_common="$fake_lib/cabol"
run_bounded mkdir -p "$fake_common"
printf '%s\n' 'package "common" (' '  version = "fake"' ')' > "$fake_common/META"
ambient_common_path="$(run_bounded env OCAMLPATH="$fake_lib:$consumer_ocamlpath" ocamlfind query cabol.common)"
ambient_common_real="$(cd -- "$ambient_common_path" && pwd -P)"
case "$ambient_common_real/" in
  "$workdir_real"/*) ;;
  *) echo 'fake ambient cabol.common was not a real earlier lookup candidate' >&2; exit 1 ;;
esac
test "$ambient_common_real" != "$common_real"

echo "Compiling and linking external bytecode consumer..."
run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" \
  CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" ocamlfind ocamlc \
  -w +8 -warn-error +8 \
  -package cabol.common,cabol.cps,cabol.uplc,cabol.backend,cabol.midnight -linkpkg -o "$bytecode" "$consumer"
bytecode_output="$(run_bounded env CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" "$bytecode")"
echo "Bytecode consumer output: $bytecode_output"
test "$bytecode_output" = d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73

echo "Compiling and linking external native consumer..."
run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" ocamlfind ocamlopt \
  -w +8 -warn-error +8 \
  -package cabol.common,cabol.cps,cabol.uplc,cabol.backend,cabol.midnight -linkpkg -o "$native" "$consumer"
native_output="$(run_bounded "$native")"
echo "Native consumer output: $native_output"
test "$native_output" = d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73

expect_private_compile_failure() {
  local name="$1"
  local expression="$2"
  local pattern="$3"
  local source="$workdir/$name.ml"
  local log="$workdir/$name.log"
  local status=0
  printf '%s\n' "let () = ignore ($expression)" > "$source"
  run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" \
    CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" ocamlfind ocamlc \
    -package cabol.common,cabol.backend -c "$source" > "$log" 2>&1 || status=$?
  test "$status" -gt 0
  test "$status" -ne 124
  grep -Eq "$pattern" "$log"
}

expect_private_compile_failure secure_os_core_negative \
  'Cabol_common.Secure_os_core.testing_operations ()' \
  'Unbound module.*Secure_os_core'
expect_private_compile_failure secure_legacy_spawn_negative \
  'Cabol_common.Secure_os.spawn_session_legacy' \
  'Unbound value.*spawn_session_legacy'
expect_private_compile_failure contained_core_negative \
  'Cabol_backend.Pluc_process_contained_core.testing_operations ()' \
  'Unbound module.*Pluc_process_contained_core'
expect_private_compile_failure publication_core_negative \
  'Cabol_backend.Publication_fs_core.testing_operations ()' \
  'Unbound module.*Publication_fs_core'
expect_private_compile_failure publication_bypass_negative \
  'Cabol_backend.Publication_fs.testing_directory Unix.stdin' \
  'Unbound value.*testing_directory'

if test -e "$repo_root/src/family_driver/driver_clock_stubs.c"; then
  echo 'family driver restored its removed OS translation unit' >&2
  exit 1
fi
if rg -n 'cabol_family_driver_(process_group|session_id)|external[[:space:]]+.*cabol_family_driver_' \
    "$repo_root/src/common/secure_os_stubs.c" \
    "$repo_root/src/family_driver/driver_d2_core.ml" \
    "$repo_root/src/family_driver/driver_d3_core.ml"; then
  echo 'family driver restored a legacy OS symbol or private external' >&2
  exit 1
fi
test "$(rg -U -c 'cabol_secure_os_open_lock_at[\s\S]*?openat\([^;]*O_NONBLOCK[^;]*O_NOCTTY' \
  "$repo_root/src/common/secure_os_stubs.c")" = 1

mutated_meta="$workdir/META.mutated"
run_bounded awk '
  /^package "common" \(/ { in_common=1; print; next }
  in_common && /^package / { in_common=0 }
  in_common && /^[[:space:]]*requires[[:space:]]*=[[:space:]]*"digestif\.ocaml unix"[[:space:]]*$/ {
    sub(/digestif\.ocaml/, "digestif")
    replacements++
  }
  { print }
  END { if (replacements != 1) exit 1 }
' "$meta" > "$mutated_meta"
mutated_requires="$(awk '
  /^package "common" \(/ { in_common=1; next }
  in_common && /^[[:space:]]*requires[[:space:]]*=/ { print; exit }
  in_common && /^package / { exit }
' "$mutated_meta" | sed 's/^[[:space:]]*//')"
test "$mutated_requires" = 'requires = "digestif unix"'
run_bounded cp -- "$mutated_meta" "$meta"

mutation_log="$workdir/mutated-meta-link.log"
mutation_status=0
run_bounded env -u OCAMLPATH OCAMLPATH="$consumer_ocamlpath" \
  CAML_LD_LIBRARY_PATH="$consumer_caml_ld_library_path" ocamlfind ocamlc \
  -package cabol.common,cabol.cps,cabol.uplc,cabol.backend,cabol.midnight -linkpkg -o "$workdir/mutated.byte" "$consumer" \
  > "$mutation_log" 2>&1 || mutation_status=$?
echo "Mutated META bytecode link exit: $mutation_status"
test "$mutation_status" -gt 0
test "$mutation_status" -ne 124
grep -Eq 'No implementation provided|No implementations provided' "$mutation_log"
grep -Eq 'Digestif|digestif' "$mutation_log"
run_bounded cp -- "$meta_backup" "$meta"
meta_backup=""

echo 'CABOL common/CPS/UPLC/backend/Midnight findlib bytecode/native link check passed.'
