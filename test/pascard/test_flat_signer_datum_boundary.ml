(* B1 — The flat datum-signer lowering enforces the declared record's
   constructor/arity boundary, exactly like the case path. A flat
   [SignedBy(Datum.x)] body over a two-field record accepts only
   [Constr 0 [bytes; int]] datums carrying the signer; wrong tag,
   missing field, and extra field reject. A wrong-kind UNREAD field at
   the declared arity is accepted — the case path's existing rule (the
   arity gate passes and the unread field is never decoded), a disclosed
   accepted class under the decoding-strictness decision. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic
module Pv3 = Cabol_common.Plutus_v3

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "flat-signer-boundary"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let ctx ~datum ~signatories =
  spending_data ~signatories ~validity_lower:0 ~outputs:[]
  |> with_redeemer_and_script_info ~redeemer:(data_constr 0 [])
       ~script_info:(spending_script_info datum)

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let flat_signer_source =
  {|program FlatSigner;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  accept
end.|}

let good_datum = data_constr 0 [ data_b "owner"; data_i 2000 ]
let wrong_tag_datum = data_constr 99 [ data_b "owner"; data_i 2000 ]
let missing_field_datum = data_constr 0 [ data_b "owner" ]
let extra_field_datum = data_constr 0 [ data_b "owner"; data_i 2000; data_i 7 ]
let wrong_kind_unread_datum = data_constr 0 [ data_b "owner"; data_b "junk" ]
let wrong_kind_read_datum = data_constr 0 [ data_i 7; data_i 2000 ]

(* + well-formed datum with the signer present accepts. *)
let test_well_formed_accepts _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  accept compiled "well-formed datum, signer present"
    (ctx ~datum:good_datum ~signatories:[ "owner" ])

(* + well-formed datum without the signer rejects. *)
let test_wrong_signer_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "well-formed datum, wrong signer"
    (ctx ~datum:good_datum ~signatories:[ "other" ])

(* + wrong constructor tag rejects even when field 0 reads. *)
let test_wrong_tag_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "wrong datum tag"
    (ctx ~datum:wrong_tag_datum ~signatories:[ "owner" ])

(* + missing deadline field rejects. *)
let test_missing_field_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "missing deadline field"
    (ctx ~datum:missing_field_datum ~signatories:[ "owner" ])

(* + extra trailing field rejects (exact-arity gate, like the case path). *)
let test_extra_field_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "extra trailing field"
    (ctx ~datum:extra_field_datum ~signatories:[ "owner" ])

(* + wrong-kind UNREAD field at the declared arity accepts: the arity
   gate passes and the flat body never decodes the deadline (case-path
   rule; disclosed accepted class). *)
let test_wrong_kind_unread_accepts _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  accept compiled "wrong-kind unread deadline"
    (ctx ~datum:wrong_kind_unread_datum ~signatories:[ "owner" ])

(* + wrong-kind READ field (signer slot) rejects. *)
let test_wrong_kind_read_rejects _ =
  let compiled = compile_ok "flat signer" flat_signer_source in
  reject compiled "wrong-kind signer field"
    (ctx ~datum:wrong_kind_read_datum ~signatories:[ "owner" ])

let suite =
  "flat-signer-datum-boundary"
  >::: [ "well-formed datum with signer accepts" >:: test_well_formed_accepts;
         "well-formed datum with wrong signer rejects"
         >:: test_wrong_signer_rejects;
         "wrong datum tag rejects" >:: test_wrong_tag_rejects;
         "missing deadline field rejects" >:: test_missing_field_rejects;
         "extra trailing field rejects" >:: test_extra_field_rejects;
         "wrong-kind unread field accepts (case-path rule)"
         >:: test_wrong_kind_unread_accepts;
         "wrong-kind read field rejects" >:: test_wrong_kind_read_rejects ]

let () = run_test_tt_main suite
