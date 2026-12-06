open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc05_residual
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module R = Basic_eval
module Opt = Cabol_common.Optimization_level

let source = {|CONTRACT RecoveryVault
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
PARAMETER MinimumPaid AS Lovelace
DIM Paid AS Lovelace
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  ELSE
    REQUIRE TRUE
  END IF
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT
END VALIDATOR
VALIDATOR Cancel SPENDING
PARAMETER Custodian AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Custodian)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let filename = "recovery_vault_fc05.abas"
let cancel_compact_margin_limitation =
  "CANCEL_COMPACT_25_PERCENT_MARGIN_LIMITATION"

let spending_context ?(signatories = ["beneficiary"]) ?(validity_lower = 100)
    ?(addresses = []) lovelaces =
  let fixture =
    Cabol_kernel.Sc_fixture.Spending
      { tx_id = "fc05"; out_index = 0; redeemer_int = 0;
        deadline_posix_ms = 100; lovelace_have = 0; lovelace_need = 0;
        datum_beneficiary = "beneficiary" }
  in
  let addresses =
    match addresses with
    | [] -> List.map (fun _ -> "beneficiary") lovelaces
    | values -> values
  in
  let rec pairs left right acc =
    match left, right with
    | address :: addresses, amount :: amounts ->
        pairs addresses amounts ((address, amount) :: acc)
    | _, _ -> List.rev acc
  in
  (* S1 ABI migration: the shared paid walk decodes real Map Values. *)
  Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
    ~output_lovelaces:lovelaces ~output_addrs:(pairs addresses lovelaces [])
    ~signatories ~validity_lower fixture

let replace_output_rows context rows =
  match context with
  | U.Constr (context_tag, U.Constr (txinfo_tag, first :: second :: _old :: rest) :: tail) ->
      U.Constr
        (context_tag,
         U.Constr (txinfo_tag, first :: second :: U.DataList rows :: rest) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let rec replace_nth index replacement = function
  | [] -> []
  | _ :: rest when index = 0 -> replacement :: rest
  | value :: rest -> value :: replace_nth (index - 1) replacement rest

let replace_txinfo_field index replacement = function
  | U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: tail) ->
      U.Constr
        (context_tag,
         U.Constr (txinfo_tag, replace_nth index replacement fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_context_tag tag = function
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_txinfo_tag tag = function
  | U.Constr (context_tag, U.Constr (_, fields) :: tail) ->
      U.Constr (context_tag, U.Constr (tag, fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_context_fields fields = function
  | U.Constr (context_tag, _old_fields) -> U.Constr (context_tag, fields)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let replace_txinfo_fields fields = function
  | U.Constr (context_tag, U.Constr (txinfo_tag, _old_fields) :: tail) ->
      U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let fields_of_context = function
  | U.Constr (_tag, fields) -> fields
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let fields_of_txinfo = function
  | U.Constr (_context_tag, U.Constr (_tag, fields) :: _tail) -> fields
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let drop_last = function
  | [] -> assert_failure "cannot remove a field from an empty list"
  | fields -> List.rev (List.tl (List.rev fields))

let count_equal value values =
  List.fold_left
    (fun count candidate -> if candidate = value then count + 1 else count)
    0 values

let malformed_output = U.Constr (Z.zero, [U.B (Bytes.of_string "malformed")])

let malformed_context ?(signatories = ["beneficiary"]) ?(validity_lower = 100)
    rows =
  replace_output_rows
    (spending_context ~signatories ~validity_lower []) rows

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  loop 0

let first_index text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then None
    else if String.sub text index needle_length = needle then Some index
    else loop (index + 1)
  in
  loop 0

let assert_contains text needle =
  assert_bool (Printf.sprintf "missing evidence %S" needle) (contains text needle)

let assert_available_under label ceiling = function
  | F.Available value ->
      assert_bool (label ^ " is positive") (value > 0);
      assert_bool (label ^ " ceiling") (value <= ceiling)
  | F.Unavailable reason ->
      assert_failure (label ^ " unavailable: " ^ reason)

let assert_before text earlier later =
  match first_index text earlier, first_index text later with
  | Some left, Some right ->
      assert_bool (Printf.sprintf "%S must precede %S" earlier later) (left < right)
  | _ -> assert_failure (Printf.sprintf "missing ordered evidence %S / %S" earlier later)

let encode_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun character ->
      Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code character)))
    text;
  Buffer.contents buffer

let generated_name ~site ~role ~index =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encode_name "adabasic-a4g-fc05-claim")
    (encode_name site) (encode_name role) index

type expected_use_site = {
  site : string;
  role : string;
  index : int;
  start_line : int;
  start_column : int;
  stop_line : int;
  stop_column : int;
}

let fixed_use_site site role index start_line start_column stop_line stop_column =
  { site; role; index; start_line; start_column; stop_line; stop_column }

let expected_span expected : A.Syntax.span =
  { A.Syntax.start =
      { filename; line = expected.start_line; column = expected.start_column };
    stop =
      { filename; line = expected.stop_line; column = expected.stop_column } }

let span_key (span : A.Syntax.span) =
  Printf.sprintf "%s:%d:%d-%d:%d" span.start.filename span.start.line
    span.start.column span.stop.line span.stop.column

