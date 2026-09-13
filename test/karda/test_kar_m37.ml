(* M37 — the Array staged carrier is explicit, and asserts became typed.

   The process-global [canonical_array_staged] ref is gone: the located
   canonical route now carries the [Array_live_impl.staged_result] in the
   route value itself ([`Array_live_staged staged]), so the compile arm reads
   exactly the classification that selected it. The remaining [assert false]
   on an unreachable dispatch shape became a typed KARD-E2019 internal
   refusal, and the compile-stage probe capture cell is private to its
   module.

   Test law trio:
   + staged Array compile works through the explicit state (sequential,
     interleaved compiles each publish their own artifact).
   - the staged failure path surfaces as a structured typed refusal, never
     an [assert] crash (driven end to end with the KARD-E2219 audit refusal
     from M36).
   R reg_M37_no_staged_leak pins that interleaved compiles cannot see a
     stale carrier: identical recompiles stay identical, distinct programs
     stay distinct. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let fingerprint_of_outcome ~label (outcome : Compile.compile_outcome) =
  match outcome.artifacts with
  | Some arts -> arts.build_fingerprint
  | None ->
      assert_failure
        (label ^ ": expected artifacts, got "
        ^ String.concat "; "
            (List.map Diag.to_string outcome.diagnostics))

let compile_ok ~label source =
  fingerprint_of_outcome ~label (Surface.compile_located ~path:label source)

(** Canonical one-shot mint program parameterised by the authority txid. *)
let mint_program ~txid ~threshold =
  Printf.sprintf
    "by_txid: tx`inputs`txid = \"%s\"\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = %d\n\
     require[\"authority once\"] authority_once\n" txid threshold

let txid_a = String.make 64 '1'
let txid_c = String.make 64 '2'

let program_a = mint_program ~txid:txid_a ~threshold:1
let program_c = mint_program ~txid:txid_c ~threshold:1

(** The enrolled family redeemer route (sha256' hashlock): not the Array
    route, so it interleaves a full non-Array compile between Array
    compiles. *)
let program_family =
  let digest = String.make 64 'a' in
  String.concat "\n"
    [ "authorized: [\"ben\"]";
      "signed: authorized in tx`signatories";
      "flags: int' signed";
      "count: +/ flags";
      "signer_ok: count >= 1";
      "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
      "ok: signer_ok & hash_ok";
      "require[\"claim\"] ok" ]

(** + M37: staged compile works via explicit state — two Array compiles with
    a family compile interleaved each publish their own artifact. *)
let test_M37_staged_compile_explicit_state _ =
  let f_a1 = compile_ok ~label:"m37-a1.karda" program_a in
  let f_family = compile_ok ~label:"m37-family.karda" program_family in
  let f_a2 = compile_ok ~label:"m37-a2.karda" program_a in
  assert_equal ~msg:"recompile of A is identical" f_a1 f_a2;
  assert_bool "family compile differs from A" (f_family <> f_a1)

(** - M37: a staged classification failure surfaces as a structured typed
    refusal with its diagnostic code — not an [assert] crash and not a
    missing-carrier Failure. *)
let test_M37_staged_failure_is_typed _ =
  let outcome =
    Surface.compile_located ~path:"m37-boolred.karda"
      "by_txid: tx`inputs`txid = \"1111111111111111111111111111111111111111111111111111111111111111\"\n\
       under_current: tx`mint`policy = script_info`current_policy\n\
       all_minted: &/ under_current\n\
       require[\"one-shot mint\"] all_minted"
  in
  assert_bool "no artifacts on staged typed failure"
    (match outcome.artifacts with None -> true | Some _ -> false);
  (match outcome.diagnostics with
   | [ diagnostic ] when diagnostic.severity = Diag.Error ->
       assert_equal "KARD-E2219" diagnostic.code;
       assert_bool "message is the typed audit refusal"
         (contains_sub ~sub:"parsed but not lowerable" diagnostic.message)
   | diagnostics ->
       assert_failure
         (Printf.sprintf "expected one Error diagnostic, got %d (%s)"
            (List.length diagnostics)
            (String.concat "; " (List.map Diag.to_string diagnostics))))

(** R reg_M37_no_staged_leak — after a NOT-Array route and repeated
    recompiles, each compile's artifact still comes from its own source only. *)
let reg_M37_no_staged_leak _ =
  let f_a1 = compile_ok ~label:"reg-m37-a1.karda" program_a in
  let f_family = compile_ok ~label:"reg-m37-family.karda" program_family in
  let f_c = compile_ok ~label:"reg-m37-c.karda" program_c in
  let f_a2 = compile_ok ~label:"reg-m37-a2.karda" program_a in
  let f_c2 = compile_ok ~label:"reg-m37-c2.karda" program_c in
  assert_equal ~msg:"A stable across interleaving" f_a1 f_a2;
  assert_equal ~msg:"C stable across interleaving" f_c f_c2;
  assert_bool "A and C artifacts are distinct" (f_a1 <> f_c);
  assert_bool "family artifact distinct from Array artifacts" (f_family <> f_a1)

let suite =
  "karda M37 explicit staged state" >::: [
    "M37 staged compile via explicit state"
      >:: test_M37_staged_compile_explicit_state;
    "M37 staged failure is typed not assert"
      >:: test_M37_staged_failure_is_typed;
    "reg_M37_no_staged_leak" >:: reg_M37_no_staged_leak;
]

let () = run_test_tt_main suite
