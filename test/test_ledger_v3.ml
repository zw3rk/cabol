(** The ledger vocabulary must describe the layout the backend actually walks.

    This module exists so four frontends stop hand-copying the V3 shape. That
    only helps if the description is right, and "right" here means agreeing
    with [Plutus_v3], which is what the residual builders decode against. A
    description that drifted would be worse than four copies: it would be one
    wrong answer, trusted by everyone. *)

open OUnit2
module L = Cabol_common.Ledger_v3
module P = Cabol_common.Plutus_v3

let field_index def name =
  match L.field_of def name with
  | Some f -> f.L.index
  | None -> assert_failure (def.L.record_name ^ " has no field " ^ name)

let variant_named name =
  match L.variant name with
  | Some v -> v
  | None -> assert_failure ("no ScriptInfo variant " ^ name)

(** The one argument, and the three things it carries. *)
let test_script_context_matches_layout _ =
  assert_equal ~printer:string_of_int P.ScriptContext.constr_tag
    L.script_context.L.constr_tag;
  assert_equal ~printer:string_of_int P.ScriptContext.txinfo_idx
    (field_index L.script_context "tx");
  assert_equal ~printer:string_of_int P.ScriptContext.redeemer_idx
    (field_index L.script_context "redeemer");
  assert_equal ~printer:string_of_int P.ScriptContext.script_info_idx
    (field_index L.script_context "script");
  assert_equal ~msg:"ScriptContext carries exactly three fields"
    ~printer:string_of_int 3
    (List.length L.script_context.L.fields)

(** All six purposes, at the ledger's tags. *)
let test_script_info_variants _ =
  assert_equal ~msg:"six purposes" ~printer:string_of_int 6
    (List.length L.script_info);
  List.iter
    (fun (name, tag) ->
      assert_equal ~msg:(name ^ " tag") ~printer:string_of_int tag
        (variant_named name).L.variant_tag)
    [ ("Minting", P.ScriptInfo.minting_tag);
      ("Spending", P.ScriptInfo.spending_tag);
      ("Rewarding", P.ScriptInfo.rewarding_tag);
      ("Certifying", P.ScriptInfo.certifying_tag);
      ("Voting", P.ScriptInfo.voting_tag);
      ("Proposing", P.ScriptInfo.proposing_tag) ]

(** The datum sits inside Spending, beside the TxOutRef, and it is a Maybe.

    All three facts are the ones the shipped surfaces got wrong: they put the
    datum beside the redeemer, and declared it unconditionally. *)
let test_datum_is_an_optional_field_of_spending _ =
  let spending = variant_named "Spending" in
  (match L.variant_field_of spending "datum" with
  | Some { L.index; ty = L.Maybe_of _; _ } ->
      assert_equal ~msg:"datum index" ~printer:string_of_int
        P.ScriptInfo.Spending.maybe_datum_idx index
  | Some { L.ty; _ } ->
      assert_failure ("datum should be a Maybe, got " ^ L.string_of_ty ty)
  | None -> assert_failure "Spending has no datum field");
  (match L.variant_field_of spending "ref" with
  | Some { L.index; _ } ->
      assert_equal ~msg:"ref index" ~printer:string_of_int
        P.ScriptInfo.Spending.tx_out_ref_idx index
  | None -> assert_failure "Spending has no ref field");
  (* And the redeemer is not among them: it belongs to ScriptContext. *)
  assert_bool "the redeemer is not a field of Spending"
    (L.variant_field_of spending "redeemer" = None);
  assert_bool "the datum is not a field of ScriptContext"
    (L.field_of L.script_context "datum" = None)

(** Minting carries a CurrencySymbol and no datum at all. *)
let test_minting_has_no_datum _ =
  let minting = variant_named "Minting" in
  assert_bool "Minting has no datum"
    (L.variant_field_of minting "datum" = None);
  match L.variant_field_of minting "policy" with
  | Some { L.index; ty = L.Element L.CurrencySymbol; _ } ->
      assert_equal ~printer:string_of_int
        P.ScriptInfo.Minting.currency_symbol_idx index
  | _ -> assert_failure "Minting should carry a CurrencySymbol policy"

(** TxInfo's field positions are the ledger's, including the ones no residual
    builder reads yet — a surface offering a path needs them all. *)
let test_tx_info_matches_layout _ =
  assert_equal ~msg:"sixteen fields" ~printer:string_of_int 16
    (List.length L.tx_info.L.fields);
  List.iter
    (fun (name, index) ->
      assert_equal ~msg:("TxInfo." ^ name) ~printer:string_of_int index
        (field_index L.tx_info name))
    [ ("inputs", P.TxInfo.inputs); ("outputs", P.TxInfo.outputs);
      ("mint", P.TxInfo.mint); ("validity", P.TxInfo.valid_range);
      ("signatories", P.TxInfo.signatories); ("id", P.TxInfo.tx_id);
      ("donation", P.TxInfo.treasury_donation) ]

(** Records referenced by name must resolve, or a surface resolving a path
    would hit a dangling type. *)
let test_referenced_records_resolve _ =
  let rec check ty =
    match ty with
    | L.Record name ->
        assert_bool ("unresolved record " ^ name) (L.record name <> None)
    | L.Sum name ->
        assert_bool ("unresolved sum " ^ name)
          (name = "ScriptInfo" || L.variant name <> None)
    | L.List_of t | L.Maybe_of t -> check t
    | L.Element _ -> ()
  in
  List.iter
    (fun def -> List.iter (fun f -> check f.L.ty) def.L.fields)
    [ L.script_context; L.tx_info ];
  List.iter
    (fun v -> List.iter (fun f -> check f.L.ty) v.L.variant_fields)
    L.script_info

let suite =
  "ledger_v3"
  >::: [ "ScriptContext matches the layout" >:: test_script_context_matches_layout;
         "six ScriptInfo variants" >:: test_script_info_variants;
         "the datum is an optional field of Spending"
         >:: test_datum_is_an_optional_field_of_spending;
         "Minting has no datum" >:: test_minting_has_no_datum;
         "TxInfo matches the layout" >:: test_tx_info_matches_layout;
         "referenced records resolve" >:: test_referenced_records_resolve ]

let () = run_test_tt_main suite