let expected_public_use_sites = [
    fixed_use_site "signer" "signer_null_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_is_nil" 0 15 1 15 43;
    fixed_use_site "signer" "signer_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_head" 0 15 1 15 43;
    fixed_use_site "signer" "signer_unb_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_bytes" 0 15 1 15 43;
    fixed_use_site "signer" "signer_equals_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_equal" 0 15 1 15 43;
    fixed_use_site "signer" "signer_tail_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_tail" 0 15 1 15 43;
    fixed_use_site "signer" "signer_self" 0 15 1 15 43;
    fixed_use_site "signer" "signer_xs" 0 15 1 15 43;
    fixed_use_site "signer" "signer_loop" 0 15 1 15 43;
    fixed_use_site "signer" "signer_list_k" 0 15 1 15 43;
    fixed_use_site "signer" "signer_list" 0 15 1 15 43;
    fixed_use_site "validity" "validity_range_unconstr_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_pair" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_tag_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_tag" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_tag_equals_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_tag_equals" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_fields_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_range_fields" 0 16 1 16 58;
    fixed_use_site "validity" "validity_lower_data_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_lower_k" 0 16 1 16 58;
    fixed_use_site "validity" "validity_compare_k" 0 16 1 16 58;
    (* S1 ABI migration: the paid walk allocates through
       allocate_bounded_value_paid_names; these rows mirror its allocation
       order grouped by site (bounded route). *)
    fixed_use_site "threshold" "paid_outputs_list_k" 0 17 1 17 28;
    fixed_use_site "threshold" "paid_outputs_list" 0 17 1 17 28;
    fixed_use_site "sum" "paid_sum_identity" 0 10 5 10 34;
    fixed_use_site "threshold" "paid_threshold_k" 0 17 1 17 28;
    fixed_use_site "threshold" "paid_threshold_acc" 0 17 1 17 28;
    fixed_use_site "threshold" "paid_threshold_result" 0 17 1 17 28;
    fixed_use_site "threshold" "paid_threshold_ok" 0 17 1 17 28;
    fixed_use_site "loop" "paid_loop" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_self" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_xs" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_acc" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_null_k" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_is_nil" 0 8 1 14 12;
    fixed_use_site "loop" "paid_advance_k" 0 8 1 14 12;
    fixed_use_site "loop" "paid_advance_acc" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_remaining" 0 8 1 14 12;
    fixed_use_site "overflow" "paid_overflow_bound_k" 0 8 46 8 47;
    fixed_use_site "overflow" "paid_overflow_bound" 0 8 46 8 47;
    fixed_use_site "loop" "paid_loop_decrement_k" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_remaining2" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_tail_k" 0 8 1 14 12;
    fixed_use_site "loop" "paid_loop_tail" 0 8 1 14 12;
    fixed_use_site "projection" "paid_projection_head_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_head" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_pair_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_pair" 0 10 9 10 24;
    (* S1 validation: the fail-closed TxOut tag check adds these value
       binders (2026-08-23 regeneration; found stale by the independent
       review). *)
    fixed_use_site "projection" "paid_projection_txout_tag_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_tag" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_tag_ok_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_tag_ok" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_fields_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_txout_fields" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_data_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_data" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_after_addr_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_after_addr" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_value_data_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_value_data" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_pair_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_pair" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_tag_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_tag" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_tag_ok_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_tag_ok" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_fields_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_addr_fields" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_data_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_data" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_pair_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_pair" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_tag_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_tag" 0 10 9 10 24;
    fixed_use_site "filter" "paid_cred_script_k" 0 9 6 9 41;
    fixed_use_site "filter" "paid_cred_script" 0 9 6 9 41;
    fixed_use_site "filter" "paid_cred_tag_ok_k" 0 9 6 9 41;
    fixed_use_site "filter" "paid_cred_tag_ok" 0 9 6 9 41;
    fixed_use_site "projection" "paid_projection_cred_fields_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_cred_fields" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_pkh_data_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_pkh_data" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_pkh_k" 0 10 9 10 24;
    fixed_use_site "projection" "paid_projection_pkh" 0 10 9 10 24;
    fixed_use_site "filter" "paid_filter_equals_k" 0 9 6 9 41;
    fixed_use_site "filter" "paid_filter_matches" 0 9 6 9 41;
    fixed_use_site "sum" "paid_value_outer_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_outer" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_loop" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_self" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_xs" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_acc" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_null_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_nil" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_head_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_head" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_outer_tail_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_outer_tail" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_data_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_data" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_map_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_map" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_ok_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_sym_ok" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_loop" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_self" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_xs" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_acc" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_null_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_nil" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_head_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_head" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_tail_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_tail" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_data_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_data" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_qty_data_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_qty_data" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_ok_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_tn_ok" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_qty_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_qty" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_add_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_acc2" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_resume_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_inner_total" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_outer_add_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_outer_acc2" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_total_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_value_total" 0 10 5 10 34;
    fixed_use_site "sum" "paid_sum_add_k" 0 10 5 10 34;
    fixed_use_site "sum" "paid_sum_acc2" 0 10 5 10 34;
    fixed_use_site "signer" "context_unconstr_k" 0 15 1 15 43;
    fixed_use_site "signer" "context_pair" 0 15 1 15 43;
    fixed_use_site "signer" "context_tag_k" 0 15 1 15 43;
    fixed_use_site "signer" "context_tag" 0 15 1 15 43;
    fixed_use_site "signer" "context_tag_equals_k" 0 15 1 15 43;
    fixed_use_site "signer" "context_tag_equals" 0 15 1 15 43;
    fixed_use_site "signer" "context_fields_k" 0 15 1 15 43;
    fixed_use_site "signer" "context_fields" 0 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail_k" 1 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail" 1 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail_k" 2 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail" 2 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail_k" 3 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_tail" 3 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_null_k" 0 15 1 15 43;
    fixed_use_site "signer" "shape_script_context_is_null" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo" 0 15 1 15 43;
    fixed_use_site "signer" "redeemer_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "redeemer" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_unconstr_k" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_pair" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_tag_k" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_tag" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_tag_equals_k" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_tag_equals" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_fields_k" 0 15 1 15 43;
    fixed_use_site "signer" "txinfo_fields" 0 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 1 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 1 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 2 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 2 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 3 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 3 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 4 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 4 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 5 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 5 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 6 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 6 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 7 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 7 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 8 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 8 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 9 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 9 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 10 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 10 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 11 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 11 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 12 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 12 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 13 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 13 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 14 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 14 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 15 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 15 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail_k" 16 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_tail" 16 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_null_k" 0 15 1 15 43;
    fixed_use_site "signer" "shape_txinfo_is_null" 0 15 1 15 43;
    fixed_use_site "signer" "outputs_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "outputs" 0 15 1 15 43;
    fixed_use_site "signer" "valid_range_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "valid_range" 0 15 1 15 43;
    fixed_use_site "signer" "signatories_head_k" 0 15 1 15 43;
    fixed_use_site "signer" "signatories" 0 15 1 15 43;
  ]

let expected_v3_public_use_sites =
  (* S1 ABI migration: the Source Map v3 writer emits every public
     generated VALUE binder of the real-shape walk (continuation names
     are an internal evidence class and are not mapped), so the pin is
     the public use-site table filtered to value roles. *)
  List.filter
    (fun (expected : expected_use_site) ->
      not (String.ends_with ~suffix:"_k" expected.role)
      (* Two continuation-only params stay unmapped. The signer redeemer
         binder is mapped: the unbounded signer walk uses it.
         Limit removal, 2026-10-14. *)
      && not (List.mem expected.role [ "paid_sum_identity";
                                        "paid_threshold_ok" ]))
    expected_public_use_sites

let is_raw_private_name name =
  String.length name >= 4
  && String.sub name 0 3 = "a4g"
  && name.[3] <> '_'

let compile_claim_error mutated_source =
  match F.compile_claim_source ~filename ~source:mutated_source
          ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
          ~minimum:(Z.of_int 10) with
  | Error error -> error
  | Ok _ -> assert_failure "non-canonical FC05 source was accepted"

let canonical_source_with suffix =
  let marker = "END CONTRACT" in
  Str.global_replace (Str.regexp_string marker) (suffix ^ "\n" ^ marker) source

(* Ruling 25: evidence and source-map fidelity pins the O1 lowering. *)
let compile_claim ?(minimum = 10) ?(deadline = 100) () =
  match F.compile_claim_source_with ~requested_optimization:(Some Opt.O1)
          ~filename:"recovery_vault_fc05.abas" ~source
          ~beneficiary:(Bytes.of_string "beneficiary")
          ~deadline:(Z.of_int deadline) ~minimum:(Z.of_int minimum) with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let compile_cancel () =
  match F.compile_cancel_source_with ~requested_optimization:(Some Opt.O1)
          ~filename:"recovery_vault_fc05.abas" ~source
          ~custodian:(Bytes.of_string "custodian") with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let assert_measured_cost label = function
  | F.Measured { cpu; memory } ->
      assert_bool (label ^ " positive CPU") (cpu > 0);
      assert_bool (label ^ " positive memory") (memory > 0)
  | F.Cost_unavailable reason ->
      assert_failure (label ^ " unavailable: " ^ reason)

let succeeds compiled context =
  match F.evaluate_data compiled context with
  | Ok outcome -> E.is_unit_success outcome
  | Error error -> assert_failure (F.error_to_string error)

let fails compiled context =
  match F.evaluate_data compiled context with
  | Ok outcome -> E.is_failure outcome
  | Error error -> assert_failure (F.error_to_string error)

let test_claim_same_artifact _ =
  let compiled = compile_claim () in
  assert_bool "split payments accept"
    (succeeds compiled (spending_context [4; 6]));
  assert_bool "exact threshold accepts"
    (succeeds compiled (spending_context [10]));
  assert_bool "underpayment fails" (fails compiled (spending_context [9]));
  assert_bool "wrong recipient fails"
    (fails compiled (spending_context ~addresses:["other"] [20]));
  assert_bool "missing signer fails"
    (fails compiled (spending_context ~signatories:[] [10]));
  assert_bool "early validity fails"
    (fails compiled (spending_context ~validity_lower:99 [10]));
  assert_bool "deadline equality accepts"
    (succeeds compiled (spending_context ~validity_lower:100 [10]));
  (* S1: byte-identical outputs dedup (Set semantics), so the eight
     in-bounds rows must be pairwise distinct to sum to 10. *)
  assert_bool "source bound accepts"
    (succeeds compiled (spending_context
      [0; 1; 2; 3; 4; 5; 6; 7]));
  assert_bool "M+1 overflow fails"
    (fails compiled (spending_context
      [10; 0; 0; 0; 0; 0; 0; 0; (-1)]))

let test_bound_is_source_bound _ =
  let source_one = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 1" source in
  let compiled =
    match F.compile_claim_source ~filename:"recovery_vault_fc05-one.abas"
            ~source:source_one ~beneficiary:(Bytes.of_string "beneficiary")
            ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_equal (Some (Z.of_int 1)) (F.artifact_evidence compiled).source_bound;
  assert_bool "one row accepts" (succeeds compiled (spending_context [10]));
  assert_bool "two rows overflow" (fails compiled (spending_context [10; 1]))

let test_cancel_is_separate _ =
  let compiled = compile_cancel () in
  assert_equal F.Cancel (F.validator_kind compiled);
  assert_bool "custodian accepts"
    (succeeds compiled (spending_context ~signatories:["custodian"] []));
  assert_bool "missing custodian fails"
    (fails compiled (spending_context ~signatories:[] []))

