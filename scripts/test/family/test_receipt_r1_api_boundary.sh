#!/usr/bin/env bash
set -euo pipefail

command_timeout="${CABOL_RECEIPT_R1_COMMAND_TIMEOUT_SECONDS:-300}"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-receipt-r1.XXXXXX")"
prefix="$workdir/prefix"
consumer="$workdir/consumer.ml"
bytecode="$workdir/consumer.byte"
native="$workdir/consumer.native"

cleanup() {
  local status=$?
  if test "$status" -ne 0; then
    printf 'Receipt API failure evidence retained: %s\n' "$workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
}
trap cleanup EXIT
run_bounded() { timeout "$command_timeout" "$@"; }

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
run_bounded mkdir -p "$prefix"
(
  cd -- "$repo_root"
  run_bounded env -u OCAMLFIND_DESTDIR dune build \
    @install test/family/cabol_family_evidence_r1a1_testable.ml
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
installed_stublibs="$prefix_real/lib/stublibs"
test -f "$installed_stublibs/dllcabol_common_stubs.so"
# Loading cabol.common's bytecode archive during an external compile resolves
# its C stubs immediately. Keep that fresh-prefix runtime directory ahead of
# any ambient stub roots for every consumer and negative compile below.
CAML_LD_LIBRARY_PATH="$installed_stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
export CAML_LD_LIBRARY_PATH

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
  test "$(grep -Ec '^  requires = ' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Ec '^  archive\(byte\) = ' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Ec '^  archive\(native\) = ' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Ec '^  plugin\(byte\) = ' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Ec '^  plugin\(native\) = ' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Fxc '  requires = "cabol.common yojson"' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Fxc '  archive(byte) = "cabol_family_evidence.cma"' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Fxc '  archive(native) = "cabol_family_evidence.cmxa"' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Fxc '  plugin(byte) = "cabol_family_evidence.cma"' "$workdir/family_evidence.checked")" = 1 || return 1
  test "$(grep -Fxc '  plugin(native) = "cabol_family_evidence.cmxs"' "$workdir/family_evidence.checked")" = 1 || return 1
}
validate_family_meta "$meta"

assert_meta_value_mutation_rejected() {
  local name="$1" expected="$2" replacement="$3" mutated="$workdir/META.$1"
  awk -v expected="$expected" -v replacement="$replacement" '
    /^package "family_evidence" \(/ { in_stanza=1 }
    in_stanza && $0 == expected { print replacement; changed++; next }
    { print }
    END { if (changed != 1) exit 91 }
  ' "$meta" > "$mutated"
  if validate_family_meta "$mutated"; then
    echo "wrong family_evidence META $name value passed the exact stanza validator" >&2
    exit 1
  fi
}

assert_meta_value_mutation_rejected archive_byte \
  '  archive(byte) = "cabol_family_evidence.cma"' \
  '  archive(byte) = "wrong_family_evidence.cma"'
assert_meta_value_mutation_rejected archive_native \
  '  archive(native) = "cabol_family_evidence.cmxa"' \
  '  archive(native) = "wrong_family_evidence.cmxa"'
assert_meta_value_mutation_rejected plugin_byte \
  '  plugin(byte) = "cabol_family_evidence.cma"' \
  '  plugin(byte) = "wrong_family_evidence.cma"'
assert_meta_value_mutation_rejected plugin_native \
  '  plugin(native) = "cabol_family_evidence.cmxs"' \
  '  plugin(native) = "wrong_family_evidence.cmxs"'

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
  local name="$1" source="$2" log diagnostic flat status
  log="$workdir/$name.log"
  diagnostic="$workdir/$name.diagnostic"
  flat="$workdir/$name.diagnostic-flat"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
    -package cabol.family_evidence -c -o "$workdir/$name.cmo" "$source" \
    > "$log" 2>&1
  status=$?
  set -e
  test "$status" -gt 0
  test "$status" -ne 124
  awk '
    /^[[:space:]]*Error:/ { in_diagnostic=1 }
    in_diagnostic { print }
    END { if (!in_diagnostic) exit 1 }
  ' "$log" > "$diagnostic"
  tr '\n' ' ' < "$diagnostic" | sed -E 's/[[:space:]]+/ /g' > "$flat"
}

assert_type_mismatch_diagnostic() {
  local name="$1" actual="$2" expected="$3" flat
  flat="$(cat "$workdir/$name.diagnostic-flat")"
  case "$flat" in
    *"has type \"$actual\" but an expression was expected of type \"$expected\""*) ;;
    *) echo "$name did not bind its diagnostic to $actual -> $expected" >&2; return 1 ;;
  esac
}

assert_unbound_diagnostic() {
  local name="$1" kind="$2" symbol="$3" flat
  flat="$(cat "$workdir/$name.diagnostic-flat")"
  case "$flat" in
    *"Error: Unbound $kind \"$symbol\""*) ;;
    *) echo "$name did not bind its diagnostic to unbound $kind $symbol" >&2; return 1 ;;
  esac
}

assert_generated_compile_negative() {
  local name="$1" source="$2" log diagnostic flat status
  log="$workdir/$name.log"
  diagnostic="$workdir/$name.diagnostic"
  flat="$workdir/$name.diagnostic-flat"
  set +e
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -I "$workdir" \
    -package cabol.family_evidence,ounit2 -c -o "$workdir/$name.cmo" "$source" \
    > "$log" 2>&1
  status=$?
  set -e
  test "$status" -gt 0
  test "$status" -ne 124
  awk '
    /^[[:space:]]*Error:/ { in_diagnostic=1 }
    in_diagnostic { print }
    END { if (!in_diagnostic) exit 1 }
  ' "$log" > "$diagnostic"
  tr '\n' ' ' < "$diagnostic" | sed -E 's/[[:space:]]+/ /g' > "$flat"
}

