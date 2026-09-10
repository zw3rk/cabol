(* GEN-2 — Datum field indices come from a user-declared record, not a
   frozen vault/HTLC English ABI table. *)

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

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let spending_data ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "gen2-datum-records"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let with_outputs_data outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = Pv3.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | data -> data

let ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs =
  let output_data =
    List.map
      (fun (pkh, lovelace) ->
        Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  spending_data ~signatories ~validity_lower ~outputs
  |> with_outputs_data output_data
  |> with_redeemer_and_script_info ~redeemer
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

let go_redeemer = data_constr 0 []
let stop_redeemer = data_constr 1 []
let claim_redeemer = data_constr 0 []
let cancel_redeemer = data_constr 1 []

let box_source =
  {|program Box;
params Context
type Box record
  owner: PaymentKeyHash;
  unlock: Integer;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let no_record_owner_source =
  {|program Box;
params Context
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let no_record_beneficiary_source =
  {|program VaultNoRecord;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let vault_record_source =
  {|program VaultRecord;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let missing_field_source =
  {|program BoxMissing;
params Context
type Box record
  owner: PaymentKeyHash;
  unlock: Integer;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.missing);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let swapped_record_source =
  {|program SwappedBox;
params Context
type Box record
  unlock: Integer;
  owner: PaymentKeyHash;
end;
type Action = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Datum.owner);
    require Context.Validity.StartsAtOrAfter(Datum.unlock);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.|}

let box_datum ?(owner = "owner") ?(unlock = 1000) () =
  data_constr 0 [ U.B (Bytes.of_string owner); data_i unlock ]

let swapped_datum ?(unlock = 1000) ?(owner = "owner") () =
  data_constr 0 [ data_i unlock; U.B (Bytes.of_string owner) ]

let vault_datum ?(ben = "ben") ?(cust = "cust") ?(deadline = 1000)
    ?(minimum = 40) () =
  data_constr 0
    [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust);
      data_i deadline; data_i minimum ]

let box_ctx ~redeemer ~datum ~signatories ~validity_lower =
  ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs:[ ("owner", 40) ]

let vault_ctx ~redeemer ~signatories ~validity_lower ~outputs =
  ctx ~redeemer ~datum:(vault_datum ()) ~signatories ~validity_lower ~outputs

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_fail_closed_located ~label ~must_mention src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ " must error: " ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let text = diagnostics_text errors in
  assert_bool
    (label ^ " must not emit a vault residual: " ^ text)
    (not
       (contains_ci text "unknown vault action"
       || contains_ci text "unknown recovery action"
       || contains_ci text "family-fc05"));
  let located =
    List.exists
      (fun (d : Diag.t) -> Option.is_some d.Diag.primary)
      errors
  in
  assert_bool (label ^ " must be located: " ^ text) located;
  assert_bool
    (label ^ " must name the source field or ask for a record: " ^ text)
    (List.exists (fun needle -> contains_ci text needle) must_mention)

(* − Datum.owner without a record fails closed; frozen ABI must not save it. *)
let test_datum_owner_without_record _ =
  assert_fail_closed_located ~label:"Datum.owner without record"
    ~must_mention:[ "owner"; "record" ] no_record_owner_source

(* − Datum.beneficiary without a record must not succeed via the old English
   vault table. *)
let test_datum_beneficiary_without_record _ =
  assert_fail_closed_located ~label:"Datum.beneficiary without record"
    ~must_mention:[ "beneficiary"; "record" ] no_record_beneficiary_source

(* + Box record: owner is Constr 0 field 0, unlock is field 1. *)
let test_box_record_owner_unlock_eval _ =
  let compiled = compile_ok "Box owner/unlock record" box_source in
  assert_equal ~msg:"Box residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Box produced UPLC" (String.length compiled.Arts.uplc_text > 0);
  let datum = box_datum () in
  accept compiled "Go + owner signer + time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ "owner" ]
       ~validity_lower:1000);
  reject compiled "Go + wrong signer"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ "other" ]
       ~validity_lower:1000);
  reject compiled "Go + owner but early time"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ "owner" ]
       ~validity_lower:999);
  accept compiled "Stop + owner signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ "owner" ]
       ~validity_lower:0);
  reject compiled "Stop + wrong signer"
    (box_ctx ~redeemer:stop_redeemer ~datum ~signatories:[ "other" ]
       ~validity_lower:0);
  (* A frozen beneficiary/deadline layout would read index 0 as bytes owner
     and index 2 as the deadline; this 2-field Constr must be the layout. *)
  reject compiled "Go must not treat a 4-field vault datum as Box"
    (box_ctx ~redeemer:go_redeemer ~datum:(vault_datum ~ben:"owner" ())
       ~signatories:[ "owner" ] ~validity_lower:1000)