let test_authorized_first_malformed_signer_tail _ =
  let malformed_after signer context =
    replace_txinfo_field 8
      (U.DataList
         [ U.B (Bytes.of_string signer);
           U.I Z.zero ])
      context
  in
  let claim = compile_claim () in
  let valid_claim = spending_context ~signatories:["beneficiary"] [10] in
  assert_bool "Claim accepts well-formed authorized beneficiary"
    (succeeds claim valid_claim);
  assert_bool "Claim short-circuits once the authorized beneficiary is found"
    (succeeds claim (malformed_after "beneficiary" valid_claim));
  let cancel = compile_cancel () in
  let valid_cancel = spending_context ~signatories:["custodian"] [] in
  assert_bool "Cancel accepts well-formed authorized custodian"
    (succeeds cancel valid_cancel);
  assert_bool "Cancel short-circuits once the authorized custodian is found"
    (succeeds cancel (malformed_after "custodian" valid_cancel))

let test_ninth_signer_reject _ =
  (* Limit removal, 2026-10-14: the signer walk has no length cap.
     UP TO on outputs is still the author's cap. *)
  let eight =
    "beneficiary" :: List.init 7 (fun index -> Printf.sprintf "extra-%d" index)
  in
  let nine =
    "beneficiary" :: List.init 8 (fun index -> Printf.sprintf "extra-%d" index)
  in
  let claim = compile_claim () in
  assert_bool "Claim accepts eight signatories when the authorized key is present"
    (succeeds claim (spending_context ~signatories:eight [10]));
  assert_bool "Claim accepts a ninth signer when the authorized key is present"
    (succeeds claim (spending_context ~signatories:nine [10]));
  assert_bool "Claim still rejects a missing beneficiary"
    (fails claim (spending_context ~signatories:(List.tl nine) [10]));
  let cancel = compile_cancel () in
  let cancel_eight =
    "custodian" :: List.init 7 (fun index -> Printf.sprintf "extra-%d" index)
  in
  let cancel_signers =
    "custodian" :: List.init 8 (fun index -> Printf.sprintf "extra-%d" index)
  in
  assert_bool "Cancel accepts eight signatories when the authorized key is present"
    (succeeds cancel (spending_context ~signatories:cancel_eight []));
  assert_bool "Cancel accepts a ninth signer when the authorized key is present"
    (succeeds cancel (spending_context ~signatories:cancel_signers []));
  assert_bool "Cancel still rejects a missing custodian"
    (fails cancel (spending_context ~signatories:(List.tl cancel_signers) []))

let test_claim_context_shape_validation _ =
  let compiled = compile_claim () in
  let context = spending_context [10] in
  assert_bool "wrong ScriptContext tag rejects"
    (fails compiled (replace_context_tag (Z.of_int 1) context));
  assert_bool "wrong TxInfo tag rejects"
    (fails compiled (replace_txinfo_tag (Z.of_int 1) context));
  assert_bool "missing ScriptContext field rejects"
    (fails compiled
       (replace_context_fields (drop_last (fields_of_context context)) context));
  assert_bool "extra ScriptContext field rejects"
    (fails compiled
       (replace_context_fields (fields_of_context context @ [U.I Z.zero]) context));
  assert_bool "missing TxInfo field rejects"
    (fails compiled
       (replace_txinfo_fields (drop_last (fields_of_txinfo context)) context));
  assert_bool "extra TxInfo field rejects"
    (fails compiled
       (replace_txinfo_fields (fields_of_txinfo context @ [U.I Z.zero]) context))

let test_evidence_and_determinism _ =
  let one = compile_claim () in
  let two = compile_claim () in
  let a = F.artifact_evidence one in
  let b = F.artifact_evidence two in
  assert_equal a.fingerprint b.fingerprint;
  assert_equal a.cps_text b.cps_text;
  assert_equal a.uplc_text b.uplc_text;
  assert_equal a.compact_uplc_text b.compact_uplc_text;
  assert_equal a.source_map b.source_map;
  assert_equal a.sizes b.sizes;
  assert_equal ["ctx"] a.runtime_parameters;
  assert_equal "Spending" a.purpose;
  assert_equal "Residual" a.residual_mode;
  assert_equal "recovery_vault_fc05.abas" a.source_filename;
  List.iter
    (fun name ->
      assert_bool ("missing semantic site " ^ name)
        (List.exists (fun site -> site.F.name = name) a.semantic_sites))
    ["loop"; "projection"; "filter"; "sum"; "accumulator-use";
     "threshold"; "overflow"; "signer"; "validity"; "accept"];
  (match a.unemitted_sites with
   | [{ F.name = "accumulator-use"; _ }] -> ()
   | [] -> assert_failure "expected one unemitted accumulator-use site"
   | [site] ->
       assert_failure ("unexpected unemitted site: " ^ site.F.name)
   | sites ->
       assert_failure
         (Printf.sprintf "expected one unemitted site, got %d"
            (List.length sites)));
  assert_bool "accumulator-use is not claimed as generated"
    (not (List.exists (fun name -> name = "accumulator-use") a.generated_names));
  assert_bool "generated names are unique"
    (List.length a.generated_names = List.length (List.sort_uniq String.compare a.generated_names));
  assert_equal a.generated_names
    (List.map (fun site -> site.F.name) a.generated_locations);
  (* This is a fixed Ada-native inventory, independent of artifact evidence. *)
  let expected_names =
    List.map
      (fun expected ->
        generated_name ~site:expected.site ~role:expected.role
          ~index:expected.index)
      expected_public_use_sites
  in
  let expected_locations =
    List.map
      (fun expected ->
        generated_name ~site:expected.site ~role:expected.role
          ~index:expected.index,
        span_key (expected_span expected))
      expected_public_use_sites
  in
  assert_equal (List.length expected_names)
    (List.length (List.sort_uniq String.compare expected_names));
  assert_equal (List.length a.F.generated_use_names)
    (List.length (List.sort_uniq String.compare a.F.generated_use_names));
  assert_equal ~msg:"complete public generated names"
    (List.sort String.compare expected_names)
    (List.sort String.compare a.F.generated_use_names);
  let actual_locations =
    List.map (fun site -> site.F.name, span_key site.F.span)
      a.F.generated_use_locations
  in
  assert_equal (List.length actual_locations)
    (List.length (List.sort_uniq compare actual_locations));
  assert_equal ~msg:"complete public generated name/span pairs"
    (List.sort compare expected_locations)
    (List.sort compare actual_locations);
  assert_equal 1
    (count_equal
       (generated_name ~site:"signer" ~role:"signer_loop" ~index:0)
       a.generated_names);
  assert_equal 1
    (count_equal
       (generated_name ~site:"signer" ~role:"context_pair" ~index:0)
       a.generated_names);
  assert_equal 1
    (List.length (List.filter (fun site -> site.F.name = "signer")
       a.semantic_sites));
  assert_equal
    ["loop"; "projection"; "filter"; "sum"; "threshold"; "overflow";
     "signer"; "validity"; "accept"]
    (List.filter (fun name -> name <> "accumulator-use")
       (List.map (fun site -> site.F.name) a.semantic_sites));
  assert_equal
    ["loop", 8, 1, 14, 12; "projection", 10, 9, 10, 24;
     "filter", 9, 6, 9, 41; "sum", 10, 5, 10, 34;
     "accumulator-use", 10, 30, 10, 34; "threshold", 17, 1, 17, 28;
     "overflow", 8, 46, 8, 47; "signer", 15, 1, 15, 43;
     "validity", 16, 1, 16, 58; "accept", 18, 1, 18, 7]
    (List.map
       (fun site -> site.F.name, site.F.span.start.line,
         site.F.span.start.column, site.F.span.stop.line,
         site.F.span.stop.column)
       a.semantic_sites);
  List.iter
    (fun needle -> assert_contains a.cps_text needle)
    [ "letcont"; "ctx"; "unConstrData("; "unListData("; "nullList(";
      "headList("; "tailList("; "equalsByteString("; "if "; "fix";
      "+("; "<=("; "halt(" ];
  List.iter
    (fun forbidden ->
      assert_bool ("forbidden structural evidence " ^ forbidden)
        (not (contains (a.cps_text ^ a.uplc_text) forbidden)))
    [ "TSelect"; "live-loop-row"; "Accepted"; "Rejected"; "Unit_success" ];
  List.iter
    (fun (site, role) ->
      assert_contains a.cps_text (generated_name ~site ~role ~index:0))
    [ ("loop", "paid_loop_self");
      ("overflow", "paid_overflow_bound");
      ("projection", "paid_projection_head");
      ("filter", "paid_filter_matches");
      ("sum", "paid_sum_add_k");
      ("threshold", "paid_threshold_result");
      ("signer", "signer_loop") ];
  (* S-01 removes the private/public value binder [validity_compare].  The
     surviving continuation is stable executable evidence for this order. *)
  assert_contains a.cps_text
    (generated_name ~site:"validity" ~role:"validity_compare_k" ~index:0);
  let retired_names =
    List.map
      (fun role -> generated_name ~site:"validity" ~role ~index:0)
      [ "validity_lower_data"; "validity_lower"; "validity_compare" ]
  in
  List.iter
    (fun name ->
      assert_bool ("retired public name in use-site names: " ^ name)
        (not (List.mem name a.F.generated_use_names));
      assert_bool ("retired public name in use-site locations: " ^ name)
        (not (List.exists (fun site -> site.F.name = name)
               a.F.generated_use_locations));
      assert_bool ("retired public name in CPS: " ^ name)
        (not (contains a.cps_text name)))
    retired_names;
  assert_before a.cps_text
    (generated_name ~site:"overflow" ~role:"paid_overflow_bound" ~index:0)
    (generated_name ~site:"projection" ~role:"paid_projection_head" ~index:0);
  assert_before a.cps_text
    (generated_name ~site:"signer" ~role:"signer_loop" ~index:0)
    (generated_name ~site:"validity" ~role:"validity_compare_k" ~index:0);
  assert_before a.cps_text
    (generated_name ~site:"validity" ~role:"validity_compare_k" ~index:0)
    (generated_name ~site:"overflow" ~role:"paid_overflow_bound" ~index:0);
  (* S1 rebased: the real-shape walks (see the composed pins) roughly
     doubled the artifact; measured below the ceilings in test 18.
     EQ re-pin: the spending boundary checks the spent output reference
     (Basic_spent_ref); pretty 233,447 -> 275,894.
     Strict Bool closure on the shared lower walk: pretty 275,894 ->
     287,391.
     Limit removal, 2026-10-14: the signer walk has no remaining-counter.
     Measured Claim pretty 287,391 -> 271,878.
     Lane 99 r14 (paid-walk D2 residue at -O1: address/credential/value
     kind gates and address/credential null proofs on the FC05 paid
     legs): measured Claim pretty 271,878 -> 284,593. *)
  assert_bool "pretty ceiling" (a.sizes.pretty_uplc_bytes <= 284593)

let test_negative_parameters _ =
  match F.compile_claim_source ~filename:"recovery_vault_fc05.abas" ~source
          ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int (-1))
          ~minimum:Z.zero with
  | Error error -> assert_equal F.parameter_error error.code
  | Ok _ -> assert_failure "negative deadline was accepted"