# A source echo containing both nominal names must not satisfy the diagnostic
# oracle when the actual compiler diagnostic reports an unrelated error.
printf '%s\n' \
  'let cast (value : Cabol_family_evidence.Language_id.t) : Cabol_family_evidence.Language_version.t = value' \
  'Error: Unbound value unrelated' > "$workdir/echo-decoy.log"
awk '
  /^[[:space:]]*Error:/ { in_diagnostic=1 }
  in_diagnostic { print }
' "$workdir/echo-decoy.log" | tr '\n' ' ' | sed -E 's/[[:space:]]+/ /g' \
  > "$workdir/echo-decoy.diagnostic-flat"
if assert_type_mismatch_diagnostic echo-decoy \
    Cabol_family_evidence.Language_id.t \
    Cabol_family_evidence.Language_version.t 2>/dev/null; then
  echo 'echoed source satisfied the diagnostic-only nominal oracle' >&2
  exit 1
fi

nominal_modules=(Language_id Language_version Route_profile_id Cell_id Purpose Operation Specialization_id Sha256_hex)
nominal_count=0
for ((left_index = 0; left_index < ${#nominal_modules[@]}; left_index++)); do
  for ((right_index = left_index + 1; right_index < ${#nominal_modules[@]}; right_index++)); do
    left="${nominal_modules[$left_index]}"
    right="${nominal_modules[$right_index]}"
    source="$workdir/nominal_${left}_${right}.ml"
    printf '%s\n' "let cast (value : Cabol_family_evidence.$left.t) : Cabol_family_evidence.$right.t = value" > "$source"
    assert_compile_negative "nominal_${left}_${right}" "$source"
    assert_type_mismatch_diagnostic "nominal_${left}_${right}" \
      "Cabol_family_evidence.$left.t" "Cabol_family_evidence.$right.t"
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
  assert_compile_negative "alias_${module}" "$source"
  assert_type_mismatch_diagnostic "alias_${module}" string \
    "Cabol_family_evidence.$module.t"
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
  assert_compile_negative "project_${name}" "$projection"
  assert_unbound_diagnostic "project_${name}" 'record field' "$field"
  projection_count=$((projection_count + 1))
  construction="$workdir/construct_${name}.ml"
  printf '%s\n' "let construct : $type = { $field = Obj.magic () }" > "$construction"
  assert_compile_negative "construct_${name}" "$construction"
  assert_unbound_diagnostic "construct_${name}" 'record field' "$field"
  construction_count=$((construction_count + 1))
done
test "$projection_count" = 4
test "$construction_count" = 4

create_count=0
for module in "${nominal_modules[@]}"; do
  source="$workdir/create_${module}.ml"
  printf '%s\n' "let _ = Cabol_family_evidence.$module.create" > "$source"
  assert_compile_negative "create_${module}" "$source"
  assert_unbound_diagnostic "create_${module}" value \
    "Cabol_family_evidence.$module.create"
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
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" value "${text#* = }"
  create_count=$((create_count + 1))
done
test "$create_count" = 12

surface_count=0
for spec in \
  'private_core|module _ = Cabol_family_evidence.Core|module|Cabol_family_evidence.Core' \
  'functor_make|module _ = Cabol_family_evidence.Make|module|Cabol_family_evidence.Make' \
  'registry|let _ = Cabol_family_evidence.Route_authority.registry|value|Cabol_family_evidence.Route_authority.registry' \
  'production_authority|let _ = Cabol_family_evidence.production_authority|value|Cabol_family_evidence.production_authority' \
  'set_registry|let _ = Cabol_family_evidence.Route_authority.set_registry|value|Cabol_family_evidence.Route_authority.set_registry' \
  'digest_json|let _ = Cabol_family_evidence.digest_json|value|Cabol_family_evidence.digest_json' \
  'digest_dictionary|let _ = Cabol_family_evidence.digest_dictionary|value|Cabol_family_evidence.digest_dictionary'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  surface_count=$((surface_count + 1))
done
test "$surface_count" = 7

profile_api_source="$workdir/profile_api.ml"
printf '%s\n' \
  'let inspect (authority : Cabol_family_evidence.Route_authority.t) =' \
  '  let suffix = Cabol_family_evidence.Route_profile_d1.source_suffix authority in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.Source_suffix.to_string suffix in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.Source_suffix.equal suffix suffix in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.case_classes authority in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.capabilities authority in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.publication authority in' \
  '  let exits = Cabol_family_evidence.Route_profile_d1.exit_policy authority in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.Exit_policy.entries exits in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.Exit_policy.classify exits 0 in' \
  '  let template = Cabol_family_evidence.Route_profile_d1.template authority in' \
  '  let tokens = Cabol_family_evidence.Route_profile_d1.Template.tokens template in' \
  '  let slots = Cabol_family_evidence.Route_profile_d1.Template.slots template in' \
  '  let _ = Cabol_family_evidence.Route_profile_d1.Template.executable_token template in' \
  '  let _ = Array.map (function Cabol_family_evidence.Route_profile_d1.Fixed value -> value | Cabol_family_evidence.Route_profile_d1.Slot slot -> Cabol_family_evidence.Route_profile_d1.Slot_id.to_string (Cabol_family_evidence.Route_profile_d1.Slot.id slot)) tokens in' \
  '  match Array.to_list slots with' \
  '  | slot :: _ ->' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Slot.direction slot in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Slot.path_policy slot in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Slot.exact_cardinality slot in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Slot.output_leaf slot in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Template.find_slot template (Cabol_family_evidence.Route_profile_d1.Slot.id slot) in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Binding.case_source slot ~absolute_path:"/case/source" in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Binding.root_relative_file slot ~absolute_path:"/case/file" in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Binding.whole_tokens slot [| "opaque" |] in' \
  '      let _ = Cabol_family_evidence.Route_profile_d1.Binding.private_output slot ~route_cwd:"/private" ~argv_token:"out" ~absolute_path:"/private/out" in' \
  '      let result = Cabol_family_evidence.Route_profile_d1.instantiate authority ~case_class:Cabol_family_evidence.Route_profile_d1.Positive [||] in' \
  '      (match result with Ok invocation -> let (_ : string option) = Cabol_family_evidence.Route_profile_d1.Invocation.cwd invocation in let _ = Cabol_family_evidence.Route_profile_d1.Invocation.argv invocation in Cabol_family_evidence.Route_profile_d1.Invocation.profile_sha256 invocation | Error _ -> Cabol_family_evidence.Route_profile_d1.profile_sha256 authority)' \
  '  | [] -> Cabol_family_evidence.Route_profile_d1.profile_sha256 authority' > "$profile_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -c -o "$workdir/profile_api.cmo" "$profile_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -c -o "$workdir/profile_api.cmx" "$profile_api_source"

# Exercise the installed RP-01 constructors and accepted invocation in both
# runtimes. The public registry contains only output routes; no-output cwd is
# covered by the synthetic R1 and D2 tests without enrolling a test authority.
rp01_source="$workdir/rp01_runtime.ml"
cat > "$rp01_source" <<'OCAML'
module E = Cabol_family_evidence
module R = E.Route_profile_d1

let require label condition = if not condition then failwith label
let ok label = function Ok value -> value | Error _ -> failwith label
let rejects label = function Error _ -> () | Ok _ -> failwith label
let output_binding directory slot =
  let leaf = Option.get (R.Slot.output_leaf slot) in
  R.Binding.private_output slot ~route_cwd:directory ~argv_token:leaf
    ~absolute_path:(Filename.concat directory leaf)
  |> ok "valid private output"

let test_route left right authority =
  let template = R.template authority in
  let slots = R.Template.slots template in
  let source_path = Filename.concat (Filename.dirname left) "source.pascard" in
  let binding directory slot =
    match R.Slot.path_policy slot with
    | R.Private_route_output -> output_binding directory slot
    | R.Case_source_path ->
        R.Binding.case_source slot ~absolute_path:source_path |> ok "case source"
    | _ -> failwith "unexpected production input policy"
  in
  let instantiate bindings = R.instantiate authority ~case_class:R.Positive bindings in
  let first = instantiate (Array.map (binding left) slots) |> ok "first invocation" in
  let second = instantiate (Array.map (binding right) slots) |> ok "second invocation" in
  require "first cwd" (R.Invocation.cwd first = Some left);
  require "second cwd" (R.Invocation.cwd second = Some right);
  require "independent cwd" (R.Invocation.cwd first <> R.Invocation.cwd second);
  require "identical argv across roots" (R.Invocation.argv first = R.Invocation.argv second);
  let expected = R.Template.tokens template |> Array.to_list
    |> List.map (function
        | R.Fixed token -> token
        | R.Slot slot ->
            match R.Slot.path_policy slot with
            | R.Private_route_output -> Option.get (R.Slot.output_leaf slot)
            | R.Case_source_path -> source_path
            | _ -> failwith "unexpected production template policy")
    |> Array.of_list in
  require "exact relative output and absolute input argv" (R.Invocation.argv first = expected);
  let copied = R.Invocation.argv first in
  copied.(0) <- "mutated";
  require "defensive argv copy" (R.Invocation.argv first = expected);
  require "profile digest preserved"
    (E.Sha256_hex.equal (R.Invocation.profile_sha256 first) (R.profile_sha256 authority));
  let outputs = Array.to_list slots
    |> List.filter (fun slot -> R.Slot.path_policy slot = R.Private_route_output) in
  require "production outputs exist" (List.length outputs >= 2);
  List.iter (fun slot ->
      let leaf = Option.get (R.Slot.output_leaf slot) in
      let path = Filename.concat left leaf in
      rejects "wrong join" (R.Binding.private_output slot ~route_cwd:right
          ~argv_token:leaf ~absolute_path:path);
      rejects "wrong absolute leaf" (R.Binding.private_output slot ~route_cwd:left
          ~argv_token:leaf ~absolute_path:(Filename.concat left "wrong"));
      rejects "relative cwd" (R.Binding.private_output slot ~route_cwd:"relative"
          ~argv_token:leaf ~absolute_path:path);
      rejects "relative owned path" (R.Binding.private_output slot ~route_cwd:left
          ~argv_token:leaf ~absolute_path:leaf);
      List.iter (fun argv_token ->
          rejects "invalid output token" (R.Binding.private_output slot
              ~route_cwd:left ~argv_token
              ~absolute_path:(Filename.concat left argv_token)))
        ["wrong"; path; "../" ^ leaf; "./" ^ leaf; "nested/" ^ leaf;
         "nested\\" ^ leaf; "."; ".."; ""; leaf ^ "\000"; leaf ^ "\n"; leaf ^ "\t"])
    outputs;
  let swapped = R.Slot.id (List.hd outputs) in
  let mixed = Array.map (fun slot ->
      binding (if R.Slot_id.equal (R.Slot.id slot) swapped then right else left) slot) slots in
  rejects "mixed output directories" (instantiate mixed);
  let missing = Array.to_list slots
    |> List.filter (fun slot -> R.Slot.path_policy slot <> R.Private_route_output)
    |> List.map (binding left) |> Array.of_list in
  rejects "omitted required outputs are not a no-output route" (instantiate missing)

let () =
  let left = Sys.argv.(1) and right = Sys.argv.(2) in
  require "distinct route directories" (left <> right);
  let routes =
    ["fc00", "always-accept"; "fc01", "claim"; "fc01", "port";
     "fc01", "refund"; "fc02", "hello-owner"; "fc03", "multisig-threshold";
     "fc04", "nft-mint-one-shot"; "fc05", "vault-claim-cancel";
     "fc06", "htlc-hashlock"; "fc07", "gift-simple"] in
  let count = ref 0 in
  List.iter (fun language_id ->
      List.iter (fun (cell_id, variant) ->
          let id = E.Family_production_registry.route_profile_id ~language_id ~cell_id ~variant
            |> E.Route_profile_id.of_string |> Option.get in
          let authority = E.Route_authority.lookup id |> Option.get in
          test_route left right authority;
          incr count) routes)
    ["pascard"; "adabasic"; "karda"; "cardalog"];
  require "all forty enrolled routes" (!count = 40 && E.Route_authority.count () = !count);
  print_endline "rp01-runtime=40-routes-passed"
OCAML
run_bounded mkdir "$workdir/route-left" "$workdir/route-right"
route_left="$(cd -- "$workdir/route-left" && pwd -P)"
route_right="$(cd -- "$workdir/route-right" && pwd -P)"
for compiler in ocamlc ocamlopt; do
  runtime="$workdir/rp01.$compiler"
  run_bounded env OCAMLPATH="$ocamlpath" ocamlfind "$compiler" \
    -package cabol.family_evidence -linkpkg -o "$runtime" "$rp01_source"
  runtime_output="$(run_bounded "$runtime" "$route_left" "$route_right")"
  test "$runtime_output" = rp01-runtime=40-routes-passed
  printf '%s: %s\n' "$compiler" "$runtime_output"
done

r2_api_source="$workdir/r2_api.ml"
printf '%s\n' \
  'module R2 = Cabol_family_evidence.Artifact_receipt_r2' \
  'let capture_file generation path bytes length digest =' \
  '  R2.File_fact.capture ~generation ~path ~bytes ~declared_length:length ~declared_sha256:digest' \
  'let capture_invalid file code span =' \
  '  R2.Invalid_source.capture ~file ~expected_code:code ~expected_span:span ~observed_code:code ~observed_span:span' \
  'let candidate generation source invalid_source pretty compact source_map fingerprint blueprint =' \
  '  R2.Candidate.create ~generation ~source ~invalid_source ~pretty_uplc:pretty ~compact_uplc:compact ~source_map ~fingerprint ~blueprint' \
  'let accept (r1 : Cabol_family_evidence.Receipt_r1.Accepted.t) candidate = R2.accept r1 candidate' \
  'let inspect (receipt : R2.Accepted.t) =' \
  '  let generation = R2.Accepted.generation receipt in' \
  '  let source = R2.Accepted.source receipt in' \
  '  let invalid = R2.Accepted.invalid_source receipt in' \
  '  let blueprint = R2.Accepted.blueprint receipt in' \
  '  ignore (R2.Accepted.authority receipt);' \
  '  ignore (R2.Generation.exact_bytes generation, R2.Generation.sha256 generation);' \
  '  ignore (R2.File_fact.generation source, R2.File_fact.path source, R2.File_fact.bytes source, R2.File_fact.length source, R2.File_fact.sha256 source);' \
  '  ignore (R2.Invalid_source.file invalid, R2.Invalid_source.diagnostic_code invalid, R2.Invalid_source.diagnostic_span invalid);' \
  '  ignore (R2.Accepted.pretty_uplc receipt, R2.Accepted.compact_uplc receipt, R2.Accepted.source_map receipt, R2.Accepted.fingerprint receipt);' \
  '  ignore (R2.Optional_file.state blueprint, R2.Optional_file.file blueprint);' \
  '  R2.Accepted.group_sha256 receipt' > "$r2_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -c -o "$workdir/r2_api.cmo" "$r2_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -c -o "$workdir/r2_api.cmx" "$r2_api_source"

r3_api_source="$workdir/r3_api.ml"
printf '%s\n' \
  'module R2 = Cabol_family_evidence.Artifact_receipt_r2' \
  'module R3 = Cabol_family_evidence.Retained_vector_r3' \
  'let capture_exact generation id role bytes length digest =' \
  '  R3.Exact_bytes.capture ~generation ~vector_id:id ~role ~bytes ~declared_length:length ~declared_sha256:digest' \
  'let capture_tool generation id name version support =' \
  '  R3.Tool.capture ~generation ~vector_id:id ~name ~version ~support' \
  'let seal receipt id purpose route input context expected actual tool =' \
  '  R3.Vector.seal receipt ~id ~purpose ~route_profile_id:route ~input ~context ~expected ~actual ~tool' \
  'let inspect (vector : R3.Vector.t) =' \
  '  let input = R3.Vector.input vector in' \
  '  let context = R3.Vector.context vector in' \
  '  let tool = R3.Vector.tool vector in' \
  '  ignore (R3.Vector.artifact_receipt vector, R3.Vector.id vector, R3.Vector.purpose vector, R3.Vector.route_profile_id vector);' \
  '  ignore (R3.Exact_bytes.generation input, R3.Exact_bytes.vector_id input, R3.Exact_bytes.role input, R3.Exact_bytes.bytes input, R3.Exact_bytes.length input, R3.Exact_bytes.sha256 input);' \
  '  ignore (R3.Exact_bytes.generation context, R3.Tool.generation tool, R3.Tool.vector_id tool, R3.Tool.name tool, R3.Tool.version tool, R3.Tool.support tool);' \
  '  ignore (R3.Vector.expected vector, R3.Vector.actual vector);' \
  '  R3.Vector.sha256 vector' \
  'let complete receipt vectors = R3.Complete_set.seal receipt vectors' \
  'let inspect_complete (complete : R3.Complete_set.t) =' \
  '  ignore (R3.Complete_set.artifact_receipt complete, R3.Complete_set.vectors complete);' \
  '  R3.Complete_set.sha256 complete' > "$r3_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -c -o "$workdir/r3_api.cmo" "$r3_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -c -o "$workdir/r3_api.cmx" "$r3_api_source"

r4_api_source="$workdir/r4_api.ml"
printf '%s\n' \
  'module R3 = Cabol_family_evidence.Retained_vector_r3' \
  'module R4 = Cabol_family_evidence.Cost_serialization_r4' \
  'let capture_tool vector name version state =' \
  '  R4.Tool.capture vector ~name ~version ~state' \
  'let capture_cost vector state cpu memory era model reason tool =' \
  '  R4.Cost.capture vector ~state ~cpu ~memory ~ledger_era:era ~cost_model_sha256:model ~reason ~tool' \
  'let capture_serialization vector role state bytes length digest reason tool =' \
  '  R4.Serialization.capture vector ~role ~state ~bytes ~declared_length:length ~declared_sha256:digest ~reason ~tool' \
  'let seal vector cost raw validated double_cbor =' \
  '  R4.Accepted.seal vector ~cost ~raw_flat:raw ~validated_flat:validated ~double_cbor' \
  'let inspect (receipt : R4.Accepted.t) =' \
  '  let cost = R4.Accepted.cost receipt in' \
  '  let raw = R4.Accepted.raw_flat receipt in' \
  '  let cost_tool = R4.Cost.tool cost in' \
  '  let raw_tool = R4.Serialization.tool raw in' \
  '  ignore (R4.Accepted.vector receipt, R4.Accepted.validated_flat receipt, R4.Accepted.double_cbor receipt);' \
  '  ignore (R4.Cost.generation cost, R4.Cost.vector_id cost, R4.Cost.vector_sha256 cost, R4.Cost.state cost, R4.Cost.cpu cost, R4.Cost.memory cost, R4.Cost.ledger_era cost, R4.Cost.cost_model_sha256 cost, R4.Cost.reason cost);' \
  '  ignore (R4.Serialization.generation raw, R4.Serialization.vector_id raw, R4.Serialization.vector_sha256 raw, R4.Serialization.role raw, R4.Serialization.state raw, R4.Serialization.bytes raw, R4.Serialization.length raw, R4.Serialization.sha256 raw, R4.Serialization.reason raw);' \
  '  ignore (R4.Tool.generation cost_tool, R4.Tool.vector_id cost_tool, R4.Tool.vector_sha256 cost_tool, R4.Tool.name cost_tool, R4.Tool.version cost_tool, R4.Tool.state cost_tool, R4.Tool.name raw_tool);' \
  '  R4.Accepted.sha256 receipt' > "$r4_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -c -o "$workdir/r4_api.cmo" "$r4_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -c -o "$workdir/r4_api.cmx" "$r4_api_source"

d3_input_api_source="$workdir/d3_input_api.ml"
printf '%s\n' \
  'module D3 = Cabol_family_evidence.Publication_input_d3' \
  'let seal artifact_receipt retained_vectors r4_facts =' \
  '  D3.seal artifact_receipt retained_vectors r4_facts' \
  'let inspect (accepted : D3.Accepted.t) =' \
  '  ignore (D3.Accepted.artifact_receipt accepted);' \
  '  ignore (D3.Accepted.retained_vectors accepted);' \
  '  ignore (D3.Accepted.r4_facts accepted);' \
  '  D3.Accepted.fact_root accepted' > "$d3_input_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc \
  -package cabol.family_evidence -c -o "$workdir/d3_input_api.cmo" "$d3_input_api_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlopt \
  -package cabol.family_evidence -c -o "$workdir/d3_input_api.cmx" "$d3_input_api_source"

r3_nominal_modules=(Vector_id Tool_name Tool_version)
r3_nominal_count=0
for ((left_index = 0; left_index < ${#r3_nominal_modules[@]}; left_index++)); do
  for ((right_index = left_index + 1; right_index < ${#r3_nominal_modules[@]}; right_index++)); do
    left="${r3_nominal_modules[$left_index]}"
    right="${r3_nominal_modules[$right_index]}"
    source="$workdir/r3_nominal_${left}_${right}.ml"
    printf '%s\n' \
      "let cast (value : Cabol_family_evidence.Retained_vector_r3.$left.t) : Cabol_family_evidence.Retained_vector_r3.$right.t = value" > "$source"
    assert_compile_negative "r3_nominal_${left}_${right}" "$source"
    assert_type_mismatch_diagnostic "r3_nominal_${left}_${right}" \
      "Cabol_family_evidence.Retained_vector_r3.$left.t" \
      "Cabol_family_evidence.Retained_vector_r3.$right.t"
    r3_nominal_count=$((r3_nominal_count + 1))
  done
done
for module in "${r3_nominal_modules[@]}"; do
  source="$workdir/r3_alias_${module}.ml"
  printf '%s\n' \
    "let cast (value : string) : Cabol_family_evidence.Retained_vector_r3.$module.t = value" > "$source"
  assert_compile_negative "r3_alias_${module}" "$source"
  assert_type_mismatch_diagnostic "r3_alias_${module}" string \
    "Cabol_family_evidence.Retained_vector_r3.$module.t"
  r3_nominal_count=$((r3_nominal_count + 1))
done
test "$r3_nominal_count" = 6

r4_nominal_modules=(Natural Ledger_era Reason)
r4_nominal_count=0
for ((left_index = 0; left_index < ${#r4_nominal_modules[@]}; left_index++)); do
  for ((right_index = left_index + 1; right_index < ${#r4_nominal_modules[@]}; right_index++)); do
    left="${r4_nominal_modules[$left_index]}"
    right="${r4_nominal_modules[$right_index]}"
    source="$workdir/r4_nominal_${left}_${right}.ml"
    printf '%s\n' \
      "let cast (value : Cabol_family_evidence.Cost_serialization_r4.$left.t) : Cabol_family_evidence.Cost_serialization_r4.$right.t = value" > "$source"
    assert_compile_negative "r4_nominal_${left}_${right}" "$source"
    assert_type_mismatch_diagnostic "r4_nominal_${left}_${right}" \
      "Cabol_family_evidence.Cost_serialization_r4.$left.t" \
      "Cabol_family_evidence.Cost_serialization_r4.$right.t"
    r4_nominal_count=$((r4_nominal_count + 1))
  done
done
for module in "${r4_nominal_modules[@]}"; do
  source="$workdir/r4_alias_${module}.ml"
  printf '%s\n' \
    "let cast (value : string) : Cabol_family_evidence.Cost_serialization_r4.$module.t = value" > "$source"
  assert_compile_negative "r4_alias_${module}" "$source"
  assert_type_mismatch_diagnostic "r4_alias_${module}" string \
    "Cabol_family_evidence.Cost_serialization_r4.$module.t"
  r4_nominal_count=$((r4_nominal_count + 1))
done
test "$r4_nominal_count" = 6

generated_boundary_source="$workdir/generated_boundary.ml"
generated_testable_source="$repo_root/_build/default/test/family/cabol_family_evidence_r1a1_testable.ml"
test -f "$generated_testable_source"
run_bounded env OCAMLPATH="$ocamlpath" ocamlfind ocamlc -package cabol.family_evidence,ounit2 \
  -c -o "$workdir/Cabol_family_evidence_r1a1_testable.cmo" "$generated_testable_source"
printf '%s\n' \
  'let route_authority (value : Cabol_family_evidence_r1a1_testable.authority) : Cabol_family_evidence.Route_authority.t = value' \
  'let profile_view (value : Cabol_family_evidence_r1a1_testable.authority) =' \
  '  Cabol_family_evidence.Route_profile_d1.case_classes value' > "$generated_boundary_source"
assert_generated_compile_negative generated_boundary_source "$generated_boundary_source"
assert_type_mismatch_diagnostic generated_boundary_source \
  Cabol_family_evidence_r1a1_testable.authority Cabol_family_evidence.Route_authority.t

generated_profile_boundary_source="$workdir/generated_profile_boundary.ml"
printf '%s\n' \
  'let profile_view (value : Cabol_family_evidence_r1a1_testable.authority) =' \
  '  Cabol_family_evidence.Route_profile_d1.template value' > "$generated_profile_boundary_source"
assert_generated_compile_negative generated_profile_boundary_source "$generated_profile_boundary_source"
assert_type_mismatch_diagnostic generated_profile_boundary_source \
  Cabol_family_evidence_r1a1_testable.authority Cabol_family_evidence.Route_authority.t

profile_surface_count=0
for spec in \
  'profile_constructor|let _ = Cabol_family_evidence.Route_profile_d1.make_profile|value|Cabol_family_evidence.Route_profile_d1.make_profile' \
  'slot_constructor|let _ = Cabol_family_evidence.Route_profile_d1.Slot.create|value|Cabol_family_evidence.Route_profile_d1.Slot.create' \
  'template_constructor|let _ = Cabol_family_evidence.Route_profile_d1.Template.create|value|Cabol_family_evidence.Route_profile_d1.Template.create' \
  'binding_constructor|let _ = Cabol_family_evidence.Route_profile_d1.Binding.create|value|Cabol_family_evidence.Route_profile_d1.Binding.create' \
  'source_suffix_parser|let _ = Cabol_family_evidence.Route_profile_d1.Source_suffix.of_string|value|Cabol_family_evidence.Route_profile_d1.Source_suffix.of_string' \
  'profile_digest_generic|let _ = Cabol_family_evidence.Route_profile_d1.digest|value|Cabol_family_evidence.Route_profile_d1.digest' \
  'private_test_module|module _ = Cabol_family_evidence.Route_profile_d1_internal|module|Cabol_family_evidence.Route_profile_d1_internal' \
  'generated_test_module|module _ = Cabol_family_evidence_r1a1_testable|module|Cabol_family_evidence_r1a1_testable'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  profile_surface_count=$((profile_surface_count + 1))
done
test "$profile_surface_count" = 8

r2_surface_count=0
for spec in \
  'r2_private_module|module _ = Cabol_family_evidence.Artifact_receipt_r2_internal|module|Cabol_family_evidence.Artifact_receipt_r2_internal' \
  'r2_authority_bypass|let _ = Cabol_family_evidence.Artifact_receipt_r2.accept_authority|value|Cabol_family_evidence.Artifact_receipt_r2.accept_authority' \
  'r2_accepted_constructor|let _ = Cabol_family_evidence.Artifact_receipt_r2.Accepted.create|value|Cabol_family_evidence.Artifact_receipt_r2.Accepted.create'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  r2_surface_count=$((r2_surface_count + 1))
done

for spec in \
  'r2_accepted_projection|let project (value : Cabol_family_evidence.Artifact_receipt_r2.Accepted.t) = value.r2_candidate|r2_candidate' \
  'r2_accepted_construction|let value : Cabol_family_evidence.Artifact_receipt_r2.Accepted.t = { r2_candidate = Obj.magic (); r2_authority = Obj.magic () }|r2_candidate'; do
  IFS='|' read -r name text field <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" 'record field' "$field"
  r2_surface_count=$((r2_surface_count + 1))
done

for spec in \
  'r2_reject_parsed|Cabol_family_evidence.Receipt_r1.Parsed.t' \
  'r2_reject_authority|Cabol_family_evidence.Route_authority.t'; do
  IFS='|' read -r name actual <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' \
    "let reject (input : $actual) candidate =" \
    '  Cabol_family_evidence.Artifact_receipt_r2.accept input candidate' > "$source"
  assert_compile_negative "$name" "$source"
  assert_type_mismatch_diagnostic "$name" "$actual" \
    Cabol_family_evidence.Receipt_r1.Accepted.t
  r2_surface_count=$((r2_surface_count + 1))
done
test "$r2_surface_count" = 7

r3_surface_count=0
for spec in \
  'r3_private_module|module _ = Cabol_family_evidence.Retained_vector_r3_internal|module|Cabol_family_evidence.Retained_vector_r3_internal' \
  'r3_vector_constructor|let _ = Cabol_family_evidence.Retained_vector_r3.Vector.create|value|Cabol_family_evidence.Retained_vector_r3.Vector.create' \
  'r3_complete_constructor|let _ = Cabol_family_evidence.Retained_vector_r3.Complete_set.create|value|Cabol_family_evidence.Retained_vector_r3.Complete_set.create'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  r3_surface_count=$((r3_surface_count + 1))
done

for spec in \
  'r3_vector_projection|let project (value : Cabol_family_evidence.Retained_vector_r3.Vector.t) = value.vector_receipt|vector_receipt' \
  'r3_vector_construction|let value : Cabol_family_evidence.Retained_vector_r3.Vector.t = { vector_receipt = Obj.magic () }|vector_receipt' \
  'r3_complete_projection|let project (value : Cabol_family_evidence.Retained_vector_r3.Complete_set.t) = value.complete_vectors|complete_vectors' \
  'r3_complete_construction|let value : Cabol_family_evidence.Retained_vector_r3.Complete_set.t = { complete_vectors = Array.empty }|complete_vectors' \
  'r3_exact_projection|let project (value : Cabol_family_evidence.Retained_vector_r3.Exact_bytes.t) = value.exact_bytes|exact_bytes' \
  'r3_exact_construction|let value : Cabol_family_evidence.Retained_vector_r3.Exact_bytes.t = { exact_bytes = Bytes.empty }|exact_bytes' \
  'r3_tool_projection|let project (value : Cabol_family_evidence.Retained_vector_r3.Tool.t) = value.tool_support|tool_support' \
  'r3_tool_construction|let value : Cabol_family_evidence.Retained_vector_r3.Tool.t = { tool_support = Cabol_family_evidence.Retained_vector_r3.Supported }|tool_support'; do
  IFS='|' read -r name text field <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" 'record field' "$field"
  r3_surface_count=$((r3_surface_count + 1))
done

for spec in \
  'r3_reject_r2_candidate|Cabol_family_evidence.Artifact_receipt_r2.Candidate.t' \
  'r3_reject_r1_accepted|Cabol_family_evidence.Receipt_r1.Accepted.t'; do
  IFS='|' read -r name actual <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' \
    "let reject (input : $actual) =" \
    '  Cabol_family_evidence.Retained_vector_r3.Vector.seal input' > "$source"
  assert_compile_negative "$name" "$source"
  assert_type_mismatch_diagnostic "$name" "$actual" \
    Cabol_family_evidence.Artifact_receipt_r2.Accepted.t
  r3_surface_count=$((r3_surface_count + 1))
done
test "$r3_surface_count" = 13

r4_surface_count=0
for spec in \
  'r4_private_module|module _ = Cabol_family_evidence.Cost_serialization_r4_internal|module|Cabol_family_evidence.Cost_serialization_r4_internal' \
  'r4_accepted_constructor|let _ = Cabol_family_evidence.Cost_serialization_r4.Accepted.create|value|Cabol_family_evidence.Cost_serialization_r4.Accepted.create' \
  'r4_cost_constructor|let _ = Cabol_family_evidence.Cost_serialization_r4.Cost.create|value|Cabol_family_evidence.Cost_serialization_r4.Cost.create' \
  'r4_serialization_constructor|let _ = Cabol_family_evidence.Cost_serialization_r4.Serialization.create|value|Cabol_family_evidence.Cost_serialization_r4.Serialization.create' \
  'r4_tool_constructor|let _ = Cabol_family_evidence.Cost_serialization_r4.Tool.create|value|Cabol_family_evidence.Cost_serialization_r4.Tool.create'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  r4_surface_count=$((r4_surface_count + 1))
done

for spec in \
  'r4_accepted_projection|let project (value : Cabol_family_evidence.Cost_serialization_r4.Accepted.t) = value.accepted_vector|accepted_vector' \
  'r4_accepted_construction|let value : Cabol_family_evidence.Cost_serialization_r4.Accepted.t = { accepted_vector = Obj.magic () }|accepted_vector' \
  'r4_cost_projection|let project (value : Cabol_family_evidence.Cost_serialization_r4.Cost.t) = value.cost_state|cost_state' \
  'r4_cost_construction|let value : Cabol_family_evidence.Cost_serialization_r4.Cost.t = { cost_state = Cabol_family_evidence.Cost_serialization_r4.Uncosted }|cost_state' \
  'r4_serialization_projection|let project (value : Cabol_family_evidence.Cost_serialization_r4.Serialization.t) = value.serialization_bytes|serialization_bytes' \
  'r4_serialization_construction|let value : Cabol_family_evidence.Cost_serialization_r4.Serialization.t = { serialization_bytes = None }|serialization_bytes' \
  'r4_tool_projection|let project (value : Cabol_family_evidence.Cost_serialization_r4.Tool.t) = value.tool_state|tool_state' \
  'r4_tool_construction|let value : Cabol_family_evidence.Cost_serialization_r4.Tool.t = { tool_state = Cabol_family_evidence.Cost_serialization_r4.Available }|tool_state'; do
  IFS='|' read -r name text field <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" 'record field' "$field"
  r4_surface_count=$((r4_surface_count + 1))
done

for spec in \
  'r4_reject_r2_accepted|Cabol_family_evidence.Artifact_receipt_r2.Accepted.t' \
  'r4_reject_r3_complete|Cabol_family_evidence.Retained_vector_r3.Complete_set.t'; do
  IFS='|' read -r name actual <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' \
    "let reject (input : $actual) =" \
    '  Cabol_family_evidence.Cost_serialization_r4.Tool.capture input' > "$source"
  assert_compile_negative "$name" "$source"
  assert_type_mismatch_diagnostic "$name" "$actual" \
    Cabol_family_evidence.Retained_vector_r3.Vector.t
  r4_surface_count=$((r4_surface_count + 1))
done
test "$r4_surface_count" = 15

d3_input_surface_count=0
for spec in \
  'd3_input_private_module|module _ = Cabol_family_evidence.Publication_input_d3_internal|module|Cabol_family_evidence.Publication_input_d3_internal' \
  'd3_input_constructor|let _ = Cabol_family_evidence.Publication_input_d3.Accepted.create|value|Cabol_family_evidence.Publication_input_d3.Accepted.create'; do
  IFS='|' read -r name text kind symbol <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" "$kind" "$symbol"
  d3_input_surface_count=$((d3_input_surface_count + 1))
done

for spec in \
  'd3_input_projection|let project (value : Cabol_family_evidence.Publication_input_d3.Accepted.t) = value.accepted_r4_facts|accepted_r4_facts' \
  'd3_input_construction|let value : Cabol_family_evidence.Publication_input_d3.Accepted.t = { accepted_r4_facts = Array.empty }|accepted_r4_facts'; do
  IFS='|' read -r name text field <<< "$spec"
  source="$workdir/$name.ml"
  printf '%s\n' "$text" > "$source"
  assert_compile_negative "$name" "$source"
  assert_unbound_diagnostic "$name" 'record field' "$field"
  d3_input_surface_count=$((d3_input_surface_count + 1))
done

source="$workdir/d3_input_reject_r1.ml"
printf '%s\n' \
  'let reject (input : Cabol_family_evidence.Receipt_r1.Accepted.t) =' \
  '  Cabol_family_evidence.Publication_input_d3.seal input' > "$source"
assert_compile_negative d3_input_reject_r1 "$source"
assert_type_mismatch_diagnostic d3_input_reject_r1 \
  Cabol_family_evidence.Receipt_r1.Accepted.t \
  Cabol_family_evidence.Artifact_receipt_r2.Accepted.t
d3_input_surface_count=$((d3_input_surface_count + 1))
test "$d3_input_surface_count" = 5

testable_install_count="$(find "$prefix_real" -type f \( -name '*r1a1*' -o -name '*r2_testable*' -o -name '*testable*' -o -name '*.ml.inc' \) -print | wc -l | tr -d ' ')"
test "$testable_install_count" = 0
installed_forbidden="$(find "$family_path" -type f \( -name '*r1a1*' -o -name '*r2_testable*' -o -name '*testable*' -o -name '*.ml.inc' -o -iname '*fixture*.cmi' -o -iname '*fixture*.cma' -o -iname '*fixture*.cmxa' -o -iname '*fixture*.cmxs' \) -print)"
test -z "$installed_forbidden"
for archive in "$family_path"/*.cma "$family_path"/*.cmxa "$family_path"/*.cmxs; do
  test -f "$archive"
  if run_bounded ocamlobjinfo "$archive" | grep -Eqi 'r1a1|r2_testable|testable|receipt_r1a1|receipt_r2_testable|fixture'; then
    echo "generated or fixture module found in installed archive: $archive" >&2
    exit 1
  fi
done

profile_signature_fragment="$workdir/profile_signature.fragment"
awk '
  /^module Route_profile_d1 : sig$/ { in_profile=1 }
  in_profile { print }
  in_profile && /^end$/ { exit }
' "$repo_root/src/family_evidence/cabol_family_evidence.mli" > "$profile_signature_fragment"
if grep -Fq 'Parsed.t' "$profile_signature_fragment"; then
  echo 'Route_profile_d1 public signature mentions Receipt_r1.Parsed.t' >&2
  exit 1
fi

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

printf 'receipt R1/R2/R3/R4/D3-input installed API boundary passed. nominal=%d same-type=%d aliases=%d projections=%d constructions=%d constructors=%d surface=%d profile-surface=%d r2-surface=%d r3-nominal=%d r3-surface=%d r4-nominal=%d r4-surface=%d d3-input-surface=%d poison-selected=1 poison-common-resolvable=1 poison-family-status=41\n' \
  "$nominal_count" "$same_type_count" "$alias_count" "$projection_count" \
  "$construction_count" "$create_count" "$surface_count" "$profile_surface_count" \
  "$r2_surface_count" "$r3_nominal_count" "$r3_surface_count" \
  "$r4_nominal_count" "$r4_surface_count" "$d3_input_surface_count"
