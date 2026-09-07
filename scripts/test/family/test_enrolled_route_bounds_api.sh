#!/usr/bin/env bash
# Installed source compatibility and private bound-profile construction.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-enrolled-bounds-api.XXXXXX")"
trap 'rm -rf -- "$workdir"' EXIT

cd "$repo_root"
if (( $# > 1 )); then
  echo "usage: $0 [installed-library-prefix]" >&2
  exit 2
fi
if (( $# == 0 )); then
  timeout --kill-after=10s 600s dune build @install
fi
# An explicit prefix permits the exact same source-client gate to establish
# the missing installed API at a pre-change checkout, without overlaying its
# production tree or silently falling back to this candidate's installation.
install_prefix="${1:-$repo_root/_build/install/default/lib}"
test -f "$install_prefix/cabol/backend/META" || test -f "$install_prefix/cabol/META"
export OCAMLPATH="$install_prefix${OCAMLPATH:+:$OCAMLPATH}"
export CAML_LD_LIBRARY_PATH="$install_prefix/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
cd "$workdir"

cat > client.ml <<'ML'
module F = Cabol_backend.Residual_sc_fragment
module R = Cabol_backend.Enrolled_sc_fragment

let get = function Ok x -> x | Error e -> failwith (F.error_message e)
let site : F.site =
  { stable_name = "client";
    loc = { filename = "client.ml"; line_start = 1; line_end = 1;
            col_start = 0; col_end = 1 } }
let () =
  let scope = get (F.make_scope "client") in
  let success = get (F.unit_success ~scope ~site:{site with stable_name = "done"}) in
  (* The old source API remains usable unchanged. *)
  ignore (get (F.signer_present ~scope ~context_var:"ctx"
    ~pkh:(Bytes.make 28 'b') ~site ~reject:"missing" ~success));
  (* The new source client must explicitly select the sealed profile. *)
  ignore (get (R.signer_present ~bounds:R.bounds ~scope ~context_var:"ctx"
    ~pkh:(Bytes.make 28 'b') ~site ~reject:"missing" ~success
    ~overflow_site:{site with stable_name = "overflow"} ~overflow_reject:"too many"));
  assert ((R.bounds.max_signatories, R.bounds.max_outputs,
    R.bounds.max_inputs, R.bounds.max_policies) = (8, 8, 64, 64));
  assert (List.length R.purpose_shapes = 6);
  print_endline "enrolled profile and old source API: PASS"
ML

for compiler in ocamlc ocamlopt; do
  timeout --kill-after=10s 120s ocamlfind "$compiler" -package cabol.backend \
    -linkpkg client.ml -o "client-$compiler"
  timeout --kill-after=10s 30s "./client-$compiler"
done

cat > forged.ml <<'ML'
let forged : Cabol_backend.Enrolled_sc_fragment.bounds =
  { max_signatories = 9; max_outputs = 8; max_inputs = 64; max_policies = 64 }
ML
cat > updated.ml <<'ML'
module R = Cabol_backend.Enrolled_sc_fragment
let altered = { R.bounds with max_signatories = 9 }
ML
for source in forged updated; do
  if timeout --kill-after=10s 120s ocamlfind ocamlc -package cabol.backend \
      -c "$source.ml" > "$source.log" 2>&1; then
    echo "FAIL: installed client constructed an alternative profile ($source)" >&2
    exit 1
  fi
  if ! rg -q 'private type' "$source.log"; then
    cat "$source.log" >&2
    echo "FAIL: profile negative failed for an unrelated reason" >&2
    exit 1
  fi
done
echo 'installed profile construction and update negatives: PASS'