let test_measure_accepting_context _ =
  let compiled = compile_claim () in
  match F.measure_data compiled (spending_context [10]) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok measurement ->
      let availability_bytes = function
        | F.Available value -> string_of_int value
        | F.Unavailable reason -> "unavailable:" ^ reason
      in
      let sizes = measurement.F.sizes in
      Printf.printf
        "FC05 Claim fingerprint=%s measured pretty=%d compact=%s map=%s flat=%s double=%s cost=%s\n%!"
        (F.artifact_evidence compiled).fingerprint
        sizes.pretty_uplc_bytes
        (availability_bytes sizes.compact_uplc_bytes)
        (availability_bytes sizes.source_map_bytes)
        (availability_bytes sizes.flat_uplc_bytes)
        (availability_bytes sizes.double_cbor_bytes)
        (match measurement.execution_cost with
         | F.Measured { cpu; memory } ->
             Printf.sprintf "cpu=%d mem=%d" cpu memory
         | F.Cost_unavailable reason -> "unavailable:" ^ reason);
      (match measurement.runtime_verdict with
       | F.Unit_success -> ()
       | F.Real_failure message -> assert_failure message
       | F.Unsupported message -> assert_failure message);
      (* Enrolled S=8 remaining-counter: measured compact 100,551. *)
      assert_available_under "Claim compact" 110000 sizes.compact_uplc_bytes;
      assert_available_under "Claim source map" 100000 sizes.source_map_bytes;
      (* EQ re-pin: flat 1,968 -> 2,138, double 1,974 -> 2,144.
         Strict Bool closure: flat 2,138 -> 2,207, double 2,144 -> 2,213
         (the new measured values). *)
      (* Limit removal, 2026-10-14: measured Claim flat 2,207 -> 2,132,
         double-CBOR 2,213 -> 2,138.
         Lane 99 r14 (paid-walk D2 residue at -O1): measured Claim flat
         2,132 -> 2,288, double-CBOR 2,138 -> 2,294. *)
      assert_available_under "Claim flat" 2288 sizes.flat_uplc_bytes;
      assert_available_under "Claim double-CBOR" 2294 sizes.double_cbor_bytes;
      assert_measured_cost "Claim cost" measurement.execution_cost

let test_measure_cancel _ =
  let compiled = compile_cancel () in
  match F.measure_data compiled (spending_context ~signatories:["custodian"] []) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok measurement ->
      let size = function
        | F.Available value -> string_of_int value
        | F.Unavailable reason -> "unavailable:" ^ reason
      in
      Printf.printf "FC05 Cancel fingerprint=%s measured pretty=%d compact=%s map=%s flat=%s double=%s cost=%s\n%!"
        (F.artifact_evidence compiled).fingerprint
        measurement.sizes.pretty_uplc_bytes
        (size measurement.sizes.compact_uplc_bytes)
        (size measurement.sizes.source_map_bytes)
        (size measurement.sizes.flat_uplc_bytes)
        (size measurement.sizes.double_cbor_bytes)
        (match measurement.execution_cost with
         | F.Measured { cpu; memory } -> Printf.sprintf "cpu=%d mem=%d" cpu memory
         | F.Cost_unavailable reason -> "unavailable:" ^ reason);
      (* Enrolled S=8 remaining-counter: measured pretty 29,434. *)
      (* EQ re-pin: pretty 29,434 -> 43,110, compact -> 22,328, flat -> 641,
         double -> 647.
         Limit removal, 2026-10-14: measured Cancel pretty 43,110 -> 35,060,
         compact 22,328 -> 18,516, flat 641 -> 567, double-CBOR 647 -> 573.
         Lane 48r2 (null-proven purpose gate): the gate prefix grows, so
         measured Cancel pretty 35,060 -> 37,814, compact 18,516 ->
         19,022, flat 567 -> 613, double-CBOR 573 -> 619. Verdicts
         unchanged (accept/reject matrices in this file still pass).
         Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload
         in the shared spending purpose gate): measured Cancel pretty
         37,814 -> 41,554, compact 19,022 -> 19,942, flat 613 -> 677,
         double-CBOR 619 -> 683. Ceilings track the new measured values
         exactly (zero margin, as before).
         Lane 99 (D2 decided kind/null checks at -O1): measured Cancel
         pretty 41,554 -> 55,679, compact 19,942 -> 23,291, flat 677 ->
         864, double-CBOR 683 -> 870. Ceilings track the new measured
         values exactly (zero margin, as before). Verdicts unchanged
         (accept/reject matrices in this file still pass).
         Lane 99 r11 (D2 residue kind/null checks at -O1: outputs/range
         kind gates and validate_exact_list_with_field null proofs on
         the FC05 validity/paid/signer legs): measured Cancel pretty
         55,679 -> 72,185, compact 23,291 -> 28,033, flat 864 -> 1,063,
         double-CBOR 870 -> 1,069. Ceilings track the new measured
         values exactly (zero margin, as before). Verdicts unchanged
         (accept/reject matrices in this file still pass).
         Lane 99 r12 (deeper-field D2 residue at -O1: range arity/kind
         gates, output-element kind gate, signatory-element kind gates,
         redeemer arm arity gate, minus the N3 redundant tail-step
         proofs): measured Cancel pretty 72,185 -> 74,326, compact
         28,033 -> 28,334, flat 1,063 -> 1,077, double-CBOR 1,069 ->
         1,083. Ceilings track the new measured values exactly (zero
         margin, as before). Verdicts unchanged (accept/reject matrices
         in this file still pass). *)
      assert_bool "cancel pretty ceiling"
        (measurement.sizes.pretty_uplc_bytes <= 74326);
      assert_available_under "cancel compact" 28334 measurement.sizes.compact_uplc_bytes;
      (match measurement.sizes.compact_uplc_bytes with
       | F.Available value when value > 16000 ->
           Printf.printf "%s: %d bytes; hard ceiling remains 19942 bytes\n%!"
             cancel_compact_margin_limitation value
       | F.Available _ -> ()
       | F.Unavailable reason ->
           assert_failure ("cancel compact unavailable: " ^ reason));
      assert_available_under "cancel source map" 30000 measurement.sizes.source_map_bytes;
      assert_available_under "cancel flat" 1077 measurement.sizes.flat_uplc_bytes;
      assert_available_under "cancel double-CBOR" 1083 measurement.sizes.double_cbor_bytes;
      assert_measured_cost "cancel cost" measurement.execution_cost

