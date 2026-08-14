#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_RECEIPT_R1_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-receipt-r1.XXXXXX")"
prefix="$workdir/prefix"
consumer="$workdir/consumer.ml"
bytecode="$workdir/consumer.byte"
native="$workdir/consumer.native"

cleanup() { rm -rf -- "$workdir"; }
trap cleanup EXIT
run_bounded() { timeout "$command_timeout" "$@"; }

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
run_bounded mkdir -p "$prefix"
(
  cd -- "$repo_root"
  run_bounded env -u OCAMLFIND_DESTDIR dune build @install
  run_bounded env -u OCAMLFIND_DESTDIR dune install --prefix "$prefix"
)

prefix_real="$(cd -- "$prefix" && pwd -P)"
# Capture findlib's configured roots with OCAMLPATH unset. Nix exposes the
# package roots through its shell variable, so retain those roots as well
# before replacing OCAMLPATH with the fresh-prefix boundary below.
ambient_ocamlpath="${OCAMLPATH-}"
nix_store_paths="$(
  {
    run_bounded env -u OCAMLPATH ocamlfind printconf path
    printf '%s\n' "$ambient_ocamlpath" | tr ':' '\n'
  } | awk '/^\/nix\/store\/.*\/site-lib\/?$/ { print }' | paste -sd: -
)"
test -n "$nix_store_paths"
ocamlpath="$prefix_real/lib:$nix_store_paths"

