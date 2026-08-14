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
  } | awk '/^\/nix\/store\/.*\/site-lib/ { print }' | paste -sd: -
)"
test -n "$nix_store_paths"
ocamlpath="$prefix_real/lib:$nix_store_paths"

assert_prefix_packages() {
  local family_path common_path lookup_path
  lookup_path="$1"
  family_path="$(run_bounded env OCAMLPATH="$lookup_path" ocamlfind query cabol.family_evidence)"
  case "$(cd -- "$family_path" && pwd -P)/" in
    "$prefix_real"/*) ;;
    *) return 41 ;;
  esac
  common_path="$(run_bounded env OCAMLPATH="$lookup_path" ocamlfind query cabol.common)"
  case "$(cd -- "$common_path" && pwd -P)/" in
    "$prefix_real"/*) ;;
    *) return 42 ;;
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

real_cmis="$(find "$family_path" -type f -name '*.cmi' -print | sort)"
link_cmis="$(find -L "$family_path" -type f -name '*.cmi' -print | sort)"
test "$real_cmis" = "$link_cmis"
test "$(printf '%s\n' "$real_cmis" | awk 'NF { count++ } END { print count + 0 }')" = 1
test "$(basename -- "$real_cmis")" = cabol_family_evidence.cmi
for artifact in cabol_family_evidence.cma cabol_family_evidence.cmxa cabol_family_evidence.a cabol_family_evidence.cmxs; do
  test -f "$family_path/$artifact"
done

golden='{"schema":"cabol.family.receipt-identity","format_version":1,"language_id":"pascard","language_version":"0.1.0-rc1","route_profile_id":"pascard.provisional.syntax-only","cell_id":"native-showcase","purpose":"spending","operation":"compile","specialization_id":null,"route_profile_sha256":"0000000000000000000000000000000000000000000000000000000000000000"}'
variant='{ "operation": "compile", "schema": "cabol.family.receipt-identity", "route_profile_sha256": "0000000000000000000000000000000000000000000000000000000000000000", "purpose": "spending", "specialization_id": null, "language_version": "0.1.0-rc1", "cell_id": "native-showcase", "format_version": 1, "language_id": "pascard", "route_profile_id": "pascard.provisional.syntax-only" }'
golden_ocaml="$(printf '%s' "$golden" | sed 's/\"/\\\"/g')"
variant_ocaml="$(printf '%s' "$variant" | sed 's/\"/\\\"/g')"
printf '%s\n' \
  'let () =' \
  "  let left = Bytes.of_string \"$golden_ocaml\" in" \
  "  let right = Bytes.of_string \"$variant_ocaml\" in" \
  '  match Cabol_family_evidence.Receipt_r1.parse_raw left, Cabol_family_evidence.Receipt_r1.parse_raw right with' \
  '  | Ok left, Ok right when Cabol_family_evidence.Identity.equal' \
  '      (Cabol_family_evidence.Receipt_r1.Parsed.identity left)' \
  '      (Cabol_family_evidence.Receipt_r1.Parsed.identity right) -> print_endline "identity-equal"' \
  '  | _ -> exit 1' > "$consumer"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -linkpkg -o "$bytecode" "$consumer"
test "$(run_bounded "$bytecode")" = identity-equal
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -linkpkg -o "$native" "$consumer"
test "$(run_bounded "$native")" = identity-equal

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

assert_compile_negative() {
  local name="$1" source="$2" pattern="$3" log status
  log="$workdir/$name.log"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
    -package cabol.family_evidence -c -o "$workdir/$name.cmo" "$source" \
    > "$log" 2>&1
  status=$?
  set -e
  test "$status" -gt 0
  test "$status" -ne 124
  grep -Eq "$pattern" "$log"
}

nominal_modules=(Language_id Language_version Route_profile_id Cell_id Purpose Operation Specialization_id Sha256_hex)
nominal_count=0
for ((left_index = 0; left_index < ${#nominal_modules[@]}; left_index++)); do
  for ((right_index = left_index + 1; right_index < ${#nominal_modules[@]}; right_index++)); do
    left="${nominal_modules[$left_index]}"
    right="${nominal_modules[$right_index]}"
    source="$workdir/nominal_${left}_${right}.ml"
    printf '%s\n' "let cast (value : Cabol_family_evidence.$left.t) : Cabol_family_evidence.$right.t = value" > "$source"
    assert_compile_negative "nominal_${left}_${right}" "$source" \
      'Error: (The value|This expression has type)'
    grep -Eq 'Error: (The value|This expression has type)' "$workdir/nominal_${left}_${right}.log"
    grep -Eq "has type .*Cabol_family_evidence\\.$left\\.t" "$workdir/nominal_${left}_${right}.log"
    grep -Eq 'expected of type' "$workdir/nominal_${left}_${right}.log"
    grep -Eq "Cabol_family_evidence\\.$right\\.t" "$workdir/nominal_${left}_${right}.log"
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
  printf '%s\n' "let cast (value : string) : Cabol_family_evidence.$module.t = value" > "$source"
  assert_compile_negative "alias_${module}" "$source" 'Error: (The value|This expression has type)'
  grep -Eq 'has type .*string|of type .*string' "$workdir/alias_${module}.log"
  grep -Eq 'expected of type' "$workdir/alias_${module}.log"
  grep -Eq "Cabol_family_evidence\\.$module\\.t" "$workdir/alias_${module}.log"
  alias_count=$((alias_count + 1))
done
test "$alias_count" = 8

projection_count=0
construction_count=0
for spec in \
  'Identity|Cabol_family_evidence.Identity.t|language_id' \
  'Route_authority|Cabol_family_evidence.Route_authority.t|authority_identity' \
  'Parsed|Cabol_family_evidence.Receipt_r1.Parsed.t|raw' \
  'Accepted|Cabol_family_evidence.Receipt_r1.Accepted.t|accepted_identity'; do
  IFS='|' read -r name type field <<< "$spec"
  projection="$workdir/project_${name}.ml"
  printf '%s\n' "let project (value : $type) = value.$field" > "$projection"
  assert_compile_negative "project_${name}" "$projection" 'Unbound record field|abstract type'
  grep -Eq 'Unbound record field|abstract type' "$workdir/project_${name}.log"
  projection_count=$((projection_count + 1))
  construction="$workdir/construct_${name}.ml"
  printf '%s\n' "let construct : $type = { $field = Obj.magic () }" > "$construction"
  assert_compile_negative "construct_${name}" "$construction" 'Unbound record field|abstract type'
  grep -Eq 'Unbound record field|abstract type' "$workdir/construct_${name}.log"
  construction_count=$((construction_count + 1))
done
test "$projection_count" = 4
test "$construction_count" = 4

create_count=0
for module in "${nominal_modules[@]}"; do
  source="$workdir/create_${module}.ml"
  printf '%s\n' "let _ = Cabol_family_evidence.$module.create" > "$source"
  assert_compile_negative "create_${module}" "$source" 'Unbound value'
  grep -Eq 'Unbound value.*create' "$workdir/create_${module}.log"
  create_count=$((create_count + 1))
done
for spec in \
  'create_Identity|let _ = Cabol_family_evidence.Identity.create' \
  'create_Route_authority|let _ = Cabol_family_evidence.Route_authority.create' \
  'create_Parsed|let _ = Cabol_family_evidence.Receipt_r1.Parsed.create' \
  'create_Accepted|let _ = Cabol_family_evidence.Receipt_r1.Accepted.create'; do
  IFS='|' read -r name text <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source" 'Unbound value'
  grep -Eq 'Unbound value.*create' "$workdir/$name.log"
  create_count=$((create_count + 1))
done
test "$create_count" = 12

surface_count=0
for spec in \
  'private_core|module _ = Cabol_family_evidence.Core|Unbound module' \
  'functor_make|module _ = Cabol_family_evidence.Make|Unbound module' \
  'registry|let _ = Cabol_family_evidence.Route_authority.registry|Unbound value' \
  'production_authority|let _ = Cabol_family_evidence.production_authority|Unbound value' \
  'set_registry|let _ = Cabol_family_evidence.Route_authority.set_registry|Unbound value' \
  'digest_json|let _ = Cabol_family_evidence.digest_json|Unbound value' \
  'digest_dictionary|let _ = Cabol_family_evidence.digest_dictionary|Unbound value'; do
  IFS='|' read -r name text expected <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source" "$expected"
  grep -Eq "$expected" "$workdir/$name.log"
  surface_count=$((surface_count + 1))
done
test "$surface_count" = 7

fake_root="$workdir/fake/lib"
run_bounded mkdir -p "$fake_root/cabol/family_evidence" "$fake_root/cabol/common"
printf '%s\n' \
  'package "family_evidence" (' \
  '  directory = "family_evidence"' \
  '  version = "poison"' \
  ')' \
  'package "common" (' \
  '  directory = "common"' \
  '  version = "poison-dependency-control"' \
  ')' > "$fake_root/cabol/META"
poisoned_ocamlpath="$fake_root:$ocamlpath"
fake_family_path="$(run_bounded env OCAMLPATH="$poisoned_ocamlpath" ocamlfind query cabol.family_evidence)"
fake_common_path="$(run_bounded env OCAMLPATH="$poisoned_ocamlpath" ocamlfind query cabol.common)"
fake_root_real="$(cd -- "$fake_root" && pwd -P)"
case "$(cd -- "$fake_family_path" && pwd -P)/" in
  "$fake_root_real"/*) ;;
  *) echo 'poison package was not selected from the fake earlier prefix' >&2; exit 1 ;;
esac
case "$(cd -- "$fake_common_path" && pwd -P)/" in
  "$fake_root_real"/*) ;;
  *) echo 'poison dependency control was not independently resolvable' >&2; exit 1 ;;
esac
poison_status=0
assert_prefix_packages "$poisoned_ocamlpath" || poison_status=$?
test "$poison_status" = 41

printf 'receipt R1 installed API boundary passed. nominal=%d same-type=%d aliases=%d projections=%d constructions=%d constructors=%d surface=%d poison-selected=1 poison-common-resolvable=1 poison-family-status=41\n' \
  "$nominal_count" "$same_type_count" "$alias_count" "$projection_count" \
  "$construction_count" "$create_count" "$surface_count"