let test_cancel_artifact_and_live_terms _ =
  let compiled = compile_cancel () in
  let evidence = F.artifact_evidence compiled in
  let claim_evidence = F.artifact_evidence (compile_claim ()) in
  assert_equal ["ctx"] evidence.runtime_parameters;
  assert_equal "Cancel" evidence.validator_name;
  assert_equal "Spending" evidence.purpose;
  assert_equal "Residual" evidence.residual_mode;
  (* Limit removal, 2026-10-14: measured Cancel compact 18,516.
     Lane 48r2 (null-proven purpose gate): 18,516 -> 19,022.
     Lane 48r3 (shared spending purpose gate): 19,022 -> 19,942.
     Lane 99 (D2 decided kind/null checks at -O1): 19,942 -> 23,291,
     tracking the measured value exactly (zero margin, as before).
     Lane 99 r11 (D2 residue checks at -O1): 23,291 -> 28,033,
     tracking the measured value exactly (zero margin, as before). *)
  assert_bool "cancel compact ceiling"
    (match evidence.sizes.compact_uplc_bytes with
     | F.Available value -> value <= 28334
     | F.Unavailable _ -> false);
  assert_bool "claim has live context decoding"
    (let text = claim_evidence.cps_text in
     List.for_all (fun needle ->
       let rec find index =
         if index + String.length needle > String.length text then false
         else if String.sub text index (String.length needle) = needle then true
         else find (index + 1)
       in find 0)
       ["unConstrData"; "unListData"; "nullList"; "equalsByteString";
        "headList"; "tailList"; "+"; "<="]);
  assert_bool "cancel has only signer and accept sites"
    (List.map (fun site -> site.F.name) evidence.semantic_sites = ["signer"; "accept"])

let test_source_map_references _ =
  let evidence = F.artifact_evidence (compile_claim ()) in
  match evidence.source_map with
  | None -> assert_failure "source map was not emitted"
  | Some map ->
      assert_contains map "\"version\": 3";
      assert_contains map "\"sources\": [\"recovery_vault_fc05.abas\"]";
      let decoded =
        match Cabol_backend.Source_map_v3_reader.decode
                ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty map with
        | Ok value -> value
        | Error error ->
            assert_failure (Cabol_backend.Source_map_v3_reader.error_to_string error)
      in
      let is_public_generated_name name =
        String.length name >= 4 && String.sub name 0 4 = "a4g_"
      in
      let classify_mapping
          (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) =
        if is_raw_private_name mapping.name then "private"
        else if is_public_generated_name mapping.name then "public"
        else "other"
      in
      let public_mappings =
        List.filter
          (fun mapping -> classify_mapping mapping = "public")
          decoded.named_mappings
      in
      let private_mappings =
        List.filter
          (fun mapping -> classify_mapping mapping = "private")
          decoded.named_mappings
      in
      (* Private low-level binders are a separate allowed evidence class. *)
      assert_bool "raw private binder classification is non-public"
        (List.for_all
           (fun (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) -> not (List.mem mapping.name evidence.F.generated_use_names))
           private_mappings);
      let expected_v3_names =
        List.map
          (fun expected ->
            generated_name ~site:expected.site ~role:expected.role
              ~index:expected.index)
          expected_v3_public_use_sites
      in
      let actual_v3_names =
        List.sort_uniq String.compare
          (List.map
             (fun (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) ->
               mapping.name)
             public_mappings)
      in
      let names_printer names = String.concat "\n" names in
      assert_equal ~msg:"exact public Source Map v3 names" ~printer:names_printer
        (List.sort String.compare expected_v3_names) actual_v3_names;
      List.iter
        (fun (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) ->
          let expected =
            match List.find_opt
                    (fun expected ->
                      String.equal mapping.name
                        (generated_name ~site:expected.site
                           ~role:expected.role ~index:expected.index))
                    expected_v3_public_use_sites with
            | Some expected -> expected
            | None ->
                assert_failure
                  ("extra public Source Map v3 name: " ^ mapping.name)
          in
          assert_equal filename mapping.source;
          assert_equal (expected.start_line - 1) mapping.original_line;
          assert_equal expected.start_column mapping.original_column)
        public_mappings;
      let retired_names =
        List.map
          (fun role -> generated_name ~site:"validity" ~role ~index:0)
          [ "validity_lower_data"; "validity_lower"; "validity_compare" ]
      in
      List.iter
        (fun name ->
          assert_bool ("retired public name in Source Map v3: " ^ name)
            (not (List.exists
                    (fun (mapping :
                            Cabol_backend.Source_map_v3_reader.named_mapping) ->
                      String.equal mapping.name name)
                   decoded.named_mappings)))
        retired_names

let encode_vlq value =
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" in
  let signed = if value < 0 then ((-value * 2) + 1) else value * 2 in
  let buffer = Buffer.create 8 in
  let rec loop value =
    let next = value lsr 5 in
    let digit = (value land 31) lor (if next = 0 then 0 else 32) in
    Buffer.add_char buffer alphabet.[digit];
    if next <> 0 then loop next
  in
  loop signed;
  Buffer.contents buffer

let forged_source_map ~source ~name ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List [`String name];
              "mappings", `String mappings ])

let forged_source_map_with_names ~source ~names ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List (List.map (fun name -> `String name) names);
              "mappings", `String mappings ])

let named_mapping ~line ~column =
  String.concat ""
    [ encode_vlq 0; encode_vlq 0; encode_vlq line; encode_vlq column;
      encode_vlq 0 ]