assert_prefix_packages() {
  local family_path common_path lookup_path
  lookup_path="$1"
  family_path="$(run_bounded env OCAMLPATH="$lookup_path" ocamlfind query cabol.family_evidence)"
  common_path="$(run_bounded env OCAMLPATH="$lookup_path" ocamlfind query cabol.common)"
  case "$(cd -- "$family_path" && pwd -P)/" in
    "$prefix_real"/*) ;;
    *) return 1 ;;
  esac
  case "$(cd -- "$common_path" && pwd -P)/" in
    "$prefix_real"/*) ;;
    *) return 1 ;;
  esac
}

assert_prefix_packages "$ocamlpath"
family_path="$(run_bounded env OCAMLPATH="$ocamlpath" ocamlfind query cabol.family_evidence)"
common_path="$(run_bounded env OCAMLPATH="$ocamlpath" ocamlfind query cabol.common)"
yojson_path="$(run_bounded env OCAMLPATH="$ocamlpath" ocamlfind query yojson)"
digestif_path="$(run_bounded env OCAMLPATH="$ocamlpath" ocamlfind query digestif.ocaml)"
case "$(cd -- "$yojson_path" && pwd -P)/" in /nix/store/*) ;; *) exit 1 ;; esac
case "$(cd -- "$digestif_path" && pwd -P)/" in /nix/store/*) ;; *) exit 1 ;; esac

meta="$(dirname -- "$family_path")/META"
test -f "$meta"
validate_family_meta() {
  local candidate="$1"
  awk '
    /^package "family_evidence" \(/ { in_stanza=1; print; next }
    in_stanza && /^package / { exit }
    in_stanza { print }
  ' "$candidate" > "$workdir/family_evidence.checked"
  grep -Fx '  requires = "cabol.common yojson"' "$workdir/family_evidence.checked" || return 1
  grep -Eq '^  archive\(byte\) = ' "$workdir/family_evidence.checked" || return 1
  grep -Eq '^  archive\(native\) = ' "$workdir/family_evidence.checked" || return 1
  grep -Eq '^  plugin\(byte\) = ' "$workdir/family_evidence.checked" || return 1
  grep -Eq '^  plugin\(native\) = ' "$workdir/family_evidence.checked" || return 1
}
validate_family_meta "$meta"

real_artifacts="$(find "$family_path" -type f \( -name '*.cmi' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.a' \) -print | sort)"
link_artifacts="$(find -L "$family_path" -type f \( -name '*.cmi' -o -name '*.cma' -o -name '*.cmxa' -o -name '*.a' \) -print | sort)"
test "$real_artifacts" = "$link_artifacts"
test "$(printf '%s\n' "$real_artifacts" | awk 'NF { count++ } END { print count + 0 }')" -ge 4
test "$(printf '%s\n' "$real_artifacts" | awk -F/ '$NF == "cabol_family_evidence.cmi" { count++ } END { print count + 0 }')" = 1

printf '%s\n' \
  'let () =' \
  '  let input = Bytes.of_string "{\"schema\":\"cabol.family.receipt-identity\",\"format_version\":1,\"language_id\":\"pascard\",\"language_version\":\"0.1.0-rc1\",\"route_profile_id\":\"pascard.provisional.syntax-only\",\"cell_id\":\"native-showcase\",\"purpose\":\"spending\",\"operation\":\"compile\",\"specialization_id\":null,\"route_profile_sha256\":\"0000000000000000000000000000000000000000000000000000000000000000\"}" in' \
  '  match Cabol_family_evidence.Receipt_r1.parse_raw input with' \
  '  | Ok parsed -> Printf.printf "%s\n" (Cabol_family_evidence.Sha256_hex.to_string (Cabol_family_evidence.Receipt_r1.Parsed.raw_sha256 parsed))' \
  '  | Error _ -> exit 1' > "$consumer"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -linkpkg -o "$bytecode" "$consumer"
test "$(run_bounded "$bytecode")" = "7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -linkpkg -o "$native" "$consumer"
test "$(run_bounded "$native")" = "7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff"

meta_backup="$workdir/META.backup"
run_bounded cp -- "$meta" "$meta_backup"
mutated_meta="$workdir/META.mutated"
run_bounded awk '
  /^package "family_evidence" \(/ { in_stanza=1; print; next }
  in_stanza && /^package / { in_stanza=0 }
  in_stanza && /^  requires = "cabol.common yojson"$/ { print "  requires = \"cabol.common\""; next }
  { print }
' "$meta" > "$mutated_meta"
if validate_family_meta "$mutated_meta"; then
  echo 'broken family_evidence META stanza passed the real stanza validator' >&2
  exit 1
fi
run_bounded cp -- "$mutated_meta" "$meta"
set +e
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -linkpkg -o "$workdir/mutated.byte" "$consumer" \
  > "$workdir/mutated-meta.log" 2>&1
mutated_status=$?
set -e
run_bounded cp -- "$meta_backup" "$meta"
test "$mutated_status" -gt 0
test "$mutated_status" -ne 124
grep -Eqi 'yojson|No implementation provided|No implementations provided' "$workdir/mutated-meta.log"

nominal_modules=(Language_id Language_version Route_profile_id Cell_id Purpose Operation Specialization_id Sha256_hex)
nominal_count=0
for ((left_index = 0; left_index < ${#nominal_modules[@]}; left_index++)); do
  for ((right_index = left_index + 1; right_index < ${#nominal_modules[@]}; right_index++)); do
    left="${nominal_modules[$left_index]}"
    right="${nominal_modules[$right_index]}"
    source="$workdir/nominal_${left}_${right}.ml"
    log="$workdir/nominal_${left}_${right}.log"
    printf '%s\n' "let cast (value : Cabol_family_evidence.$left.t) : Cabol_family_evidence.$right.t = value" > "$source"
    set +e
    run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
      -c -o "$workdir/nominal_${left}_${right}.cmo" "$source" > "$log" 2>&1
    nominal_status=$?
    set -e
    test "$nominal_status" -gt 0
    test "$nominal_status" -ne 124
    grep -q "$left" "$log"
    grep -q "$right" "$log"
    grep -Eqi 'type|expression|expected' "$log"
    nominal_count=$((nominal_count + 1))
  done
done
test "$nominal_count" = 28

same_type_count=0
for module in "${nominal_modules[@]}"; do
  source="$workdir/same_${module}.ml"
  printf '%s\n' "let cast (value : Cabol_family_evidence.$module.t) : Cabol_family_evidence.$module.t = value" > "$source"
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
    -c -o "$workdir/same_${module}.cmo" "$source"
  same_type_count=$((same_type_count + 1))
done
test "$same_type_count" = 8

alias_count=0
for module in "${nominal_modules[@]}"; do
  source="$workdir/alias_${module}.ml"
  log="$workdir/alias_${module}.log"
  printf '%s\n' "let cast (value : string) : Cabol_family_evidence.$module.t = value" > "$source"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
    -c -o "$workdir/alias_${module}.cmo" "$source" > "$log" 2>&1
  alias_status=$?
  set -e
  test "$alias_status" -gt 0
  test "$alias_status" -ne 124
  grep -q "$module" "$log"
  grep -q 'string' "$log"
  alias_count=$((alias_count + 1))
done
test "$alias_count" = 8

for type_name in Identity Route_authority; do
  source="$workdir/opaque_${type_name}.ml"
  log="$workdir/opaque_${type_name}.log"
  printf '%s\n' "let project (value : Cabol_family_evidence.$type_name.t) = value.any_field" > "$source"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
    -c -o "$workdir/opaque_${type_name}.cmo" "$source" > "$log" 2>&1
  opaque_status=$?
  set -e
  test "$opaque_status" -gt 0
  test "$opaque_status" -ne 124
  grep -Eqi 'Unbound record field|unbound record field|abstract' "$log"
done
for type_name in Parsed Accepted; do
  source="$workdir/opaque_receipt_${type_name}.ml"
  log="$workdir/opaque_receipt_${type_name}.log"
  printf '%s\n' "let project (value : Cabol_family_evidence.Receipt_r1.$type_name.t) = value.any_field" > "$source"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
    -c -o "$workdir/opaque_receipt_${type_name}.cmo" "$source" > "$log" 2>&1
  opaque_status=$?
  set -e
  test "$opaque_status" -gt 0
  test "$opaque_status" -ne 124
  grep -Eqi 'Unbound record field|unbound record field|abstract' "$log"
done

for module in "${nominal_modules[@]}"; do
  source="$workdir/constructor_${module}.ml"
  log="$workdir/constructor_${module}.log"
  printf '%s\n' "let _ = Cabol_family_evidence.$module.create" > "$source"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
    -c -o "$workdir/constructor_${module}.cmo" "$source" > "$log" 2>&1
  constructor_status=$?
  set -e
  test "$constructor_status" -gt 0
  test "$constructor_status" -ne 124
  grep -Eqi 'Unbound value|unbound value' "$log"
done
printf '%s\n' 'let _ = Cabol_family_evidence.Route_authority.registry' > "$workdir/registry.ml"
set +e
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence \
  -c -o "$workdir/registry.cmo" "$workdir/registry.ml" > "$workdir/registry.log" 2>&1
registry_status=$?
set -e
test "$registry_status" -gt 0
grep -Eqi 'Unbound value|Unbound module|unbound value|unbound module' "$workdir/registry.log"

fake="$workdir/fake/lib/cabol"
run_bounded mkdir -p "$fake"
printf '%s\n' 'package "family_evidence" (' 'version = "fake"' ')' > "$fake/META"
if assert_prefix_packages "$workdir/fake/lib:$ocamlpath"; then
  echo 'poisoned ambient package escaped the prefix check' >&2
  exit 1
fi

echo 'receipt R1 installed API boundary passed.'