(* + declaration order owns indices: unlock is 0, owner is 1. *)
let test_swapped_record_order _ =
  let compiled = compile_ok "swapped unlock/owner record" swapped_record_source in
  let datum = swapped_datum () in
  accept compiled "Go + owner at index 1, unlock at index 0"
    (box_ctx ~redeemer:go_redeemer ~datum ~signatories:[ "owner" ]
       ~validity_lower:1000);
  reject compiled "Go + owner bytes in the unlock slot must not sign"
    (box_ctx ~redeemer:go_redeemer
       ~datum:(data_constr 0 [ U.B (Bytes.of_string "owner"); data_i 1000 ])
       ~signatories:[ "owner" ] ~validity_lower:1000)

(* + four-field record in vault order still evals as Constr 0 [ben; cust; deadline; min]. *)
let test_four_field_vault_record_eval _ =
  let compiled = compile_ok "four-field vault record" vault_record_source in
  assert_equal ~msg:"vault-record residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "Claim signer index 0, paid index 0, deadline 2, minimum 3"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ "ben" ]
       ~validity_lower:1000 ~outputs:[ ("ben", 40) ]);
  reject compiled "Claim must not treat custodian as the Claim signer"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ "cust" ]
       ~validity_lower:1000 ~outputs:[ ("ben", 40) ]);
  reject compiled "Claim early time"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ "ben" ]
       ~validity_lower:999 ~outputs:[ ("ben", 40) ]);
  reject compiled "Claim underpaid"
    (vault_ctx ~redeemer:claim_redeemer ~signatories:[ "ben" ]
       ~validity_lower:1000 ~outputs:[ ("ben", 39) ]);
  accept compiled "Cancel signer index 1"
    (vault_ctx ~redeemer:cancel_redeemer ~signatories:[ "cust" ]
       ~validity_lower:0 ~outputs:[ ("other", 0) ]);
  reject compiled "Cancel must not treat beneficiary as the Cancel signer"
    (vault_ctx ~redeemer:cancel_redeemer ~signatories:[ "ben" ]
       ~validity_lower:0 ~outputs:[ ("other", 0) ])

(* − Datum.missing on a declared record is a located unknown-field error. *)
let test_unknown_field_on_declared_record _ =
  assert_fail_closed_located ~label:"Datum.missing on declared record"
    ~must_mention:[ "missing" ] missing_field_source

let suite =
  "gen2-datum-records"
  >::: [ "Datum.owner without a record fail-closes, no vault residual"
         >:: test_datum_owner_without_record;
         "Datum.beneficiary without a record does not use frozen ABI"
         >:: test_datum_beneficiary_without_record;
         "Box record owner/unlock compiles and evals Constr 0 [owner; unlock]"
         >:: test_box_record_owner_unlock_eval;
         "record declaration order owns Constr indices (unlock then owner)"
         >:: test_swapped_record_order;
         "four-field vault record still evals Constr 0 [ben; cust; deadline; min]"
         >:: test_four_field_vault_record_eval;
         "Datum.missing on a declared record is a located unknown-field"
         >:: test_unknown_field_on_declared_record ]

let () = run_test_tt_main suite