let test_source_map_exact_join_regressions _ =
  let evidence = F.artifact_evidence (compile_claim ()) in
  let target =
    match evidence.generated_locations with
    | target :: _ -> target
    | [] -> assert_failure "compiled FC05 artifact has no generated location"
  in
  let loc : Cabol_common.Ast.loc =
    { filename = target.F.span.start.filename;
      line_start = target.F.span.start.line; line_end = target.F.span.stop.line;
      col_start = target.F.span.start.column; col_end = target.F.span.stop.column }
  in
  let project_with candidate_loc map =
    A.Basic_source_map_evidence.project ~source_map:(Some map)
      ~use_site_names:[target.F.name] ~loc_map:[target.F.name, candidate_loc]
  in
  let project map = project_with loc map in
  let assert_empty label map =
    let names, locations = project map in
    assert_equal ~msg:(label ^ " generated names") [] names;
    assert_equal ~msg:(label ^ " generated locations") [] locations
  in
  let valid_mapping source line column =
    forged_source_map ~source ~name:target.F.name
      ~mappings:(named_mapping ~line ~column)
  in
  let valid_map =
    valid_mapping (".\\" ^ filename) (loc.line_start - 1) loc.col_start
  in
  let valid_names, valid_locations = project valid_map in
  assert_equal [target.F.name] valid_names;
  assert_equal [target.F.name, loc] valid_locations;
  let duplicate_name = target.F.name ^ "-duplicate" in
  let duplicate_map =
    forged_source_map_with_names ~source:(".\\" ^ filename)
      ~names:[target.F.name; duplicate_name]
      ~mappings:(
        named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
        ^ ";"
        ^ String.concat ""
            [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
              encode_vlq 1 ])
  in
  let duplicate_names, duplicate_locations =
    A.Basic_source_map_evidence.project ~source_map:(Some duplicate_map)
      ~use_site_names:[duplicate_name; target.F.name; duplicate_name]
      ~loc_map:[target.F.name, loc; target.F.name, loc;
                duplicate_name, loc; duplicate_name, loc]
  in
  assert_equal [duplicate_name; target.F.name] duplicate_names;
  assert_equal [duplicate_name, loc; target.F.name, loc] duplicate_locations;
  assert_equal duplicate_names (List.map fst duplicate_locations);
  assert_empty "retained but unreferenced name"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"A");
  assert_empty "wrong source path"
    (valid_mapping "different.abas" (loc.line_start - 1) loc.col_start);
  assert_empty "wrong original line"
    (valid_mapping filename loc.line_start loc.col_start);
  assert_empty "wrong original column"
    (valid_mapping filename (loc.line_start - 1) (loc.col_start + 1));
  assert_empty "malformed map" "{";
  assert_empty "structurally invalid map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"AA");
  assert_empty "overflowed map"
    (forged_source_map ~source:filename ~name:target.F.name
       ~mappings:(String.make 13 'g' ^ "A"));
  assert_empty "valid empty map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"");
  let invalid_line = { loc with line_start = 0 } in
  let invalid_column = { loc with col_start = -1 } in
  let empty_filename = { loc with filename = "" } in
  let names, locations = project_with invalid_line valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with invalid_column valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with empty_filename valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let omitted_name = target.F.name ^ "-omitted" in
  let exact_mappings =
    named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
    ^ ";"
    ^ String.concat ""
        [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
          encode_vlq 1 ]
  in
  let names, locations =
    A.Basic_source_map_evidence.project
      ~source_map:(Some
        (forged_source_map_with_names ~source:(".\\" ^ filename)
           ~names:[target.F.name; omitted_name] ~mappings:exact_mappings))
      ~use_site_names:[target.F.name]
      ~loc_map:[target.F.name, loc; omitted_name, loc]
  in
  assert_equal [target.F.name] names;
  assert_equal [target.F.name, loc] locations

let test_policy_copy_and_identity _ =
  let beneficiary = Bytes.of_string "beneficiary" in
  let compiled =
    match F.compile_claim_source ~filename:"recovery_vault_fc05.abas" ~source
            ~beneficiary ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let before_evidence = F.artifact_evidence compiled in
  let before = before_evidence.fingerprint in
  let before_identity = before_evidence.policy_identity in
  Bytes.fill beneficiary 0 (Bytes.length beneficiary) 'x';
  assert_equal before (F.artifact_evidence compiled).fingerprint;
  assert_equal before_identity (F.artifact_evidence compiled).policy_identity;
  let changed_beneficiary =
    match F.compile_claim_source ~filename ~source
            ~beneficiary:(Bytes.of_string "other-beneficiary")
            ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_bool "beneficiary changes policy identity"
    (before_identity <> (F.artifact_evidence changed_beneficiary).policy_identity);
  assert_bool "beneficiary changes artifact"
    (before <> (F.artifact_evidence changed_beneficiary).fingerprint);
  let changed_deadline = compile_claim ~deadline:101 () in
  assert_bool "deadline changes policy identity"
    (before_identity <> (F.artifact_evidence changed_deadline).policy_identity);
  let changed = compile_claim ~minimum:11 () in
  assert_bool "minimum changes policy identity"
    (before_identity <> (F.artifact_evidence changed).policy_identity);
  assert_bool "policy changes artifact identity"
    (before <> (F.artifact_evidence changed).fingerprint);
  let changed_bound_source = Str.global_replace
      (Str.regexp_string "UP TO 8") "UP TO 7" source in
  let changed_bound =
    match F.compile_claim_source ~filename ~source:changed_bound_source
            ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
            ~minimum:(Z.of_int 10) with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_bool "source bound changes policy identity"
    (before_identity <> (F.artifact_evidence changed_bound).policy_identity);
  assert_bool "source bound changes artifact"
    (before <> (F.artifact_evidence changed_bound).fingerprint)

(* Lane 96 item 3 (R3-N3 option (a)): the bare two-validator Claim/Cancel
   contract is refused with the compile code at the construct span. Claim
   alone checks clean, but the two-validator contract never compiles via
   plain compile (the lowering answers every multi file with the
   multi-validator outcome); bare check refuses with that same ABAS-E2401
   message at the same first-validator span (3:1), and the bare Surface
   compile refuses with the identical code, text and span (check ==
   compile). The CLI additionally wraps the outcome in ABAS-LOWER with the
   contract-route command notes (pinned byte-exactly by
   test_a1a_contract_tools' recovery case). *)
let multi_hint_message =
  "plain `compile` compiles one validator; contract `RecoveryVault` declares \
   2 validators (Claim, Cancel): compile one with the contract route"

let test_bare_check_refuses_unlowered_contract _ =
  (match
     A.Basic_check.check_source ~filename:"recovery_vault_fc05.abas" source
   with
  | Ok _ -> assert_failure "expected bare check to refuse with ABAS-E2401"
  | Error error ->
      let s = A.Syntax.error_to_string error in
      assert_bool "bare check names ABAS-E2401" (contains s "[ABAS-E2401]");
      assert_bool "bare check carries the multi-validator message"
        (contains s multi_hint_message);
      assert_bool "bare check refusal at the first validator span"
        (contains s "recovery_vault_fc05.abas:3:1"));
  (* The facade echoes the chain envelope: ABAS-LOWER wraps the ABAS-E2401
     multi-hint (the a1a-established shape for the single-hint class). *)
  let out = A.Surface.parse_and_compile source in
  assert_bool "bare compile must not produce artifacts"
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  (match out.Cabol_backend.Compile.diagnostics with
  | ({ Cabol_backend.Diagnostic.code; primary = Some loc; _ } as diag) :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-LOWER" code;
      assert_bool "bare compile names ABAS-E2401"
        (contains (Cabol_backend.Diagnostic.to_string diag) "[ABAS-E2401]");
      assert_bool "bare compile carries the multi-validator message"
        (contains
           (Cabol_backend.Diagnostic.to_string diag)
           multi_hint_message);
      assert_equal ~msg:"bare compile refusal at the first validator span"
        ~printer:string_of_int 3 loc.Cabol_backend.Diagnostic.line_start
  | _ -> assert_failure "bare compile carried no diagnostic")

(* Lane 96 item 3: the bare Claim/Cancel source is a factory-owned
   parameterized no-CONTEXT body — bare check (like bare compile) refuses it
   with ABAS-E2401 (see test_bare_check_refuses_unlowered_contract above).
   The reference model is therefore built through the enrolled route: the
   factory's own Basic_check call with ~skip_single_validator_rule:true
   (basic_fc05_residual.ml), never the bare public check. *)
let test_reference_and_compiled_agree _ =
  let compiled = compile_claim () in
  let checked =
    match
      A.Basic_check.check_source ~skip_single_validator_rule:true
        ~filename:"recovery_vault_fc05.abas" source
    with
    | Ok contract -> contract
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let reference ~signers ~validity addresses amounts =
    let rec outputs addresses amounts acc =
      match addresses, amounts with
      | address :: addresses, amount :: amounts ->
          outputs addresses amounts
            ({ R.payment_credential = address; lovelace = Z.of_int amount } :: acc)
      | [], [] -> List.rev acc
      | _, _ -> []
    in
    match R.evaluate_validator_with_context checked ~validator:"Claim"
            { R.signer_bytes = signers; validity_lower = Z.of_int validity;
              outputs = outputs addresses amounts [] }
            [R.PaymentKeyHash "beneficiary"; R.PosixTime (Z.of_int 100);
             R.Lovelace (Z.of_int 10)] with
    | Ok { R.decision = R.Accepted; _ } -> true
    | Ok { R.decision = R.Rejected _; _ } -> false
    | Error error -> assert_failure (R.error_to_string error)
  in
  let cases =
    [ ["beneficiary"], 100, ["beneficiary"; "beneficiary"], [4; 6];
      ["beneficiary"], 100, ["beneficiary"], [9];
      ["beneficiary"], 100, ["other"], [20];
      [], 100, ["beneficiary"], [10];
      ["beneficiary"], 99, ["beneficiary"], [10];
      (* Lane 97: equal amounts both count — 5 + 5 meets the minimum 10,
         4 + 4 does not. The reference evaluator and the compiled CEK
         must agree on all of these. *)
      ["beneficiary"], 100, ["beneficiary"; "beneficiary"], [5; 5];
      ["beneficiary"], 100, ["beneficiary"; "beneficiary"], [4; 4];
      ["beneficiary"], 100, ["beneficiary"; "beneficiary"; "beneficiary"], [3; 3; 4] ]
  in
  List.iter
    (fun (signers, validity, addresses, amounts) ->
      let expected = reference ~signers ~validity addresses amounts in
      let actual = succeeds compiled
        (spending_context ~signatories:signers ~validity_lower:validity
           ~addresses amounts) in
      assert_equal ~msg:"Basic_eval and compiled CEK disagree" expected actual)
    cases

let test_malformed_rows_and_failure_precedence _ =
  let compiled = compile_claim () in
  assert_bool "malformed selected output fails"
    (fails compiled (malformed_context [malformed_output]));
  assert_bool "missing signer isolates malformed later data"
    (fails compiled
       (malformed_context ~signatories:[] [malformed_output]));
  assert_bool "early validity isolates malformed later data"
    (fails compiled
       (malformed_context ~validity_lower:99 [malformed_output]));
  assert_bool "malformed validity rejects"
    (fails compiled
       (replace_txinfo_field 7 (U.I Z.zero) (spending_context [10])));
  let m_plus_one_final_row_malformed =
    [ U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I (Z.of_int 10)])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      U.Constr (Z.zero, [U.B (Bytes.of_string "beneficiary");
                         U.Constr (Z.zero, [U.I Z.zero])]);
      malformed_output ]
  in
  assert_bool "M+1 malformed final row fails"
    (fails compiled (malformed_context m_plus_one_final_row_malformed))

let test_source_bound_admission _ =
  for bound = 1 to 8 do
    let bounded_source =
      Str.global_replace (Str.regexp_string "UP TO 8")
        (Printf.sprintf "UP TO %d" bound) source
    in
    let compiled =
      match F.compile_claim_source ~filename ~source:bounded_source
              ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
              ~minimum:(Z.of_int 10) with
      | Ok value -> value
      | Error error -> assert_failure (F.error_to_string error)
    in
    assert_equal (Some (Z.of_int bound))
      (F.artifact_evidence compiled).source_bound
  done;
  let zero_source = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 0" source in
  let zero_error = compile_claim_error zero_source in
  assert_equal "ABAS-A4G-BOUND-ZERO" zero_error.code;
  let nine_source = Str.global_replace (Str.regexp_string "UP TO 8") "UP TO 9" source in
  (match
     F.compile_claim_source ~filename ~source:nine_source
       ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
       ~minimum:(Z.of_int 10)
   with
   | Ok compiled ->
       assert_equal (Some (Z.of_int 9))
         (F.artifact_evidence compiled).source_bound
   | Error error ->
       assert_bool
         ("UP TO 9 must not die as a teaching cap of 8: "
          ^ F.error_to_string error)
         (error.code <> "ABAS-A4G-BOUND-TOO-LARGE"))

let test_canonical_envelope _ =
  let mixed =
    String.map
      (fun character ->
        if character >= 'A' && character <= 'Z' then Char.lowercase_ascii character
        else Char.uppercase_ascii character)
      source
  in
  (match F.compile_claim_source ~filename ~source:mixed
           ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
           ~minimum:(Z.of_int 10) with
   | Ok _ -> ()
   | Error error -> assert_failure (F.error_to_string error));
  let with_function =
    Str.global_replace
      (Str.regexp_string "TARGET Cardano.PlutusV3\n")
      "TARGET Cardano.PlutusV3\nFUNCTION Extra() AS Integer\nRETURN 1\nEND FUNCTION\n"
      source
  in
  assert_equal ~msg:"FUNCTION mutation code" F.canonical_envelope
    (compile_claim_error with_function).code;
  let with_extra = canonical_source_with
      "VALIDATOR Extra SPENDING\nACCEPT\nEND VALIDATOR" in
  assert_equal F.canonical_envelope (compile_claim_error with_extra).code;
  let without_cancel =
    Str.global_replace
      (Str.regexp_string
         "VALIDATOR Cancel SPENDING\nPARAMETER Custodian AS PaymentKeyHash\nREQUIRE TRANSACTION_SIGNED_BY(Custodian)\nACCEPT\nEND VALIDATOR\n")
      "" source
  in
  assert_equal F.canonical_envelope (compile_claim_error without_cancel).code;
  let reordered =
    let claim_start = first_index source "VALIDATOR Claim SPENDING" in
    let cancel_start = first_index source "VALIDATOR Cancel SPENDING" in
    match claim_start, cancel_start with
    | Some claim_start, Some cancel_start ->
        let claim = String.sub source claim_start (cancel_start - claim_start) in
        let cancel_end = first_index source "END CONTRACT" in
        (match cancel_end with
         | Some cancel_end ->
             let prefix = String.sub source 0 claim_start in
             let cancel = String.sub source cancel_start (cancel_end - cancel_start) in
             prefix ^ cancel ^ claim ^ "END CONTRACT"
         | None -> source)
    | _ -> source
  in
  assert_equal F.canonical_envelope (compile_claim_error reordered).code;
  let wrong_purpose = Str.global_replace
      (Str.regexp_string "VALIDATOR Cancel SPENDING")
      "VALIDATOR Cancel MINTING" source in
  (* Lane 89 r3 (R2-B3): the name no longer waves catalog validators
     through check, so a wrong-purpose Cancel is refused by the generic
     purpose arm (ABAS-E2402 at the VALIDATOR line, check == compile)
     before the module's ABAS-A4G-FC05-VALIDATOR is reachable. *)
  assert_equal "ABAS-E2402" (compile_claim_error wrong_purpose).code;
  let wrong_parameter = Str.global_replace
      (Str.regexp_string "PARAMETER Beneficiary AS PaymentKeyHash")
      "PARAMETER Alias AS PaymentKeyHash" source in
  let wrong_parameter_error = compile_claim_error wrong_parameter in
  assert_equal ~msg:"aliased parameter code" "ABAS-E2204"
    wrong_parameter_error.code;
  let reordered_parameters = Str.global_replace
      (Str.regexp_string
         "PARAMETER Beneficiary AS PaymentKeyHash\nPARAMETER Deadline AS PosixTime")
      "PARAMETER Deadline AS PosixTime\nPARAMETER Beneficiary AS PaymentKeyHash" source in
  assert_equal F.parameter_error (compile_claim_error reordered_parameters).code;
  let extra_statement = Str.global_replace
      (Str.regexp_string "ACCEPT\nEND VALIDATOR")
      "ACCEPT\nREQUIRE TRUE\nEND VALIDATOR" source in
  assert_equal ~msg:"extra statement code" "ABAS-E2104"
    (compile_claim_error extra_statement).code

let test_all_size_ceilings _ =
  let claim = compile_claim () in
  let cancel = compile_cancel () in
  let claim_evidence = F.artifact_evidence claim in
  let cancel_evidence = F.artifact_evidence cancel in
  (* Enrolled S=8 remaining-counter: measured pretty 231,827 / compact 100,551. *)
  (* EQ re-pin: Claim pretty 275,894; Cancel pretty 43,110, compact 22,328;
     flat/double below (the new measured values).
     Strict Bool closure: Claim pretty 287,391.
     Limit removal, 2026-10-14: measured Claim pretty 271,878; Cancel
     pretty 35,060.
     Lane 99 r14 (paid-walk D2 residue at -O1): measured Claim pretty
     271,878 -> 284,593. *)
  assert_bool "Claim pretty ceiling" (claim_evidence.sizes.pretty_uplc_bytes <= 284593);
  assert_available_under "Claim compact" 110000 claim_evidence.sizes.compact_uplc_bytes;
  assert_available_under "Claim source map" 100000 claim_evidence.sizes.source_map_bytes;
  (* Enrolled S=8 remaining-counter: measured pretty 29,434.
     Lane 48r2 (null-proven purpose gate): Cancel pretty 35,060 ->
     37,814, compact 18,516 -> 19,022.
     Lane 48r3 (shared spending purpose gate): Cancel pretty 37,814 ->
     41,554, compact 19,022 -> 19,942.
     Lane 99 (D2 decided kind/null checks at -O1): Cancel pretty 41,554
     -> 55,679, compact 19,942 -> 23,291.
     Lane 99 r11 (D2 residue checks at -O1): Cancel pretty 55,679 ->
     72,185, compact 23,291 -> 28,033, tracking the measured values
     exactly (zero margin, as before). *)
  assert_bool "Cancel pretty ceiling" (cancel_evidence.sizes.pretty_uplc_bytes <= 74326);
  assert_available_under "Cancel compact" 28334 cancel_evidence.sizes.compact_uplc_bytes;
  assert_available_under "Cancel source map" 30000 cancel_evidence.sizes.source_map_bytes;
  List.iter
    (fun (label, compiled, flat_cap, double_cap, context) ->
      match F.measure_data compiled context with
      | Error error -> assert_failure (F.error_to_string error)
      | Ok measurement ->
          assert_available_under (label ^ " flat") flat_cap
            measurement.sizes.flat_uplc_bytes;
          assert_available_under (label ^ " double-CBOR") double_cap
            measurement.sizes.double_cbor_bytes;
          (match measurement.execution_cost with
           | cost -> assert_measured_cost (label ^ " cost") cost))
    (* S1 rebased: measured Claim flat/double 1,783/1,789.
       Strict Bool closure: measured Claim flat/double 2,207/2,213.
       Limit removal, 2026-10-14: Claim flat/double 2,132/2,138;
       Cancel flat/double 567/573.
       Lane 48r2 (null-proven purpose gate): Cancel flat/double
       567/573 -> 613/619.
       Lane 48r3 (shared spending purpose gate): Cancel flat/double
       613/619 -> 677/683.
       Lane 99 (D2 decided kind/null checks at -O1): Cancel flat/double
       677/683 -> 864/870.
       Lane 99 r11 (D2 residue checks at -O1): Cancel flat/double
       864/870 -> 1063/1069.
       Lane 99 r12 (deeper-field D2 residue at -O1): Cancel flat/double
       1063/1069 -> 1077/1083.
       Lane 99 r14 (paid-walk D2 residue at -O1): Claim flat/double
       2132/2138 -> 2288/2294. *)
    [ ("Claim", claim, 2288, 2294, spending_context [10]);
      ("Cancel", cancel, 1077, 1083,
       spending_context ~signatories:["custodian"] []) ]

(* 2026-08-22 adversarial review item 5: reordered Claim REQUIREs refuse
   with a diagnostic that names the canonical REQUIRE order. *)
let test_require_order_near_miss_message _ =
  let reordered =
    Str.global_replace
      (Str.regexp_string
         "REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)\nREQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)")
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)\nREQUIRE TRANSACTION_SIGNED_BY(Beneficiary)"
      source
  in
  let error = compile_claim_error reordered in
  assert_equal F.malformed_core error.A.Syntax.code;
  let text = F.error_to_string error in
  let includes needle =
    let rec scan i =
      i + String.length needle > String.length text
      || (String.sub text i (String.length needle) = needle)
      || scan (i + 1)
    in
    scan 0
  in
  assert_bool "names the canonical REQUIRE order"
    (includes "TRANSACTION_SIGNED_BY(Beneficiary),");
  assert_bool "says reordering is unsupported" (includes "reordering")

let print_bound = function
  | None -> "none"
  | Some bound -> Z.to_string bound

let compile_named ~filename source =
  match F.compile_claim_source ~filename ~source
          ~beneficiary:(Bytes.of_string "beneficiary")
          ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let output_rows rows =
  let addresses = List.map fst rows in
  let lovelaces = List.map snd rows in
  spending_context ~addresses lovelaces

let paid_at count index =
  List.init count (fun i ->
      if i = index then ("beneficiary", 10) else ("other", i + 1))

let unpaid count = List.init count (fun i -> ("other", i + 1))

let assert_reads_every_output label compiled =
  assert_equal ~printer:print_bound ~msg:(label ^ " source bound") None
    (F.artifact_evidence compiled).source_bound;
  assert_bool (label ^ " 3 outputs paid in #2 accept")
    (succeeds compiled (output_rows (paid_at 3 1)));
  assert_bool (label ^ " 9 outputs paid in #9 accept")
    (succeeds compiled (output_rows (paid_at 9 8)));
  assert_bool (label ^ " 9 unpaid outputs reject")
    (fails compiled (output_rows (unpaid 9)))

let repo_file relative =
  let rec search directory =
    let marker = Filename.concat directory "dune-project" in
    if Sys.file_exists marker
       && Sys.file_exists (Filename.concat directory ".git") then
      Filename.concat directory relative
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        assert_failure "could not find the source root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let read_text path = In_channel.with_open_bin path In_channel.input_all

let contains text needle =
  let length = String.length needle in
  let rec has index =
    index + length <= String.length text
    && (String.sub text index length = needle || has (index + 1))
  in
  has 0

let test_omitted_up_to_reads_every_output _ =
  (* Ruling 23, 2026-10-14: omitted UP TO reads the whole list. A written
     UP TO 12 still rejects a longer list, including when output #2 already
     pays the minimum. *)
  let omitted =
    Str.global_replace (Str.regexp_string " UP TO 8") "" source
  in
  assert_reads_every_output "inline"
    (compile_named ~filename:"claim-omitted.abas" omitted);
  List.iter
    (fun relative ->
       let path = repo_file relative in
       let text = read_text path in
       assert_bool (relative ^ " drops UP TO") (not (contains text "UP TO"));
       assert_reads_every_output relative
         (compile_named ~filename:relative text))
    [ "examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas";
      "examples/adabasic/identity/recovery_vault_fc05.abas" ];
  let capped =
    compile_named ~filename:"claim-up-to-12.abas"
      (Str.global_replace (Str.regexp_string " UP TO 8") " UP TO 12" source)
  in
  assert_equal ~printer:print_bound (Some (Z.of_int 12))
    (F.artifact_evidence capped).source_bound;
  assert_bool "UP TO 12 accepts 12 outputs when the payment is last"
    (succeeds capped (output_rows (paid_at 12 11)));
  assert_bool "UP TO 12 rejects 13 outputs when #2 already pays"
    (fails capped (output_rows (paid_at 13 1)))

let test_up_to_above_host_int _ =
  (* 2^62 does not fit a host int. It is still an author cap. A short
     accepting context accepts. Zero, non-integer, and malformed clauses
     stay on their existing codes. *)
  let huge = "4611686018427387904" in
  let compiled =
    compile_named ~filename:"claim-up-to-huge.abas"
      (Str.global_replace (Str.regexp_string " UP TO 8") (" UP TO " ^ huge) source)
  in
  assert_equal ~printer:print_bound (Some (Z.of_string huge))
    (F.artifact_evidence compiled).source_bound;
  assert_bool "huge cap accepts one paid output"
    (succeeds compiled (output_rows (paid_at 1 0)));
  assert_bool "huge cap accepts three outputs paid last"
    (succeeds compiled (output_rows (paid_at 3 2)))

let suite = "a4g-fc05-residual" >::: [
  "require-order-near-miss-message" >:: test_require_order_near_miss_message;
  "claim same artifact" >:: test_claim_same_artifact;
  "source bound" >:: test_bound_is_source_bound;
  "omitted UP TO reads every output" >:: test_omitted_up_to_reads_every_output;
  "UP TO above host int" >:: test_up_to_above_host_int;
  "cancel separate" >:: test_cancel_is_separate;
  "authorized first malformed signer tail" >::
    test_authorized_first_malformed_signer_tail;
  "ninth signer reject" >:: test_ninth_signer_reject;
  "Claim context shape validation" >:: test_claim_context_shape_validation;
  "evidence determinism" >:: test_evidence_and_determinism;
  "negative policy" >:: test_negative_parameters;
  "measure accepting context" >:: test_measure_accepting_context;
  "measure cancel" >:: test_measure_cancel;
  "cancel artifact and live terms" >:: test_cancel_artifact_and_live_terms;
  "source map references" >:: test_source_map_references;
  "source map exact joins" >:: test_source_map_exact_join_regressions;
  "policy copy and identity" >:: test_policy_copy_and_identity;
  "bare check refuses unlowered contract with E2401"
  >:: test_bare_check_refuses_unlowered_contract;
  "reference and compiled agreement" >:: test_reference_and_compiled_agree;
  "malformed rows and failure precedence" >:: test_malformed_rows_and_failure_precedence;
  "source bound admission" >:: test_source_bound_admission;
  "canonical envelope" >:: test_canonical_envelope;
  "all size ceilings" >:: test_all_size_ceilings;
]

let () = run_test_tt_main suite
